//
//  FeedItemTests.swift
//  TummyTests
//
//  Created by Arvind on 11/26/26.
//

import Foundation
import Testing
@testable import Tummy

struct FeedItemTests {

    let me = User(id: UUID(), name: "Me", handle: "me", memberSince: .now)
    let friend = User(id: UUID(), name: "Friend", handle: "friend", memberSince: .now)
    let stranger = User(id: UUID(), name: "Stranger", handle: "stranger", memberSince: .now)

    @Test func showsOnlyChosenUsersNewestFirst() {
        let items = FeedItem.items(
            rankings: [
                TestFixtures.makeRanking("a", by: me, daysAgo: 3),
                TestFixtures.makeRanking("b", by: friend, daysAgo: 1),
                TestFixtures.makeRanking("c", by: stranger, daysAgo: 0),
            ],
            users: [me, friend, stranger],
            showing: [me.id, friend.id]
        )

        #expect(items.map(\.user.handle) == ["friend", "me"])
    }

    @Test func reRankingMovesTheItemUp() {
        let items = FeedItem.items(
            rankings: [
                TestFixtures.makeRanking("a", by: me, daysAgo: 10, updatedDaysAgo: 1),
                TestFixtures.makeRanking("b", by: me, daysAgo: 5),
            ],
            users: [me],
            showing: [me.id]
        )

        #expect(items.map(\.verb) == ["re-ranked", "ranked"])
        #expect(items.map(\.restaurant?.mapItemID) == ["a", "b"])
    }

    @Test func bookmarksMergeByDate() {
        let items = FeedItem.items(
            rankings: [
                TestFixtures.makeRanking("a", by: me, daysAgo: 5, updatedDaysAgo: 1),
                TestFixtures.makeRanking("b", by: me, daysAgo: 4),
            ],
            bookmarks: [
                TestFixtures.makeBookmark("saved", by: friend, daysAgo: 2),
                TestFixtures.makeBookmark("other", by: stranger, daysAgo: 0),
            ],
            users: [me, friend, stranger],
            showing: [me.id, friend.id]
        )

        #expect(items.map(\.verb) == ["re-ranked", "bookmarked", "ranked"])
    }

    @Test func importsCollapseUntilReRanked() {
        let items = FeedItem.items(
            rankings: [
                TestFixtures.makeRanking("a", by: me, daysAgo: 300, importedDaysAgo: 3),
                TestFixtures.makeRanking("b", by: me, daysAgo: 200, importedDaysAgo: 3),
                TestFixtures.makeRanking(
                    "c", by: me, daysAgo: 100, updatedDaysAgo: 1, importedDaysAgo: 3
                ),
                TestFixtures.makeRanking("d", by: me, daysAgo: 2),
            ],
            users: [me],
            showing: [me.id]
        )

        #expect(items.map(\.verb) == ["re-ranked", "ranked", "imported"])
        guard case .imported(let count, _) = items.last?.kind else {
            Issue.record("Expected the import summary last")
            return
        }
        #expect(count == 3)
    }

}
