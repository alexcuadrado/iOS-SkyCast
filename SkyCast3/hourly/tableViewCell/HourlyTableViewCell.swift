//
//  HourlyTableViewCell.swift
//  SkyCast3
//
//  Created by Alex Cuadrado Chacon on 23/1/26.
//

import UIKit

class HourlyTableViewCell: UITableViewCell {

    //HourlyCollectionViewCell has ID: HourlyViewCell
    @IBOutlet weak var collectionView: UICollectionView!

    private var items: [HourlyItem] = []

    override func awakeFromNib() {
        super.awakeFromNib()
        collectionView.delegate = self
        collectionView.dataSource = self

        collectionView.register(UINib(nibName: "HourlyCollectionViewCell", bundle: nil),
                                forCellWithReuseIdentifier: "HourlyViewCell")

        collectionView.showsHorizontalScrollIndicator = false
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }

    func configure(with items: [HourlyItem]) {
        self.items = items
        collectionView.reloadData()
    }
    
}

extension HourlyTableViewCell: UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        return items.count
    }

    func collectionView(_ collectionView: UICollectionView,
                        cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        guard let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "HourlyViewCell",
                                                            for: indexPath) as? HourlyCollectionViewCell else {
            return UICollectionViewCell()
        }

        let item = items[indexPath.item]
        cell.configure(hour: item.hour, temperature: item.temperature, iconName: item.systemIconName)
        return cell
    }
}

struct HourlyItem {
    let hour: String
    let temperature: String
    let systemIconName: String
}
