//
//  RankingStore.swift
//  Tummy
//
//  Created by Arvind on 11/25/26.
//

import Foundation
import Observation

/// Where screens get rankings from. Screens only see this protocol, so the sample store can be
/// swapped for a Supabase or API-backed one without touching UI code. It's `Observable`, so
/// screens that read `rankings` redraw when they change.
protocol RankingStore: AnyObject, Observable {
    /// Every user's rankings. Filter by `userID` for one person's lists.
    var rankings: [Ranking] { get }

    /// Puts `restaurant` at `position` in the user's list with `details`. Re-ranking a place
    /// keeps its ID and first-ranked date and moves it to the top of the Feed.
    @discardableResult
    func rank(
        _ restaurant: Restaurant,
        category: PlaceCategory,
        bucket: Bucket,
        at position: Int,
        by userID: User.ID,
        details: RankingDetails
    ) async throws -> Ranking

    /// Changes notes, dishes, and photos without moving the ranking in the Feed
    func updateDetails(_ id: Ranking.ID, _ details: RankingDetails) async throws
    /// Adds a Beli import to an account with no rankings
    func importRankings(_ imported: [Ranking]) async throws
    func delete(_ id: Ranking.ID) async throws
}

/// Keeps rankings in memory, seeded from the bundled sample data
@Observable
class SampleRankingStore: RankingStore {
    private(set) var rankings: [Ranking]

    init(rankings: [Ranking] = SampleData.rankings) {
        self.rankings = rankings
    }

    func rank(
        _ restaurant: Restaurant,
        category: PlaceCategory,
        bucket: Bucket,
        at position: Int,
        by userID: User.ID,
        details: RankingDetails
    ) async throws -> Ranking {
        let existing = rankings.first {
            $0.userID == userID && $0.restaurant.mapItemID == restaurant.mapItemID
        }
        if let existing { removeFromList(existing) }

        // Make room: everything at or above the new position moves up one
        for index in rankings.indices
        where rankings[index].userID == userID
            && rankings[index].category == category
            && rankings[index].bucket == bucket
            && rankings[index].position >= position {
            rankings[index].position += 1
        }

        let now = Date.now
        let ranking = Ranking(
            id: existing?.id ?? UUID(),
            userID: userID,
            restaurant: restaurant,
            category: category,
            bucket: bucket,
            position: position,
            notes: details.notes,
            dishes: details.dishes,
            photos: details.photos,
            rankedAt: existing?.rankedAt ?? now,
            updatedAt: now,
            importedAt: existing?.importedAt
        )
        rankings.append(ranking)
        return ranking
    }

    func updateDetails(_ id: Ranking.ID, _ details: RankingDetails) async throws {
        guard let index = rankings.firstIndex(where: { $0.id == id }) else { return }
        rankings[index].details = details
    }

    func importRankings(_ imported: [Ranking]) async throws {
        guard let userID = imported.first?.userID else { return }
        precondition(!rankings.contains { $0.userID == userID }, "Beli import needs an empty account")
        rankings += imported
    }

    func delete(_ id: Ranking.ID) async throws {
        guard let removed = rankings.first(where: { $0.id == id }) else { return }
        removeFromList(removed)
    }

    /// Removes a ranking and closes the gap, so positions in its list stay 0..<count
    private func removeFromList(_ removed: Ranking) {
        rankings.removeAll { $0.id == removed.id }
        for index in rankings.indices
        where rankings[index].userID == removed.userID
            && rankings[index].category == removed.category
            && rankings[index].bucket == removed.bucket
            && rankings[index].position > removed.position {
            rankings[index].position -= 1
        }
    }
}
