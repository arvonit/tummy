//
//  FeedItem.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import Foundation

/// A visit or bookmark as the Feed and Profile show it. Feed items aren't stored: they're built
/// from visits and bookmarks, so scores are always current.
nonisolated struct FeedItem: Identifiable, Hashable {

    enum Kind: Hashable {
        case visit(ScoredRanking, Visit, isFirst: Bool)
        case bookmark(Bookmark)
    }

    let user: User
    let kind: Kind

    var id: UUID {
        switch kind {
        case .visit(_, let visit, _): visit.id
        case .bookmark(let bookmark): bookmark.id
        }
    }

    var restaurant: Restaurant {
        switch kind {
        case .visit(let ranking, _, _): ranking.restaurant
        case .bookmark(let bookmark): bookmark.restaurant
        }
    }

    var category: PlaceCategory {
        switch kind {
        case .visit(let ranking, _, _): ranking.category
        case .bookmark(let bookmark): bookmark.category
        }
    }

    var verb: String {
        switch kind {
        case .visit(_, _, let isFirst): isFirst ? "ranked" : "revisited"
        case .bookmark: "bookmarked"
        }
    }

    /// When it happened, for ordering: the visit's day or when the bookmark was saved
    var sortKey: (Date, Date) {
        switch kind {
        case .visit(_, let visit, _): (visit.date, visit.createdAt)
        case .bookmark(let bookmark): (bookmark.createdAt, bookmark.createdAt)
        }
    }

    /// Visits and bookmarks by `userIDs`, newest first
    static func items(
        rankings: [Ranking],
        visits: [Visit],
        bookmarks: [Bookmark] = [],
        users: [User],
        showing userIDs: Set<User.ID>
    ) -> [FeedItem] {
        let usersByID = Dictionary(uniqueKeysWithValues: users.map { ($0.id, $0) })
        let rankingsByID = Dictionary(
            uniqueKeysWithValues: ScoreCurve.scored(rankings).map { ($0.id, $0) }
        )
        let firstVisitIDs = Visit.firstVisitIDs(visits)

        let visitItems = visits.compactMap { visit -> FeedItem? in
            guard let ranking = rankingsByID[visit.rankingID],
                  userIDs.contains(ranking.ranking.userID),
                  let user = usersByID[ranking.ranking.userID] else { return nil }
            let isFirst = firstVisitIDs.contains(visit.id)
            return FeedItem(user: user, kind: .visit(ranking, visit, isFirst: isFirst))
        }
        let bookmarkItems = bookmarks.compactMap { bookmark -> FeedItem? in
            guard userIDs.contains(bookmark.userID),
                  let user = usersByID[bookmark.userID] else { return nil }
            return FeedItem(user: user, kind: .bookmark(bookmark))
        }

        return (visitItems + bookmarkItems).sorted { $0.sortKey > $1.sortKey }
    }

}
