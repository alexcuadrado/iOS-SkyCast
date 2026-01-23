//
//  HourlyCollectionViewCell.swift
//  SkyCast3
//
//  Created by Alex Cuadrado Chacon on 23/1/26.
//

import UIKit

class HourlyCollectionViewCell: UICollectionViewCell {

    @IBOutlet weak var titleLabel: UILabel!

    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }

    func configure(hour: String, temperature: String, _ iconName: String) {
        // Simple text composition; extend with icon or extra labels if needed.
        titleLabel.text = "\(hour)  ·  \(temperature)"
    }

}
