//
//  LocationsViewController.swift
//  SkyCast3
//
//  Created by Alex Cuadrado Chacon on 23/1/26.
//

import UIKit
import FirebaseAuth
import FirebaseFirestore

class LocationsViewController: UIViewController, UISearchBarDelegate, UITableViewDataSource, UITableViewDelegate {

    @IBOutlet weak var searchBar: UISearchBar!
    @IBOutlet weak var suggestionsTableView: UITableView!
    @IBOutlet weak var suggestionsHeightConstraint: NSLayoutConstraint!
    
    @IBOutlet weak var savedLocationsTableView: UITableView!
    
    private var debounceTimer: Timer?
    private var currentSearchTask: URLSessionDataTask?
    private let weatherService = MetNoWeatherService(userAgent: "SkyCast3/1.0")
    private let firestore = Firestore.firestore()
    private var locationsListener: ListenerRegistration?
    
    private var suggestions: [GeoSearchResult] = []
    private var savedLocations: [SavedLocation] = []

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

        startLocationsListener()
    }

    deinit {
        locationsListener?.remove()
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
        let id: String
        let city: String
        let country: String
        let latitude: Double
        let longitude: Double
        var temperature: String = "--"
        var iconSystemName: String = "cloud"
    }

    private var locationsCollection: CollectionReference {
        if let uid = Auth.auth().currentUser?.uid {
            return firestore.collection("users").document(uid).collection("locations")
        }
        return firestore.collection("locations")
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
        cell.onDelete = { [weak self] in
            self?.deleteLocation(id: item.id)
        }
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

        addLocationToFirestore(city: item.name,
                               country: countryName,
                               latitude: item.latitude,
                               longitude: item.longitude)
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

    private func startLocationsListener() {
        locationsListener?.remove()
        locationsListener = locationsCollection
            .order(by: "createdAt", descending: false)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let self else { return }
                if let error {
                    print("Firestore locations error: \(error)")
                    return
                }

                let docs = snapshot?.documents ?? []
                self.savedLocations = docs.compactMap { doc in
                    let data = doc.data()
                    guard let city = data["city"] as? String,
                          let latitude = data["latitude"] as? Double,
                          let longitude = data["longitude"] as? Double else { return nil }
                    let country = data["country"] as? String ?? "Unknown"
                    return SavedLocation(id: doc.documentID,
                                        city: city,
                                        country: country,
                                        latitude: latitude,
                                        longitude: longitude)
                }

                self.savedLocationsTableView.reloadData()
                Task { await self.refreshSavedLocationsWeather() }
            }
    }

    private func addLocationToFirestore(city: String, country: String, latitude: Double, longitude: Double) {
        let data: [String: Any] = [
            "city": city,
            "country": country,
            "latitude": latitude,
            "longitude": longitude,
            "createdAt": FieldValue.serverTimestamp()
        ]

        locationsCollection.addDocument(data: data) { error in
            if let error {
                print("Firestore add location error: \(error)")
            }
        }
    }

    private func deleteLocation(id: String) {
        locationsCollection.document(id).delete { error in
            if let error {
                print("Firestore delete location error: \(error)")
            }
        }
    }

    private func refreshSavedLocationsWeather() async {
        let locations = savedLocations
        for location in locations {
            do {
                let response = try await weatherService.fetchWeather(lat: location.latitude, lon: location.longitude)
                guard let currentSeries = response.properties.timeseries.first else { continue }
                let current = WeatherMapper.makeCurrent(from: currentSeries)
                await MainActor.run {
                    guard let index = savedLocations.firstIndex(where: { $0.id == location.id }) else { return }
                    savedLocations[index].temperature = current.temperatureText
                    savedLocations[index].iconSystemName = current.systemIconName
                    savedLocationsTableView.reloadRows(at: [IndexPath(row: index, section: 0)], with: .automatic)
                }
            } catch {
                print("Saved location weather error for \(location.city): \(error)")
            }
        }
    }

}
