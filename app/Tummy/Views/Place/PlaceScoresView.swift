//
//  PlaceScoresView.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import SwiftUI

/// Your score, your friends' average, and the community's, side by side
struct PlaceScoresView: View {
    let yours: ScoredRanking?
    let friends: (score: Double, count: Int)?
    let community: Double

    var body: some View {
        HStack(alignment: .top) {
            column("You", score: yours.map { ($0.score, $0.bucket) })
            column(
                friends.map { $0.count == 1 ? "1 friend" : "\($0.count) friends" } ?? "Friends",
                score: friends.map { ($0.score, ScoreCurve.bucket(for: $0.score)) }
            )
            column("Community", score: (community, ScoreCurve.bucket(for: community)))
        }
    }

    private func column(_ title: String, score: (Double, Bucket)?) -> some View {
        VStack(spacing: 6) {
            if let score {
                ScoreBadgeView(score: score.0, bucket: score.1)
            } else {
                Text("—")
                    .font(.subheadline.bold())
                    .foregroundStyle(.secondary)
                    .frame(width: 44, height: 44)
                    .background(Color(.systemGray6), in: .circle)
            }
            Text(title)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    VStack(spacing: 24) {
        PlaceScoresView(
            yours: ScoreCurve.scored(SampleData.rankings).first,
            friends: (8.1, 3),
            community: 7.6
        )
        PlaceScoresView(yours: nil, friends: nil, community: 6.2)
    }
    .padding()
}
