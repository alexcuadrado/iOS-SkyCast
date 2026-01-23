//
//  LocationsViewController.swift
//  SkyCast3
//
//  Created by Alex Cuadrado Chacon on 23/1/26.
//

import UIKit

class LocationsViewController: UIViewController, UISearchBarDelegate, UITableViewDataSource, UITableViewDelegate {

    @IBOutlet weak var searchBar: UISearchBar!
    @IBOutlet weak var suggestionsTableView: UITableView!
    @IBOutlet weak var suggestionsHeightConstraint: NSLayoutConstraint!
    
    private var debounceTimer: Timer?
    private var currentSearchTask: URLSessionDataTask?
    
    private var suggestions: [GeoSearchResult] = []

    override func viewDidLoad() {
        super.viewDidLoad()

        searchBar.delegate = self
        suggestionsTableView.dataSource = self
        suggestionsTableView.delegate = self
        suggestionsTableView.register(
            UINib(nibName: "LocationTableViewCell", bundle: nil),
            forCellReuseIdentifier: "LocationTableCell"
        )
        suggestionsTableView.tableFooterView = UIView()
        suggestions = [
            GeoSearchResult(name: "Madrid", latitude: 40.4168, longitude: -3.7038, country: "Spain"),
            GeoSearchResult(name: "Barcelona", latitude: 41.3851, longitude: 2.1734, country: "Spain"),
            GeoSearchResult(name: "Paris", latitude: 48.8566, longitude: 2.3522, country: "France"),
            GeoSearchResult(name: "New York", latitude: 40.7128, longitude: -74.0060, country: "USA")
        ]
        suggestionsTableView.isHidden = suggestions.isEmpty
        suggestionsTableView.reloadData()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateSuggestionsHeight()
    }


    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        debounceTimer?.invalidate()
        currentSearchTask?.cancel()

        let trimmedText = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedText.isEmpty else {
            suggestions = []
            suggestionsTableView.isHidden = true
            suggestionsTableView.reloadData()
            return
        }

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
                print(Date(timeIntervalSinceNow: 0.1), "City search found \(results.count) results")
                
                DispatchQueue.main.async { [weak self] in
                    self?.suggestions = results
                    self?.suggestionsTableView.isHidden = results.isEmpty
                    self?.suggestionsTableView.reloadData()
                    self?.updateSuggestionsHeight()
                }
            } catch {
                print("City search failed: \(error.localizedDescription)")
            }
        }

        currentSearchTask?.resume()
    }
    
    // MARK: - Models (Non-isolated)
    
    nonisolated private struct GeoSearchResponse: Decodable, Sendable {
        let results: [GeoSearchResult]?
    }

    nonisolated private struct GeoSearchResult: Decodable, Sendable {
        let name: String
        let latitude: Double
        let longitude: Double
        let country: String?
    }

    // MARK: - UITableViewDataSource

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        suggestions.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(
            withIdentifier: "LocationTableCell",
            for: indexPath
        ) as? LocationTableViewCell ?? UITableViewCell(style: .subtitle, reuseIdentifier: "LocationTableCell")

        let item = suggestions[indexPath.row]
        if let locationCell = cell as? LocationTableViewCell {
            locationCell.configure(city: item.name, country: item.country)
        } else {
            cell.textLabel?.text = item.name
            // Valor por defecto si no hay país
            cell.detailTextLabel?.text = item.country ?? "Unknown"
        }
        cell.selectionStyle = .none
        return cell
    }

    // MARK: - UITableViewDelegate

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let item = suggestions[indexPath.row]
        searchBar.text = item.name
        suggestions = []
        suggestionsTableView.isHidden = true
        suggestionsTableView.reloadData()
        updateSuggestionsHeight()
        view.endEditing(true)
        
        // Manejo seguro del opcional
        let countryName = item.country ?? "Unknown"
        print("Selected city: \(item.name), \(countryName) [\(item.latitude), \(item.longitude)]")
    }

    private func updateSuggestionsHeight() {
        guard !suggestionsTableView.isHidden else {
            suggestionsHeightConstraint.constant = 0
            return
        }

        suggestionsTableView.layoutIfNeeded()
        let contentHeight = suggestionsTableView.contentSize.height
        let availableHeight = max(0, view.safeAreaLayoutGuide.layoutFrame.height - searchBar.frame.maxY - 16)
        suggestionsHeightConstraint.constant = min(contentHeight, availableHeight)
        view.layoutIfNeeded()
    }

}
