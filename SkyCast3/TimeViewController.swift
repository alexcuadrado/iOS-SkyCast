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

    private let weeklyItems: [DailyForecastItem] = [
        DailyForecastItem(day: "Today", minTemperature: 16, maxTemperature: 24, systemIconName: "sun.max.fill"),
        DailyForecastItem(day: "Wednesday", minTemperature: 15, maxTemperature: 22, systemIconName: "cloud.sun.fill"),
        DailyForecastItem(day: "Thursday", minTemperature: 14, maxTemperature: 19, systemIconName: "cloud.rain.fill"),
        DailyForecastItem(day: "Friday", minTemperature: 13, maxTemperature: 18, systemIconName: "cloud.sun.bolt.fill")
    ]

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

            if !data.isEmpty {
                let item = data[0]
                cell.configure(title: item.0,
                               subtitle: item.1,
                               image: UIImage(systemName: "sun.min"))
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

