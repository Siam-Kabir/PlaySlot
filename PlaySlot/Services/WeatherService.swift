import Foundation

struct Forecast {
    let temperature: Double
    let code: Int
    let rainChance: Int

    var condition: String {
        switch code {
        case 0: return "Clear"
        case 1...3: return "Partly cloudy or overcast"
        case 45, 48: return "Fog"
        case 51...67, 80...82: return "Rain or showers"
        case 71...77, 85, 86: return "Snow"
        case 95, 96, 99: return "Thunderstorms"
        default: return "Conditions unavailable"
        }
    }

    var advice: String {
        if code >= 95 { return "Thunderstorms forecast. Consider playing indoors." }
        if rainChance >= 50 || (51...86).contains(code) { return "The ground may be wet. Check before playing." }
        if code == 45 || code == 48 { return "Visibility may be reduced." }
        if temperature >= 33 { return "Hot conditions. Bring water and take breaks." }
        return "Conditions look suitable for outdoor play."
    }

    var icon: String {
        switch code {
        case 0: return "sun.max"
        case 45, 48: return "cloud.fog"
        case 51...67, 80...82: return "cloud.rain"
        case 71...77, 85, 86: return "cloud.snow"
        case 95, 96, 99: return "cloud.bolt.rain"
        default: return "cloud.sun"
        }
    }
}

struct WeatherService {
    private struct Response: Decodable {
        struct Hourly: Decodable {
            let time: [Int]
            let temperature_2m: [Double?]
            let weather_code: [Int?]
            let precipitation_probability: [Int?]
        }
        let hourly: Hourly
    }

    func forecast(for ground: Ground, at date: Date) async throws -> Forecast? {
        var url = URLComponents()
        url.scheme = "https"
        url.host = "api.open-meteo.com"
        url.path = "/v1/forecast"
        url.queryItems = [
            URLQueryItem(name: "latitude", value: String(ground.latitude)),
            URLQueryItem(name: "longitude", value: String(ground.longitude)),
            URLQueryItem(name: "hourly", value: "temperature_2m,weather_code,precipitation_probability"),
            URLQueryItem(name: "timeformat", value: "unixtime"),
            URLQueryItem(name: "forecast_days", value: "7")
        ]
        guard let endpoint = url.url else { throw URLError(.badURL) }
        let (data, response) = try await URLSession.shared.data(from: endpoint)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        let hours = try JSONDecoder().decode(Response.self, from: data).hourly
        let timestamp = Int(date.timeIntervalSince1970)
        let start = timestamp - timestamp % 3600
        // Open-Meteo reports precipitation probability for the preceding hour.
        guard let index = hours.time.firstIndex(of: start),
              let rainIndex = hours.time.firstIndex(of: start + 3600),
              hours.temperature_2m.indices.contains(index),
              hours.weather_code.indices.contains(index),
              hours.precipitation_probability.indices.contains(rainIndex),
              let temperature = hours.temperature_2m[index],
              let code = hours.weather_code[index],
              let rain = hours.precipitation_probability[rainIndex] else { return nil }

        return Forecast(temperature: temperature, code: code, rainChance: rain)
    }
}
