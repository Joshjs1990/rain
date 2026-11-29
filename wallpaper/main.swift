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
        // Cap render resolution to limit sustained GPU load on Retina displays.
        let scale = window?.backingScaleFactor ?? 1
        let cap = 1920.0 / max(1, bounds.width)
        let actual = min(scale, cap)
        metalLayer.contentsScale = actual
        metalLayer.drawableSize = CGSize(width: max(1, bounds.width * actual),
                                         height: max(1, bounds.height * actual))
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

    func prepare(clock: Bool) -> Bool {
        resizeDrawable()
        renderer = RainRenderer(layer: metalLayer, bundle: .main, isPreview: false)
        renderer?.clockEnabled = clock
        renderer?.cameraDriftEnabled = false
        return renderer != nil
    }

    func setClock(_ enabled: Bool) { renderer?.clockEnabled = enabled }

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
        renderer?.render(dt: Float(min(max(dt, 0), 0.1)))
    }
}

final class WallpaperController: NSObject, NSApplicationDelegate {
    private var status: NSStatusItem!
    private var windows: [WallpaperWindow] = []
    private var sleeping = false
    private var sessionInactive = false
    private let defaults = UserDefaults.standard
    private var enabled: Bool { defaults.bool(forKey: "Enabled") }
    private var clock: Bool { defaults.bool(forKey: "Clock") }
    private var fps: Int { defaults.integer(forKey: "FPS") }
    private var eco: Bool { defaults.bool(forKey: "Eco") }
    private var effectiveFPS: Int { eco ? min(fps, 15) : fps }

    func applicationDidFinishLaunching(_ notification: Notification) {
        defaults.register(defaults: ["Enabled": true, "Clock": false, "FPS": 30, "Eco": false])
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
        menu.addItem(.separator())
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
            guard view.prepare(clock: clock) else {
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

    @objc private func toggleEnabled() { defaults.set(!enabled, forKey: "Enabled"); rebuild() }
    @objc private func toggleClock() {
        defaults.set(!clock, forKey: "Clock")
        views.forEach { $0.setClock(clock) }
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
    @objc private func wake() { sleeping = false; updateAnimation() }
    @objc private func sessionOff() { sessionInactive = true; updateAnimation() }
    @objc private func sessionOn() { sessionInactive = false; updateAnimation() }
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
