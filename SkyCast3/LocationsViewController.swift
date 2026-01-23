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
    
    @IBOutlet weak var savedLocationsTableView: UITableView!
    
    private var debounceTimer: Timer?
    private var currentSearchTask: URLSessionDataTask?
    
    private var suggestions: [GeoSearchResult] = []
    private var savedLocations: [SavedLocation] = [
        SavedLocation(city: "Madrid", country: "Spain", temperature: "24°", iconSystemName: "sun.max"),
        SavedLocation(city: "Barcelona", country: "Spain", temperature: "21°", iconSystemName: "cloud.sun"),
        SavedLocation(city: "London", country: "United Kingdom", temperature: "12°", iconSystemName: "cloud.drizzle"),
        SavedLocation(city: "Paris", country: "France", temperature: "16°", iconSystemName: "cloud"),
        SavedLocation(city: "Berlin", country: "Germany", temperature: "10°", iconSystemName: "cloud.rain")
    ]

    override func viewDidLoad() {
        super.viewDidLoad()

        searchBar.delegate = self
        suggestionsTableView.tableFooterView = UIView()
        suggestionsTableView.isHidden = true
        suggestionsTableView.dataSource = self
        suggestionsTableView.delegate = self

        savedLocationsTableView.dataSource = self
        savedLocationsTableView.delegate = self
        savedLocationsTableView.tableFooterView = UIView()
        savedLocationsTableView.register(UINib(nibName: "LocationTableViewCell", bundle: nil), forCellReuseIdentifier: "LocationTableCell")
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

    private struct SavedLocation {
        let city: String
        let country: String
        let temperature: String
        let iconSystemName: String
    }

    // MARK: - UITableViewDataSource

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        if tableView == suggestionsTableView {
            return suggestions.count
        }
        return savedLocations.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        if tableView == suggestionsTableView {
            let cell = tableView.dequeueReusableCell(withIdentifier: "SuggestionCell")
                ?? UITableViewCell(style: .subtitle, reuseIdentifier: "SuggestionCell")

            let item = suggestions[indexPath.row]
            cell.textLabel?.text = item.name
            // Valor por defecto si no hay país
            cell.detailTextLabel?.text = item.country ?? "Unknown"
            cell.selectionStyle = .none
            return cell
        }

        guard let cell = tableView.dequeueReusableCell(withIdentifier: "LocationTableCell", for: indexPath) as? LocationTableViewCell else {
            return UITableViewCell()
        }

        let item = savedLocations[indexPath.row]
        cell.configure(city: item.city, country: item.country, temperature: item.temperature, iconSystemName: item.iconSystemName)
        cell.selectionStyle = .none
        return cell
    }

    // MARK: - UITableViewDelegate

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard tableView == suggestionsTableView else { return }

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
