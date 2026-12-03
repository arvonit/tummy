//
//  ActivityItemTests.swift
//  TummyTests
//
//  Created by Arvind on 11/26/26.
//

import Foundation
import Testing
@testable import Tummy

struct ActivityItemTests {

    let me = TestFixtures.makeUser("me")
    let friend = TestFixtures.makeUser("friend")
    let hidden = TestFixtures.makeUser("hidden", isPrivate: true)
    let requester = TestFixtures.makeUser("requester")

    private func items(
        follows: [Follow] = [],
        rankings: [Ranking] = [],
        bookmarks: [Bookmark] = []
    ) -> (requests: [ActivityItem], activity: [ActivityItem]) {
        ActivityItem.items(
            for: me.id,
            follows: follows,
            rankings: rankings,
            bookmarks: bookmarks,
            users: [me, friend, hidden, requester],
            visible: [me.id, friend.id, requester.id]
        )
    }

    @Test func followsBecomeRequestsAndActivity() {
        let result = items(follows: [
            TestFixtures.makeFollow(requester, me, status: .pending, daysAgo: 1),
            TestFixtures.makeFollow(friend, me, daysAgo: 3),
            TestFixtures.makeFollow(me, hidden, daysAgo: 5, acceptedDaysAgo: 2),
        ])

        #expect(result.requests.map(\.kind) == [.followRequest])
        #expect(result.activity.map(\.kind) == [.acceptedRequest, .newFollower])
    }

    @Test func rankingAfterYoursCountsButBeforeDoesNot() {
        let mine = TestFixtures.makeRanking("a", by: me, daysAgo: 10)
        let theirsLater = TestFixtures.makeRanking("a", by: friend, daysAgo: 2)
        let mineToo = TestFixtures.makeRanking("b", by: me, daysAgo: 2)
        let theirsEarlier = TestFixtures.makeRanking("b", by: friend, daysAgo: 10)

        let result = items(
            rankings: [mine, theirsLater, mineToo, theirsEarlier]
        )

        #expect(result.activity.count == 1)
        #expect(result.activity.first?.restaurant?.mapItemID == "a")
    }

    @Test func bookmarkItemsInBothDirections() {
        let mine = TestFixtures.makeRanking("ranked", by: me, daysAgo: 10)
        let theirs = TestFixtures.makeRanking("saved", by: friend, daysAgo: 1)

        let result = items(
            rankings: [mine, theirs],
            bookmarks: [
                TestFixtures.makeBookmark("saved", by: me, daysAgo: 5),
                TestFixtures.makeBookmark("ranked", by: friend, daysAgo: 3),
            ]
        )

        #expect(result.activity.map(\.id).count == 2)
        guard case .rankedYourBookmark = result.activity[0].kind,
              case .bookmarkedYourPlace = result.activity[1].kind else {
            Issue.record("Expected newest first: ranked your bookmark, then bookmarked your place")
            return
        }
    }

    @Test func reRanksAndImportsDontCount() {
        let mine = TestFixtures.makeRanking("a", by: me, daysAgo: 10)
        let reRanked = TestFixtures.makeRanking("a", by: friend, daysAgo: 20, updatedDaysAgo: 1)
        let imported = TestFixtures.makeRanking("b", by: friend, daysAgo: 1, importedDaysAgo: 1)

        let result = items(
            rankings: [mine, reRanked, imported],
            bookmarks: [TestFixtures.makeBookmark("b", by: me, daysAgo: 5)]
        )

        #expect(result.activity.isEmpty)
    }

    @Test func leavesOutYourselfAndPeopleYouCantSee() {
        let mine = TestFixtures.makeRanking("a", by: me, daysAgo: 10)
        let hiddens = TestFixtures.makeRanking("a", by: hidden, daysAgo: 1)

        let result = items(
            rankings: [mine, hiddens],
            bookmarks: [
                TestFixtures.makeBookmark("a", by: me, daysAgo: 1),
                TestFixtures.makeBookmark("a", by: hidden, daysAgo: 1),
            ]
        )

        #expect(result.activity.isEmpty)
    }

}
