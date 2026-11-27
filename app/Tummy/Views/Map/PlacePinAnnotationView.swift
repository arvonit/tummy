//
//  PlacePinAnnotationView.swift
//  Tummy
//
//  Created by Arvind on 11/27/26.
//

import MapKit
import SwiftUI
import UIKit

/// `PlacePinView`'s look drawn in UIKit, so the map can reuse pins instead of hosting SwiftUI in
/// each one: the category symbol in a bucket-colored circle, the score, and a checkmark or
/// bookmark badge. Overlapping pins merge into a `PlaceClusterAnnotationView`.
class PlacePinAnnotationView: MKAnnotationView {

    static let reuseIdentifier = "PlacePin"

    let capsule = UIView()
    let symbolCircle = UIView()
    let symbolView = UIImageView()
    let scoreLabel = UILabel()
    let badgeView = UIImageView()

    override init(annotation: MKAnnotation?, reuseIdentifier: String?) {
        super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
        clusteringIdentifier = "place"
        collisionMode = .rectangle
        configSubviews()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var annotation: MKAnnotation? {
        didSet { configure() }
    }

    override func prepareForDisplay() {
        super.prepareForDisplay()
        configure()
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        // Grow from the bottom, where the pin touches the map
        let scale: CGFloat = selected ? 1.2 : 1
        let grow = CGAffineTransform(translationX: 0, y: bounds.height / 2)
            .scaledBy(x: scale, y: scale)
            .translatedBy(x: 0, y: -bounds.height / 2)
        UIView.animate(withDuration: animated ? 0.25 : 0) {
            self.capsule.transform = grow
        }
        zPriority = selected ? .max : .defaultUnselected
    }

    func configSubviews() {
        capsule.backgroundColor = .white
        capsule.layer.shadowColor = UIColor.black.cgColor
        capsule.layer.shadowOpacity = 0.2
        capsule.layer.shadowRadius = 3
        capsule.layer.shadowOffset = CGSize(width: 0, height: 1)
        addSubview(capsule)

        symbolCircle.layer.cornerRadius = 13
        capsule.addSubview(symbolCircle)

        symbolView.tintColor = .white
        symbolView.contentMode = .center
        symbolView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(
            font: .preferredFont(forTextStyle: .caption1).bold()
        )
        symbolCircle.addSubview(symbolView)

        scoreLabel.font = UIFont.monospacedDigitSystemFont(
            ofSize: UIFont.preferredFont(forTextStyle: .subheadline).pointSize,
            weight: .bold
        )
        scoreLabel.textColor = .black
        capsule.addSubview(scoreLabel)

        badgeView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(
            font: .preferredFont(forTextStyle: .caption1)
        )
        capsule.addSubview(badgeView)
    }

    func configure() {
        guard let summary = (annotation as? PlaceAnnotation)?.summary else { return }
        // Reuse clears it, so set it each time
        clusteringIdentifier = "place"

        symbolCircle.backgroundColor = UIColor(summary.bucket.color)
        symbolView.image = UIImage(systemName: summary.category.symbolName)
        scoreLabel.text = summary.score.formatted(.number.precision(.fractionLength(1)))

        let badge = summary.isRanked ? "checkmark.circle.fill"
            : summary.isBookmarked ? "bookmark.circle.fill" : nil
        badgeView.image = badge.flatMap {
            UIImage(systemName: $0)?.applyingSymbolConfiguration(
                UIImage.SymbolConfiguration(paletteColors: [.white, tintColor])
            )
        }
        badgeView.isHidden = badge == nil

        layoutPin()
        accessibilityLabel = "\(summary.place.name), \(scoreLabel.text ?? "")"
    }

    /// Frames instead of Auto Layout, since the map lays out many pins at once
    func layoutPin() {
        scoreLabel.sizeToFit()
        let height: CGFloat = 32
        symbolCircle.frame = CGRect(x: 3, y: 3, width: 26, height: 26)
        symbolView.frame = symbolCircle.bounds
        scoreLabel.frame.origin = CGPoint(
            x: symbolCircle.frame.maxX + 6,
            y: (height - scoreLabel.frame.height) / 2
        )
        let width = scoreLabel.frame.maxX + 9

        capsule.transform = .identity
        capsule.frame = CGRect(x: 0, y: 0, width: width, height: height)
        capsule.layer.cornerRadius = height / 2
        capsule.layer.shadowPath = UIBezierPath(
            roundedRect: capsule.bounds,
            cornerRadius: height / 2
        ).cgPath

        badgeView.sizeToFit()
        badgeView.center = CGPoint(x: width - 2, y: height - 2)

        frame.size = CGSize(width: width, height: height)
        // The bottom of the pin sits on the place
        centerOffset = CGPoint(x: 0, y: -height / 2)
        if isSelected { setSelected(true, animated: false) }
    }

}

/// A round count bubble for pins that overlap
class PlaceClusterAnnotationView: MKAnnotationView {

    static let reuseIdentifier = "PlaceCluster"

    let countLabel = UILabel()

    override init(annotation: MKAnnotation?, reuseIdentifier: String?) {
        super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
        collisionMode = .circle
        frame.size = CGSize(width: 40, height: 40)
        backgroundColor = .white
        layer.cornerRadius = 20
        layer.borderWidth = 3
        layer.borderColor = UIColor.systemGreen.cgColor
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.2
        layer.shadowRadius = 3
        layer.shadowOffset = CGSize(width: 0, height: 1)

        countLabel.font = .monospacedDigitSystemFont(ofSize: 15, weight: .bold)
        countLabel.textColor = .black
        countLabel.textAlignment = .center
        countLabel.frame = bounds
        addSubview(countLabel)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func prepareForDisplay() {
        super.prepareForDisplay()
        guard let cluster = annotation as? MKClusterAnnotation else { return }
        let count = cluster.memberAnnotations.count
        countLabel.text = "\(count)"
        accessibilityLabel = "\(count) places"
        // The ring takes the color of the best place in the bubble
        let best = cluster.memberAnnotations
            .compactMap { ($0 as? PlaceAnnotation)?.summary }
            .max { $0.score < $1.score }
        layer.borderColor = UIColor(best?.bucket.color ?? .green).cgColor
    }

}

extension UIFont {

    func bold() -> UIFont {
        guard let descriptor = fontDescriptor.withSymbolicTraits(.traitBold) else { return self }
        return UIFont(descriptor: descriptor, size: 0)
    }

}
