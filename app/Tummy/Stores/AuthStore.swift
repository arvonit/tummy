//
//  AuthStore.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import Foundation

/// Signing out and deleting your account. Supabase Auth replaces the sample version.
protocol AuthStore: AnyObject {
    func signOut() async throws
    /// Deletes your account and everything you've posted. It can't be undone.
    func deleteAccount() async throws
}

/// There's no real account yet, so both actions start the app over with fresh sample data
class SampleAuthStore: AuthStore {
    var onReset: () -> Void

    init(onReset: @escaping () -> Void = {}) {
        self.onReset = onReset
    }

    func signOut() async throws {
        onReset()
    }

    func deleteAccount() async throws {
        onReset()
    }
}
