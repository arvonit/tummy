//
//  PlaceView.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import MapKit
import SwiftUI

/// The Place screen: a map header, the name and scores, details, quick actions, your visits,
/// and which friends went or want to go
struct PlaceView: View {

    /// What the screen asks its view controller to do
    struct Actions {
        var onRank: (PlaceSummary) -> Void
        var onOpenUser: (User) -> Void
        var onEditVisit: (Visit, ScoredRanking) -> Void
        var onDeleteVisit: (Visit, ScoredRanking) -> Void
        var onRemoveRanking: (ScoredRanking) -> Void
    }

    let place: Place
    let context: AppContext
    let actions: Actions

    /// Apple's full details, for the phone number, website, and directions
    @State private var mapItem: MKMapItem?
    @Environment(\.openURL) private var openURL

    /// Recomputed from the stores, so scores and lists update after ranking or bookmarking
    private var summary: PlaceSummary { context.summary(for: place) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header

                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(summary.place.name)
                                .font(.largeTitle.bold())
                                .fontDesign(.serif)
                            Spacer()
                            Button("Rank", systemImage: "plus.circle") { actions.onRank(summary) }
                                .labelStyle(.iconOnly)
                                .font(.largeTitle)
                                .tint(.primary)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text(summary.kind)
                            Text(summary.areaAndDistance(from: context.locationManager.location))
                                .foregroundStyle(.secondary)
                        }

                        PlaceScoresView(
                            yours: summary.ranking,
                            friends: context.friendScore(for: place.id),
                            community: place.communityScore
                        )

                        quickActions
                    }

                    if let ranking = summary.ranking {
                        yourVisits(ranking)
                    }
                    friendsWhoWent
                    friendsWhoWantToGo
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
        }
        // The map header runs up behind the navigation bar, like Apple Maps
        .ignoresSafeArea(edges: .top)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                BookmarkButton(place: place, context: context)
            }
            if let ranking = summary.ranking {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu("More", systemImage: "ellipsis") {
                        Button("Remove from My Lists", systemImage: "trash", role: .destructive) {
                            actions.onRemoveRanking(ranking)
                        }
                    }
                }
            }
        }
        .task {
            mapItem = try? await context.placeStore.mapItem(for: summary.id)
        }
    }

    private var header: some View {
        Map(
            initialPosition: .region(MKCoordinateRegion(
                center: summary.place.coordinate,
                latitudinalMeters: 600,
                longitudinalMeters: 600
            )),
            interactionModes: []
        ) {
            Marker(
                summary.place.name,
                systemImage: summary.category.symbolName,
                coordinate: summary.place.coordinate
            )
            .tint(summary.bucket.color)
        }
        .mapStyle(.standard(pointsOfInterest: .excludingAll))
        .frame(height: 280)
    }

    /// Call and Website only show when Apple has a phone number or website for the place
    private var quickActions: some View {
        HStack {
            Button("Directions", systemImage: "arrow.triangle.turn.up.right.diamond") {
                mapItem?.openInMaps(launchOptions: [
                    MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDefault,
                ])
            }
            .disabled(mapItem == nil)

            if let phoneNumber = mapItem?.phoneNumber,
               let url = URL(string: "tel:\(phoneNumber.filter { $0.isNumber || $0 == "+" })") {
                Button("Call", systemImage: "phone") { openURL(url) }
            }

            if let website = mapItem?.url {
                Button("Website", systemImage: "globe") { openURL(website) }
            }
        }
        .buttonStyle(.glass)
    }

    private func yourVisits(_ ranking: ScoredRanking) -> some View {
        section("Your Visits") {
            ForEach(context.visits(of: ranking.id)) { visit in
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(visit.date.formatted(date: .long, time: .omitted))
                            .font(.subheadline.bold())
                        Spacer()
                        Menu("More", systemImage: "ellipsis") {
                            Button("Edit Visit", systemImage: "pencil") {
                                actions.onEditVisit(visit, ranking)
                            }
                            Button("Delete Visit", systemImage: "trash", role: .destructive) {
                                actions.onDeleteVisit(visit, ranking)
                            }
                        }
                        .labelStyle(.iconOnly)
                        .tint(.primary)
                    }
                    if !visit.photos.isEmpty {
                        PhotoStripView(photos: visit.photos, side: 96)
                    }
                    if !visit.notes.isEmpty {
                        Text(visit.notes)
                    }
                    if !visit.dishes.isEmpty {
                        Text("\(Text("Dishes:").bold()) \(visit.dishes.joined(separator: ", "))")
                    }
                }
                Divider()
            }
        }
    }

    @ViewBuilder
    private var friendsWhoWent: some View {
        let rankings = context.friendRankings(for: place.id)
        if !rankings.isEmpty {
            section("Friends Who Went") {
                ForEach(rankings) { ranking in
                    if let user = context.userStore.user(ranking.ranking.userID) {
                        Button { actions.onOpenUser(user) } label: {
                            friendRow(user, ranking: ranking)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func friendRow(_ user: User, ranking: ScoredRanking) -> some View {
        HStack(alignment: .top, spacing: 12) {
            AvatarView(user: user, diameter: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(user.name)
                    .font(.body.bold())
                if let notes = context.latestVisit(of: ranking.id)?.notes, !notes.isEmpty {
                    Text(notes)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
            Spacer(minLength: 8)
            ScoreBadgeView(score: ranking.score, bucket: ranking.bucket)
        }
        .contentShape(.rect)
    }

    @ViewBuilder
    private var friendsWhoWantToGo: some View {
        let users = context.friendBookmarks(for: place.id)
            .compactMap { context.userStore.user($0.userID) }
        if !users.isEmpty {
            section("Want to Try") {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(users) { user in
                            Button { actions.onOpenUser(user) } label: {
                                VStack(spacing: 4) {
                                    AvatarView(user: user, diameter: 48)
                                    Text(user.name.split(separator: " ").first ?? "")
                                        .font(.caption)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private func section(
        _ title: String,
        @ViewBuilder content: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.title3.bold())
            content()
        }
    }
}

#Preview {
    NavigationStack {
        PlaceView(
            place: PlaceSummary.samples[2].place,
            context: AppContext(),
            actions: PlaceView.Actions(
                onRank: { _ in },
                onOpenUser: { _ in },
                onEditVisit: { _, _ in },
                onDeleteVisit: { _, _ in },
                onRemoveRanking: { _ in }
            )
        )
    }
}
