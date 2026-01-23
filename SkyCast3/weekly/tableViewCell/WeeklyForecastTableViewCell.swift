//
//  WeeklyForecastTableViewCell.swift
//  SkyCast3
//
//  Created by GitHub Copilot on 23/1/26.
//

import UIKit

class WeeklyForecastTableViewCell: UITableViewCell {

    @IBOutlet private weak var cardContainerView: UIView!
    @IBOutlet private weak var dayLabel: UILabel!
    @IBOutlet private weak var conditionImageView: UIImageView!
    @IBOutlet private weak var minTempLabel: UILabel!
    @IBOutlet private weak var maxTempLabel: UILabel!
    @IBOutlet private weak var rangeTrackView: UIView!
    @IBOutlet private weak var rangeFillView: UIView!
    @IBOutlet private weak var fillLeadingConstraint: NSLayoutConstraint!
    @IBOutlet private weak var fillTrailingConstraint: NSLayoutConstraint!

    private var normalizedRange: (start: CGFloat, end: CGFloat) = (0, 0)

    override func awakeFromNib() {
        super.awakeFromNib()
        selectionStyle = .none
        setupView()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        applyCardShadow()
        updateRangeFill()
    }

    func configure(with item: DailyForecastItem, overallRange: ClosedRange<Double>) {
        dayLabel.text = item.day
        conditionImageView.image = UIImage(systemName: item.systemIconName)
        minTempLabel.text = "\(Int(item.minTemperature))º"
        maxTempLabel.text = "\(Int(item.maxTemperature))º"
        updateNormalizedRange(for: item, within: overallRange)
    }

    private func setupView() {
        cardContainerView.backgroundColor = UIColor.secondarySystemBackground
        conditionImageView.tintColor = UIColor.label
        rangeTrackView.backgroundColor = UIColor.systemGray5
        rangeFillView.backgroundColor = UIColor.systemBlue
        rangeTrackView.layer.cornerRadius = 4
        rangeTrackView.layer.masksToBounds = true
        rangeFillView.layer.masksToBounds = true
        minTempLabel.textColor = UIColor.secondaryLabel
        maxTempLabel.textColor = UIColor.label
        dayLabel.font = UIFont.preferredFont(forTextStyle: .body)
        minTempLabel.font = UIFont.preferredFont(forTextStyle: .subheadline)
        maxTempLabel.font = UIFont.preferredFont(forTextStyle: .subheadline)
    }

    private func applyCardShadow() {
        cardContainerView.layer.cornerRadius = 16
        cardContainerView.layer.masksToBounds = false
        cardContainerView.layer.shadowColor = UIColor.black.withAlphaComponent(0.08).cgColor
        cardContainerView.layer.shadowOpacity = 1
        cardContainerView.layer.shadowOffset = CGSize(width: 0, height: 4)
        cardContainerView.layer.shadowRadius = 8
        cardContainerView.layer.shadowPath = UIBezierPath(roundedRect: cardContainerView.bounds,
                                                          cornerRadius: cardContainerView.layer.cornerRadius).cgPath
    }

    // Fill width reflects the relative min/max temperatures for the whole week.
    private func updateNormalizedRange(for item: DailyForecastItem, within overallRange: ClosedRange<Double>) {
        let lower = overallRange.lowerBound
        let upper = max(overallRange.upperBound, lower + 1)
        let span = upper - lower

        let clampedMin = min(max(item.minTemperature, lower), upper)
        let clampedMax = min(max(item.maxTemperature, clampedMin), upper)

        normalizedRange.start = CGFloat((clampedMin - lower) / span)
        normalizedRange.end = CGFloat((clampedMax - lower) / span)
        setNeedsLayout()
    }

    private func updateRangeFill() {
        let width = rangeTrackView.bounds.width
        guard width > 0 else { return }
        fillLeadingConstraint.constant = width * normalizedRange.start
        fillTrailingConstraint.constant = width * (1 - normalizedRange.end)
        rangeFillView.layer.cornerRadius = rangeTrackView.bounds.height / 2
    }
}

struct DailyForecastItem {
    let day: String
    let minTemperature: Double
    let maxTemperature: Double
    let systemIconName: String
}
