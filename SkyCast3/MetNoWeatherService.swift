import Foundation

protocol WeatherProviding {
    func fetchWeather(lat: Double, lon: Double) async throws -> MetNoResponse
}

final class MetNoWeatherService: WeatherProviding {
    private let session: URLSession
    private let userAgent: String
    private let baseURL: URL

    init(
        session: URLSession = MetNoWeatherService.makeEphemeralSession(),
        userAgent: String,
        baseURL: URL = URL(string: "https://api.met.no/weatherapi/locationforecast/2.0/compact")!
    ) {
        self.session = session
        self.userAgent = userAgent
        self.baseURL = baseURL
    }

    func fetchWeather(lat: Double, lon: Double) async throws -> MetNoResponse {
        var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false)
        components?.queryItems = [
            URLQueryItem(name: "lat", value: String(lat)),
            URLQueryItem(name: "lon", value: String(lon))
        ]

        guard let url = components?.url else {
            throw WeatherServiceError.invalidURL
        }

        var request = URLRequest(url: url)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.cachePolicy = .reloadIgnoringLocalCacheData

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw WeatherServiceError.invalidResponse
        }
        guard (200...299).contains(httpResponse.statusCode) else {
            throw WeatherServiceError.httpError(statusCode: httpResponse.statusCode)
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let dateString = try container.decode(String.self)

            if let date = MetNoWeatherService.iso8601Formatter.date(from: dateString) {
                return date
            }
            if let date = MetNoWeatherService.iso8601FallbackFormatter.date(from: dateString) {
                return date
            }
            throw WeatherServiceError.invalidDate
        }

        return try decoder.decode(MetNoResponse.self, from: data)
    }

    private static let iso8601Formatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    private static let iso8601FallbackFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    private static func makeEphemeralSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.urlCache = nil
        return URLSession(configuration: configuration)
    }
}

enum WeatherServiceError: Error {
    case invalidURL
    case invalidResponse
    case httpError(statusCode: Int)
    case invalidDate
}
