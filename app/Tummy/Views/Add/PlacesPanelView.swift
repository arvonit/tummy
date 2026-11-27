//
//  PlacesPanelView.swift
//  Tummy
//
//  Created by Arvind on 11/27/26.
//

import CoreLocation
import MapKit
import SwiftUI

/// What floats above the search field in Places: the panel, or the card for a selected pin
struct PlacesOverlayView: View {
    let model: AddSearchModel
    let onOpen: (PlaceSummary) -> Void
    let onRank: (PlaceSummary) -> Void

    var body: some View {
        Group {
            if let summary = model.selectedSummary {
                VStack(alignment: .leading, spacing: 8) {
                    if model.results != nil {
                        Button("List", systemImage: "list.bullet") { model.showList() }
                            .font(.subheadline.bold())
                            .buttonStyle(.glass)
                    }
                    PlaceCardView(
                        summary: summary,
                        context: model.context,
                        userLocation: model.context.locationManager.location,
                        onOpen: { onOpen(summary) },
                        onRank: { onRank(summary) }
                    )
                    .id(summary.id)
                    // Swiping the card down brings back the panel
                    .gesture(DragGesture().onEnded { drag in
                        if drag.translation.height > 40 { model.selectedID = nil }
                    })
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            } else {
                PlacesPanelView(model: model)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .padding(.horizontal)
        .animation(.spring(duration: 0.3), value: model.selectedID)
    }
}

/// The Places panel: category chips, Recents, and Suggested Places, or what you're typing, or
/// the last Search Nearby
struct PlacesPanelView: View {
    @Bindable var model: AddSearchModel

    private var context: AppContext { model.context }
    private var recents: RecentSearchStore { context.recentSearchStore }
    private var userLocation: CLLocation? { context.locationManager.location }

    /// Typing always uses the tall panel, so results have room above the keyboard
    private var height: CGFloat {
        let height = model.isEditing ? .tall : model.panelHeight
        return switch height {
        case .chips: 92
        case .short: min(340, model.panelMaxHeight)
        case .tall: model.panelMaxHeight
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            Capsule()
                .fill(.secondary)
                .frame(width: 36, height: 5)
                .padding(.top, 8)
                .padding(.bottom, 4)

            switch model.panelContent {
            case .home:
                categoryChips
                if model.panelHeight != .chips || model.isEditing {
                    homeList
                }
            case .typing:
                typingList
            case .results:
                resultsList
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .contentShape(.rect)
        .gesture(resizeGesture)
        .glassEffect(.regular, in: .rect(cornerRadius: 28))
        .animation(.spring(duration: 0.3), value: height)
    }

    /// Dragging up or down steps between chips only, short, and tall
    private var resizeGesture: some Gesture {
        DragGesture(minimumDistance: 20).onEnded { drag in
            let steps: [AddSearchModel.PanelHeight] = [.chips, .short, .tall]
            guard let index = steps.firstIndex(of: model.panelHeight) else { return }
            if drag.translation.height < -40 {
                model.panelHeight = steps[min(index + 1, steps.count - 1)]
            } else if drag.translation.height > 40 {
                model.panelHeight = steps[max(index - 1, 0)]
            }
        }
    }

    private var categoryChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            GlassEffectContainer(spacing: 8) {
                HStack(spacing: 8) {
                    ForEach(PlaceCategory.allCases, id: \.self) { category in
                        Button {
                            Task { await model.searchNearby(category.title) }
                        } label: {
                            Label(category.title, systemImage: category.symbolName)
                                .font(.subheadline.weight(.medium))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .glassEffect(.regular.interactive(), in: .capsule)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
    }

    private var homeList: some View {
        List {
            if !recents.places.isEmpty {
                Section {
                    ForEach(recents.places, id: \.self) { recent in
                        Button { open(recent) } label: { recentRow(recent) }
                    }
                    .onDelete { offsets in
                        offsets.map { recents.places[$0] }.forEach(recents.remove)
                    }
                } header: {
                    sectionHeader("Recents") {
                        Button("Clear") { recents.clearPlaces() }
                            .font(.subheadline)
                    }
                }
            }

            let suggestions = model.suggestedPlaces
            if !suggestions.isEmpty {
                Section {
                    ForEach(suggestions) { suggestion in
                        Button { model.select(suggestion.summary.place) } label: {
                            suggestionRow(suggestion)
                        }
                    }
                } header: {
                    sectionHeader("Suggested Places") { EmptyView() }
                }
            }
        }
        .panelListStyle()
    }

    private var typingList: some View {
        List {
            Button {
                Task { await model.searchNearby(model.query) }
            } label: {
                iconRow("magnifyingglass") {
                    Text("\(Text(model.trimmedQuery).bold()) · Search Nearby")
                }
            }

            let matches = context.rankedMatches(for: model.query)
            if !matches.isEmpty {
                Section {
                    ForEach(matches) { summary in
                        Button { model.select(summary.place) } label: { placeRow(summary) }
                    }
                } header: {
                    sectionHeader("Your Places") { EmptyView() }
                }
            }

            if !model.completer.results.isEmpty {
                Section {
                    ForEach(model.completer.results, id: \.self) { completion in
                        Button {
                            Task { await model.select(completion) }
                        } label: {
                            iconRow("mappin.circle.fill") {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(completion.title)
                                    Text(completion.subtitle)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                } header: {
                    sectionHeader("Apple Maps") { EmptyView() }
                }
            }
        }
        .panelListStyle()
    }

    private var resultsList: some View {
        List {
            Section {
                ForEach(model.results ?? []) { place in
                    Button { model.select(place, remember: false) } label: {
                        placeRow(context.summary(for: place))
                    }
                }
            } header: {
                sectionHeader(resultsTitle) {
                    Button("Clear Results", systemImage: "xmark.circle.fill") {
                        model.query = ""
                        model.clearResults()
                    }
                    .labelStyle(.iconOnly)
                    .font(.title3)
                    .foregroundStyle(.secondary)
                }
            }
        }
        .panelListStyle()
    }

    private var resultsTitle: String {
        let count = model.results?.count ?? 0
        guard count > 0 else { return "No results for “\(model.submittedQuery ?? "")”" }
        return "\(count) \(count == 1 ? "place" : "places") for “\(model.submittedQuery ?? "")”"
    }

    private func open(_ recent: RecentPlaceSearch) {
        switch recent {
        case .query(let text): Task { await model.searchNearby(text) }
        case .place(let place): model.select(place.place)
        }
    }

    private func sectionHeader(
        _ title: String,
        @ViewBuilder trailing: () -> some View
    ) -> some View {
        HStack {
            Text(title)
                .font(.headline)
                .foregroundStyle(.primary)
            Spacer()
            trailing()
        }
        .textCase(nil)
    }

    private func iconRow(_ symbol: String, @ViewBuilder content: () -> some View) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.title3)
                .foregroundStyle(.secondary)
                .frame(width: 28)
            content()
            Spacer(minLength: 0)
        }
        .contentShape(.rect)
    }

    @ViewBuilder
    private func recentRow(_ recent: RecentPlaceSearch) -> some View {
        switch recent {
        case .query(let text):
            iconRow("magnifyingglass") { Text(text) }
        case .place(let place):
            iconRow("mappin.circle.fill") {
                VStack(alignment: .leading, spacing: 2) {
                    Text(place.name)
                    if !place.area.isEmpty {
                        Text(place.area)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private func suggestionRow(_ suggestion: PlaceSuggestion) -> some View {
        let summary = suggestion.summary
        // The badge shows the friends' average, so the text says how many went
        let detail: String = if let friendScore = suggestion.friendScore {
            friendScore.count == 1 ? "1 friend went" : "\(friendScore.count) friends went"
        } else if summary.isBookmarked {
            "Want to Try"
        } else {
            summary.category.singularTitle
        }
        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(summary.place.name)
                    .font(.body.bold())
                Text([detail, distance(to: summary.place)].compactMap(\.self).joined(separator: " · "))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            if let friendScore = suggestion.friendScore {
                ScoreBadgeView(
                    score: friendScore.score,
                    bucket: ScoreCurve.bucket(for: friendScore.score)
                )
            }
        }
        .contentShape(.rect)
    }

    /// Name, distance · area, and score
    private func placeRow(_ summary: PlaceSummary) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(summary.place.name)
                    .font(.body.bold())
                Text([distance(to: summary.place), summary.area]
                    .compactMap(\.self)
                    .filter { !$0.isEmpty }
                    .joined(separator: " · "))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            ScoreBadgeView(score: summary.score, bucket: summary.bucket)
        }
        .contentShape(.rect)
    }

    /// "0.4 mi" from you, or nil when your location is unknown
    private func distance(to place: Place) -> String? {
        guard let userLocation else { return nil }
        let meters = userLocation.distance(from: CLLocation(
            latitude: place.coordinate.latitude,
            longitude: place.coordinate.longitude
        ))
        return Measurement(value: meters, unit: UnitLength.meters).formatted(.measurement(
            width: .abbreviated,
            usage: .road,
            // "0.7 mi" and "1,200 ft" rather than "1,232.8 ft"
            numberFormatStyle: .number.precision(.significantDigits(1...2))
        ))
    }
}

private extension View {

    /// A see-through list, so the panel's glass shows behind it
    func panelListStyle() -> some View {
        listStyle(.plain)
            .scrollContentBackground(.hidden)
            .contentMargins(.top, 0, for: .scrollContent)
            .listSectionSpacing(0)
            .buttonStyle(.plain)
            .listRowBackground(Color.clear)
            .environment(\.defaultMinListRowHeight, 52)
    }

}
