//
//  UserStore.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import Foundation
import Observation

enum ProfileError: LocalizedError {
    case invalidHandle
    case handleTaken

    var errorDescription: String? {
        switch self {
        case .invalidHandle: "Use 3–20 letters, numbers, underscores, or periods."
        case .handleTaken: "That handle is taken."
        }
    }
}

/// Where screens get people and follows from
protocol UserStore: AnyObject, Observable {
    var currentUserID: User.ID { get }
    var users: [User] { get }
    var follows: [Follow] { get }
    var blocks: [Block] { get }
    /// When you last opened the activity inbox
    var activitySeenAt: Date { get }

    /// Follows `id`, or asks to if their account is private
    func follow(_ id: User.ID) async throws
    /// Unfollows `id`, or cancels a pending request
    func unfollow(_ id: User.ID) async throws
    func approveRequest(from id: User.ID) async throws
    func declineRequest(from id: User.ID) async throws
    func removeFollower(_ id: User.ID) async throws
    /// Going public approves every pending request. A nil photo shows initials.
    func updateProfile(name: String, handle: String, isPrivate: Bool, photo: Data?) async throws
    func markActivitySeen()
    /// Removes follows in both directions, including requests
    func block(_ id: User.ID) async throws
    /// Follows stay removed
    func unblock(_ id: User.ID) async throws
}

extension UserStore {

    var currentUser: User { user(currentUserID)! }

    func user(_ id: User.ID) -> User? {
        users.first { $0.id == id }
    }

    func followStatus(from followerID: User.ID, to followeeID: User.ID) -> FollowStatus? {
        follows.first { $0.followerID == followerID && $0.followeeID == followeeID }?.status
    }

    /// Accepted followers only
    func followers(of id: User.ID) -> [User.ID] {
        follows.filter { $0.followeeID == id && $0.status == .accepted }.map(\.followerID)
    }

    /// Accepted follows only
    func following(of id: User.ID) -> [User.ID] {
        follows.filter { $0.followerID == id && $0.status == .accepted }.map(\.followeeID)
    }

    func pendingRequests(to id: User.ID) -> [User.ID] {
        follows.filter { $0.followeeID == id && $0.status == .pending }.map(\.followerID)
    }

    /// True when either person blocked the other
    func isBlocked(between first: User.ID, and second: User.ID) -> Bool {
        blocks.contains {
            ($0.blockerID == first && $0.blockedID == second)
                || ($0.blockerID == second && $0.blockedID == first)
        }
    }

    /// People you blocked, newest first
    var blockedByMe: [User.ID] {
        blocks.filter { $0.blockerID == currentUserID }
            .sorted { $0.createdAt > $1.createdAt }
            .map(\.blockedID)
    }

}

/// Keeps the sample users and follows in memory
@Observable
class SampleUserStore: UserStore {
    let currentUserID: User.ID
    private(set) var users: [User]
    private(set) var follows: [Follow]
    private(set) var blocks: [Block]
    private(set) var activitySeenAt: Date

    init(
        currentUserID: User.ID = SampleData.users.currentUser.id,
        users: [User] = SampleData.users.all,
        follows: [Follow] = SampleData.users.follows,
        blocks: [Block] = [],
        activitySeenAt: Date = SampleData.users.activitySeenAt
    ) {
        self.currentUserID = currentUserID
        self.users = users
        self.follows = follows
        self.blocks = blocks
        self.activitySeenAt = activitySeenAt
    }

    func follow(_ id: User.ID) async throws {
        guard id != currentUserID, followStatus(from: currentUserID, to: id) == nil,
              !isBlocked(between: currentUserID, and: id), let followee = user(id) else { return }
        follows.append(Follow(
            followerID: currentUserID,
            followeeID: id,
            status: followee.isPrivate ? .pending : .accepted,
            createdAt: .now
        ))
    }

    func unfollow(_ id: User.ID) async throws {
        follows.removeAll { $0.followerID == currentUserID && $0.followeeID == id }
    }

    func approveRequest(from id: User.ID) async throws {
        guard let index = requestIndex(from: id) else { return }
        follows[index].status = .accepted
        follows[index].acceptedAt = .now
    }

    func declineRequest(from id: User.ID) async throws {
        guard let index = requestIndex(from: id) else { return }
        follows.remove(at: index)
    }

    func removeFollower(_ id: User.ID) async throws {
        follows.removeAll { $0.followerID == id && $0.followeeID == currentUserID }
    }

    func updateProfile(
        name: String,
        handle: String,
        isPrivate: Bool,
        photo: Data?
    ) async throws {
        guard User.isValidHandle(handle) else { throw ProfileError.invalidHandle }
        let isTaken = users.contains {
            $0.id != currentUserID && $0.handle.lowercased() == handle.lowercased()
        }
        guard !isTaken else { throw ProfileError.handleTaken }
        guard let index = users.firstIndex(where: { $0.id == currentUserID }) else { return }

        users[index].name = name
        users[index].handle = handle
        users[index].isPrivate = isPrivate
        users[index].photo = photo
        if !isPrivate {
            for id in pendingRequests(to: currentUserID) {
                try await approveRequest(from: id)
            }
        }
    }

    func markActivitySeen() {
        activitySeenAt = .now
    }

    func block(_ id: User.ID) async throws {
        guard id != currentUserID, !blocks.contains(where: {
            $0.blockerID == currentUserID && $0.blockedID == id
        }) else { return }
        follows.removeAll {
            ($0.followerID == currentUserID && $0.followeeID == id)
                || ($0.followerID == id && $0.followeeID == currentUserID)
        }
        blocks.append(Block(blockerID: currentUserID, blockedID: id, createdAt: .now))
    }

    func unblock(_ id: User.ID) async throws {
        blocks.removeAll { $0.blockerID == currentUserID && $0.blockedID == id }
    }

    private func requestIndex(from id: User.ID) -> Int? {
        follows.firstIndex {
            $0.followerID == id && $0.followeeID == currentUserID && $0.status == .pending
        }
    }
}
