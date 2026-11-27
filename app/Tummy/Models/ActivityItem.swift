//
//  ActivityItem.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import Foundation

/// Something in the activity inbox. Like feed items, these are built from follows, rankings, and
/// bookmarks rather than stored.
nonisolated struct ActivityItem: Identifiable, Hashable {

    enum Kind: Hashable {
        case followRequest
        case newFollower
        case acceptedRequest
        case rankedYourPlace(theirs: ScoredRanking, yours: ScoredRanking)
        case rankedYourBookmark(ScoredRanking)
        case bookmarkedYourPlace(Bookmark)
    }

    let user: User
    let kind: Kind
    let date: Date

    var id: String {
        switch kind {
        case .followRequest: "request-\(user.id)"
        case .newFollower: "follower-\(user.id)"
        case .acceptedRequest: "accepted-\(user.id)"
        case .rankedYourPlace(let theirs, _): "ranked-\(theirs.id)"
        case .rankedYourBookmark(let theirs): "ranked-bookmark-\(theirs.id)"
        case .bookmarkedYourPlace(let bookmark): "bookmark-\(bookmark.id)"
        }
    }

    /// The place the item is about, if any
    var restaurant: Restaurant? {
        switch kind {
        case .followRequest, .newFollower, .acceptedRequest: nil
        case .rankedYourPlace(let theirs, _): theirs.restaurant
        case .rankedYourBookmark(let theirs): theirs.restaurant
        case .bookmarkedYourPlace(let bookmark): bookmark.restaurant
        }
    }

    var category: PlaceCategory? {
        switch kind {
        case .followRequest, .newFollower, .acceptedRequest: nil
        case .rankedYourPlace(let theirs, _): theirs.category
        case .rankedYourBookmark(let theirs): theirs.category
        case .bookmarkedYourPlace(let bookmark): bookmark.category
        }
    }

    /// Pending follow requests to `me`, and everything else about `me`, both newest first.
    /// Places only count from people in `visible`, and only when they ranked a place after you
    /// ranked or bookmarked it.
    static func items(
        for me: User.ID,
        follows: [Follow],
        rankings: [Ranking],
        visits: [Visit],
        bookmarks: [Bookmark],
        users: [User],
        visible: Set<User.ID>
    ) -> (requests: [ActivityItem], activity: [ActivityItem]) {
        let usersByID = Dictionary(uniqueKeysWithValues: users.map { ($0.id, $0) })
        var requests: [ActivityItem] = []
        var activity: [ActivityItem] = []

        for follow in follows {
            if follow.followeeID == me, let follower = usersByID[follow.followerID] {
                switch follow.status {
                case .pending:
                    requests.append(ActivityItem(
                        user: follower, kind: .followRequest, date: follow.createdAt
                    ))
                case .accepted:
                    activity.append(ActivityItem(
                        user: follower,
                        kind: .newFollower,
                        date: follow.acceptedAt ?? follow.createdAt
                    ))
                }
            }
            // A follow only has an acceptance date if it started as a request
            if follow.followerID == me, let acceptedAt = follow.acceptedAt,
               let followee = usersByID[follow.followeeID] {
                activity.append(ActivityItem(
                    user: followee, kind: .acceptedRequest, date: acceptedAt
                ))
            }
        }

        let scored = ScoreCurve.scored(rankings)
        let firstVisitDates = Dictionary(
            visits.filter { Visit.firstVisitIDs(visits).contains($0.id) }
                .map { ($0.rankingID, $0.date) },
            uniquingKeysWith: min
        )
        let myRankings = Dictionary(
            scored.filter { $0.ranking.userID == me }.map { ($0.restaurant.mapItemID, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        let myBookmarks = Dictionary(
            bookmarks.filter { $0.userID == me }.map { ($0.restaurant.mapItemID, $0) },
            uniquingKeysWith: { first, _ in first }
        )

        for theirs in scored {
            let userID = theirs.ranking.userID
            guard userID != me, visible.contains(userID), let user = usersByID[userID],
                  let rankedOn = firstVisitDates[theirs.id] else { continue }
            let placeID = theirs.restaurant.mapItemID

            if let yours = myRankings[placeID], let yoursOn = firstVisitDates[yours.id],
               rankedOn > yoursOn {
                activity.append(ActivityItem(
                    user: user, kind: .rankedYourPlace(theirs: theirs, yours: yours), date: rankedOn
                ))
            } else if let bookmark = myBookmarks[placeID], rankedOn > bookmark.createdAt {
                activity.append(ActivityItem(
                    user: user, kind: .rankedYourBookmark(theirs), date: rankedOn
                ))
            }
        }

        for bookmark in bookmarks {
            guard bookmark.userID != me, visible.contains(bookmark.userID),
                  myRankings[bookmark.restaurant.mapItemID] != nil,
                  let user = usersByID[bookmark.userID] else { continue }
            activity.append(ActivityItem(
                user: user, kind: .bookmarkedYourPlace(bookmark), date: bookmark.createdAt
            ))
        }

        return (requests.sorted { $0.date > $1.date }, activity.sorted { $0.date > $1.date })
    }

}
