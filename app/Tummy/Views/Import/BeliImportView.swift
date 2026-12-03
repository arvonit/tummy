//
//  BeliImportView.swift
//  Tummy
//
//  Created by Arvind on 11/27/26.
//

import SwiftUI
import UniformTypeIdentifiers

/// The Beli import sheet: how to get the file, matching progress, review, and done
struct BeliImportView: View {
    @State private var model: BeliImportModel
    let onClose: () -> Void

    @State private var isPickingFile = false
    @State private var editing: BeliImportModel.Entry?

    init(context: AppContext, onClose: @escaping () -> Void) {
        _model = State(initialValue: BeliImportModel(context: context))
        self.onClose = onClose
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Import from Beli")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close, action: onClose)
                    }
                }
        }
        // Swiping down mid-import would lose the matches
        .interactiveDismissDisabled(!isIntro)
        .sheet(item: $editing) { entry in
            BeliMatchSearchView(model: model, entry: entry) { editing = nil }
        }
    }

    private var isIntro: Bool {
        if case .intro = model.phase { true } else { false }
    }

    @ViewBuilder
    private var content: some View {
        switch model.phase {
        case .intro:
            intro
        case .matching:
            ProgressView(
                "Finding places…",
                value: Double(model.matchedCount),
                total: Double(max(model.entries.count, 1))
            )
            .padding(32)
        case .review:
            review
        case .done(let count):
            ContentUnavailableView {
                Label("Imported \(count) Places", systemImage: "checkmark.circle")
            } description: {
                Text("They're in My Lists, ordered by your Beli scores. Re-rank any that look off.")
            } actions: {
                Button("Done", action: onClose)
                    .buttonStyle(.glassProminent)
            }
        }
    }

    private var intro: some View {
        Form {
            Section {
                Text("Bring your Beli rankings into Tummy with a CSV file. Beli has no export "
                    + "button, so make the file one of these ways:")
                Label("Run an unofficial exporter, such as beli-client, on your own account",
                      systemImage: "terminal")
                Label("Ask Beli for a copy of your data and turn it into a CSV",
                      systemImage: "envelope")
                Label("Type it into a spreadsheet and export it as CSV", systemImage: "tablecells")
            }

            Section {
                LabeledContent("Required", value: "name, address, category, score")
                LabeledContent("Optional", value: "notes, date")
            } header: {
                Text("Columns")
            } footer: {
                Text("Scores of 6.8 and up go in Liked it, 3.4 to 6.7 in It was fine, and the "
                    + "rest in Didn't like it. Tummy never asks for your Beli password.")
            }

            if let errorMessage = model.errorMessage {
                Section {
                    Text(errorMessage)
                        .foregroundStyle(.red)
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            primaryButton("Choose CSV File") { isPickingFile = true }
        }
        // Kept off the view with `.sheet`, since two presenters on one view can clash
        .fileImporter(isPresented: $isPickingFile, allowedContentTypes: [.commaSeparatedText]) {
            result in
            guard case .success(let url) = result else { return }
            Task { await model.load(from: url) }
        }
    }

    private var review: some View {
        List {
            reviewSection("Needs Review", model.needsReview)
            reviewSection("Matched", model.ready)
            reviewSection("Skipped", model.skipped)
        }
        .safeAreaInset(edge: .bottom) {
            primaryButton("Import \(model.readyCount) Places") {
                Task { await model.importReady() }
            }
            .disabled(model.readyCount == 0)
        }
    }

    @ViewBuilder
    private func reviewSection(_ title: String, _ entries: [BeliImportModel.Entry]) -> some View {
        if !entries.isEmpty {
            Section("\(title) (\(entries.count))") {
                ForEach(entries) { entry in
                    Button { editing = entry } label: {
                        BeliImportRowView(entry: entry)
                    }
                    .tint(.primary)
                    .swipeActions {
                        if entry.isSkipped {
                            Button("Include") { model.setSkipped(false, for: entry.id) }
                                .tint(.blue)
                        } else {
                            Button("Skip") { model.setSkipped(true, for: entry.id) }
                        }
                    }
                }
            }
        }
    }

    private func primaryButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
        }
        .buttonStyle(.glassProminent)
        .padding()
    }
}

/// A file row: the name and Beli score, then its match or what's wrong with it
private struct BeliImportRowView: View {
    let entry: BeliImportModel.Entry

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.row.name)
                    .font(.body.bold())
                Group {
                    if let problem = entry.row.problem {
                        Text(problem).foregroundStyle(.red)
                    } else if let place = entry.place {
                        Text("\(place.name) · \(place.city)")
                    } else {
                        Text("No match for \(entry.row.address)")
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
            Spacer()
            if let score = entry.row.score {
                Text(score.formatted(.number.precision(.fractionLength(1))))
                    .font(.headline)
                    .foregroundStyle(BeliCSV.bucket(for: score).color)
            }
        }
    }
}

/// Searches near the row's address so you can pick the right place or skip it
private struct BeliMatchSearchView: View {
    let model: BeliImportModel
    let entry: BeliImportModel.Entry
    let onClose: () -> Void

    @State private var query: String
    @State private var results: [Place] = []

    init(model: BeliImportModel, entry: BeliImportModel.Entry, onClose: @escaping () -> Void) {
        self.model = model
        self.entry = entry
        self.onClose = onClose
        _query = State(initialValue: entry.row.name)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    LabeledContent("Address", value: entry.row.address)
                    LabeledContent("Category", value: entry.row.categoryText)
                    if !entry.row.notes.isEmpty {
                        Text(entry.row.notes)
                    }
                }
                Section("Apple Maps") {
                    ForEach(results) { place in
                        Button {
                            model.choose(place, for: entry.id)
                            onClose()
                        } label: {
                            VStack(alignment: .leading) {
                                Text(place.name)
                                Text(place.city)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .tint(.primary)
                    }
                }
                Section {
                    Button("Skip This Place", role: .destructive) {
                        model.setSkipped(true, for: entry.id)
                        onClose()
                    }
                }
            }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always))
            .onSubmit(of: .search) { Task { await search() } }
            .task { await search() }
            .navigationTitle(entry.row.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close, action: onClose)
                }
            }
        }
    }

    private func search() async {
        results = await model.search(query, near: entry)
    }
}

#Preview {
    BeliImportView(context: AppContext(), onClose: {})
}
