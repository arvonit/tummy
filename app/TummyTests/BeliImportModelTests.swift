//
//  BeliImportModelTests.swift
//  TummyTests
//
//  Created by Arvind on 11/27/26.
//

import Foundation
import Testing
@testable import Tummy

@MainActor
struct BeliImportModelTests {

    let me = UUID()
    let now = Date.now

    private func match(
        _ name: String,
        line: Int,
        category: PlaceCategory = .restaurant,
        score: Double,
        date: Date? = nil
    ) -> (row: BeliRow, place: Place) {
        let row = BeliRow(
            id: line,
            name: name,
            address: "",
            categoryText: category.rawValue,
            category: category,
            score: score,
            notes: "Notes for \(name)",
            date: date
        )
        return (row, Place(TestFixtures.makeRestaurant(name), category: category))
    }

    private func makeRankings(_ matches: [(row: BeliRow, place: Place)]) -> [Ranking] {
        BeliImportModel.makeRankings(from: matches, by: me, restaurant: Restaurant.init, now: now)
    }

    /// Names in one list, best first
    private func bestFirst(_ rankings: [Ranking], bucket: Bucket) -> [String] {
        rankings.filter { $0.bucket == bucket }
            .sorted { $0.position > $1.position }
            .map(\.restaurant.name)
    }

    @Test func ordersEachListByScoreWithTiesInFileOrder() {
        let rankings = makeRankings([
            match("Okay", line: 2, score: 7.0),
            match("Best", line: 3, score: 9.5),
            match("Tie A", line: 4, score: 8.0),
            match("Tie B", line: 5, score: 8.0),
            match("Meh", line: 6, score: 5.0),
        ])

        #expect(bestFirst(rankings, bucket: .like) == ["Best", "Tie A", "Tie B", "Okay"])
        #expect(bestFirst(rankings, bucket: .fine) == ["Meh"])
        #expect(rankings.filter { $0.bucket == .like }.map(\.position).sorted() == [0, 1, 2, 3])
    }

    @Test func categoriesAreSeparateLists() {
        let rankings = makeRankings([
            match("Bar", line: 2, category: .bar, score: 9),
            match("Restaurant", line: 3, score: 8),
        ])

        #expect(rankings.allSatisfy { $0.position == 0 })
    }

    @Test func datesNotesAndImportMarker() {
        let then = TestFixtures.daysAgo(400)
        let rankings = makeRankings([
            match("Dated", line: 2, score: 9, date: then),
            match("Undated", line: 3, score: 8),
        ])
        let dated = rankings.first { $0.restaurant.name == "Dated" }!
        let undated = rankings.first { $0.restaurant.name == "Undated" }!

        #expect(dated.rankedAt == then)
        #expect(undated.rankedAt == now)
        #expect(rankings.allSatisfy { $0.importedAt == now && $0.updatedAt == now })
        #expect(dated.notes == "Notes for Dated")
        #expect(!dated.isInFeed)
    }

    @Test func duplicatePlacesKeepTheFirstRow() {
        let first = match("Same", line: 2, score: 9)
        var second = match("Same", line: 3, score: 4)
        second.place = first.place

        #expect(makeRankings([first, second]).count == 1)
    }

    @Test func namesMatchLoosely() {
        #expect(BeliImportModel.namesMatch("The Odeon", "Odeon"))
        #expect(BeliImportModel.namesMatch("Katz's Delicatessen", "Katz's Deli"))
        #expect(!BeliImportModel.namesMatch("Lucali", "Via Carota"))
    }

}
