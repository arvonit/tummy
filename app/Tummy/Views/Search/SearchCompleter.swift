//
//  SearchCompleter.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import MapKit
import Observation

/// Apple's live suggestions for food places and searches as you type. It wraps the
/// delegate-based `MKLocalSearchCompleter` in an `@Observable` class so SwiftUI redraws when
/// suggestions arrive.
@Observable
class SearchCompleter: NSObject, MKLocalSearchCompleterDelegate {
    private(set) var results: [MKLocalSearchCompletion] = []

    @ObservationIgnored private let completer = MKLocalSearchCompleter()

    /// The Add tab asks for places only, since its Search Nearby row covers Apple's searches
    init(resultTypes: MKLocalSearchCompleter.ResultType = [.pointOfInterest, .query]) {
        super.init()
        completer.delegate = self
        completer.resultTypes = resultTypes
        completer.pointOfInterestFilter = PlaceCategory.mapFilter
    }

    /// Suggestions near `region` for `query`, or none for an empty query
    func update(query: String, region: MKCoordinateRegion) {
        let query = query.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else {
            completer.cancel()
            results = []
            return
        }
        completer.region = region
        completer.queryFragment = query
    }

    // MapKit calls the delegate on the main thread. Reading our own completer rather than the
    // parameter avoids sending a non-Sendable object onto the main actor.
    nonisolated func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        MainActor.assumeIsolated {
            results = self.completer.results
        }
    }

    nonisolated func completer(
        _ completer: MKLocalSearchCompleter,
        didFailWithError error: Error
    ) {
        MainActor.assumeIsolated {
            results = []
        }
    }
}
