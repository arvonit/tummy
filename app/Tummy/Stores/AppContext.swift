//
//  AppContext.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import CoreLocation

/// The stores every screen shares, so a change made in one tab shows up in the others
struct AppContext {
    var rankingStore: RankingStore = SampleRankingStore()
    var userStore: UserStore = SampleUserStore()
    var bookmarkStore: BookmarkStore = SampleBookmarkStore()
    var placeStore: PlaceStore = MapKitPlaceStore()
    var authStore: AuthStore = SampleAuthStore()
    var recentSearchStore: RecentSearchStore = UserDefaultsRecentSearchStore(
        userID: SampleData.users.currentUser.id
    )
    var locationManager = CLLocationManager()

    var currentUserID: User.ID { userStore.currentUserID }

    /// The one privacy rule: you see yourself, public accounts, and private accounts that
    /// approved your follow. The backend enforces the same rule with row-level security.
    func canSee(_ userID: User.ID) -> Bool {
        guard userID != currentUserID else { return true }
        guard let user = userStore.user(userID) else { return false }
        return !user.isPrivate
            || userStore.followStatus(from: currentUserID, to: userID) == .accepted
    }

    /// People you follow (accepted), whose activity fills your Feed and the Place screen
    var followingIDs: Set<User.ID> {
        Set(userStore.following(of: currentUserID))
    }

    /// Your rankings, scored and best first
    var myScoredRankings: [ScoredRanking] {
        scoredRankings(of: currentUserID)
    }

    func scoredRankings(of userID: User.ID) -> [ScoredRanking] {
        ScoreCurve.scored(rankingStore.rankings.filter { $0.userID == userID })
    }

    /// Someone's bookmarks, newest first
    func bookmarks(of userID: User.ID) -> [Bookmark] {
        bookmarkStore.bookmarks
            .filter { $0.userID == userID }
            .sorted { $0.createdAt > $1.createdAt }
    }

    /// Visits and bookmarks by `userIDs` that you're allowed to see, newest first
    func feedItems(showing userIDs: Set<User.ID>) -> [FeedItem] {
        FeedItem.items(
            rankings: rankingStore.rankings,
            visits: rankingStore.visits,
            bookmarks: bookmarkStore.bookmarks,
            users: userStore.users,
            showing: userIDs.filter(canSee)
        )
    }

    var activityItems: (requests: [ActivityItem], activity: [ActivityItem]) {
        ActivityItem.items(
            for: currentUserID,
            follows: userStore.follows,
            rankings: rankingStore.rankings,
            visits: rankingStore.visits,
            bookmarks: bookmarkStore.bookmarks,
            users: userStore.users,
            visible: Set(userStore.users.map(\.id).filter(canSee))
        )
    }

    var hasUnreadActivity: Bool {
        let (requests, activity) = activityItems
        return (requests + activity).contains { $0.date > userStore.activitySeenAt }
    }

    /// A place with your ranking and bookmark of it, if any
    func summary(for place: Place) -> PlaceSummary {
        let mine = myScoredRankings.first { $0.restaurant.mapItemID == place.id }
        let isBookmarked = myBookmark(for: place.id) != nil
        return PlaceSummary(place: place, ranking: mine, isBookmarked: isBookmarked)
    }

    /// The place behind anyone's ranking, with your own ranking of it
    func summary(for ranking: Ranking) -> PlaceSummary {
        summary(for: Place(ranking))
    }

    func summary(for restaurant: Restaurant, category: PlaceCategory) -> PlaceSummary {
        summary(for: Place(restaurant, category: category))
    }

    /// Rankings of the place by people you follow, best first
    func friendRankings(for placeID: Place.ID) -> [ScoredRanking] {
        let friends = followingIDs.filter(canSee)
        return ScoreCurve.scored(rankingStore.rankings)
            .filter { friends.contains($0.ranking.userID) && $0.restaurant.mapItemID == placeID }
            .sorted { $0.score > $1.score }
    }

    /// The average of your friends' scores for the place, or nil when none of them went
    func friendScore(for placeID: Place.ID) -> (score: Double, count: Int)? {
        let scores = friendRankings(for: placeID).map(\.score)
        guard !scores.isEmpty else { return nil }
        return (scores.reduce(0, +) / Double(scores.count), scores.count)
    }

    /// People you follow who want to try the place
    func friendBookmarks(for placeID: Place.ID) -> [Bookmark] {
        let friends = followingIDs.filter(canSee)
        return bookmarkStore.bookmarks.filter {
            friends.contains($0.userID) && $0.restaurant.mapItemID == placeID
        }
    }

    /// Visits to `rankingID`, newest first
    func visits(of rankingID: Ranking.ID) -> [Visit] {
        rankingStore.visits.filter { $0.rankingID == rankingID }.sorted(by: Visit.isOlder).reversed()
    }

    /// The latest visit of someone's ranking
    func latestVisit(of rankingID: Ranking.ID) -> Visit? {
        visits(of: rankingID).first
    }

    func myBookmark(for placeID: Place.ID) -> Bookmark? {
        bookmarkStore.bookmarks.first {
            $0.userID == currentUserID && $0.restaurant.mapItemID == placeID
        }
    }

    /// Saves the place to Want to Try, or removes it if it's already there
    func toggleBookmark(_ summary: PlaceSummary) async {
        do {
            if let bookmark = myBookmark(for: summary.id) {
                try await bookmarkStore.remove(bookmark.id)
            } else {
                try await bookmarkStore.add(
                    restaurant(for: summary.place),
                    category: summary.category,
                    by: currentUserID
                )
            }
        } catch {
            print("Failed to update bookmark: \(error)")
        }
    }

    /// Ranking a place you wanted to try takes it off Want to Try
    func removeMyBookmark(for placeID: Place.ID) async {
        guard let bookmark = myBookmark(for: placeID) else { return }
        try? await bookmarkStore.remove(bookmark.id)
    }

    /// The shared restaurant for a place, reusing one anyone has ranked or bookmarked so they
    /// all point at the same row
    func restaurant(for place: Place) -> Restaurant {
        rankingStore.rankings.first { $0.restaurant.mapItemID == place.id }?.restaurant
            ?? bookmarkStore.bookmarks.first { $0.restaurant.mapItemID == place.id }?.restaurant
            ?? Restaurant(place)
    }
}
