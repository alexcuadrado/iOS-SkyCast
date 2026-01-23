//
//  LocationsViewController.swift
//  SkyCast3
//
//  Created by Alex Cuadrado Chacon on 23/1/26.
//

import UIKit

class LocationsViewController: UIViewController, UISearchBarDelegate {

    @IBOutlet weak var searchBar: UISearchBar!
    private var debounceTimer: Timer?
    private var currentSearchTask: URLSessionDataTask?

    override func viewDidLoad() {
        super.viewDidLoad()

        searchBar.delegate = self
    }

    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        debounceTimer?.invalidate()
        currentSearchTask?.cancel()

        let trimmedText = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedText.isEmpty else { return }

        debounceTimer = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: false) { [weak self] _ in
            self?.fetchCitySuggestions(for: trimmedText)
        }
    }

    private func fetchCitySuggestions(for text: String) {
        guard let encoded = text.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else { return }
        let urlString = "https://geocoding-api.open-meteo.com/v1/search?count=6&language=en&format=json&name=\(encoded)"
        guard let url = URL(string: urlString) else { return }

        currentSearchTask = URLSession.shared.dataTask(with: url) { data, response, error in
            if let error = error as? URLError, error.code == .cancelled {
                return
            }

            guard let data = data else {
                print("City search failed: no data")
                return
            }

            do {
                let response = try JSONDecoder().decode(GeoSearchResponse.self, from: data)
                let results = response.results ?? []
                let suggestions = results.map { "\($0.name) (\($0.latitude), \($0.longitude))" }
                print("City suggestions for '\(text)': \(suggestions)")
            } catch {
                print("City search failed: \(error.localizedDescription)")
            }
        }

        currentSearchTask?.resume()
    }
    
    private struct GeoSearchResponse: Decodable {
        let results: [GeoSearchResult]?
    }

    private struct GeoSearchResult: Decodable {
        let name: String
        let latitude: Double
        let longitude: Double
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
