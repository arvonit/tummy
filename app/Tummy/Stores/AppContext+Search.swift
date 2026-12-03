//
//  AppContext+Search.swift
//  Tummy
//
//  Created by Arvind on 11/27/26.
//

import CoreLocation
import MapKit

/// Someone to follow from Suggested for You, with why they're suggested
struct PersonSuggestion: Identifiable {
    let user: User
    /// "Follows you" or "Followed by Maya and 2 others"
    let reason: String

    var id: User.ID { user.id }
}

/// A place for Suggested Places, with your friends' average score when they've been
struct PlaceSuggestion: Identifiable {
    let summary: PlaceSummary
    let friendScore: (score: Double, count: Int)?

    var id: Place.ID { summary.id }
}

extension AppContext {

    /// Sections are topped up to this many with fallbacks, so a new user isn't shown empty ones
    static let minimumSuggestions = 5

    /// People who follow you that you don't follow back, then people your friends follow (most
    /// mutual friends first), then the most-followed people. Leaves out you, anyone you follow
    /// or requested, anyone waiting on your approval (they're in the inbox), and anyone you hid.
    func suggestedPeople(limit: Int = 10) -> [PersonSuggestion] {
        let me = currentUserID
        let hidden = recentSearchStore.hiddenSuggestions
        let requesters = Set(userStore.pendingRequests(to: me))
        var seen: Set<User.ID> = Set(userStore.users.map(\.id).filter {
            $0 == me || hidden.contains($0) || requesters.contains($0) || isBlocked($0)
                || userStore.followStatus(from: me, to: $0) != nil
        })
        var suggestions: [PersonSuggestion] = []

        func add(_ id: User.ID, reason: String) {
            guard seen.insert(id).inserted, let user = userStore.user(id) else { return }
            suggestions.append(PersonSuggestion(user: user, reason: reason))
        }

        for id in userStore.followers(of: me) {
            add(id, reason: "Follows you")
        }

        // Friends sorted by name, so the one named in each reason doesn't change between runs
        let friends = followingIDs.compactMap(userStore.user).sorted { $0.name < $1.name }
        var mutuals: [User.ID: [User]] = [:]
        for friend in friends {
            for id in userStore.following(of: friend.id) where !seen.contains(id) {
                mutuals[id, default: []].append(friend)
            }
        }
        let friendsOfFriends = mutuals.sorted {
            ($0.value.count, userStore.user($1.key)?.name ?? "")
                > ($1.value.count, userStore.user($0.key)?.name ?? "")
        }
        for (id, friends) in friendsOfFriends {
            add(id, reason: Self.followedByReason(friends))
        }

        if suggestions.count < Self.minimumSuggestions {
            let popular = userStore.users.sorted {
                userStore.followers(of: $0.id).count > userStore.followers(of: $1.id).count
            }
            for user in popular where suggestions.count < Self.minimumSuggestions {
                add(user.id, reason: "Popular on Tummy")
            }
        }
        return Array(suggestions.prefix(limit))
    }

    /// "Followed by Maya", "Followed by Maya and Sam", or "Followed by Maya and 2 others"
    static func followedByReason(_ friends: [User]) -> String {
        let names = friends.map { $0.name.split(separator: " ").first.map(String.init) ?? $0.name }
        switch names.count {
        case 0: return ""
        case 1: return "Followed by \(names[0])"
        case 2: return "Followed by \(names[0]) and \(names[1])"
        default: return "Followed by \(names[0]) and \(names.count - 1) others"
        }
    }

    /// Places in `region` you haven't ranked: your friends' best first, then your Want to Try
    /// (nearest first), up to `limit`. Apple's nearby places fill in when there are fewer than
    /// `minimumSuggestions`.
    func suggestedPlaces(
        in region: MKCoordinateRegion,
        fallback: [Place],
        limit: Int = 10
    ) -> [PlaceSuggestion] {
        let myPlaceIDs = Set(myScoredRankings.map(\.restaurant.mapItemID))
        var seen = myPlaceIDs
        let friends = followingIDs.filter(canSee)
        let center = CLLocation(latitude: region.center.latitude, longitude: region.center.longitude)

        func distance(_ place: Place) -> CLLocationDistance {
            center.distance(from: CLLocation(
                latitude: place.coordinate.latitude,
                longitude: place.coordinate.longitude
            ))
        }

        let friendPlaces = rankingStore.rankings
            .filter { friends.contains($0.userID) && region.contains($0.restaurant.coordinate) }
            .map(Place.init)
            .filter { seen.insert($0.id).inserted }
            .compactMap { place in
                friendScore(for: place.id).map { PlaceSuggestion(
                    summary: summary(for: place),
                    friendScore: $0
                ) }
            }
            .sorted { $0.friendScore!.score > $1.friendScore!.score }

        let wantToTry = bookmarks(of: currentUserID)
            .map { Place($0.restaurant, category: $0.category) }
            .filter { region.contains($0.coordinate) && seen.insert($0.id).inserted }
            .sorted { distance($0) < distance($1) }
            .map { PlaceSuggestion(summary: summary(for: $0), friendScore: nil) }

        var suggestions = Array((friendPlaces + wantToTry).prefix(limit))
        let nearby = fallback
            .filter { !seen.contains($0.id) }
            .sorted { distance($0) < distance($1) }
        for place in nearby where suggestions.count < Self.minimumSuggestions {
            suggestions.append(PlaceSuggestion(summary: summary(for: place), friendScore: nil))
        }
        return suggestions
    }

    /// Places you or people you follow ranked whose names match, yours first, each once
    func rankedMatches(for query: String, limit: Int = 5) -> [PlaceSummary] {
        let text = query.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return [] }
        let me = currentUserID
        let people = followingIDs.filter(canSee).union([me])
        var seen: Set<Place.ID> = []
        return rankingStore.rankings
            .filter { people.contains($0.userID) && $0.restaurant.name.localizedStandardContains(text) }
            // Your own rankings first, so each place shows once with your score if you've been
            .sorted { $0.userID == me && $1.userID != me }
            .filter { seen.insert($0.restaurant.mapItemID).inserted }
            .prefix(limit)
            .map { summary(for: $0) }
    }

    /// Everyone but you whose name or @handle matches, leaving out blocks. A leading @ is
    /// ignored.
    func matchingPeople(for query: String) -> [User] {
        let text = query.trimmingCharacters(in: .whitespaces).trimmingPrefix("@")
        guard !text.isEmpty else { return [] }
        return userStore.users.filter {
            $0.id != currentUserID && !isBlocked($0.id)
                && ($0.name.localizedStandardContains(text)
                    || $0.handle.localizedStandardContains(text))
        }
    }

    /// Recents and hidden suggestions are forgotten along with the account
    func signOut() async throws {
        recentSearchStore.clearAll()
        try await authStore.signOut()
    }

    func deleteAccount() async throws {
        recentSearchStore.clearAll()
        try await authStore.deleteAccount()
    }

}

extension MKCoordinateRegion {

    func contains(_ coordinate: CLLocationCoordinate2D) -> Bool {
        abs(coordinate.latitude - center.latitude) <= span.latitudeDelta / 2
            && abs(coordinate.longitude - center.longitude) <= span.longitudeDelta / 2
    }

}
