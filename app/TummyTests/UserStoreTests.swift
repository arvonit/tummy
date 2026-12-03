//
//  UserStoreTests.swift
//  TummyTests
//
//  Created by Arvind on 11/26/26.
//

import Foundation
import Testing
@testable import Tummy

@MainActor
struct UserStoreTests {

    let me = TestFixtures.makeUser("me")
    let publicUser = TestFixtures.makeUser("public")
    let privateUser = TestFixtures.makeUser("private", isPrivate: true)
    let requester = TestFixtures.makeUser("requester")

    private func makeStore(follows: [Follow] = [], isPrivate: Bool = false) -> SampleUserStore {
        var me = me
        me.isPrivate = isPrivate
        return SampleUserStore(
            currentUserID: me.id,
            users: [me, publicUser, privateUser, requester],
            follows: follows,
            activitySeenAt: .now
        )
    }

    @Test func followingPublicAccountIsAccepted() async throws {
        let store = makeStore()
        try await store.follow(publicUser.id)
        #expect(store.followStatus(from: me.id, to: publicUser.id) == .accepted)
        #expect(store.following(of: me.id) == [publicUser.id])
    }

    @Test func followingPrivateAccountIsPending() async throws {
        let store = makeStore()
        try await store.follow(privateUser.id)
        #expect(store.followStatus(from: me.id, to: privateUser.id) == .pending)
        #expect(store.following(of: me.id).isEmpty)
    }

    @Test func unfollowCancelsPendingRequest() async throws {
        let store = makeStore()
        try await store.follow(privateUser.id)
        try await store.unfollow(privateUser.id)
        #expect(store.followStatus(from: me.id, to: privateUser.id) == nil)
    }

    @Test func approveAndDecline() async throws {
        let store = makeStore(follows: [
            TestFixtures.makeFollow(requester, me, status: .pending),
            TestFixtures.makeFollow(publicUser, me, status: .pending),
        ])

        try await store.approveRequest(from: requester.id)
        try await store.declineRequest(from: publicUser.id)

        #expect(store.followers(of: me.id) == [requester.id])
        #expect(store.follows.first?.acceptedAt != nil)
        #expect(store.pendingRequests(to: me.id).isEmpty)
    }

    @Test func removeFollower() async throws {
        let store = makeStore(follows: [TestFixtures.makeFollow(publicUser, me)])
        try await store.removeFollower(publicUser.id)
        #expect(store.followers(of: me.id).isEmpty)
    }

    @Test func goingPublicApprovesPendingRequests() async throws {
        let store = makeStore(
            follows: [TestFixtures.makeFollow(requester, me, status: .pending)],
            isPrivate: true
        )
        try await store.updateProfile(name: "Me", handle: "myhandle", isPrivate: false, photo: nil)
        #expect(store.followers(of: me.id) == [requester.id])
        #expect(!store.currentUser.isPrivate)
    }

    @Test func goingPrivateKeepsFollowers() async throws {
        let store = makeStore(follows: [TestFixtures.makeFollow(publicUser, me)])
        try await store.updateProfile(name: "Me", handle: "myhandle", isPrivate: true, photo: nil)
        #expect(store.followers(of: me.id) == [publicUser.id])
    }

    @Test func handleRules() async throws {
        #expect(User.isValidHandle("maya.eats_2"))
        #expect(!User.isValidHandle("ab"))
        #expect(!User.isValidHandle("has space"))
        #expect(!User.isValidHandle(String(repeating: "a", count: 21)))

        let store = makeStore()
        await #expect(throws: ProfileError.handleTaken) {
            try await store.updateProfile(
                name: "Me",
                handle: "PUBLIC",
                isPrivate: false,
                photo: nil
            )
        }
        await #expect(throws: ProfileError.invalidHandle) {
            try await store.updateProfile(name: "Me", handle: "x", isPrivate: false, photo: nil)
        }
        try await store.updateProfile(
            name: "New Name",
            handle: "new.handle",
            isPrivate: false,
            photo: nil
        )
        #expect(store.currentUser.handle == "new.handle")
        #expect(store.currentUser.name == "New Name")
    }

    @Test func photoSavesAndClears() async throws {
        let store = makeStore()
        let photo = Data([1, 2, 3])

        try await store.updateProfile(name: "Me", handle: "myhandle", isPrivate: false, photo: photo)
        #expect(store.currentUser.photo == photo)

        try await store.updateProfile(name: "Me", handle: "myhandle", isPrivate: false, photo: nil)
        #expect(store.currentUser.photo == nil)
    }

    @Test func blockRemovesFollowsBothWaysAndUnblockDoesNotRestoreThem() async throws {
        let store = makeStore(follows: [
            TestFixtures.makeFollow(me, publicUser),
            TestFixtures.makeFollow(publicUser, me),
            TestFixtures.makeFollow(me, privateUser, status: .pending),
        ])

        try await store.block(publicUser.id)
        try await store.block(privateUser.id)
        #expect(store.follows.isEmpty)
        #expect(store.isBlocked(between: publicUser.id, and: me.id))
        #expect(store.blockedByMe.count == 2)

        try await store.follow(publicUser.id)
        #expect(store.follows.isEmpty)

        try await store.unblock(publicUser.id)
        #expect(!store.isBlocked(between: me.id, and: publicUser.id))
        #expect(store.follows.isEmpty)
    }

}
