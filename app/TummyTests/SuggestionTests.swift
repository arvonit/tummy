//
//  SuggestionTests.swift
//  TummyTests
//
//  Created by Arvind on 11/27/26.
//

import Foundation
import MapKit
import Testing
@testable import Tummy

@MainActor
struct SuggestionTests {

    let me = TestFixtures.makeUser("me")
    let maya = TestFixtures.makeUser("maya")
    let sam = TestFixtures.makeUser("sam")
    let fan = TestFixtures.makeUser("fan")
    let requester = TestFixtures.makeUser("requester")
    let ben = TestFixtures.makeUser("ben")
    let grace = TestFixtures.makeUser("grace")
    let requested = TestFixtures.makeUser("requested", isPrivate: true)
    let loner = TestFixtures.makeUser("loner")

    let region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 0, longitude: 0),
        span: MKCoordinateSpan(latitudeDelta: 1, longitudeDelta: 1)
    )

    private func makeRecents() -> UserDefaultsRecentSearchStore {
        UserDefaultsRecentSearchStore(
            userID: me.id,
            defaults: UserDefaults(suiteName: "SuggestionTests.\(UUID().uuidString)")!
        )
    }

    private func makeContext(
        users: [User]? = nil,
        follows: [Follow]? = nil,
        rankings: [Ranking] = [],
        bookmarks: [Bookmark] = [],
        recents: RecentSearchStore? = nil
    ) -> AppContext {
        AppContext(
            rankingStore: SampleRankingStore(rankings: rankings),
            userStore: SampleUserStore(
                currentUserID: me.id,
                users: users ?? [me, maya, sam, fan, requester, ben, grace, requested, loner],
                follows: follows ?? [
                    TestFixtures.makeFollow(me, maya),
                    TestFixtures.makeFollow(me, sam),
                    TestFixtures.makeFollow(me, requested, status: .pending),
                    TestFixtures.makeFollow(fan, me),
                    TestFixtures.makeFollow(requester, me, status: .pending),
                    TestFixtures.makeFollow(maya, ben),
                    TestFixtures.makeFollow(sam, ben),
                    TestFixtures.makeFollow(maya, grace),
                    TestFixtures.makeFollow(maya, requested),
                ],
                activitySeenAt: .now
            ),
            bookmarkStore: SampleBookmarkStore(bookmarks: bookmarks),
            recentSearchStore: recents ?? makeRecents()
        )
    }

    @Test func followBacksFirstThenMostMutualFriends() {
        let suggestions = makeContext().suggestedPeople()
        #expect(suggestions.map(\.user.id).prefix(3) == [fan.id, ben.id, grace.id])
        #expect(suggestions[0].reason == "Follows you")
        #expect(suggestions[1].reason == "Followed by Maya and Sam")
        #expect(suggestions[2].reason == "Followed by Maya")
    }

    @Test func leavesOutYouFollowingRequestedAndRequesters() {
        let ids = makeContext().suggestedPeople().map(\.user.id)
        for excluded in [me, maya, sam, requested, requester] {
            #expect(!ids.contains(excluded.id))
        }
    }

    @Test func hiddenPeopleStayHidden() {
        let recents = makeRecents()
        recents.hide(ben.id)
        let ids = makeContext(recents: recents).suggestedPeople().map(\.user.id)
        #expect(!ids.contains(ben.id))
    }

    @Test func topsUpWithMostFollowedPeople() {
        let suggestions = makeContext().suggestedPeople()
        // fan, ben, and grace, then loner tops up toward the minimum
        #expect(suggestions.count == 4)
        #expect(suggestions.last?.user.id == loner.id)
        #expect(suggestions.last?.reason == "Popular on Tummy")
    }

    @Test func followedByReasonCountsOthers() {
        let friends = ["Maya Chen", "Sam Okafor", "Jordan Brooks"].map {
            User(id: UUID(), name: $0, handle: $0, memberSince: .now)
        }
        #expect(AppContext.followedByReason(friends) == "Followed by Maya and 2 others")
    }

    @Test func suggestedPlacesByFriendScoreThenWantToTry() {
        let good = TestFixtures.makeRanking("good", by: maya, bucket: .like)
        let okay = TestFixtures.makeRanking("okay", by: sam, bucket: .fine)
        let mine = TestFixtures.makeRanking("mine", by: me)
        let friendOnMine = TestFixtures.makeRanking("mine", by: maya)
        let saved = TestFixtures.makeBookmark("saved", by: me, daysAgo: 1)
        let context = makeContext(
            rankings: [good, okay, mine, friendOnMine],
            bookmarks: [saved]
        )

        let ids = context.suggestedPlaces(in: region, fallback: []).map(\.id)
        #expect(ids == ["good", "okay", "saved"])
    }

    @Test func suggestedPlacesStayInTheRegionAndUseTheFallback() {
        let farAway = Ranking(
            id: UUID(),
            userID: maya.id,
            restaurant: Restaurant(
                id: UUID(),
                mapItemID: "far",
                name: "far",
                cuisine: nil,
                neighborhood: "",
                latitude: 10,
                longitude: 10
            ),
            category: .restaurant,
            bucket: .like,
            position: 0,
            rankedAt: .now,
            updatedAt: .now
        )
        let near = TestFixtures.makeRanking("near", by: maya)
        let fallback = (0..<6).map {
            Place(TestFixtures.makeRestaurant("apple\($0)"), category: .restaurant)
        }
        let context = makeContext(rankings: [farAway, near])

        let ids = context.suggestedPlaces(in: region, fallback: fallback).map(\.id)
        #expect(ids.first == "near")
        #expect(!ids.contains("far"))
        #expect(ids.count == AppContext.minimumSuggestions)
    }

    @Test func rankedMatchesPutYoursFirst() {
        let mine = TestFixtures.makeRanking("pizza place", by: me)
        let theirs = TestFixtures.makeRanking("pizza place", by: maya)
        let other = TestFixtures.makeRanking("pizza bar", by: sam)
        let context = makeContext(rankings: [theirs, other, mine])

        let matches = context.rankedMatches(for: "pizza")
        #expect(matches.map(\.id) == ["pizza place", "pizza bar"])
        #expect(matches.first?.isRanked == true)
    }

    @Test func matchingPeopleIgnoresAtSign() {
        let matches = makeContext().matchingPeople(for: "@gra")
        #expect(matches.map(\.id) == [grace.id])
        #expect(makeContext().matchingPeople(for: "me").allSatisfy { $0.id != me.id })
    }

}
