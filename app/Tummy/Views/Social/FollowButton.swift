//
//  FollowButton.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import SwiftUI

/// Follow, Follow Back, Requested (tap to cancel), Following (tap to unfollow), or Unblock for
/// someone you blocked. Hidden for yourself and for people who blocked you.
struct FollowButton: View {
    let user: User
    let context: AppContext

    @State private var isConfirmingUnfollow = false

    private var userStore: UserStore { context.userStore }
    private var status: FollowStatus? {
        userStore.followStatus(from: context.currentUserID, to: user.id)
    }
    private var youBlocked: Bool {
        userStore.blockedByMe.contains(user.id)
    }
    private var followsYou: Bool {
        userStore.followStatus(from: user.id, to: context.currentUserID) == .accepted
    }

    var body: some View {
        if user.id != context.currentUserID && (youBlocked || !context.isBlocked(user.id)) {
            button
                .font(.subheadline.bold())
                .controlSize(.small)
                .confirmationDialog(
                    "Unfollow @\(user.handle)?",
                    isPresented: $isConfirmingUnfollow,
                    titleVisibility: .visible
                ) {
                    Button("Unfollow", role: .destructive) { update(userStore.unfollow) }
                } message: {
                    if user.isPrivate {
                        Text("You'll need to request to follow them again to see their places.")
                    }
                }
        }
    }

    @ViewBuilder
    private var button: some View {
        if youBlocked {
            Button("Unblock") { update(userStore.unblock) }
                .buttonStyle(.bordered)
        } else {
            followButton
        }
    }

    @ViewBuilder
    private var followButton: some View {
        switch status {
        case .accepted:
            Button("Following") { isConfirmingUnfollow = true }
                .buttonStyle(.bordered)
        case .pending:
            Button("Requested") { update(userStore.unfollow) }
                .buttonStyle(.bordered)
        case nil:
            Button(followsYou ? "Follow Back" : "Follow") { update(userStore.follow) }
                .buttonStyle(.borderedProminent)
        }
    }

    private func update(_ action: @escaping (User.ID) async throws -> Void) {
        Task {
            do {
                try await action(user.id)
            } catch {
                print("Failed to update follow: \(error)")
            }
        }
    }
}

#Preview {
    let context = AppContext()
    VStack(spacing: 16) {
        ForEach(context.userStore.users) { user in
            HStack {
                Text(user.name)
                Spacer()
                FollowButton(user: user, context: context)
            }
        }
    }
    .padding()
}
