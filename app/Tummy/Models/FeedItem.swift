//
//  FeedItem.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import Foundation

/// A ranking, bookmark, or Beli import as the Feed and Profile show it. Feed items aren't stored:
/// they're built from rankings and bookmarks, so scores are always current.
nonisolated struct FeedItem: Identifiable, Hashable {

    enum Kind: Hashable {
        case ranking(ScoredRanking)
        case bookmark(Bookmark)
        case imported(count: Int, date: Date)
    }

    let user: User
    let kind: Kind

    var id: String {
        switch kind {
        case .ranking(let ranking): "ranking-\(ranking.id)"
        case .bookmark(let bookmark): "bookmark-\(bookmark.id)"
        case .imported: "import-\(user.id)"
        }
    }

    var restaurant: Restaurant? {
        switch kind {
        case .ranking(let ranking): ranking.restaurant
        case .bookmark(let bookmark): bookmark.restaurant
        case .imported: nil
        }
    }

    var category: PlaceCategory? {
        switch kind {
        case .ranking(let ranking): ranking.category
        case .bookmark(let bookmark): bookmark.category
        case .imported: nil
        }
    }

    var verb: String {
        switch kind {
        case .ranking(let ranking): ranking.ranking.isReRanked ? "re-ranked" : "ranked"
        case .bookmark: "bookmarked"
        case .imported: "imported"
        }
    }

    /// When it happened: the latest ranking, when the bookmark was saved, or the import
    var date: Date {
        switch kind {
        case .ranking(let ranking): ranking.ranking.updatedAt
        case .bookmark(let bookmark): bookmark.createdAt
        case .imported(_, let date): date
        }
    }

    /// Rankings, bookmarks, and imports by `userIDs`, newest first. Imported rankings collapse
    /// into one item per person until they're re-ranked.
    static func items(
        rankings: [Ranking],
        bookmarks: [Bookmark] = [],
        users: [User],
        showing userIDs: Set<User.ID>
    ) -> [FeedItem] {
        let usersByID = Dictionary(uniqueKeysWithValues: users.map { ($0.id, $0) })
        let scored = ScoreCurve.scored(rankings).filter { userIDs.contains($0.ranking.userID) }

        let rankingItems = scored.compactMap { ranking -> FeedItem? in
            guard ranking.ranking.isInFeed,
                  let user = usersByID[ranking.ranking.userID] else { return nil }
            return FeedItem(user: user, kind: .ranking(ranking))
        }
        let importItems = Dictionary(
            grouping: scored.filter { $0.ranking.importedAt != nil },
            by: \.ranking.userID
        ).compactMap { userID, imported -> FeedItem? in
            guard let user = usersByID[userID],
                  let date = imported.compactMap(\.ranking.importedAt).max() else { return nil }
            return FeedItem(user: user, kind: .imported(count: imported.count, date: date))
        }
        let bookmarkItems = bookmarks.compactMap { bookmark -> FeedItem? in
            guard userIDs.contains(bookmark.userID),
                  let user = usersByID[bookmark.userID] else { return nil }
            return FeedItem(user: user, kind: .bookmark(bookmark))
        }

        return (rankingItems + importItems + bookmarkItems).sorted { $0.date > $1.date }
    }

}

extension FeedItem {
    /// The place the item is about. An import summary has none.
    var place: Place? {
        guard let restaurant, let category else { return nil }
        return Place(restaurant, category: category)
    }
}
