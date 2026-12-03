//
//  RankingStoreTests.swift
//  TummyTests
//
//  Created by Arvind on 11/26/26.
//

import Foundation
import Testing
@testable import Tummy

@MainActor
struct RankingStoreTests {

    let me = UUID()

    private func makeRestaurant(_ name: String) -> Restaurant {
        Restaurant(
            id: UUID(),
            mapItemID: name,
            name: name,
            cuisine: nil,
            neighborhood: "",
            latitude: 0,
            longitude: 0
        )
    }

    /// A store with `names` in my liked restaurants, worst first
    private func makeStore(_ names: [String]) async throws -> SampleRankingStore {
        let store = SampleRankingStore(rankings: [])
        for (position, name) in names.enumerated() {
            try await store.rank(
                makeRestaurant(name),
                category: .restaurant,
                bucket: .like,
                at: position,
                by: me,
                details: RankingDetails()
            )
        }
        return store
    }

    private func namesWorstFirst(_ store: SampleRankingStore, bucket: Bucket = .like) -> [String] {
        store.rankings
            .filter { $0.bucket == bucket }
            .sorted { $0.position < $1.position }
            .map(\.restaurant.name)
    }

    @Test func insertShiftsPlacesAbove() async throws {
        let store = try await makeStore(["A", "B", "C"])

        try await store.rank(
            makeRestaurant("New"),
            category: .restaurant,
            bucket: .like,
            at: 1,
            by: me,
            details: RankingDetails()
        )

        #expect(namesWorstFirst(store) == ["A", "New", "B", "C"])
    }

    @Test func reRankKeepsTheIDAndFirstDate() async throws {
        let store = try await makeStore(["A", "B", "C"])
        let original = store.rankings.first { $0.restaurant.name == "A" }!

        let moved = try await store.rank(
            original.restaurant,
            category: .restaurant,
            bucket: .like,
            at: 2,
            by: me,
            details: RankingDetails(notes: "Even better")
        )

        #expect(moved.id == original.id)
        #expect(moved.rankedAt == original.rankedAt)
        #expect(moved.updatedAt > original.updatedAt)
        #expect(moved.isReRanked)
        #expect(moved.notes == "Even better")
        #expect(namesWorstFirst(store) == ["B", "C", "A"])
    }

    @Test func reRankIntoAnotherBucketClosesTheGap() async throws {
        let store = try await makeStore(["A", "B", "C"])
        let original = store.rankings.first { $0.restaurant.name == "B" }!

        try await store.rank(
            original.restaurant,
            category: .restaurant,
            bucket: .fine,
            at: 0,
            by: me,
            details: RankingDetails()
        )

        #expect(namesWorstFirst(store) == ["A", "C"])
        #expect(store.rankings.filter { $0.bucket == .like }.map(\.position).sorted() == [0, 1])
        #expect(namesWorstFirst(store, bucket: .fine) == ["B"])
    }

    @Test func deleteClosesTheGap() async throws {
        let store = try await makeStore(["A", "B", "C"])
        let removed = store.rankings.first { $0.restaurant.name == "A" }!

        try await store.delete(removed.id)

        #expect(namesWorstFirst(store) == ["B", "C"])
        #expect(store.rankings.map(\.position).sorted() == [0, 1])
        #expect(!store.rankings.contains { $0.id == removed.id })
    }

    @Test func otherUsersListsAreUntouched() async throws {
        let store = try await makeStore(["A"])
        try await store.rank(
            makeRestaurant("A"),
            category: .restaurant,
            bucket: .like,
            at: 0,
            by: UUID(),
            details: RankingDetails()
        )

        #expect(store.rankings.count == 2)
        #expect(store.rankings.allSatisfy { $0.position == 0 })
    }

    @Test func updateDetailsDoesNotMoveTheFeed() async throws {
        let store = try await makeStore(["A"])
        let ranking = store.rankings[0]

        try await store.updateDetails(ranking.id, RankingDetails(notes: "Edited", dishes: ["Soup"]))

        #expect(store.rankings[0].notes == "Edited")
        #expect(store.rankings[0].dishes == ["Soup"])
        #expect(store.rankings[0].updatedAt == ranking.updatedAt)
    }

    @Test func importAddsRankingsAsGiven() async throws {
        let store = SampleRankingStore(rankings: [])
        let imported = (0..<3).map { position in
            Ranking(
                id: UUID(),
                userID: me,
                restaurant: makeRestaurant("\(position)"),
                category: .restaurant,
                bucket: .like,
                position: position,
                rankedAt: .now,
                updatedAt: .now,
                importedAt: .now
            )
        }

        try await store.importRankings(imported)

        #expect(namesWorstFirst(store) == ["0", "1", "2"])
    }

}
