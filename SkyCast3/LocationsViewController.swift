//
//  LocationsViewController.swift
//  SkyCast3
//
//  Created by Alex Cuadrado Chacon on 23/1/26.
//

import UIKit
import CoreLocation
import FirebaseAuth

class LocationsViewController: UIViewController, UISearchBarDelegate, UITableViewDataSource, UITableViewDelegate, CLLocationManagerDelegate {

    @IBOutlet weak var searchBar: UISearchBar!
    @IBOutlet weak var suggestionsTableView: UITableView!
    @IBOutlet weak var suggestionsHeightConstraint: NSLayoutConstraint!
    
    @IBOutlet weak var savedLocationsTableView: UITableView!
    
    private var debounceTimer: Timer?
    private var currentSearchTask: URLSessionDataTask?
    private let weatherService = MetNoWeatherService(userAgent: "SkyCast3/1.0")
    private let locationManager = CLLocationManager()
    private var currentLocationItem: SavedLocation?
    private var currentLocationCoordinates: CLLocationCoordinate2D?
    private let userDefaults = UserDefaults.standard
    
    private var suggestions: [GeoSearchResult] = []
    private var savedLocations: [SavedLocation] = []
    private let defaultLocations: [PersistedLocation] = [
        PersistedLocation(city: "Madrid", country: "Spain", latitude: 40.4168, longitude: -3.7038),
        PersistedLocation(city: "Barcelona", country: "Spain", latitude: 41.3874, longitude: 2.1686),
        PersistedLocation(city: "London", country: "United Kingdom", latitude: 51.5072, longitude: -0.1276),
        PersistedLocation(city: "Paris", country: "France", latitude: 48.8566, longitude: 2.3522),
        PersistedLocation(city: "Berlin", country: "Germany", latitude: 52.5200, longitude: 13.4050)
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

        loadSavedLocations()
        configureLocation()

        Task { await refreshSavedLocationsWeather() }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        updateSuggestionsHeight()
    }

    private func configureLocation() {
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyKilometer
        locationManager.requestWhenInUseAuthorization()
        switch locationManager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            locationManager.requestLocation()
        case .denied, .restricted, .notDetermined:
            break
        @unknown default:
            break
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if locationManager.authorizationStatus == .authorizedAlways || locationManager.authorizationStatus == .authorizedWhenInUse {
            locationManager.requestLocation()
        }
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
        let latitude: Double
        let longitude: Double
        var temperature: String = "--"
        var iconSystemName: String = "cloud"
    }

    private struct PersistedLocation: Codable {
        let city: String
        let country: String
        let latitude: Double
        let longitude: Double
    }

    private func savedLocationsStorageKey() -> String {
        let userId = Auth.auth().currentUser?.uid ?? "guest"
        return "savedLocations.\(userId)"
    }

    private func loadSavedLocations() {
        let key = savedLocationsStorageKey()
        if let data = userDefaults.data(forKey: key),
           let persisted = try? JSONDecoder().decode([PersistedLocation].self, from: data),
           !persisted.isEmpty {
            savedLocations = persisted.map {
                SavedLocation(city: $0.city, country: $0.country, latitude: $0.latitude, longitude: $0.longitude)
            }
        } else {
            savedLocations = defaultLocations.map {
                SavedLocation(city: $0.city, country: $0.country, latitude: $0.latitude, longitude: $0.longitude)
            }
        }
    }

    private func persistSavedLocations() {
        let key = savedLocationsStorageKey()
        let persisted = savedLocations.map {
            PersistedLocation(city: $0.city, country: $0.country, latitude: $0.latitude, longitude: $0.longitude)
        }
        guard let data = try? JSONEncoder().encode(persisted) else { return }
        userDefaults.set(data, forKey: key)
    }

    // MARK: - UITableViewDataSource

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        if tableView == suggestionsTableView {
            return suggestions.count
        }
        return savedLocations.count + (currentLocationItem == nil ? 0 : 1)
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

        let offset = currentLocationItem == nil ? 0 : 1
        let item: SavedLocation
        if offset == 1 && indexPath.row == 0, let currentItem = currentLocationItem {
            item = currentItem
        } else {
            item = savedLocations[indexPath.row - offset]
        }
        cell.configure(city: item.city, country: item.country, temperature: item.temperature, iconSystemName: item.iconSystemName)
        cell.selectionStyle = .none
        return cell
    }

    // MARK: - UITableViewDelegate

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        if tableView == suggestionsTableView {
            let item = suggestions[indexPath.row]
            searchBar.text = item.name
            suggestions = []
            suggestionsTableView.isHidden = true
            suggestionsTableView.reloadData()
            updateSuggestionsHeight()
            view.endEditing(true)
            searchBar.text = ""

            // Manejo seguro del opcional
            let countryName = item.country ?? "Unknown"
            print("Selected city: \(item.name), \(countryName) [\(item.latitude), \(item.longitude)]")
            let exists = savedLocations.contains { existing in
                existing.city.caseInsensitiveCompare(item.name) == .orderedSame
                    && abs(existing.latitude - item.latitude) < 0.0001
                    && abs(existing.longitude - item.longitude) < 0.0001
            }
            if !exists {
                let newLocation = SavedLocation(
                    city: item.name,
                    country: item.country ?? "Unknown",
                    latitude: item.latitude,
                    longitude: item.longitude
                )
                savedLocations.append(newLocation)
                persistSavedLocations()
                savedLocationsTableView.reloadData()
                Task { await refreshSavedLocationsWeather() }
            }
            return
        }

        let offset = currentLocationItem == nil ? 0 : 1
        let item: SavedLocation
        if offset == 1 && indexPath.row == 0, let currentItem = currentLocationItem {
            item = currentItem
        } else {
            item = savedLocations[indexPath.row - offset]
        }
        if item.city == "Current location" {
            guard let coords = currentLocationCoordinates else { return }
            NotificationCenter.default.post(
                name: .savedLocationSelected,
                object: nil,
                userInfo: [
                    "lat": coords.latitude,
                    "lon": coords.longitude,
                    "city": item.city
                ]
            )
            tabBarController?.selectedIndex = 0
            return
        }
        NotificationCenter.default.post(
            name: .savedLocationSelected,
            object: nil,
            userInfo: [
                "lat": item.latitude,
                "lon": item.longitude,
                "city": item.city
            ]
        )
        tabBarController?.selectedIndex = 0
    }

    func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool {
        if tableView == suggestionsTableView {
            return false
        }

        if currentLocationItem != nil && indexPath.row == 0 {
            return false
        }
        return true
    }

    func tableView(_ tableView: UITableView,
                   commit editingStyle: UITableViewCell.EditingStyle,
                   forRowAt indexPath: IndexPath) {
        guard tableView == savedLocationsTableView, editingStyle == .delete else { return }

        let offset = currentLocationItem == nil ? 0 : 1
        let savedIndex = indexPath.row - offset
        guard savedLocations.indices.contains(savedIndex) else { return }

        savedLocations.remove(at: savedIndex)
        tableView.deleteRows(at: [indexPath], with: .automatic)
        persistSavedLocations()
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

    private func refreshSavedLocationsWeather() async {
        if let coords = currentLocationCoordinates, let currentItem = currentLocationItem {
            do {
                let response = try await weatherService.fetchWeather(lat: coords.latitude, lon: coords.longitude)
                guard let currentSeries = response.properties.timeseries.first else { return }
                let current = WeatherMapper.makeCurrent(from: currentSeries)
                await MainActor.run {
                    var updatedItem = currentItem
                    updatedItem.temperature = current.temperatureText
                    updatedItem.iconSystemName = current.systemIconName
                    currentLocationItem = updatedItem
                    savedLocationsTableView.reloadRows(at: [IndexPath(row: 0, section: 0)], with: .automatic)
                }
            } catch {
                print("Current location weather error: \(error)")
            }
        }

        let offset = currentLocationItem == nil ? 0 : 1
        for index in savedLocations.indices {
            let location = savedLocations[index]
            do {
                let response = try await weatherService.fetchWeather(lat: location.latitude, lon: location.longitude)
                guard let currentSeries = response.properties.timeseries.first else { continue }
                let current = WeatherMapper.makeCurrent(from: currentSeries)
                await MainActor.run {
                    savedLocations[index].temperature = current.temperatureText
                    savedLocations[index].iconSystemName = current.systemIconName
                    savedLocationsTableView.reloadRows(at: [IndexPath(row: index + offset, section: 0)], with: .automatic)
                }
            } catch {
                print("Saved location weather error for \(location.city): \(error)")
            }
        }
    }

}

// MARK: - CLLocationManagerDelegate

extension LocationsViewController {
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            manager.requestLocation()
        case .denied, .restricted:
            currentLocationItem = nil
            currentLocationCoordinates = nil
            savedLocationsTableView.reloadData()
        case .notDetermined:
            break
        @unknown default:
            currentLocationItem = nil
            currentLocationCoordinates = nil
            savedLocationsTableView.reloadData()
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        currentLocationCoordinates = location.coordinate
        currentLocationItem = SavedLocation(
            city: "Current location",
            country: "",
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude,
            temperature: currentLocationItem?.temperature ?? "--",
            iconSystemName: currentLocationItem?.iconSystemName ?? "cloud"
        )
        savedLocationsTableView.reloadData()
        Task { await refreshSavedLocationsWeather() }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("Location error: \(error.localizedDescription)")
    }
}

extension Notification.Name {
    static let savedLocationSelected = Notification.Name("savedLocationSelected")
}
