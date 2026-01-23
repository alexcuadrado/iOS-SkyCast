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

    private let hourlyItems: [HourlyItem] = [
        HourlyItem(hour: "12:00", temperature: "22º", systemIconName: "sun.max"),
        HourlyItem(hour: "13:00", temperature: "23º", systemIconName: "sun.max.fill"),
        HourlyItem(hour: "14:00", temperature: "24º", systemIconName: "sun.max"),
        HourlyItem(hour: "15:00", temperature: "24º", systemIconName: "cloud.sun"),
        HourlyItem(hour: "16:00", temperature: "23º", systemIconName: "cloud.sun.fill"),
        HourlyItem(hour: "17:00", temperature: "21º", systemIconName: "cloud"),
        HourlyItem(hour: "18:00", temperature: "19º", systemIconName: "cloud.sun"),
        HourlyItem(hour: "19:00", temperature: "17º", systemIconName: "cloud"),
        HourlyItem(hour: "20:00", temperature: "16º", systemIconName: "cloud.moon"),
        HourlyItem(hour: "21:00", temperature: "14º", systemIconName: "moon.stars")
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

    func numberOfSections(in tableView: UITableView) -> Int {
        return 2
    }

    func tableView(_ tableView: UITableView,
                   numberOfRowsInSection section: Int) -> Int {
        return 1
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {

        if indexPath.section == 0 {
            // --- SECTION 0: Current Time ---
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
            // --- SECTION 1: Hourly ---
            let cell = tableView.dequeueReusableCell(
                withIdentifier: "HourlyTableCell",
                for: indexPath
            ) as! HourlyTableViewCell
            
            cell.configure(with: hourlyItems)
            
            return cell
        }
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        if indexPath.section == 0 {
            return 200
        } else {
            return 200
        }
    }
}

