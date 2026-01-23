//
//  LocationsViewController.swift
//  SkyCast3
//
//  Created by Alex Cuadrado Chacon on 23/1/26.
//

import UIKit

class LocationsViewController: UIViewController, UISearchBarDelegate, UITableViewDataSource, UITableViewDelegate {

    @IBOutlet weak var searchBar: UISearchBar!
    private var debounceTimer: Timer?
    private var currentSearchTask: URLSessionDataTask?
    private let suggestionsTableView = UITableView()
    private var suggestions: [GeoSearchResult] = []

    override func viewDidLoad() {
        super.viewDidLoad()

        searchBar.delegate = self
        configureSuggestionsTableView()
    }

    private func configureSuggestionsTableView() {
        suggestionsTableView.translatesAutoresizingMaskIntoConstraints = false
        suggestionsTableView.dataSource = self
        suggestionsTableView.delegate = self
        suggestionsTableView.tableFooterView = UIView()
        suggestionsTableView.isHidden = true

        view.addSubview(suggestionsTableView)

        NSLayoutConstraint.activate([
            suggestionsTableView.topAnchor.constraint(equalTo: searchBar.bottomAnchor, constant: 8),
            suggestionsTableView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 21),
            suggestionsTableView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -21),
            suggestionsTableView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)
        ])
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
                DispatchQueue.main.async { [weak self] in
                    self?.suggestions = results
                    self?.suggestionsTableView.isHidden = results.isEmpty
                    self?.suggestionsTableView.reloadData()
                }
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
        let country: String
    }

    // MARK: - UITableViewDataSource

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        suggestions.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "SuggestionCell")
            ?? UITableViewCell(style: .subtitle, reuseIdentifier: "SuggestionCell")

        let item = suggestions[indexPath.row]
        cell.textLabel?.text = item.name
        cell.detailTextLabel?.text = item.country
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
        view.endEditing(true)
        print("Selected city: \(item.name), \(item.country) [\(item.latitude), \(item.longitude)]")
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
