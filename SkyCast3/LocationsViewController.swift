//
//  LocationsViewController.swift
//  SkyCast3
//
//  Created by Alex Cuadrado Chacon on 23/1/26.
//

import UIKit

final class LocationsViewController: UIViewController {

    private let geocodingBaseURL = URL(string: "https://geocoding-api.open-metno.com/v1/search")!

    override func viewDidLoad() {
        super.viewDidLoad()
    }
}

extension LocationsViewController: UISearchBarDelegate {
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        guard let query = searchBar.text?.trimmingCharacters(in: .whitespacesAndNewlines),
              !query.isEmpty else {
            showAlert(title: "Error", message: "Please enter a city name.")
            return
        }

        searchBar.resignFirstResponder()

        Task {
            await geocodeCity(query)
        }
    }
}

private extension LocationsViewController {
    struct GeocodingResponse: Decodable {
        let results: [GeocodingResult]?
    }

    struct GeocodingResult: Decodable {
        let name: String
        let latitude: Double
        let longitude: Double
        let country: String?
        let admin1: String?
    }

    func geocodeCity(_ name: String) async {
        var components = URLComponents(url: geocodingBaseURL, resolvingAgainstBaseURL: false)
        components?.queryItems = [
            URLQueryItem(name: "name", value: name),
            URLQueryItem(name: "count", value: "1"),
            URLQueryItem(name: "language", value: "es"),
            URLQueryItem(name: "format", value: "json")
        ]

        guard let url = components?.url else {
            await MainActor.run {
                showAlert(title: "Error", message: "Invalid geocoding URL.")
            }
            return
        }

        var request = URLRequest(url: url)
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse,
                  (200...299).contains(httpResponse.statusCode) else {
                await MainActor.run {
                    showAlert(title: "Error", message: "Geocoding failed. Please try again.")
                }
                return
            }

            let decoder = JSONDecoder()
            let response = try decoder.decode(GeocodingResponse.self, from: data)

            guard let result = response.results?.first else {
                await MainActor.run {
                    showAlert(title: "Not Found", message: "No results for \"\(name)\".")
                }
                return
            }

            let locationName = [result.name, result.admin1, result.country]
                .compactMap { $0 }
                .joined(separator: ", ")

            await MainActor.run {
                showAlert(
                    title: locationName,
                    message: "Lat: \(result.latitude), Lon: \(result.longitude)"
                )
            }
        } catch {
            await MainActor.run {
                showAlert(title: "Error", message: "Geocoding failed. Please try again.")
            }
        }
    }

    func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        let okAction = UIAlertAction(title: "OK", style: .default, handler: nil)
        alert.addAction(okAction)
        present(alert, animated: true, completion: nil)
    }
}
