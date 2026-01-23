//
//  TimeViewController.swift
//  SkyCast3
//
//  Created by Alex Cuadrado Chacon on 22/1/26.
//

import UIKit

class TimeViewController: UIViewController {
    

    @IBOutlet weak var tableView: UITableView!
    
    let data = [
        ("Título 1", "Subtítulo 1"),
        ("Título 2", "Subtítulo 2"),
        ("Título 3", "Subtítulo 3")
    ]

    override func viewDidLoad() {
        super.viewDidLoad()

        tableView.delegate = self
        tableView.dataSource = self
        // Register the custom cell nib to ensure outlets are loaded
        tableView.register(UINib(nibName: "CustomCurrentTimeTableViewCell", bundle: nil),
                           forCellReuseIdentifier: "CustomCell")
    }
}

extension TimeViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView,
                   numberOfRowsInSection section: Int) -> Int {
        return data.count
    }

    func tableView(_ tableView: UITableView,
                   cellForRowAt indexPath: IndexPath) -> UITableViewCell {

        let cell = tableView.dequeueReusableCell(
            withIdentifier: "CustomCell",
            for: indexPath
        ) as! CustomCurrentTimeTableViewCell

        let item = data[indexPath.row]
        cell.configure(title: item.0,
                       subtitle: item.1,
                       image: UIImage(systemName: "star"))

        return cell
    }
}

