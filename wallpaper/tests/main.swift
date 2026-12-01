import Foundation

let iso = ISO8601DateFormatter()
func date(_ value: String) -> Date { iso.date(from: value)! }
func check(_ condition: @autoclosure () -> Bool, _ label: String) {
    guard condition() else { fatalError("FAIL: " + label) }
    print("PASS: " + label)
}
var utc = Calendar(identifier: .gregorian)
utc.timeZone = TimeZone(secondsFromGMT: 0)!
let london = SolarCoordinates(latitude: 51.5, longitude: -0.1)!
let tokyo = SolarCoordinates(latitude: 35.7, longitude: 139.7)!
let north = SolarCoordinates(latitude: 80, longitude: 0)!
func value(_ d: String, _ p: SolarCoordinates?) -> Float {
    Daylight.value(mode: .automatic, date: date(d), coordinates: p, systemDark: false, calendar: utc)
}
check(value("2026-06-21T12:00:00Z", london) == 1, "London summer noon")
check(value("2026-12-21T00:00:00Z", london) == 0, "London winter midnight")
check(value("2026-03-20T06:00:00Z", london) > 0 && value("2026-03-20T06:00:00Z", london) < 1, "London equinox twilight")
check(value("2026-06-21T03:00:00Z", tokyo) == 1, "Tokyo local noon")
check(value("2026-06-21T00:00:00Z", north) == 1, "Polar summer")
check(value("2026-12-21T12:00:00Z", north) == 0, "Polar winter")
check(value("2026-06-21T07:00:00Z", nil) == 0.5, "Fallback dawn midpoint")
check(value("2026-06-21T19:00:00Z", nil) == 0.5, "Fallback dusk midpoint")
check(value("2026-06-21T12:00:00Z", nil) == 1, "Fallback noon")
check(value("2026-06-21T00:00:00Z", nil) == 0, "Fallback midnight")
check(Daylight.value(mode: .system, date: Date(), coordinates: nil, systemDark: true) == 0, "System dark")
check(Daylight.value(mode: .system, date: Date(), coordinates: nil, systemDark: false) == 1, "System light")
check(Daylight.value(mode: .day, date: Date(), coordinates: nil, systemDark: true) == 1, "Day override")
check(Daylight.value(mode: .night, date: Date(), coordinates: nil, systemDark: false) == 0, "Night override")
check(SolarCoordinates(latitude: 91, longitude: 0) == nil && SolarCoordinates(latitude: 0, longitude: .nan) == nil, "Invalid coordinates")

check(RenderQuality.high.scale(forWidth: 1280, nativeScale: 2) == 2, "High Retina native scale")
check(RenderQuality.high.scale(forWidth: 1920, nativeScale: 1) == 1, "High standard display")
check(abs(RenderQuality.balanced.scale(forWidth: 1280, nativeScale: 2) - 1.7) < 0.00001, "Balanced 85 percent")
check(RenderQuality.performance.scale(forWidth: 1280, nativeScale: 2) == 1.5, "Performance 1920 pixel cap")
check(RenderQuality.performance.scale(forWidth: 1440, nativeScale: 1) == 1, "Performance does not upscale")
check(RenderQuality.performance.scale(forWidth: 3840, nativeScale: 2) == 0.5, "Performance large display")
check(RenderQuality.performance.scale(forWidth: 0, nativeScale: 2) == 2, "Zero-width initialization safe")
