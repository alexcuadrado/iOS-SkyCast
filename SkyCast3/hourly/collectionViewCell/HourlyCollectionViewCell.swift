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
        setupCardStyle()
        conditionImageView.contentMode = .scaleAspectFit
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        conditionImageView.cancelRemoteImageLoad()
        conditionImageView.image = nil
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.shadowPath = UIBezierPath(roundedRect: contentView.bounds,
                                        cornerRadius: contentView.layer.cornerRadius).cgPath
    }

    func configure(hour: String, temperature: String, iconURL: URL?) {
        hourLabel.text = hour
        temperatureLabel.text = temperature
        conditionImageView.setRemoteImage(from: iconURL)
    }

    private func setupCardStyle() {
        contentView.layer.cornerRadius = 18
        contentView.layer.borderWidth = 1
        contentView.layer.borderColor = UIColor.systemGray4.cgColor
        contentView.layer.masksToBounds = true
        contentView.backgroundColor = UIColor.systemBackground

        layer.shadowColor = UIColor.black.withAlphaComponent(0.2).cgColor
        layer.shadowOpacity = 0.25
        layer.shadowOffset = CGSize(width: 0, height: 4)
        layer.shadowRadius = 6
        layer.masksToBounds = false
    }

}
