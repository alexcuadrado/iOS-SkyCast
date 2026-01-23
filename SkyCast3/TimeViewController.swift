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
        ("22º", "Mostly Sunny")
    ]

    override func viewDidLoad() {
        super.viewDidLoad()

        tableView.delegate = self
        tableView.dataSource = self
        
        tableView.register(UINib(nibName: "CustomCurrentTimeTableViewCell", bundle: nil),
                           forCellReuseIdentifier: "CustomCell")
                           
        tableView.register(UINib(nibName: "HourlyTableViewCell", bundle: nil),
                           forCellReuseIdentifier: "HourlyTableCell")
    }
}

extension TimeViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView,
                   numberOfRowsInSection section: Int) -> Int {
        return 2
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {

        if indexPath.row == 0 {
            // --- ROW 0: Current Time ---
            let cell = tableView.dequeueReusableCell(
                withIdentifier: "CustomCell",
                for: indexPath
            ) as! CustomCurrentTimeTableViewCell

            if !data.isEmpty {
                let item = data[0]
                cell.configure(title: item.0,
                               subtitle: item.1,
                               image: UIImage(systemName: "sun.min"))
            }
            return cell

        } else {
            // --- ROW 1: Hourly ---
            let cell = tableView.dequeueReusableCell(
                withIdentifier: "HourlyTableCell",
                for: indexPath
            ) as! HourlyTableViewCell
            
            // cell.configure(...)
            
            return cell
        }
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        if indexPath.row == 0 {
            return 200
        } else {
            return 200
        }
    }
}

