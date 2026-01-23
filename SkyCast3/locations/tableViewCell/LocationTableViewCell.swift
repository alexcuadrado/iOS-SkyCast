//
//  LocationTableViewCell.swift
//  SkyCast3
//
//  Created by Alex Cuadrado Chacon on 23/1/26.
//

import UIKit

class LocationTableViewCell: UITableViewCell {

    @IBOutlet weak var weatherIconImageView: UIImageView!
    @IBOutlet weak var cityLabel: UILabel!
    @IBOutlet weak var countryLabel: UILabel!
    @IBOutlet weak var temperatureLabel: UILabel!
    @IBOutlet weak var deleteButton: UIButton!

    var onDelete: (() -> Void)?

    func configure(city: String, country: String?, temperature: String, iconSystemName: String) {
        cityLabel.text = city
        countryLabel.text = country ?? "Unknown"
        temperatureLabel.text = temperature
        weatherIconImageView.image = UIImage(systemName: iconSystemName)
    }

    @IBAction private func deleteButtonTapped(_ sender: UIButton) {
        onDelete?()
    }

    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }
    
}
