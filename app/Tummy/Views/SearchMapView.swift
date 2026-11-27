//
//  SearchMapView.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import MapKit
import SwiftUI

/// The Search tab: a full-screen map of food places with a search bar pinned to the bottom.
/// The bar opens a search sheet, and selecting a pin swaps the bar for a card about that place.
struct SearchMapView: View {
    let context: AppContext
    let onOpen: (PlaceSummary) -> Void
    let onRank: (PlaceSummary) -> Void
    let onOpenUser: (User) -> Void
    let onShowPeople: ([User]) -> Void

    @State private var position = MapCameraPosition.region(.lowerManhattan)
    @State private var region = MKCoordinateRegion.lowerManhattan
    @State private var nearbyPlaces: [Place] = []
    /// Places matching the last search, or nil while browsing
    @State private var searchResults: [Place]?
    @State private var selectedID: Place.ID?
    @State private var query = ""
    /// The query behind `searchResults`, so the sheet can tell when you've typed something new
    @State private var submittedQuery: String?
    @State private var isSearching = false
    @State private var sheetDetent = PresentationDetent.large
    @State private var completer = SearchCompleter()
    /// Whether you've turned off location for Tummy, so the map offers a way back to Settings
    @State private var isLocationOff = false
    @State private var hasCenteredOnYou = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL

    var body: some View {
        Map(position: $position, selection: $selectedID) {
            UserAnnotation()

            ForEach(pins) { summary in
                let place = summary.place
                Annotation(place.name, coordinate: place.coordinate, anchor: .bottom) {
                    PlacePinView(summary: summary, isSelected: summary.id == selectedID)
                }
                .tag(summary.id)
                .annotationTitles(.hidden)
            }
        }
        // Our pins replace Apple's own place labels
        .mapStyle(.standard(pointsOfInterest: .excludingAll))
        .mapControls {
            if !isLocationOff {
                MapUserLocationButton()
            }
            MapCompass()
        }
        .overlay(alignment: .topTrailing) {
            if isLocationOff {
                locationOffButton
            }
        }
        .onMapCameraChange(frequency: .onEnd) { camera in
            region = camera.region
            Task { await loadNearbyPlaces() }
        }
        .safeAreaInset(edge: .bottom) {
            bottomPanel
                .padding(.horizontal)
                .padding(.bottom, 8)
        }
        .animation(.spring(duration: 0.3), value: selectedID)
        .onChange(of: query) {
            completer.update(query: query, region: region)
        }
        .sheet(isPresented: $isSearching) {
            SearchSheetView(
                context: context,
                completer: completer,
                query: $query,
                results: searchResults,
                submittedQuery: submittedQuery,
                onSelectPlace: select,
                onSelectCompletion: { completion in Task { await select(completion) } },
                onSubmit: { Task { await search(query) } },
                onOpenUser: { user in
                    isSearching = false
                    onOpenUser(user)
                },
                onShowAllPeople: { users in
                    isSearching = false
                    onShowPeople(users)
                }
            )
            .presentationDetents([.medium, .large], selection: $sheetDetent)
            .presentationBackgroundInteraction(.enabled(upThrough: .medium))
        }
        .task {
            context.locationManager.requestWhenInUseAuthorization()
            updateLocationAccess()
            // Setting the first camera doesn't count as a camera change, so load the first places
            await loadNearbyPlaces()
        }
        // Answering the permission prompt or coming back from Settings makes the app active again
        .onChange(of: scenePhase) {
            if scenePhase == .active { updateLocationAccess() }
        }
    }

    /// Shown in place of the location button when location is off. It opens Tummy's page in
    /// Settings, since apps can't ask again after you've said no.
    private var locationOffButton: some View {
        Button("Location Off", systemImage: "location.slash") {
            if let url = URL(string: UIApplication.openSettingsURLString) {
                openURL(url)
            }
        }
        .font(.subheadline.bold())
        .buttonStyle(.glass)
        .padding(.trailing)
        .accessibilityHint("Opens Settings to turn on location for Tummy")
    }

    /// Notes whether location is off, and the first time it's on, starts on your neighborhood.
    /// The system's user-location camera zooms out too far for Apple to return nearby places.
    private func updateLocationAccess() {
        let status = context.locationManager.authorizationStatus
        isLocationOff = status == .denied || status == .restricted
        guard !hasCenteredOnYou, let location = context.locationManager.location else { return }
        hasCenteredOnYou = true
        region = .neighborhood(around: location.coordinate)
        position = .region(region)
        Task { await loadNearbyPlaces() }
    }

    /// Search results, or else nearby places plus your ranked and bookmarked places, which
    /// Apple's results can leave out since it returns at most about 50 places
    private var pins: [PlaceSummary] {
        let savedPlaces = context.myScoredRankings.map { Place($0.ranking) }
            + context.bookmarks(of: context.currentUserID)
                .map { Place($0.restaurant, category: $0.category) }
        let places = searchResults ?? {
            var seenIDs = Set(nearbyPlaces.map(\.id))
            return nearbyPlaces + savedPlaces.filter { seenIDs.insert($0.id).inserted }
        }()
        return places.map(context.summary)
    }

    private var selectedSummary: PlaceSummary? {
        pins.first { $0.id == selectedID }
    }

    @ViewBuilder
    private var bottomPanel: some View {
        if let summary = selectedSummary {
            PlaceCardView(
                summary: summary,
                context: context,
                userLocation: context.locationManager.location,
                onOpen: { onOpen(summary) },
                onRank: { onRank(summary) }
            )
            .id(summary.id)
            // Swiping the card down brings back the search bar, since tapping empty map doesn't
            // clear the selection when the pins are custom annotations
            .gesture(DragGesture().onEnded { drag in
                if drag.translation.height > 40 { selectedID = nil }
            })
            .transition(.move(edge: .bottom).combined(with: .opacity))
        } else {
            SearchBarView(
                query: submittedQuery ?? "",
                hasResults: searchResults != nil,
                onOpen: { openSheet(at: .large) },
                onShowList: { openSheet(at: .medium) },
                onClear: clearSearch
            )
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
    }

    private func openSheet(at detent: PresentationDetent) {
        sheetDetent = detent
        isSearching = true
    }

    private func clearSearch() {
        query = ""
        submittedQuery = nil
        searchResults = nil
        selectedID = nil
        Task { await loadNearbyPlaces() }
    }

    /// Shows one place: its pin is selected and the map centers on it
    private func select(_ place: Place) {
        isSearching = false
        if !pins.contains(where: { $0.id == place.id }) {
            searchResults = [place]
            submittedQuery = place.name
        }
        withAnimation {
            position = .region(.neighborhood(around: place.coordinate))
        }
        // The map drops a selection whose pin isn't drawn yet, so select it after the new pins
        Task {
            await Task.yield()
            selectedID = place.id
        }
    }

    /// A suggested place selects it. A suggested search, or a place Tummy can't rank, runs as
    /// a search.
    private func select(_ completion: MKLocalSearchCompletion) async {
        let request = MKLocalSearch.Request(completion: completion)
        request.region = region
        let mapItems = (try? await MKLocalSearch(request: request).start().mapItems) ?? []
        let places = mapItems.compactMap(Place.init)
        if places.count == 1, let place = places.first {
            select(place)
        } else {
            query = completion.title
            await search(completion.title)
        }
    }

    private func loadNearbyPlaces() async {
        // Zoomed far out, Apple's handful of results would look random, so keep the last ones
        guard searchResults == nil, region.span.latitudeDelta < 0.08 else { return }
        if let places = try? await context.placeStore.places(in: region) {
            nearbyPlaces = places
        }
    }

    private func search(_ query: String) async {
        let trimmedQuery = query.trimmingCharacters(in: .whitespaces)
        guard !trimmedQuery.isEmpty else { return }

        let results = (try? await context.placeStore.search(trimmedQuery, in: region)) ?? []
        searchResults = results
        submittedQuery = trimmedQuery
        selectedID = nil
        // Leave the list up at half height, so the pins show above it
        sheetDetent = .medium
        guard !results.isEmpty else { return }

        // Fit the map to the results, with some room around the edges
        let bounds = results.reduce(MKMapRect.null) { bounds, place in
            bounds.union(MKMapRect(origin: MKMapPoint(place.coordinate), size: MKMapSize()))
        }
        let margin = max(bounds.width, bounds.height) * 0.2 + 500
        withAnimation {
            position = .rect(bounds.insetBy(dx: -margin, dy: -margin))
        }
    }
}

extension MKCoordinateRegion {

    /// Where the map starts when your location is unknown, around the sample places
    static let lowerManhattan = neighborhood(
        around: CLLocationCoordinate2D(latitude: 40.7255, longitude: -73.9905)
    )

    static func neighborhood(around center: CLLocationCoordinate2D) -> MKCoordinateRegion {
        MKCoordinateRegion(center: center, latitudinalMeters: 2_500, longitudinalMeters: 2_500)
    }

}

#Preview {
    SearchMapView(
        context: AppContext(),
        onOpen: { _ in },
        onRank: { _ in },
        onOpenUser: { _ in },
        onShowPeople: { _ in }
    )
}
