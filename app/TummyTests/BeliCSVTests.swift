//
//  BeliCSVTests.swift
//  TummyTests
//
//  Created by Arvind on 11/27/26.
//

import Foundation
import Testing
@testable import Tummy

struct BeliCSVTests {

    @Test func parsesQuotesCommasAndLineBreaks() throws {
        let csv = [
            "Name,Address,Category,Score,Notes,Date",
            #""Katz's, the deli","205 E Houston St, New York",Restaurants,9.1,"Get the ""pastrami""",2024-05-31"#,
            "Lucali,\"575 Henry St\nBrooklyn\",restaurant,8.4,,5/31/2024",
        ].joined(separator: "\r\n")
        let rows = try BeliCSV.parse(csv)

        #expect(rows.count == 2)
        #expect(rows[0].name == "Katz's, the deli")
        #expect(rows[0].address == "205 E Houston St, New York")
        #expect(rows[0].notes == "Get the \"pastrami\"")
        #expect(rows[0].category == .restaurant)
        #expect(rows[0].score == 9.1)
        #expect(rows[0].date != nil)
        #expect(rows[1].address == "575 Henry St\nBrooklyn")
        #expect(rows[1].date == rows[0].date)
        #expect(rows.map(\.id) == [2, 3])
    }

    @Test func acceptsBeliCategoryNames() {
        #expect(BeliCSV.category(from: "Coffee & Tea") == .cafe)
        #expect(BeliCSV.category(from: "Ice Cream & Dessert") == .dessert)
        #expect(BeliCSV.category(from: "Bars") == .bar)
        #expect(BeliCSV.category(from: "Bakeries") == .bakery)
        #expect(BeliCSV.category(from: "Food truck") == nil)
    }

    @Test func bucketCutoffs() {
        #expect(BeliCSV.bucket(for: 10) == .like)
        #expect(BeliCSV.bucket(for: 6.8) == .like)
        #expect(BeliCSV.bucket(for: 6.7) == .fine)
        #expect(BeliCSV.bucket(for: 3.4) == .fine)
        #expect(BeliCSV.bucket(for: 3.3) == .dislike)
        #expect(BeliCSV.bucket(for: 0) == .dislike)
    }

    @Test func flagsBadRows() throws {
        let rows = try BeliCSV.parse("""
            name,address,category,score
            A,1 Main St,food truck,8
            B,2 Main St,bar,eleven
            C,3 Main St,bar,12
            """)

        #expect(rows[0].problem?.contains("food truck") == true)
        #expect(rows[1].problem != nil)
        #expect(rows[2].score == nil)
    }

    @Test func missingColumnsAreNamed() {
        #expect(throws: BeliCSV.ParseError.missingColumns(["address", "score"])) {
            try BeliCSV.parse("name,category\nA,bar")
        }
        #expect(throws: BeliCSV.ParseError.empty) {
            try BeliCSV.parse("name,address,category,score\n")
        }
    }

}
