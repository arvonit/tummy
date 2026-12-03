//
//  RateFlowModel.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import PhotosUI
import SwiftUI

/// State for one pass through the rate flow: the details sheet, the comparisons, and the result
@Observable
class RateFlowModel {

    enum Step: Hashable {
        case compare
        case result
    }

    let place: Place
    /// Your current ranking of the place, if you've been before. Ranking again re-ranks it.
    let existing: ScoredRanking?
    /// True on the edit sheet, which changes only notes, dishes, and photos, never the ranking
    let isEditing: Bool
    let context: AppContext

    var category: PlaceCategory
    var bucket: Bucket?
    var notes = ""
    var dishes: [String] = []
    var photos: [Data] = []
    var path: [Step] = []

    /// Your other places in the chosen list, worst first, so an index is a position
    private(set) var candidates: [Ranking] = []
    private(set) var insertion = BinaryInsertion(count: 0)

    init(summary: PlaceSummary, context: AppContext) {
        place = summary.place
        existing = summary.ranking
        isEditing = false
        category = summary.category
        bucket = summary.ranking?.bucket
        self.context = context
        if let existing { fill(from: existing.ranking) }
    }

    init(editing ranking: ScoredRanking, context: AppContext) {
        place = Place(ranking.ranking)
        existing = ranking
        isEditing = true
        category = ranking.category
        bucket = ranking.bucket
        self.context = context
        fill(from: ranking.ranking)
    }

    var details: RankingDetails {
        RankingDetails(
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            dishes: dishes,
            photos: photos
        )
    }

    /// Save on the edit sheet
    func saveEdit() async {
        guard let existing else { return }
        do {
            try await context.rankingStore.updateDetails(existing.id, details)
        } catch {
            print("Failed to update ranking: \(error)")
        }
    }

    /// The place to compare against, or nil once the position is found
    var comparisonPlace: Ranking? {
        insertion.isDone ? nil : candidates[insertion.midpoint]
    }

    /// Your score and rank in the list after saving
    var result: (ranking: ScoredRanking, rank: Int, count: Int)? {
        let list = context.myScoredRankings.filter { $0.category == category }
        guard let index = list.firstIndex(where: { $0.restaurant.mapItemID == place.id })
        else { return nil }
        return (list[index], index + 1, list.count)
    }

    /// Rank on the details sheet
    func confirmDetails() async {
        guard let bucket else { return }
        candidates = context.rankingStore.rankings
            .filter {
                $0.userID == context.currentUserID && $0.category == category
                    && $0.bucket == bucket && $0.restaurant.mapItemID != place.id
            }
            .sorted { $0.position < $1.position }
        insertion = BinaryInsertion(count: candidates.count)

        if insertion.isDone {
            await rank()
        } else {
            path.append(.compare)
        }
    }

    func answer(newIsBetter: Bool) async {
        insertion.answer(newIsBetter: newIsBetter)
        if insertion.isDone { await rank() }
    }

    func skip() async {
        insertion.skip()
        await rank()
    }

    func undo() {
        insertion.undo()
    }

    /// Replaces the photos with the picker's current selection, downscaled for upload
    func loadPhotos(from items: [PhotosPickerItem]) async {
        var loaded: [Data] = []
        for item in items {
            if let data = try? await item.loadTransferable(type: Data.self),
               let downscaled = ImageScaling.downscaled(data) {
                loaded.append(downscaled)
            }
        }
        photos = loaded
    }

    private func rank() async {
        guard let bucket else { return }
        // Reuse the restaurant if anyone has ranked it, so everyone's rankings share it
        let earlier = context.rankingStore.rankings.first { $0.restaurant.mapItemID == place.id }
        let restaurant = earlier?.restaurant ?? Restaurant(place)
        do {
            try await context.rankingStore.rank(
                restaurant,
                category: category,
                bucket: bucket,
                at: insertion.position,
                by: context.currentUserID,
                details: details
            )
            await context.removeMyBookmark(for: place.id)
            path.append(.result)
        } catch {
            print("Failed to save ranking: \(error)")
        }
    }

    private func fill(from ranking: Ranking) {
        notes = ranking.notes
        dishes = ranking.dishes
        photos = ranking.photos
    }

}
