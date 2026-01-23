//
//  HourlyCollectionViewCell.swift
//  SkyCast3
//
//  Created by Alex Cuadrado Chacon on 23/1/26.
//

import UIKit

class HourlyCollectionViewCell: UICollectionViewCell {

    @IBOutlet weak var hourLabel: UILabel!
    @IBOutlet weak var temperatureLabel: UILabel!
    @IBOutlet weak var conditionImageView: UIImageView!

    override func awakeFromNib() {
        super.awakeFromNib()
        contentView.layer.cornerRadius = 16
        contentView.layer.masksToBounds = true
        contentView.backgroundColor = UIColor.systemGray6
        conditionImageView.tintColor = UIColor.label
    }

    func configure(hour: String, temperature: String, iconName: String) {
        hourLabel.text = hour
        temperatureLabel.text = temperature
        conditionImageView.image = UIImage(systemName: iconName)
    }

}
