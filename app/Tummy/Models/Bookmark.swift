//
//  Bookmark.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import Foundation

/// A place someone wants to try. Ranking the place removes it.
nonisolated struct Bookmark: Identifiable, Hashable {
    let id: UUID
    let userID: User.ID
    let restaurant: Restaurant
    let category: PlaceCategory
    let createdAt: Date
}
