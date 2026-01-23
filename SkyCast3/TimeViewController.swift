//
//  TimeViewController.swift
//  SkyCast3
//
//  Created by Alex Cuadrado Chacon on 22/1/26.
//

import UIKit

class TimeViewController: UIViewController {
    @IBOutlet weak var tableView: UITableView!

    private let currentData = ("22º", "Sun")

    private let hourlyData: [HourForecast] = [
        HourForecast(time: "11:00", iconName: "sun.max.fill", temperature: "22º"),
        HourForecast(time: "12:00", iconName: "cloud.sun.fill", temperature: "23º"),
        HourForecast(time: "13:00", iconName: "cloud.fill", temperature: "21º"),
        HourForecast(time: "14:00", iconName: "cloud.rain.fill", temperature: "19º"),
        HourForecast(time: "15:00", iconName: "cloud.sun.bolt.fill", temperature: "20º"),
        HourForecast(time: "16:00", iconName: "sun.max.fill", temperature: "22º"),
        HourForecast(time: "17:00", iconName: "cloud.sun.fill", temperature: "21º")
    ]

    override func viewDidLoad() {
        super.viewDidLoad()

        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(UINib(nibName: "CustomCurrentTimeTableViewCell", bundle: nil),
                           forCellReuseIdentifier: "CustomCell")
        tableView.register(HourlyForecastTableViewCell.self,
                           forCellReuseIdentifier: HourlyForecastTableViewCell.reuseIdentifier)
    }
}

extension TimeViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView,
                   numberOfRowsInSection section: Int) -> Int {
        // 0: current conditions cell, 1: hourly forecast collection cell
        return 2
    }

    func tableView(_ tableView: UITableView,
                   cellForRowAt indexPath: IndexPath) -> UITableViewCell {

        if indexPath.row == 0 {
            let cell = tableView.dequeueReusableCell(
                withIdentifier: "CustomCell",
                for: indexPath
            ) as! CustomCurrentTimeTableViewCell

            cell.configure(title: currentData.0,
                           subtitle: currentData.1,
                           image: UIImage(systemName: "sun.min"))

            cell.selectionStyle = .none
            return cell
        } else {
            let cell = tableView.dequeueReusableCell(
                withIdentifier: HourlyForecastTableViewCell.reuseIdentifier,
                for: indexPath
            ) as! HourlyForecastTableViewCell

            cell.configure(with: hourlyData)
            cell.selectionStyle = .none
            return cell
        }
    }
    
    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat {
        if indexPath.row == 0 {
            return 200
        } else {
            return 160
        }
    }
}

struct HourForecast {
    let time: String
    let iconName: String
    let temperature: String
}

