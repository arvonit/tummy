//
//  SearchSheetView.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import MapKit
import SwiftUI

/// The search sheet: places you and friends ranked, people, then Apple's suggestions (or the
/// last search's results), updating as you type
struct SearchSheetView: View {
    let context: AppContext
    @Bindable var completer: SearchCompleter
    @Binding var query: String
    /// Results of the submitted search, shown in place of Apple's suggestions until the query
    /// changes
    let results: [Place]?
    let submittedQuery: String?
    let onSelectPlace: (Place) -> Void
    let onSelectCompletion: (MKLocalSearchCompletion) -> Void
    let onSubmit: () -> Void
    let onOpenUser: (User) -> Void
    let onShowAllPeople: ([User]) -> Void

    @FocusState private var isFieldFocused: Bool

    private var trimmedQuery: String { query.trimmingCharacters(in: .whitespaces) }
    private var showsResults: Bool { results != nil && trimmedQuery == submittedQuery }

    var body: some View {
        NavigationStack {
            List {
                if showsResults, let results {
                    Section("Results") {
                        ForEach(results) { place in
                            Button { onSelectPlace(place) } label: {
                                placeRow(context.summary(for: place))
                            }
                        }
                    }
                } else {
                    yourPlaces
                    people
                    suggestions
                }
            }
            .listStyle(.plain)
            .buttonStyle(.plain)
            .safeAreaInset(edge: .top) { searchField }
            .toolbarVisibility(.hidden, for: .navigationBar)
        }
        .onAppear { isFieldFocused = !showsResults }
    }

    private var searchField: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField("Search places and people", text: $query)
                .focused($isFieldFocused)
                .submitLabel(.search)
                .onSubmit(onSubmit)
                .autocorrectionDisabled()
            if !query.isEmpty {
                Button("Clear", systemImage: "xmark.circle.fill") { query = "" }
                    .labelStyle(.iconOnly)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 48)
        .glassEffect(.regular.interactive(), in: .capsule)
        .padding()
    }

    /// Places you or people you follow ranked whose names match, yours first
    @ViewBuilder
    private var yourPlaces: some View {
        let places = matchingRankedPlaces
        if !places.isEmpty {
            Section("Your Places") {
                ForEach(places) { summary in
                    Button { onSelectPlace(summary.place) } label: { placeRow(summary) }
                }
            }
        }
    }

    private var matchingRankedPlaces: [PlaceSummary] {
        context.rankedMatches(for: trimmedQuery)
    }

    @ViewBuilder
    private var people: some View {
        let matches = matchingPeople
        if !matches.isEmpty {
            Section("People") {
                ForEach(matches.prefix(3)) { user in
                    Button { onOpenUser(user) } label: {
                        PersonCellView(user: user, context: context)
                            .contentShape(.rect)
                    }
                }
                if matches.count > 3 {
                    Button("Show All \(matches.count)") { onShowAllPeople(matches) }
                        .foregroundStyle(.tint)
                }
            }
        }
    }

    private var matchingPeople: [User] {
        context.matchingPeople(for: trimmedQuery)
    }

    @ViewBuilder
    private var suggestions: some View {
        if !completer.results.isEmpty {
            Section("Apple Maps") {
                ForEach(completer.results, id: \.self) { completion in
                    Button { onSelectCompletion(completion) } label: {
                        HStack(spacing: 12) {
                            Image(systemName: completion.subtitle.isEmpty
                                ? "magnifyingglass" : "mappin.circle.fill")
                                .foregroundStyle(.secondary)
                                .font(.title3)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(completion.title)
                                if !completion.subtitle.isEmpty {
                                    Text(completion.subtitle)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                        }
                        .contentShape(.rect)
                    }
                }
            }
        }
    }

    private func placeRow(_ summary: PlaceSummary) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(summary.place.name)
                    .font(.body.bold())
                Text("\(Image(systemName: summary.category.symbolName)) · \(summary.area)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            BookmarkButton(place: summary.place, context: context)
                .font(.title3)
            ScoreBadgeView(score: summary.score, bucket: summary.bucket)
        }
        .contentShape(.rect)
    }
}
