import AppKit
import CoreGraphics
import Metal
import QuartzCore
import ServiceManagement

// A click-through window above the system wallpaper and below desktop icons.
final class WallpaperWindow: NSWindow {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

final class WallpaperView: NSView {
    private let metalLayer = CAMetalLayer()
    private var renderer: RainRenderer?
    private var timer: Timer?
    private var lastTime: CFTimeInterval = 0
    private var targetDaylight: Float = 0
    private var renderQuality: RenderQuality = .high

    override init(frame: NSRect) {
        super.init(frame: frame)
        metalLayer.device = MTLCreateSystemDefaultDevice()
        metalLayer.pixelFormat = .bgra8Unorm_srgb
        metalLayer.framebufferOnly = true
        metalLayer.isOpaque = true
        metalLayer.maximumDrawableCount = 3
        metalLayer.backgroundColor = NSColor.black.cgColor
        wantsLayer = true
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }
    override func makeBackingLayer() -> CALayer { metalLayer }
    override var wantsUpdateLayer: Bool { true }
    override func updateLayer() {}

    private func resizeDrawable() {
        // Match the original screen saver's backing resolution in High mode.
        let scale = window?.backingScaleFactor ?? NSScreen.main?.backingScaleFactor ?? 2.0
        let actual = renderQuality.scale(forWidth: bounds.width, nativeScale: scale)
        let size = CGSize(width: max(1, (bounds.width * actual).rounded()),
                          height: max(1, (bounds.height * actual).rounded()))
        metalLayer.contentsScale = actual
        if metalLayer.drawableSize != size { metalLayer.drawableSize = size }
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        resizeDrawable()
    }
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        resizeDrawable()
    }
    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        resizeDrawable()
    }

    func prepare(clock: Bool, daylight: Float, scene: RainScene, worldSeed: UInt64, heavyRain: Bool, quality: RenderQuality) -> Bool {
        renderQuality = quality
        resizeDrawable()
        renderer = RainRenderer(layer: metalLayer, bundle: .main, isPreview: false, scene: scene, worldSeed: worldSeed)
        renderer?.heavyRain = heavyRain
        renderer?.clockEnabled = clock
        renderer?.cameraDriftEnabled = false
        targetDaylight = daylight
        renderer?.daylight = daylight
        return renderer != nil
    }

    func setClock(_ enabled: Bool) { renderer?.clockEnabled = enabled }
    func setHeavyRain(_ enabled: Bool) { renderer?.heavyRain = enabled }
    func setDaylight(_ value: Float) { targetDaylight = value }
    func setRenderQuality(_ quality: RenderQuality) {
        guard quality != renderQuality else { return }
        renderQuality = quality
        resizeDrawable()
    }

    func start(fps: Int) {
        pause()
        guard renderer != nil else { return }
        let timer = Timer(timeInterval: 1.0 / Double(fps), target: self,
                          selector: #selector(tick), userInfo: nil, repeats: true)
        timer.tolerance = 0.002
        self.timer = timer
        RunLoop.main.add(timer, forMode: .common)
        tick()
    }

    func pause() {
        timer?.invalidate()
        timer = nil
        lastTime = 0
    }

    @objc private func tick() {
        let now = CACurrentMediaTime()
        let dt = lastTime == 0 ? 1.0 / 30.0 : now - lastTime
        lastTime = now
        let step = Float(min(max(dt, 0), 0.1))
        if let renderer {
            // Smooth manual/appearance changes as well as scheduled twilight, without resetting physics.
            let delta = targetDaylight - renderer.daylight
            renderer.daylight += abs(delta) < 0.0001 ? delta : delta * (1 - exp(-step / 0.9))
            renderer.render(dt: step)
        }
    }
}

final class WallpaperController: NSObject, NSApplicationDelegate {
    private var status: NSStatusItem!
    private var windows: [WallpaperWindow] = []
    private var sleeping = false
    private var sessionInactive = false
    private var lightingTimer: Timer?
    private var weatherTask: URLSessionDataTask?
    private var weatherGeneration = UUID()
    private var nextWeatherCheck = Date.distantPast
    private var weatherRain: Bool?
    private var weatherDate: Date?
    private var scene: RainScene { RainScene(rawValue: defaults.string(forKey: "Scene") ?? "street") ?? .street }
    private var manualHeavyRain: Bool { defaults.bool(forKey: "HeavyRain") }
    private var liveWeather: Bool { defaults.bool(forKey: "LiveWeather") }
    private var effectiveHeavyRain: Bool {
        guard liveWeather, let weatherDate, Date().timeIntervalSince(weatherDate) < 3600, let weatherRain else { return manualHeavyRain }
        return weatherRain
    }
    private let defaults = UserDefaults.standard
    private var enabled: Bool { defaults.bool(forKey: "Enabled") }
    private var clock: Bool { defaults.bool(forKey: "Clock") }
    private var fps: Int { defaults.integer(forKey: "FPS") }
    private var eco: Bool { defaults.bool(forKey: "Eco") }
    private var effectiveFPS: Int { eco ? min(fps, 15) : fps }
    private var renderQuality: RenderQuality { RenderQuality(rawValue: defaults.integer(forKey: "RenderQuality")) ?? .high }
    private var lightingMode: LightingMode { LightingMode(rawValue: defaults.integer(forKey: "LightingMode")) ?? .automatic }
    private var coordinates: SolarCoordinates? {
        guard defaults.object(forKey: "SolarLatitude") != nil, defaults.object(forKey: "SolarLongitude") != nil else { return nil }
        return SolarCoordinates(latitude: defaults.double(forKey: "SolarLatitude"), longitude: defaults.double(forKey: "SolarLongitude"))
    }
    private func currentDaylight() -> Float {
        let dark = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        return Daylight.value(mode: lightingMode, date: Date(), coordinates: coordinates, systemDark: dark)
    }
    @objc private func updateLighting() {
        let value = currentDaylight()
        views.forEach { $0.setDaylight(value); $0.setHeavyRain(effectiveHeavyRain) }
        refreshWeatherIfNeeded()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        defaults.register(defaults: ["Enabled": true, "Clock": false, "FPS": 30, "Eco": false, "Scene": "street", "HeavyRain": false, "LiveWeather": false, "RenderQuality": RenderQuality.high.rawValue])
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = status.button {
            button.image = NSImage(systemSymbolName: "cloud.rain", accessibilityDescription: "Rain Wallpaper")
            button.image?.isTemplate = true
        }
        let nc = NotificationCenter.default
        nc.addObserver(self, selector: #selector(rebuild), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        let ws = NSWorkspace.shared.notificationCenter
        ws.addObserver(self, selector: #selector(sleep), name: NSWorkspace.screensDidSleepNotification, object: nil)
        ws.addObserver(self, selector: #selector(wake), name: NSWorkspace.screensDidWakeNotification, object: nil)
        ws.addObserver(self, selector: #selector(sessionOff), name: NSWorkspace.sessionDidResignActiveNotification, object: nil)
        ws.addObserver(self, selector: #selector(sessionOn), name: NSWorkspace.sessionDidBecomeActiveNotification, object: nil)
        rebuild()
        let timer = Timer(timeInterval: 5, target: self, selector: #selector(updateLighting), userInfo: nil, repeats: true)
        lightingTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func item(_ title: String, action: Selector, checked: Bool = false, tag: Int = 0) -> NSMenuItem {
        let i = NSMenuItem(title: title, action: action, keyEquivalent: "")
        i.target = self
        i.state = checked ? .on : .off
        i.tag = tag
        return i
    }

    private func refreshMenu() {
        let menu = NSMenu()
        menu.addItem(item("Enable Rain Wallpaper", action: #selector(toggleEnabled), checked: enabled))
        menu.addItem(item("Show Neon Clock", action: #selector(toggleClock), checked: clock))
        let appearance = NSMenuItem(title: "Day / Night", action: nil, keyEquivalent: "")
        let lighting = NSMenu()
        for mode in LightingMode.allCases {
            lighting.addItem(item(mode.title, action: #selector(changeLighting(_:)), checked: lightingMode == mode, tag: mode.rawValue))
        }
        lighting.addItem(.separator())
        lighting.addItem(item(coordinates == nil ? "Set Sunrise / Sunset Location…" : "Change Sunrise / Sunset Location…", action: #selector(setSolarLocation)))
        if coordinates != nil { lighting.addItem(item("Clear Location (Use Local Time)", action: #selector(clearSolarLocation))) }
        if coordinates == nil {
            let note = NSMenuItem(title: "Automatic uses 07:00–19:00 until set", action: nil, keyEquivalent: "")
            note.isEnabled = false
            lighting.addItem(note)
        }
        appearance.submenu = lighting
        menu.addItem(appearance)
        let sceneItem = NSMenuItem(title: "Scene", action: nil, keyEquivalent: "")
        let scenes = NSMenu()
        for (index, choice) in RainScene.allCases.enumerated() {
            scenes.addItem(item(choice.title, action: #selector(changeScene(_:)), checked: scene == choice, tag: index))
        }
        sceneItem.submenu = scenes
        menu.addItem(sceneItem)
        menu.addItem(item("Heavy Rain (Manual / Fallback)", action: #selector(toggleHeavyRain), checked: manualHeavyRain))
        menu.addItem(item("Follow Local Weather (Open-Meteo)", action: #selector(toggleLiveWeather), checked: liveWeather))
        if liveWeather {
            let caption = weatherRain == nil ? "Weather: awaiting data / manual fallback" : (effectiveHeavyRain ? "Weather: heavy rain" : "Weather: normal rain")
            let note = NSMenuItem(title: caption, action: nil, keyEquivalent: "")
            note.isEnabled = false
            menu.addItem(note)
            menu.addItem(item("Weather Data: Open-Meteo", action: #selector(openWeatherSource)))
        }
        menu.addItem(.separator())
        let qualityItem = NSMenuItem(title: "Render Quality", action: nil, keyEquivalent: "")
        let qualityMenu = NSMenu()
        for quality in RenderQuality.allCases {
            qualityMenu.addItem(item(quality.title, action: #selector(changeQuality(_:)), checked: renderQuality == quality, tag: quality.rawValue))
        }
        qualityItem.submenu = qualityMenu
        menu.addItem(qualityItem)
        for rate in [15, 30, 60] {
            menu.addItem(item("\(rate) FPS", action: #selector(changeFPS(_:)), checked: fps == rate, tag: rate))
        }
        menu.addItem(item("Low Power Mode (15 FPS)", action: #selector(toggleEco), checked: eco))
        menu.addItem(.separator())
        menu.addItem(item("New Rain Scene", action: #selector(rebuild)))
        let login = SMAppService.mainApp.status
        menu.addItem(item(login == .requiresApproval ? "Open Login Item Settings" : "Launch at Login",
                          action: #selector(toggleLogin), checked: login == .enabled))
        menu.addItem(.separator())
        menu.addItem(item("Quit Rain Wallpaper", action: #selector(quit)))
        status.menu = menu
    }

    private var views: [WallpaperView] { windows.compactMap { $0.contentView as? WallpaperView } }

    private func removeWindows() {
        for window in windows {
            (window.contentView as? WallpaperView)?.pause()
            window.orderOut(nil)
            window.close()
        }
        windows.removeAll()
    }

    @objc private func rebuild() {
        removeWindows()
        guard enabled else { refreshMenu(); return }
        let level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)) + 1)
        let worldSeed = UInt64.random(in: 1...UInt64.max)
        for screen in NSScreen.screens {
            let window = WallpaperWindow(contentRect: screen.frame, styleMask: .borderless,
                                         backing: .buffered, defer: false)
            window.setFrame(screen.frame, display: false)
            window.isReleasedWhenClosed = false
            window.level = level
            window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
            window.ignoresMouseEvents = true
            window.hasShadow = false
            window.isOpaque = true
            window.backgroundColor = .black
            window.hidesOnDeactivate = false
            let view = WallpaperView(frame: NSRect(origin: .zero, size: screen.frame.size))
            window.contentView = view
            guard view.prepare(clock: clock, daylight: currentDaylight(), scene: scene, worldSeed: worldSeed, heavyRain: effectiveHeavyRain, quality: renderQuality) else {
                window.close()
                NSLog("Rain Wallpaper: renderer unavailable for display")
                continue
            }
            windows.append(window)
            window.orderFrontRegardless()
        }
        if windows.isEmpty && !NSScreen.screens.isEmpty {
            defaults.set(false, forKey: "Enabled")
            let alert = NSAlert()
            alert.messageText = "Rain Wallpaper could not start"
            alert.informativeText = "The Metal renderer could not be initialized. Check Console for Rain Wallpaper errors."
            alert.runModal()
        }
        updateAnimation()
        refreshMenu()
    }

    private func updateAnimation() {
        for view in views {
            if sleeping || sessionInactive || !enabled { view.pause() }
            else { view.start(fps: effectiveFPS) }
        }
    }

    @objc private func changeScene(_ sender: NSMenuItem) {
        guard RainScene.allCases.indices.contains(sender.tag) else { return }
        defaults.set(RainScene.allCases[sender.tag].rawValue, forKey: "Scene")
        rebuild()
    }
    @objc private func toggleHeavyRain() {
        defaults.set(!manualHeavyRain, forKey: "HeavyRain")
        views.forEach { $0.setHeavyRain(effectiveHeavyRain) }
        refreshMenu()
    }
    @objc private func openWeatherSource() {
        if let url = URL(string: "https://open-meteo.com/") { NSWorkspace.shared.open(url) }
    }
    @objc private func toggleLiveWeather() {
        if liveWeather {
            defaults.set(false, forKey: "LiveWeather")
            resetWeather()
            refreshMenu()
            return
        }
        guard coordinates != nil else {
            let alert = NSAlert()
            alert.messageText = "Set a weather location first"
            alert.informativeText = "Set approximate town coordinates under Day / Night, then enable local weather. No location permission is required."
            alert.runModal()
            return
        }
        let alert = NSAlert()
        alert.messageText = "Enable local weather?"
        alert.informativeText = "Rain will send your approximate coordinates (rounded to 0.1 degrees) to Open-Meteo about every 15 minutes while active. Your IP address is visible to the provider. The wallpaper remains rainy in dry weather; heavy rain follows local precipitation. Disable this any time. Weather data by Open-Meteo."
        alert.addButton(withTitle: "Enable")
        alert.addButton(withTitle: "Cancel")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        defaults.set(true, forKey: "LiveWeather")
        resetWeather()
        refreshWeatherIfNeeded()
        refreshMenu()
    }
    private func resetWeather() {
        weatherGeneration = UUID()
        weatherTask?.cancel()
        weatherTask = nil
        weatherRain = nil
        weatherDate = nil
        nextWeatherCheck = .distantPast
        views.forEach { $0.setHeavyRain(effectiveHeavyRain) }
    }
    private func refreshWeatherIfNeeded() {
        guard enabled, !sleeping, !sessionInactive, liveWeather, let coordinates,
              weatherTask == nil, Date() >= nextWeatherCheck else { return }
        guard let url = LocalWeather.url(coordinates: coordinates) else { return }
        nextWeatherCheck = Date().addingTimeInterval(900)
        let generation = weatherGeneration
        let task = URLSession.shared.dataTask(with: URLRequest(url: url, timeoutInterval: 15)) { [weak self] data, response, _ in
            let result: LocalWeather? = {
                guard let data, let http = response as? HTTPURLResponse, http.statusCode == 200 else { return nil }
                return try? JSONDecoder().decode(LocalWeather.self, from: data)
            }()
            DispatchQueue.main.async {
                guard let self, self.weatherGeneration == generation, self.liveWeather else { return }
                self.weatherTask = nil
                if let result {
                    self.weatherRain = result.isHeavyRain
                    self.weatherDate = Date()
                }
                self.views.forEach { $0.setHeavyRain(self.effectiveHeavyRain) }
                self.refreshMenu()
            }
        }
        weatherTask = task
        task.resume()
    }

    @objc private func changeLighting(_ sender: NSMenuItem) {
        defaults.set(sender.tag, forKey: "LightingMode")
        updateLighting(); refreshMenu()
    }
    @objc private func clearSolarLocation() {
        defaults.removeObject(forKey: "SolarLatitude")
        defaults.removeObject(forKey: "SolarLongitude")
        defaults.set(false, forKey: "LiveWeather")
        resetWeather()
        updateLighting(); refreshMenu()
    }
    @objc private func setSolarLocation() {
        let alert = NSAlert()
        alert.messageText = "Sunrise / Sunset Location"
        alert.informativeText = "Enter approximate latitude and longitude (decimal degrees, separated by a comma). A nearby town is accurate enough. These values stay on your Mac. Example: 51.5, -0.1."
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")
        let input = NSTextField(frame: NSRect(x: 0, y: 0, width: 260, height: 24))
        input.placeholderString = "Latitude, longitude"
        if let c = coordinates { input.stringValue = "\(c.latitude), \(c.longitude)" }
        alert.accessoryView = input
        alert.window.initialFirstResponder = input
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        let parts = input.stringValue.split(separator: ",", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        guard parts.count == 2, let lat = Double(parts[0]), let lon = Double(parts[1]), let c = SolarCoordinates(latitude: lat, longitude: lon) else {
            let error = NSAlert()
            error.messageText = "Invalid coordinates"
            error.informativeText = "Latitude must be between -90 and 90, and longitude between -180 and 180. Use decimal points. Your previous setting is unchanged."
            error.runModal()
            return
        }
        defaults.set(c.latitude, forKey: "SolarLatitude")
        defaults.set(c.longitude, forKey: "SolarLongitude")
        // Changing the location requires fresh consent for network use.
        defaults.set(false, forKey: "LiveWeather")
        resetWeather()
        updateLighting(); refreshMenu()
    }

    @objc private func toggleEnabled() { defaults.set(!enabled, forKey: "Enabled"); rebuild() }
    @objc private func toggleClock() {
        defaults.set(!clock, forKey: "Clock")
        views.forEach { $0.setClock(clock) }
        refreshMenu()
    }
    @objc private func changeQuality(_ sender: NSMenuItem) {
        guard let quality = RenderQuality(rawValue: sender.tag) else { return }
        defaults.set(quality.rawValue, forKey: "RenderQuality")
        // Resizes existing views instead of selecting a new world. GPU fog textures
        // are recreated on the next frame, but the drop and scene simulation survive.
        views.forEach { $0.setRenderQuality(quality) }
        refreshMenu()
    }
    @objc private func changeFPS(_ sender: NSMenuItem) {
        defaults.set(sender.tag, forKey: "FPS")
        updateAnimation(); refreshMenu()
    }
    @objc private func toggleEco() {
        defaults.set(!eco, forKey: "Eco")
        updateAnimation(); refreshMenu()
    }
    @objc private func sleep() { sleeping = true; updateAnimation() }
    @objc private func wake() { sleeping = false; updateLighting(); updateAnimation() }
    @objc private func sessionOff() { sessionInactive = true; updateAnimation() }
    @objc private func sessionOn() { sessionInactive = false; updateLighting(); updateAnimation() }
    @objc private func toggleLogin() {
        do {
            switch SMAppService.mainApp.status {
            case .enabled: try SMAppService.mainApp.unregister()
            case .requiresApproval: SMAppService.openSystemSettingsLoginItems()
            default: try SMAppService.mainApp.register()
            }
        } catch {
            let alert = NSAlert(error: error)
            alert.runModal()
        }
        refreshMenu()
    }
    @objc private func quit() { NSApp.terminate(nil) }
    func applicationWillTerminate(_ notification: Notification) {
        resetWeather()
        lightingTimer?.invalidate()
        lightingTimer = nil
        removeWindows()
        NotificationCenter.default.removeObserver(self)
        NSWorkspace.shared.notificationCenter.removeObserver(self)
    }
}

let app = NSApplication.shared
let controller = WallpaperController()
app.setActivationPolicy(.accessory)
app.delegate = controller
app.run()
