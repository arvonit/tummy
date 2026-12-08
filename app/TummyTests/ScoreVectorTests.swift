//
//  ScoreVectorTests.swift
//  TummyTests
//
//  Created by Arvind on 12/3/26.
//
//  Checks ScoreCurve against score_vectors.json, the same vectors the SQL score_curve is tested
//  against in supabase/tests, so the app and the backend agree on every score.
//

import Foundation
import Testing
@testable import Tummy

struct ScoreVectorTests {

    struct Vector: Decodable {
        let bucket: Bucket
        let count: Int
        let scores: [Double]
    }

    private final class BundleToken {}

    static func loadVectors() throws -> [Vector] {
        let bundle = Bundle(for: BundleToken.self)
        let url = try #require(bundle.url(forResource: "score_vectors", withExtension: "json"))
        return try JSONDecoder().decode([Vector].self, from: Data(contentsOf: url))
    }

    @Test func swiftMatchesSharedVectors() throws {
        let vectors = try Self.loadVectors()
        #expect(vectors.count == 180)

        for vector in vectors {
            for (position, expected) in vector.scores.enumerated() {
                let score = ScoreCurve.score(
                    position: position,
                    count: vector.count,
                    bucket: vector.bucket
                )
                #expect(abs(score - expected) < 1e-9, "\(vector.bucket) \(vector.count) \(position)")
            }
        }
    }

}
