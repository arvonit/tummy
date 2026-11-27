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

    @State private var isEditingProfile = false
    @State private var isConfirmingSignOut = false
    @State private var isDeletingAccount = false

    private var version: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(version) (\(build))"
    }

    var body: some View {
        Form {
            Section("Account") {
                Button("Edit Profile") { isEditingProfile = true }
            }

            Section("About") {
                LabeledContent("Version", value: version)
            }

            Section {
                Button("Sign Out") { isConfirmingSignOut = true }
                    .confirmationDialog(
                        "Sign out of Tummy?",
                        isPresented: $isConfirmingSignOut,
                        titleVisibility: .visible
                    ) {
                        Button("Sign Out", role: .destructive) {
                            Task { try? await context.authStore.signOut() }
                        }
                    }
            }

            Section {
                Button("Delete Account", role: .destructive) { isDeletingAccount = true }
            } footer: {
                Text("Deletes your profile, lists, visits, and photos for good.")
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
                    Text("Your profile, lists, visits, photos, and follows will be deleted. "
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
                            try? await context.authStore.deleteAccount()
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
