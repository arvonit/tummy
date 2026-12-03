//
//  ProfileHeaderView.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import SwiftUI

/// The top of a Profile: avatar, handle, counts, Follow or Edit Profile, and the Been and Want
/// to Try rows. A private account you don't follow, or a blocked one, shows a message instead of
/// the rows.
struct ProfileHeaderView: View {

    /// What tapping each part of the header does. A nil action makes that part inert.
    struct Actions {
        var onOpenFollowers: (() -> Void)?
        var onOpenFollowing: (() -> Void)?
        var onOpenBeen: (() -> Void)?
        var onOpenWantToTry: (() -> Void)?
        /// Only set on your own profile
        var onEditProfile: (() -> Void)?
    }

    let user: User
    let context: AppContext
    let followerCount: Int
    let followingCount: Int
    let rankedCount: Int
    let wantToTryCount: Int
    let isLocked: Bool
    let actions: Actions

    var body: some View {
        VStack(spacing: 12) {
            AvatarView(user: user, diameter: 96)

            VStack(spacing: 2) {
                HStack(spacing: 4) {
                    Text("@\(user.handle)")
                    if user.isPrivate {
                        Image(systemName: "lock.fill")
                            .imageScale(.small)
                            .accessibilityLabel("Private")
                    }
                }
                .font(.headline)
                Text("Member since \(user.memberSince.formatted(.dateTime.month(.wide).year()))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            HStack(alignment: .top) {
                count(followerCount, "Followers", action: actions.onOpenFollowers)
                count(followingCount, "Following", action: actions.onOpenFollowing)
                count(rankedCount, "Ranked", action: nil)
            }
            .padding(.vertical, 4)

            if let onEditProfile = actions.onEditProfile {
                Button("Edit Profile", action: onEditProfile)
                    .buttonStyle(.bordered)
                    .font(.subheadline.bold())
            } else {
                FollowButton(user: user, context: context)
            }

            if isLocked {
                lockedMessage
            } else {
                VStack(spacing: 0) {
                    row("Been", systemImage: "checkmark.circle", count: rankedCount,
                        action: actions.onOpenBeen)
                    Divider()
                    row("Want to Try", systemImage: "bookmark", count: wantToTryCount,
                        action: actions.onOpenWantToTry)
                }
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private var lockedMessage: some View {
        if context.userStore.blockedByMe.contains(user.id) {
            message(
                "You blocked @\(user.handle)",
                detail: "They can't see your places, and you won't see theirs.",
                systemImage: "hand.raised.circle"
            )
        } else if context.isBlocked(user.id) {
            message("No places to show", detail: nil, systemImage: "circle.slash")
        } else {
            message(
                "This account is private",
                detail: "Follow \(user.name) to see their places.",
                systemImage: "lock.circle"
            )
        }
    }

    private func message(_ title: String, detail: String?, systemImage: String) -> some View {
        VStack(spacing: 8) {
            Image(systemName: systemImage)
                .font(.largeTitle)
                .foregroundStyle(.secondary)
            Text(title)
                .font(.headline)
            if let detail {
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.vertical, 24)
    }

    private func count(_ value: Int, _ title: String, action: (() -> Void)?) -> some View {
        Button {
            action?()
        } label: {
            VStack {
                Text("\(value)")
                    .font(.headline)
                // One line, shrinking at large text sizes instead of breaking mid-word
                Text(title)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(action == nil)
    }

    private func row(
        _ title: String,
        systemImage: String,
        count: Int,
        action: (() -> Void)?
    ) -> some View {
        Button {
            action?()
        } label: {
            HStack {
                Label(title, systemImage: systemImage)
                    .font(.headline)
                Spacer()
                Text("\(count)")
                    .font(.headline)
                Image(systemName: "chevron.right")
                    .foregroundStyle(.tertiary)
            }
            .padding(.vertical, 12)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

}

#Preview {
    let context = AppContext()
    let users = context.userStore.users
    ScrollView {
        ProfileHeaderView(
            user: users[0], context: context, followerCount: 4, followingCount: 6,
            rankedCount: 36, wantToTryCount: 2, isLocked: false,
            actions: .init(onEditProfile: {})
        )
        ProfileHeaderView(
            user: users.first { $0.handle == "norap" }!, context: context, followerCount: 1,
            followingCount: 1, rankedCount: 0, wantToTryCount: 1, isLocked: true,
            actions: .init()
        )
    }
    .padding()
}
