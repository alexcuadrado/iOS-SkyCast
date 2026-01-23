//
//  TimeViewController.swift
//  SkyCast3
//
//  Created by Alex Cuadrado Chacon on 22/1/26.
//

import UIKit
import CoreLocation

class TimeViewController: UIViewController, CLLocationManagerDelegate {
    

    @IBOutlet weak var tableView: UITableView!
    @IBOutlet weak var locationButton: UIButton!

    private let weatherService = MetNoWeatherService(
        userAgent: "SkyCast3/1.0"
    )
    private let fallbackLocation = (lat: 41.3874, lon: 2.1686)
    private let locationManager = CLLocationManager()
    private let geocoder = CLGeocoder()
    private var isLoadingWeather = false

    private var currentItem: CurrentWeatherItem?
    private var hourlyItems: [HourlyItem] = []
    private var weeklyItems: [DailyForecastItem] = []

    private var weeklyTemperatureRange: ClosedRange<Double> {
        let minValue = weeklyItems.map { $0.minTemperature }.min() ?? 0
        let maxValue = weeklyItems.map { $0.maxTemperature }.max() ?? minValue + 1
        return minValue...(maxValue > minValue ? maxValue : minValue + 1)
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        tableView.delegate = self
        tableView.dataSource = self
        tableView.separatorStyle = .none
        if #available(iOS 15.0, *) {
            tableView.sectionHeaderTopPadding = 0
        }
        
        tableView.register(UINib(nibName: "CustomCurrentTimeTableViewCell", bundle: nil),
                           forCellReuseIdentifier: "CustomCell")
                           
        tableView.register(UINib(nibName: "HourlyTableViewCell", bundle: nil),
                           forCellReuseIdentifier: "HourlyTableCell")

        tableView.register(UINib(nibName: "WeeklyForecastTableViewCell", bundle: nil),
                           forCellReuseIdentifier: "WeeklyForecastCell")

        configureLocation()
    }

    private func configureLocation() {
        updateCityTitle("Current Location")
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyKilometer
        locationManager.requestWhenInUseAuthorization()

        switch locationManager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            locationManager.startUpdatingLocation()
        case .denied, .restricted:
            updateCityTitle("Barcelona")
            Task { await loadWeather(lat: fallbackLocation.lat, lon: fallbackLocation.lon) }
        case .notDetermined:
            break
        @unknown default:
            updateCityTitle("Barcelona")
            Task { await loadWeather(lat: fallbackLocation.lat, lon: fallbackLocation.lon) }
        }
    }

    private func loadWeather(lat: Double, lon: Double) async {
        guard !isLoadingWeather else { return }
        isLoadingWeather = true
        defer { isLoadingWeather = false }
        do {
            let response = try await weatherService.fetchWeather(lat: lat, lon: lon)
            let now = Date()
            guard let currentSeries = response.properties.timeseries.first else { return }
            let current = WeatherMapper.makeCurrent(from: currentSeries)
            let hourly = WeatherMapper.makeHourly(from: response.properties.timeseries, now: now, limit: 10)
            let daily = WeatherMapper.makeDaily(from: response.properties.timeseries)
            await MainActor.run {
                self.currentItem = current
                self.hourlyItems = hourly
                self.weeklyItems = daily
                self.tableView.reloadData()
            }
        } catch {
            print("Weather fetch error: \(error)")
        }
    }
}

// MARK: - CLLocationManagerDelegate

extension TimeViewController {
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse:
            manager.startUpdatingLocation()
        case .denied, .restricted:
            updateCityTitle("Barcelona")
            Task { await loadWeather(lat: fallbackLocation.lat, lon: fallbackLocation.lon) }
        case .notDetermined:
            break
        @unknown default:
            updateCityTitle("Barcelona")
            Task { await loadWeather(lat: fallbackLocation.lat, lon: fallbackLocation.lon) }
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        manager.stopUpdatingLocation()
        updateCityTitle(from: location)
        Task { await loadWeather(lat: location.coordinate.latitude, lon: location.coordinate.longitude) }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("Location error: \(error.localizedDescription)")
        updateCityTitle("Barcelona")
        Task { await loadWeather(lat: fallbackLocation.lat, lon: fallbackLocation.lon) }
    }

    private func updateCityTitle(_ title: String) {
        if var config = locationButton?.configuration {
            config.title = title
            locationButton.configuration = config
        } else {
            locationButton?.setTitle(title, for: .normal)
        }
    }

    private func updateCityTitle(from location: CLLocation) {
        geocoder.reverseGeocodeLocation(location) { [weak self] placemarks, error in
            guard let self = self else { return }
            if let city = placemarks?.first?.locality, !city.isEmpty {
                DispatchQueue.main.async {
                    self.updateCityTitle(city)
                }
            } else if let name = placemarks?.first?.name, !name.isEmpty {
                DispatchQueue.main.async {
                    self.updateCityTitle(name)
                }
            } else if let error = error {
                print("Geocoding error: \(error.localizedDescription)")
            }
        }
    }
}

extension TimeViewController: UITableViewDataSource, UITableViewDelegate {

    func numberOfSections(in tableView: UITableView) -> Int {
        return 3
    }

    func tableView(_ tableView: UITableView,
                   numberOfRowsInSection section: Int) -> Int {
        if section < 2 {
            return 1
        }
        return weeklyItems.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {

        if indexPath.section == 0 {
            // --- SECTION 0: Current Time ---
            let cell = tableView.dequeueReusableCell(
                withIdentifier: "CustomCell",
                for: indexPath
            ) as! CustomCurrentTimeTableViewCell

            if let item = currentItem {
                cell.configure(
                    title: item.temperatureText,
                    subtitle: item.conditionText,
                    image: UIImage(systemName: item.systemIconName)
                )
            }
            return cell

        } else if indexPath.section == 1 {
            // --- SECTION 1: Hourly ---
            let cell = tableView.dequeueReusableCell(
                withIdentifier: "HourlyTableCell",
                for: indexPath
            ) as! HourlyTableViewCell
            
            cell.configure(with: hourlyItems)
            
            return cell
        } else {
            // --- SECTION 2: 7-Day Forecast ---
            let cell = tableView.dequeueReusableCell(
                withIdentifier: "WeeklyForecastCell",
                for: indexPath
            ) as! WeeklyForecastTableViewCell

            let item = weeklyItems[indexPath.row]
            cell.configure(with: item, overallRange: weeklyTemperatureRange)

            return cell
        }
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        switch indexPath.section {
        case 0:
            return 200
        case 1:
            return 200
        default:
            return 108
        }
    }

    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        return section == 2 ? 44 : CGFloat.leastNormalMagnitude
    }

    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        guard section == 2 else { return nil }
        let headerView = UIView()
        headerView.backgroundColor = .clear

        let titleLabel = UILabel()
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.text = "7-Day Forecast"
        titleLabel.font = UIFont.preferredFont(forTextStyle: .headline)
        titleLabel.textColor = UIColor.label

        headerView.addSubview(titleLabel)

        NSLayoutConstraint.activate([
            titleLabel.leadingAnchor.constraint(equalTo: headerView.leadingAnchor, constant: 16),
            titleLabel.bottomAnchor.constraint(equalTo: headerView.bottomAnchor, constant: -8)
        ])

        return headerView
    }
}

