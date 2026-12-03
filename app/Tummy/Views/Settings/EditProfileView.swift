//
//  EditProfileView.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import PhotosUI
import SwiftUI

/// Your photo, name, @handle, and whether your account is private
struct EditProfileView: View {
    let context: AppContext
    let onClose: () -> Void

    @State private var name: String
    @State private var handle: String
    @State private var isPrivate: Bool
    @State private var photo: Data?
    @State private var photoItem: PhotosPickerItem?
    @State private var error: ProfileError?

    init(context: AppContext, onClose: @escaping () -> Void) {
        self.context = context
        self.onClose = onClose
        let user = context.userStore.currentUser
        _name = State(initialValue: user.name)
        _handle = State(initialValue: user.handle)
        _isPrivate = State(initialValue: user.isPrivate)
        _photo = State(initialValue: user.photo)
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespaces) }
    private var isHandleValid: Bool { User.isValidHandle(handle) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    photoPicker
                }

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
                        ? "Only people you approve can see your places, notes, and photos. "
                            + "People who already follow you stay approved."
                        : "Anyone can see your places, notes, and photos. Turning this off "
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

    /// Your avatar as it will look, with Choose Photo and Remove Photo
    private var photoPicker: some View {
        VStack(spacing: 12) {
            AvatarView(user: preview, diameter: 96)
            HStack(spacing: 16) {
                PhotosPicker(
                    photo == nil ? "Choose Photo" : "Change Photo",
                    selection: $photoItem,
                    matching: .images
                )
                if photo != nil {
                    Button("Remove Photo", role: .destructive) {
                        photo = nil
                        photoItem = nil
                    }
                }
            }
            .buttonStyle(.borderless)
        }
        .frame(maxWidth: .infinity)
        .onChange(of: photoItem) {
            Task { await loadPhoto() }
        }
    }

    /// The current user with the unsaved name and photo, for the avatar preview
    private var preview: User {
        var user = context.userStore.currentUser
        user.name = trimmedName.isEmpty ? user.name : trimmedName
        user.photo = photo
        return user
    }

    private func loadPhoto() async {
        guard let photoItem,
              let data = try? await photoItem.loadTransferable(type: Data.self) else { return }
        photo = ImageScaling.squareThumbnail(data, side: 512)
    }

    private func save() async {
        do {
            try await context.userStore.updateProfile(
                name: trimmedName,
                handle: handle,
                isPrivate: isPrivate,
                photo: photo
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
