import Foundation

struct LocalWeather: Decodable {
    struct Conditions: Decodable {
        let rain: Double
        let showers: Double
        let weather_code: Int
    }
    let current: Conditions

    // Open-Meteo current rain/showers are accumulated over the current model interval.
    // Heavy WMO rain/shower codes or at least 0.5 mm in a 15-minute interval.
    var isHeavyRain: Bool {
        [65, 67, 82, 95, 96, 99].contains(current.weather_code) || current.rain + current.showers >= 0.5
    }
    static func url(coordinates: SolarCoordinates) -> URL? {
        var parts = URLComponents(string: "https://api.open-meteo.com/v1/forecast")
        let lat = (coordinates.latitude * 10).rounded() / 10
        let lon = (coordinates.longitude * 10).rounded() / 10
        parts?.queryItems = [
            URLQueryItem(name: "latitude", value: String(lat)),
            URLQueryItem(name: "longitude", value: String(lon)),
            URLQueryItem(name: "current", value: "rain,showers,weather_code")
        ]
        return parts?.url
    }
}
