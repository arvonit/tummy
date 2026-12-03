//
//  RankButton.swift
//  Tummy
//
//  Created by Arvind on 11/27/26.
//

import SwiftUI

/// Starts the rate flow. Reads "Re-rank" once you've ranked the place.
struct RankButton: View {
    let place: Place
    let context: AppContext
    let action: () -> Void

    var body: some View {
        // Read through the context so the icon updates after ranking
        let isRanked = context.summary(for: place).isRanked
        Button(
            isRanked ? "Re-rank" : "Rank",
            systemImage: isRanked ? "arrow.up.arrow.down.circle" : "plus.circle",
            action: action
        )
        .labelStyle(.iconOnly)
        .tint(.primary)
        .contentTransition(.symbolEffect(.replace))
    }
}
