//
//  LocationsViewController.swift
//  SkyCast3
//
//  Created by Alex Cuadrado Chacon on 23/1/26.
//

import UIKit

class LocationsViewController: UIViewController, UISearchBarDelegate {

    @IBOutlet weak var searchBar: UISearchBar!
    private let typedTextLabel = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()

        configureTypedTextLabel()
        searchBar.delegate = self
    }

    private func configureTypedTextLabel() {
        typedTextLabel.translatesAutoresizingMaskIntoConstraints = false
        typedTextLabel.textAlignment = .center
        typedTextLabel.textColor = .secondaryLabel
        typedTextLabel.font = UIFont.systemFont(ofSize: 15, weight: .medium)
        typedTextLabel.text = ""

        view.addSubview(typedTextLabel)

        NSLayoutConstraint.activate([
            typedTextLabel.topAnchor.constraint(equalTo: searchBar.bottomAnchor, constant: 12),
            typedTextLabel.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 21),
            typedTextLabel.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -21)
        ])
    }

    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        typedTextLabel.text = searchText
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
