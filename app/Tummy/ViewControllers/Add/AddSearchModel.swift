//
//  AddSearchModel.swift
//  Tummy
//
//  Created by Arvind on 11/27/26.
//

import MapKit
import Observation

/// Everything the Add tab shows. The system search field is shared by Places and People, so
/// this outlives switching modes and leaving the tab.
@Observable
class AddSearchModel {

    enum Mode: Int {
        case places, people
    }

    /// How much of the Places panel shows above the search field
    enum PanelHeight {
        /// Just the category chips, so the map is almost full screen
        case chips
        case short
        case tall
    }

    /// What the Places panel lists
    enum PanelContent {
        /// Chips, Recents, and Suggested Places
        case home
        /// Search Nearby, ranked matches, and Apple's places, as you type
        case typing
        /// The last Search Nearby
        case results
    }

    /// Where the map should move. The map clears it once it has moved.
    enum CameraRequest {
        case center(CLLocationCoordinate2D)
        case fit([Place])
    }

    let context: AppContext
    let completer = SearchCompleter(resultTypes: .pointOfInterest)

    var mode = Mode.places
    var query = "" {
        didSet { completer.update(query: query, region: region) }
    }
    var isEditing = false
    var panelHeight = PanelHeight.short
    /// The room between the mode switch and the search field, set by `AddViewController`
    var panelMaxHeight: CGFloat = 500

    var region = MKCoordinateRegion.lowerManhattan
    var nearbyPlaces: [Place] = []
    /// Places from the last Search Nearby, or nil while browsing
    var results: [Place]?
    /// The query behind `results`, put back in the field when you return to the tab
    var submittedQuery: String?
    var selectedID: Place.ID?
    var cameraRequest: CameraRequest?

    init(context: AppContext) {
        self.context = context
    }

    var trimmedQuery: String { query.trimmingCharacters(in: .whitespaces) }

    var panelContent: PanelContent {
        if !trimmedQuery.isEmpty && trimmedQuery != submittedQuery { return .typing }
        return results == nil ? .home : .results
    }

    /// Search results, or else nearby places plus your ranked and bookmarked places, which
    /// Apple's results can leave out since it returns at most about 50 places
    var pins: [PlaceSummary] {
        let savedPlaces = context.myScoredRankings.map { Place($0.ranking) }
            + context.bookmarks(of: context.currentUserID)
                .map { Place($0.restaurant, category: $0.category) }
        let places = results ?? {
            var seenIDs = Set(nearbyPlaces.map(\.id))
            return nearbyPlaces + savedPlaces.filter { seenIDs.insert($0.id).inserted }
        }()
        return places.map(context.summary)
    }

    var selectedSummary: PlaceSummary? {
        guard let selectedID else { return nil }
        return pins.first { $0.id == selectedID }
    }

    var suggestedPlaces: [PlaceSuggestion] {
        context.suggestedPlaces(in: region, fallback: nearbyPlaces)
    }

    /// Runs a search for `text` near the map and drops every match as a pin. A category's name,
    /// from a chip or Recents, looks up that category instead.
    func searchNearby(_ text: String) async {
        let text = text.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        context.recentSearchStore.add(.query(text))

        let placeStore = context.placeStore
        let category = PlaceCategory.allCases.first { $0.title == text }
        let found = if let category {
            (try? await placeStore.places(in: region, category: category)) ?? []
        } else {
            (try? await placeStore.search(text, in: region)) ?? []
        }
        results = found
        submittedQuery = text
        query = text
        selectedID = nil
        panelHeight = .short
        if !found.isEmpty { cameraRequest = .fit(found) }
    }

    /// Shows one place: its pin is selected and the map centers on it
    func select(_ place: Place, remember: Bool = true) {
        if remember { context.recentSearchStore.add(.place(RecentPlace(place))) }
        if !pins.contains(where: { $0.id == place.id }) {
            results = [place]
            submittedQuery = place.name
            query = place.name
        }
        cameraRequest = .center(place.coordinate)
        // The map drops a selection whose pin isn't drawn yet, so select it after the new pins
        Task {
            await Task.yield()
            selectedID = place.id
        }
    }

    /// A suggested place selects it. Anything else, or a place Tummy can't rank, runs as a
    /// search.
    func select(_ completion: MKLocalSearchCompletion) async {
        let request = MKLocalSearch.Request(completion: completion)
        request.region = region
        let mapItems = (try? await MKLocalSearch(request: request).start().mapItems) ?? []
        let places = mapItems.compactMap(Place.init)
        if places.count == 1, let place = places.first {
            select(place)
        } else {
            await searchNearby(completion.title)
        }
    }

    func clearResults() {
        results = nil
        submittedQuery = nil
        selectedID = nil
        Task { await loadNearbyPlaces() }
    }

    /// Brings back the results list after a pin was selected
    func showList() {
        selectedID = nil
        panelHeight = .short
    }

    func loadNearbyPlaces() async {
        // Zoomed far out, Apple's handful of results would look random, so keep the last ones
        guard results == nil, region.span.latitudeDelta < 0.08 else { return }
        if let places = try? await context.placeStore.places(in: region) {
            nearbyPlaces = places
        }
    }

}
