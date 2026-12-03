//
//  Ranking.swift
//  Tummy
//
//  Created by Arvind on 11/25/26.
//

import Foundation

/// A restaurant's place in a user's list. `position` 0 is the worst place in its category's
/// bucket. Each user has one ranking per place; going again means re-ranking it.
nonisolated struct Ranking: Identifiable, Hashable {
    let id: UUID
    let userID: User.ID
    let restaurant: Restaurant
    let category: PlaceCategory
    let bucket: Bucket
    var position: Int
    var notes = ""
    var dishes: [String] = []
    /// Downscaled JPEGs
    var photos: [Data] = []
    /// When it was first ranked
    let rankedAt: Date
    /// When it was last ranked or re-ranked. Editing notes doesn't change it.
    var updatedAt: Date
    /// Set for rankings brought in from Beli, which post one summary item instead of their own
    var importedAt: Date?

    var isReRanked: Bool { updatedAt > rankedAt }

    /// Imports stay out of the Feed until they're re-ranked
    var isInFeed: Bool {
        guard let importedAt else { return true }
        return updatedAt > importedAt
    }

    var details: RankingDetails {
        get { RankingDetails(notes: notes, dishes: dishes, photos: photos) }
        set {
            notes = newValue.notes
            dishes = newValue.dishes
            photos = newValue.photos
        }
    }
}

/// The parts of a ranking you write yourself
nonisolated struct RankingDetails: Hashable {
    var notes = ""
    var dishes: [String] = []
    var photos: [Data] = []
}

/// A ranking plus the score derived from where it sits in its list
nonisolated struct ScoredRanking: Identifiable, Hashable {
    let ranking: Ranking
    let score: Double

    var id: UUID { ranking.id }
    var restaurant: Restaurant { ranking.restaurant }
    var category: PlaceCategory { ranking.category }
    var bucket: Bucket { ranking.bucket }
}
