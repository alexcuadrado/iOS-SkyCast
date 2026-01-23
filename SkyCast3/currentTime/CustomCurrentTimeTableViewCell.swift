//
//  CustomCurrentTimeTableViewCell.swift
//  SkyCast3
//
//  Created by Alex Cuadrado Chacon on 22/1/26.
//

import UIKit

class CustomCurrentTimeTableViewCell: UITableViewCell {

    @IBOutlet weak var titleLabel: UILabel!
    @IBOutlet weak var subtitleLabel: UILabel!
    @IBOutlet weak var customImageView: UIImageView!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        customImageView.contentMode = .scaleAspectFit
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        customImageView.cancelRemoteImageLoad()
        customImageView.image = nil
    }

    func configure(title: String, subtitle: String, iconURL: URL?) {
        titleLabel.text = title
        subtitleLabel.text = subtitle
        customImageView.setRemoteImage(from: iconURL)
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }
    
}
