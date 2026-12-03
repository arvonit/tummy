//
//  AppContextTests.swift
//  TummyTests
//
//  Created by Arvind on 11/26/26.
//

import Foundation
import Testing
@testable import Tummy

@MainActor
struct AppContextTests {

    let me = TestFixtures.makeUser("me")
    let friend = TestFixtures.makeUser("friend")
    let stranger = TestFixtures.makeUser("stranger")
    let privateFriend = TestFixtures.makeUser("privatefriend", isPrivate: true)
    let privateStranger = TestFixtures.makeUser("privatestranger", isPrivate: true)

    private func makeContext(
        rankings: [Ranking] = [],
        bookmarks: [Bookmark] = []
    ) -> AppContext {
        AppContext(
            rankingStore: SampleRankingStore(rankings: rankings),
            userStore: SampleUserStore(
                currentUserID: me.id,
                users: [me, friend, stranger, privateFriend, privateStranger],
                follows: [
                    TestFixtures.makeFollow(me, friend),
                    TestFixtures.makeFollow(me, privateFriend),
                    TestFixtures.makeFollow(me, privateStranger, status: .pending),
                ],
                activitySeenAt: .now
            ),
            bookmarkStore: SampleBookmarkStore(bookmarks: bookmarks)
        )
    }

    @Test func canSeeRules() {
        let context = makeContext()
        #expect(context.canSee(me.id))
        #expect(context.canSee(friend.id))
        #expect(context.canSee(stranger.id))
        #expect(context.canSee(privateFriend.id))
        #expect(!context.canSee(privateStranger.id))
    }

    @Test func feedHidesPrivateAccountsUntilApproved() {
        let theirs = TestFixtures.makeRanking("a", by: privateStranger)
        let context = makeContext(rankings: [theirs])
        #expect(context.feedItems(showing: [privateStranger.id]).isEmpty)
    }

    @Test func friendScoreAveragesOnlyPeopleYouFollow() throws {
        // Each person's only ranking scores at the top of the like bucket
        let rankings = [friend, privateFriend, stranger].map {
            TestFixtures.makeRanking("a", by: $0)
        }
        let context = makeContext(rankings: rankings)

        let friendScore = try #require(context.friendScore(for: "a"))
        #expect(friendScore.count == 2)
        #expect(context.friendScore(for: "b") == nil)
    }

    @Test func rankingABookmarkedPlaceRemovesTheBookmark() async {
        let context = makeContext(bookmarks: [
            TestFixtures.makeBookmark("a", by: me, daysAgo: 3),
            TestFixtures.makeBookmark("a", by: friend, daysAgo: 3),
        ])

        await context.removeMyBookmark(for: "a")

        #expect(context.myBookmark(for: "a") == nil)
        #expect(context.bookmarkStore.bookmarks.count == 1)
    }

    @Test func blockingHidesPeopleBothWays() async throws {
        let theirs = TestFixtures.makeRanking("a", by: friend)
        let context = makeContext(rankings: [theirs])
        #expect(context.matchingPeople(for: "friend").contains(friend))

        try await context.userStore.block(friend.id)

        #expect(!context.canSee(friend.id))
        #expect(context.feedItems(showing: [friend.id]).isEmpty)
        #expect(!context.matchingPeople(for: "friend").contains(friend))
        #expect(!context.suggestedPeople().contains { $0.user.id == friend.id })
        #expect(context.unblocked([friend.id, stranger.id]) == [stranger])
    }

    @Test func reportedRankingsLeaveTheFeed() async {
        let reported = TestFixtures.makeRanking("a", by: friend)
        let kept = TestFixtures.makeRanking("b", by: friend)
        let context = makeContext(rankings: [reported, kept])

        await context.report(.ranking(reported.id), reason: .spam)

        let ids = context.feedItems(showing: [friend.id]).map(\.restaurant?.mapItemID)
        #expect(ids == ["b"])
        #expect(context.friendRankings(for: "a").isEmpty)
    }

}
