//
//  ActivityCellView.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import SwiftUI

/// One row in the activity inbox. Follow requests get Approve and Decline.
struct ActivityCellView: View {
    let item: ActivityItem
    let isUnread: Bool
    /// False when nothing in the list is unread, so no row is indented for a dot
    var reservesDotSpace = true
    let context: AppContext

    private var name: Text { Text(item.user.name).bold() }
    private var placeName: Text { Text(item.restaurant?.name ?? "").bold() }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // While anything is unread, every row keeps room for the dot so avatars line up
            HStack(alignment: .top, spacing: 8) {
                if reservesDotSpace {
                    Circle()
                        .fill(isUnread ? AnyShapeStyle(.tint) : AnyShapeStyle(.clear))
                        .frame(width: 8, height: 8)
                        .padding(.top, 18)
                        .accessibilityLabel(isUnread ? "Unread" : "")
                }

                AvatarView(user: item.user, diameter: 44)
            }

            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    message
                    Text(Visit.relativeDay(item.date))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                if case .followRequest = item.kind {
                    requestButtons
                }
            }

            Spacer(minLength: 8)

            trailing
        }
        .padding(.vertical, 4)
    }

    private var message: Text {
        switch item.kind {
        case .followRequest:
            Text("\(name) wants to follow you")
        case .newFollower:
            Text("\(name) started following you")
        case .acceptedRequest:
            Text("\(name) accepted your follow request")
        case .rankedYourPlace(_, let yours):
            Text("\(name) ranked \(placeName), which you gave \(format(yours.score))")
        case .rankedYourBookmark:
            Text("\(name) ranked \(placeName) from your Want to Try")
        case .bookmarkedYourPlace:
            Text("\(name) wants to try \(placeName), which you've been to")
        }
    }

    @ViewBuilder
    private var trailing: some View {
        switch item.kind {
        case .newFollower:
            FollowButton(user: item.user, context: context)
        case .rankedYourPlace(let theirs, _), .rankedYourBookmark(let theirs):
            ScoreBadgeView(score: theirs.score, bucket: theirs.bucket)
        case .bookmarkedYourPlace:
            Image(systemName: "bookmark.fill")
                .foregroundStyle(.tint)
                .frame(width: 44, height: 44)
        case .followRequest, .acceptedRequest:
            EmptyView()
        }
    }

    private var requestButtons: some View {
        HStack {
            Button("Approve") { respond(context.userStore.approveRequest) }
                .buttonStyle(.borderedProminent)
            Button("Decline") { respond(context.userStore.declineRequest) }
                .buttonStyle(.bordered)
        }
        .font(.subheadline.bold())
        .controlSize(.small)
    }

    private func respond(_ action: @escaping (User.ID) async throws -> Void) {
        Task {
            do {
                try await action(item.user.id)
            } catch {
                print("Failed to answer follow request: \(error)")
            }
        }
    }

    private func format(_ score: Double) -> String {
        score.formatted(.number.precision(.fractionLength(1)))
    }
}

#Preview {
    let context = AppContext()
    let (requests, activity) = context.activityItems
    List(requests + activity) { item in
        let isUnread = item.date > SampleData.users.activitySeenAt
        ActivityCellView(item: item, isUnread: isUnread, context: context)
    }
    .listStyle(.plain)
}
