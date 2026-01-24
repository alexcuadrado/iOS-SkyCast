//
//  LocationsViewController.swift
//  SkyCast3
//
//  Created by Alex Cuadrado Chacon on 23/1/26.
//

import UIKit
import CoreLocation
import FirebaseAuth
import FirebaseFirestore

class LocationsViewController: UIViewController, UISearchBarDelegate, UITableViewDataSource, UITableViewDelegate, CLLocationManagerDelegate {

    @IBOutlet weak var searchBar: UISearchBar!
    @IBOutlet weak var suggestionsTableView: UITableView!
    @IBOutlet weak var suggestionsHeightConstraint: NSLayoutConstraint!
    
    @IBOutlet weak var savedLocationsTableView: UITableView!
    
    private var debounceTimer: Timer?
    private var currentSearchTask: URLSessionDataTask?
    private let weatherService = MetNoWeatherService(userAgent: "SkyCast3/1.0")
    private let locationManager = CLLocationManager()
    
    private var suggestions: [GeoSearchResult] = []
    private var savedLocations: [FavoriteDestination] = []
    private var currentLocation: FavoriteDestination?
    private let db = Firestore.firestore()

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

        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyKilometer
        locationManager.requestWhenInUseAuthorization()

    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        Task { await loadSavedLocations() }
        let status = locationManager.authorizationStatus
        if status == .authorizedAlways || status == .authorizedWhenInUse {
            locationManager.startUpdatingLocation()
        }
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

    private struct FavoriteDestination: Codable {
        var id: String?
        let city: String
        let country: String
        let latitude: Double
        let longitude: Double
        var temperature: String = "--"
        var iconSystemName: String = "cloud"
        
        enum CodingKeys: String, CodingKey {
            case city, country, latitude, longitude
        }
    }

    // MARK: - UITableViewDataSource

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        if tableView == suggestionsTableView {
            return suggestions.count
        }
        return savedLocations.count + (currentLocation == nil ? 0 : 1)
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

        if let currentLocation = currentLocation, indexPath.row == 0 {
            cell.configure(city: currentLocation.city, country: "", temperature: currentLocation.temperature, iconSystemName: currentLocation.iconSystemName)
            cell.selectionStyle = .none
            return cell
        }

        let savedIndex = currentLocation == nil ? indexPath.row : indexPath.row - 1
        let item = savedLocations[savedIndex]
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

            // Manejo seguro del opcional
            let countryName = item.country ?? "Unknown"
            let destination = FavoriteDestination(
                id: nil,
                city: item.name,
                country: countryName,
                latitude: item.latitude,
                longitude: item.longitude
            )
            
            Task { [weak self] in
                guard let self = self else { return }
                do {
                    try await self.saveFavoriteDestination(destination)
                    await self.loadSavedLocations()
                } catch {
                    await MainActor.run {
                        self.showAlert(title: "Unable to save location", message: error.localizedDescription)
                    }
                }
            }
            return
        }

        if let currentLocation = currentLocation, indexPath.row == 0 {
            NotificationCenter.default.post(
                name: .savedLocationSelected,
                object: nil,
                userInfo: [
                    "lat": currentLocation.latitude,
                    "lon": currentLocation.longitude,
                    "city": currentLocation.city
                ]
            )
            tabBarController?.selectedIndex = 0
            return
        }

        let savedIndex = currentLocation == nil ? indexPath.row : indexPath.row - 1
        let item = savedLocations[savedIndex]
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

    func tableView(_ tableView: UITableView,
                   trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        guard tableView == savedLocationsTableView else { return nil }

        if currentLocation != nil && indexPath.row == 0 {
            return nil
        }

        let deleteAction = UIContextualAction(style: .destructive, title: "Delete") { [weak self] _, _, completion in
            guard let self = self else {
                completion(false)
                return
            }

            let savedIndex = self.currentLocation == nil ? indexPath.row : indexPath.row - 1
            let destination = self.savedLocations[savedIndex]

            Task { [weak self] in
                guard let self = self else {
                    completion(false)
                    return
                }

                do {
                    try await self.deleteFavoriteDestination(destination)
                    await MainActor.run {
                        self.savedLocations.remove(at: savedIndex)
                        self.savedLocationsTableView.deleteRows(at: [indexPath], with: .automatic)
                    }
                    completion(true)
                } catch {
                    await MainActor.run {
                        self.showAlert(title: "Unable to delete location", message: error.localizedDescription)
                    }
                    completion(false)
                }
            }
        }

        return UISwipeActionsConfiguration(actions: [deleteAction])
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
        if let current = currentLocation {
            do {
                let response = try await weatherService.fetchWeather(lat: current.latitude, lon: current.longitude)
                guard let currentSeries = response.properties.timeseries.first else { return }
                let weather = WeatherMapper.makeCurrent(from: currentSeries)
                await MainActor.run {
                    self.currentLocation?.temperature = weather.temperatureText
                    self.currentLocation?.iconSystemName = weather.systemIconName
                    self.savedLocationsTableView.reloadRows(at: [IndexPath(row: 0, section: 0)], with: .automatic)
                }
            } catch {
                print("Current location weather error: \(error)")
            }
        }

        for index in savedLocations.indices {
            let location = savedLocations[index]
            do {
                let response = try await weatherService.fetchWeather(lat: location.latitude, lon: location.longitude)
                guard let currentSeries = response.properties.timeseries.first else { continue }
                let current = WeatherMapper.makeCurrent(from: currentSeries)
                await MainActor.run {
                    savedLocations[index].temperature = current.temperatureText
                    savedLocations[index].iconSystemName = current.systemIconName
                    let row = (self.currentLocation == nil) ? index : index + 1
                    savedLocationsTableView.reloadRows(at: [IndexPath(row: row, section: 0)], with: .automatic)
                }
            } catch {
                print("Saved location weather error for \(location.city): \(error)")
            }
        }
    }
    
    // MARK: - Firestore (Favorites)
    
    private enum FavoriteError: LocalizedError {
        case notAuthenticated
        case missingDocumentID
        
        var errorDescription: String? {
            switch self {
            case .notAuthenticated:
                return "You must be logged in to manage favorite locations."
            case .missingDocumentID:
                return "Unable to delete this location right now."
            }
        }
    }
    
    private func currentUserID() throws -> String {
        guard let uid = Auth.auth().currentUser?.uid else {
            throw FavoriteError.notAuthenticated
        }
        return uid
    }
    
    private func saveFavoriteDestination(_ destination: FavoriteDestination) async throws {
        let userID = try currentUserID()
        let data: [String: Any] = [
            "city": destination.city,
            "country": destination.country,
            "latitude": destination.latitude,
            "longitude": destination.longitude
        ]
        
        _ = try await db
            .collection("users")
            .document(userID)
            .collection("favorite_destinations")
            .addDocument(data: data)
    }

    private func deleteFavoriteDestination(_ destination: FavoriteDestination) async throws {
        let userID = try currentUserID()
        guard let documentID = destination.id else {
            throw FavoriteError.missingDocumentID
        }

        try await db
            .collection("users")
            .document(userID)
            .collection("favorite_destinations")
            .document(documentID)
            .delete()
    }
    
    private func fetchFavoriteDestinations() async throws -> [FavoriteDestination] {
        let userID = try currentUserID()
        let snapshot = try await db
            .collection("users")
            .document(userID)
            .collection("favorite_destinations")
            .getDocuments()
        
        return snapshot.documents.compactMap { doc in
            let data = doc.data()
            guard
                let city = data["city"] as? String,
                let country = data["country"] as? String,
                let latitude = data["latitude"] as? Double,
                let longitude = data["longitude"] as? Double
            else {
                return nil
            }
            return FavoriteDestination(
                id: doc.documentID,
                city: city,
                country: country,
                latitude: latitude,
                longitude: longitude
            )
        }
    }
    
    private func loadSavedLocations() async {
        do {
            let locations = try await fetchFavoriteDestinations()
            await MainActor.run {
                self.savedLocations = locations
                self.savedLocationsTableView.reloadData()
            }
            await refreshSavedLocationsWeather()
        } catch {
            await MainActor.run {
                self.showAlert(title: "Unable to load locations", message: error.localizedDescription)
            }
        }
    }
    
    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default, handler: nil))
        present(alert, animated: true, completion: nil)
    }

    // MARK: - CLLocationManagerDelegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            manager.startUpdatingLocation()
        case .denied, .restricted:
            manager.stopUpdatingLocation()
            if currentLocation != nil {
                currentLocation = nil
                savedLocationsTableView.reloadData()
            }
        case .notDetermined:
            break
        @unknown default:
            break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        manager.stopUpdatingLocation()

        let updated = FavoriteDestination(
            id: nil,
            city: "Current location",
            country: "",
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude
        )

        let shouldReload = currentLocation == nil
            || currentLocation?.latitude != updated.latitude
            || currentLocation?.longitude != updated.longitude

        currentLocation = updated

        if shouldReload {
            savedLocationsTableView.reloadData()
        }

        Task { await refreshSavedLocationsWeather() }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("Location error: \(error.localizedDescription)")
    }

}

extension Notification.Name {
    static let savedLocationSelected = Notification.Name("savedLocationSelected")
}
