//
//  BookmarkStore.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import Foundation
import Observation

/// Where screens get everyone's want-to-try places from
protocol BookmarkStore: AnyObject, Observable {
    var bookmarks: [Bookmark] { get }

    func add(_ restaurant: Restaurant, category: PlaceCategory, by userID: User.ID) async throws
    func remove(_ id: Bookmark.ID) async throws
}

/// Keeps bookmarks in memory, seeded from the bundled sample data
@Observable
class SampleBookmarkStore: BookmarkStore {
    private(set) var bookmarks: [Bookmark]

    init(bookmarks: [Bookmark] = SampleData.bookmarks) {
        self.bookmarks = bookmarks
    }

    func add(_ restaurant: Restaurant, category: PlaceCategory, by userID: User.ID) async throws {
        let isSaved = bookmarks.contains {
            $0.userID == userID && $0.restaurant.mapItemID == restaurant.mapItemID
        }
        guard !isSaved else { return }
        bookmarks.append(Bookmark(
            id: UUID(),
            userID: userID,
            restaurant: restaurant,
            category: category,
            createdAt: .now
        ))
    }

    func remove(_ id: Bookmark.ID) async throws {
        bookmarks.removeAll { $0.id == id }
    }
}
