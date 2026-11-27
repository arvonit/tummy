//
//  EditProfileView.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import SwiftUI

/// Your name, @handle, and whether your account is private
struct EditProfileView: View {
    let context: AppContext
    let onClose: () -> Void

    @State private var name: String
    @State private var handle: String
    @State private var isPrivate: Bool
    @State private var error: ProfileError?

    init(context: AppContext, onClose: @escaping () -> Void) {
        self.context = context
        self.onClose = onClose
        let user = context.userStore.currentUser
        _name = State(initialValue: user.name)
        _handle = State(initialValue: user.handle)
        _isPrivate = State(initialValue: user.isPrivate)
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespaces) }
    private var isHandleValid: Bool { User.isValidHandle(handle) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $name)
                        .textContentType(.name)
                    HStack(spacing: 2) {
                        Text("@").foregroundStyle(.secondary)
                        TextField("handle", text: $handle)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .onChange(of: handle) { error = nil }
                    }
                } footer: {
                    if !handle.isEmpty && !isHandleValid {
                        Text(ProfileError.invalidHandle.localizedDescription)
                    } else if let error {
                        Text(error.localizedDescription).foregroundStyle(.red)
                    }
                }

                Section {
                    Toggle("Private Account", isOn: $isPrivate)
                } footer: {
                    Text(isPrivate
                        ? "Only people you approve can see your places, visits, and photos. "
                            + "People who already follow you stay approved."
                        : "Anyone can see your places, visits, and photos. Turning this off "
                            + "approves any pending follow requests.")
                }
            }
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onClose)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { Task { await save() } }
                        .disabled(trimmedName.isEmpty || !isHandleValid)
                }
            }
        }
    }

    private func save() async {
        do {
            try await context.userStore.updateProfile(
                name: trimmedName,
                handle: handle,
                isPrivate: isPrivate
            )
            onClose()
        } catch let profileError as ProfileError {
            error = profileError
        } catch {
            print("Failed to update profile: \(error)")
        }
    }
}

#Preview {
    EditProfileView(context: AppContext(), onClose: {})
}
