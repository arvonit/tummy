//
//  PlaceAnnotation.swift
//  Tummy
//
//  Created by Arvind on 11/27/26.
//

import MapKit

/// A place on the UIKit map. It's replaced, not changed, when the summary changes, so its view
/// redraws.
class PlaceAnnotation: NSObject, MKAnnotation {

    let summary: PlaceSummary

    init(summary: PlaceSummary) {
        self.summary = summary
    }

    var coordinate: CLLocationCoordinate2D { summary.place.coordinate }
    var title: String? { summary.place.name }

    /// What the pin shows, to tell when an annotation needs replacing
    var look: PinLook {
        PinLook(
            score: summary.score,
            bucket: summary.bucket,
            category: summary.category,
            isRanked: summary.isRanked,
            isBookmarked: summary.isBookmarked
        )
    }

    struct PinLook: Equatable {
        let score: Double
        let bucket: Bucket
        let category: PlaceCategory
        let isRanked: Bool
        let isBookmarked: Bool
    }

}
