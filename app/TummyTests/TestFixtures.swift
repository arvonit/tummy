//
//  TestFixtures.swift
//  TummyTests
//
//  Created by Arvind on 11/26/26.
//

import Foundation
@testable import Tummy

/// Small builders shared by the social tests
nonisolated enum TestFixtures {

    static func makeUser(_ handle: String, isPrivate: Bool = false) -> User {
        User(
            id: UUID(),
            name: handle.capitalized,
            handle: handle,
            memberSince: .now,
            isPrivate: isPrivate
        )
    }

    static func makeRestaurant(_ mapItemID: String) -> Restaurant {
        Restaurant(
            id: UUID(),
            mapItemID: mapItemID,
            name: mapItemID,
            cuisine: nil,
            neighborhood: "",
            latitude: 0,
            longitude: 0
        )
    }

    static func makeRanking(
        _ mapItemID: String,
        by user: User,
        bucket: Bucket = .like,
        position: Int = 0
    ) -> Ranking {
        Ranking(
            id: UUID(),
            userID: user.id,
            restaurant: makeRestaurant(mapItemID),
            category: .restaurant,
            bucket: bucket,
            position: position
        )
    }

    static func daysAgo(_ days: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: -days, to: .now)!
    }

    static func makeVisit(_ ranking: Ranking, daysAgo days: Int) -> Visit {
        let date = daysAgo(days)
        return Visit(id: UUID(), rankingID: ranking.id, date: date, createdAt: date)
    }

    static func makeBookmark(_ mapItemID: String, by user: User, daysAgo days: Int) -> Bookmark {
        Bookmark(
            id: UUID(),
            userID: user.id,
            restaurant: makeRestaurant(mapItemID),
            category: .restaurant,
            createdAt: daysAgo(days)
        )
    }

    static func makeFollow(
        _ follower: User,
        _ followee: User,
        status: FollowStatus = .accepted,
        daysAgo days: Int = 10,
        acceptedDaysAgo: Int? = nil
    ) -> Follow {
        Follow(
            followerID: follower.id,
            followeeID: followee.id,
            status: status,
            createdAt: daysAgo(days),
            acceptedAt: acceptedDaysAgo.map(daysAgo)
        )
    }

}
