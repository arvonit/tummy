//
//  SettingsView.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import SwiftUI

/// Your account and app details, opened from the gear on your Profile
struct SettingsView: View {
    let context: AppContext
    var onShowBlockedAccounts: () -> Void = {}
    var onImportFromBeli: () -> Void = {}
    /// Debug builds only: opens the old SwiftUI map, to compare it with the UIKit one
    var onShowOldSearchMap: (() -> Void)?

    @State private var isEditingProfile = false
    @State private var isConfirmingSignOut = false
    @State private var isDeletingAccount = false

    private var version: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(version) (\(build))"
    }

    private var hasRankings: Bool {
        context.rankingStore.rankings.contains { $0.userID == context.currentUserID }
    }

    /// Debug builds only: empties your lists, to try the Beli import
    private func removeAllMyRankings() async {
        for ranking in context.rankingStore.rankings where ranking.userID == context.currentUserID {
            try? await context.rankingStore.delete(ranking.id)
        }
    }

    var body: some View {
        Form {
            Section("Account") {
                Button("Edit Profile") { isEditingProfile = true }
                Button(action: onShowBlockedAccounts) {
                    HStack {
                        Text("Blocked Accounts")
                        Spacer()
                        Text("\(context.userStore.blockedByMe.count)")
                            .foregroundStyle(.secondary)
                        Image(systemName: "chevron.right")
                            .font(.footnote.bold())
                            .foregroundStyle(.tertiary)
                    }
                }
                .tint(.primary)
            }

            Section {
                Button("Import from Beli", action: onImportFromBeli)
                    .disabled(hasRankings)
            } footer: {
                if hasRankings {
                    Text("Importing only works before you've ranked any places.")
                }
            }

            Section("About") {
                LabeledContent("Version", value: version)
            }

            #if DEBUG
            if let onShowOldSearchMap {
                Section("Developer") {
                    Button("Old Search Map", action: onShowOldSearchMap)
                    Button("Remove All My Rankings", role: .destructive) {
                        Task { await removeAllMyRankings() }
                    }
                }
            }
            #endif

            Section {
                Button("Sign Out") { isConfirmingSignOut = true }
                    .confirmationDialog(
                        "Sign out of Tummy?",
                        isPresented: $isConfirmingSignOut,
                        titleVisibility: .visible
                    ) {
                        Button("Sign Out", role: .destructive) {
                            Task { try? await context.signOut() }
                        }
                    }
            }

            Section {
                Button("Delete Account", role: .destructive) { isDeletingAccount = true }
            } footer: {
                Text("Deletes your profile, lists, notes, and photos for good.")
            }
        }
        .navigationTitle("Settings")
        .sheet(isPresented: $isEditingProfile) {
            EditProfileView(context: context) { isEditingProfile = false }
        }
        .sheet(isPresented: $isDeletingAccount) {
            DeleteAccountView(context: context) { isDeletingAccount = false }
        }
    }
}

/// Typing your @handle unlocks the button, since deleting can't be undone
struct DeleteAccountView: View {
    let context: AppContext
    let onClose: () -> Void

    @State private var typedHandle = ""

    private var handle: String { context.userStore.currentUser.handle }
    private var isConfirmed: Bool {
        typedHandle.trimmingPrefix("@").lowercased() == handle.lowercased()
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("Your profile, lists, notes, photos, and follows will be deleted. "
                        + "This can't be undone.")
                }
                Section {
                    TextField("@\(handle)", text: $typedHandle)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } header: {
                    Text("Type your handle to confirm")
                }
                Section {
                    Button("Delete Account", role: .destructive) {
                        Task {
                            onClose()
                            try? await context.deleteAccount()
                        }
                    }
                    .disabled(!isConfirmed)
                }
            }
            .navigationTitle("Delete Account")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onClose)
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        SettingsView(context: AppContext())
    }
}
