//
//  LocationsViewController.swift
//  SkyCast3
//
//  Created by Alex Cuadrado Chacon on 23/1/26.
//

import UIKit

class LocationsViewController: UIViewController {

    private let geocodingService = OpenMetNoGeocodingService(
        userAgent: "SkyCast3/1.0"
    )
    private var geocodingTask: Task<Void, Never>?

    override func viewDidLoad() {
        super.viewDidLoad()

        // Do any additional setup after loading the view.
    }
    

    /*
    // MARK: - Navigation

    // In a storyboard-based application, you will often want to do a little preparation before navigation
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        // Get the new view controller using segue.destination.
        // Pass the selected object to the new view controller.
    }
    */

}

extension LocationsViewController: UISearchBarDelegate {
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        guard let query = searchBar.text?.trimmingCharacters(in: .whitespacesAndNewlines),
              !query.isEmpty else {
            return
        }

        searchBar.resignFirstResponder()

        geocodingTask?.cancel()
        geocodingTask = Task { [weak self] in
            await self?.performGeocoding(query: query)
        }
    }
}

private extension LocationsViewController {
    func performGeocoding(query: String) async {
        do {
            let results = try await geocodingService.fetchLocations(matching: query)
            logGeocodingResults(results, query: query)
        } catch {
            print("Geocoding error: \(error)")
        }
    }

    func logGeocodingResults(_ results: [OpenMetNoGeocodingResult], query: String) {
        guard !results.isEmpty else {
            print("No geocoding results for: \(query)")
            return
        }

        print("Geocoding results for: \(query)")
        for (index, result) in results.enumerated() {
            let place = result.displayName
            print("\(index + 1). \(place) -> lat: \(result.latitude), lon: \(result.longitude)")
        }
    }
}

private protocol GeocodingProviding {
    func fetchLocations(matching query: String) async throws -> [OpenMetNoGeocodingResult]
}

private final class OpenMetNoGeocodingService: GeocodingProviding {
    private let session: URLSession
    private let userAgent: String
    private let baseURL: URL

    init(
        session: URLSession = .shared,
        userAgent: String,
        baseURL: URL = URL(string: "https://open-metno.com/v1/geocoding")!
    ) {
        self.session = session
        self.userAgent = userAgent
        self.baseURL = baseURL
    }

    func fetchLocations(matching query: String) async throws -> [OpenMetNoGeocodingResult] {
        var components = URLComponents(url: baseURL, resolvingAgainstBaseURL: false)
        components?.queryItems = [
            URLQueryItem(name: "name", value: query),
            URLQueryItem(name: "count", value: "10"),
            URLQueryItem(name: "language", value: "es"),
            URLQueryItem(name: "format", value: "json")
        ]

        guard let url = components?.url else {
            throw GeocodingServiceError.invalidURL
        }

        var request = URLRequest(url: url)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.cachePolicy = .reloadIgnoringLocalCacheData

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw GeocodingServiceError.invalidResponse
        }
        guard (200...299).contains(httpResponse.statusCode) else {
            throw GeocodingServiceError.httpError(statusCode: httpResponse.statusCode)
        }

        let decoder = JSONDecoder()
        let responsePayload = try decoder.decode(OpenMetNoGeocodingResponse.self, from: data)
        return responsePayload.results ?? []
    }
}

private struct OpenMetNoGeocodingResponse: Decodable {
    let results: [OpenMetNoGeocodingResult]?
}

private struct OpenMetNoGeocodingResult: Decodable {
    let name: String
    let latitude: Double
    let longitude: Double
    let country: String?
    let admin1: String?
    let admin2: String?
    let admin3: String?
    let admin4: String?

    var displayName: String {
        let components = [name, admin1, admin2, admin3, admin4, country]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return components.joined(separator: ", ")
    }
}

private enum GeocodingServiceError: Error {
    case invalidURL
    case invalidResponse
    case httpError(statusCode: Int)
}
