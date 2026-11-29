import Foundation

enum LightingMode: Int, CaseIterable {
    case automatic, system, day, night
    var title: String {
        switch self {
        case .automatic: return "Automatic (Sunrise / Sunset)"
        case .system: return "Follow macOS"
        case .day: return "Always Day"
        case .night: return "Always Night"
        }
    }
}

struct SolarCoordinates {
    let latitude: Double
    let longitude: Double
    init?(latitude: Double, longitude: Double) {
        guard latitude.isFinite, longitude.isFinite, (-90...90).contains(latitude), (-180...180).contains(longitude) else { return nil }
        self.latitude = latitude
        self.longitude = longitude
    }
}

enum Daylight {
    static func smooth(_ x: Double) -> Double {
        let t = min(1, max(0, x))
        return t * t * (3 - 2 * t)
    }

    static func value(mode: LightingMode, date: Date, coordinates: SolarCoordinates?, systemDark: Bool, calendar: Calendar = .current) -> Float {
        switch mode {
        case .day: return 1
        case .night: return 0
        case .system: return systemDark ? 0 : 1
        case .automatic:
            if let coordinates {
                // Solar elevation naturally handles seasonal changes, time zones and polar day/night.
                // Blend between civil twilight and low daytime sun.
                return Float(smooth((solarElevation(date: date, coordinates: coordinates) + 6) / 10))
            }
            let c = calendar.dateComponents([.hour, .minute, .second], from: date)
            let h = Double(c.hour ?? 0) + Double(c.minute ?? 0) / 60 + Double(c.second ?? 0) / 3600
            return Float(smooth(h - 6.5) * smooth(19.5 - h))
        }
    }

    // NOAA fractional-year approximation; all calculations use UTC and east-positive longitude.
    static func solarElevation(date: Date, coordinates: SolarCoordinates) -> Double {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        let day = utc.ordinality(of: .day, in: .year, for: date) ?? 1
        let days = utc.range(of: .day, in: .year, for: date)?.count ?? 365
        let c = utc.dateComponents([.hour, .minute, .second], from: date)
        let hour = Double(c.hour ?? 0) + Double(c.minute ?? 0) / 60 + Double(c.second ?? 0) / 3600
        let gamma = 2 * Double.pi / Double(days) * (Double(day - 1) + (hour - 12) / 24)
        let equation = 229.18 * (0.000075 + 0.001868 * cos(gamma) - 0.032077 * sin(gamma) - 0.014615 * cos(2 * gamma) - 0.040849 * sin(2 * gamma))
        let decl = 0.006918 - 0.399912 * cos(gamma) + 0.070257 * sin(gamma) - 0.006758 * cos(2 * gamma) + 0.000907 * sin(2 * gamma) - 0.002697 * cos(3 * gamma) + 0.00148 * sin(3 * gamma)
        let rad = Double.pi / 180
        let lat = coordinates.latitude * rad
        let minutes = hour * 60 + equation + 4 * coordinates.longitude
        let angle = (minutes / 4 - 180) * rad
        let s = sin(lat) * sin(decl) + cos(lat) * cos(decl) * cos(angle)
        return asin(min(1, max(-1, s))) / rad
    }
}
