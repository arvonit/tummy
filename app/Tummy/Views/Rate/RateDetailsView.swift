//
//  RateDetailsView.swift
//  Tummy
//
//  Created by Arvind on 11/26/26.
//

import PhotosUI
import SwiftUI

/// The first step of the rate flow: which list, how it was, and your notes, dishes, and photos.
/// Editing shows only the notes, dishes, and photos.
struct RateDetailsView: View {
    @Bindable var model: RateFlowModel
    let onClose: () -> Void

    @State private var newDish = ""
    @State private var photoItems: [PhotosPickerItem] = []

    var body: some View {
        Form {
            if !model.isEditing {
                Section {
                    Picker("Add to my list of", selection: $model.category) {
                        ForEach(PlaceCategory.allCases, id: \.self) { category in
                            Label(category.title, systemImage: category.symbolName)
                        }
                    }
                    .pickerStyle(.menu)
                }

                Section("How was it?") {
                    bucketPicker
                }
            }

            Section {
                notesRow
                dishesRow
                photosRow
            }
        }
        .navigationTitle(model.isEditing ? "Edit" : model.place.name)
        .navigationSubtitle(model.isEditing ? model.place.name : model.category.singularTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button(role: .close, action: onClose)
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button {
                Task {
                    if model.isEditing {
                        await model.saveEdit()
                        onClose()
                    } else {
                        await model.confirmDetails()
                    }
                }
            } label: {
                Text(model.isEditing ? "Save" : model.existing == nil ? "Rank" : "Re-rank")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.glassProminent)
            .disabled(model.bucket == nil)
            .padding()
        }
        .onChange(of: photoItems) {
            Task { await model.loadPhotos(from: photoItems) }
        }
    }

    private var bucketPicker: some View {
        HStack {
            ForEach(Bucket.allCases, id: \.self) { bucket in
                let isSelected = model.bucket == bucket
                Button {
                    model.bucket = bucket
                } label: {
                    VStack(spacing: 8) {
                        Circle()
                            .fill(bucket.color.opacity(isSelected ? 1 : 0.35))
                            .frame(width: 64, height: 64)
                            .overlay {
                                if isSelected {
                                    Image(systemName: "checkmark")
                                        .font(.title2.bold())
                                        .foregroundStyle(.white)
                                }
                            }
                        Text(bucket.title)
                            .font(.subheadline)
                            .foregroundStyle(isSelected ? .primary : .secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 4)
        .animation(.spring(duration: 0.25), value: model.bucket)
    }

    private var notesRow: some View {
        Label {
            TextField("Add notes", text: $model.notes, axis: .vertical)
        } icon: {
            Image(systemName: "square.and.pencil")
        }
    }

    private var dishesRow: some View {
        Label {
            VStack(alignment: .leading) {
                TextField("Add favorite dishes", text: $newDish)
                    .submitLabel(.done)
                    .onSubmit(addDish)
                if !model.dishes.isEmpty {
                    chips(model.dishes) { dish in
                        model.dishes.removeAll { $0 == dish }
                    }
                }
            }
        } icon: {
            Image(systemName: "fork.knife")
        }
    }

    private var photosRow: some View {
        Label {
            VStack(alignment: .leading) {
                PhotosPicker(
                    model.photos.isEmpty ? "Add photos" : "Change photos",
                    selection: $photoItems,
                    maxSelectionCount: 5,
                    matching: .images
                )
                if !model.photos.isEmpty {
                    PhotoStripView(photos: model.photos, side: 64)
                }
            }
        } icon: {
            Image(systemName: "camera")
        }
    }

    /// Removable capsules, scrolling sideways when there are many
    private func chips(_ titles: [String], onRemove: @escaping (String) -> Void) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack {
                ForEach(titles, id: \.self) { title in
                    Button { onRemove(title) } label: {
                        Label(title, systemImage: "xmark")
                            .labelStyle(TrailingIconLabelStyle())
                    }
                    .buttonStyle(.bordered)
                    .font(.subheadline)
                }
            }
        }
    }

    private func addDish() {
        let dish = newDish.trimmingCharacters(in: .whitespaces)
        if !dish.isEmpty && !model.dishes.contains(dish) {
            model.dishes.append(dish)
        }
        newDish = ""
    }
}

/// "Title ✕" instead of "✕ Title"
private struct TrailingIconLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.title
            configuration.icon.imageScale(.small)
        }
    }
}

#Preview {
    NavigationStack {
        RateDetailsView(
            model: RateFlowModel(summary: PlaceSummary.samples[3], context: AppContext()),
            onClose: {}
        )
    }
}
