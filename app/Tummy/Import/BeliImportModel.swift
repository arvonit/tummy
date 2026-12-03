//
//  BeliImportModel.swift
//  Tummy
//
//  Created by Arvind on 11/27/26.
//

import MapKit

/// One pass through the Beli import: read the file, match each row to an Apple Maps place,
/// let you fix the matches, then add them all to your lists
@Observable
class BeliImportModel {

    enum Phase {
        case intro
        case matching
        case review
        case done(count: Int)
    }

    /// A row and where it stands in review
    struct Entry: Identifiable {
        let row: BeliRow
        /// Where the address is, so a manual search looks near it
        var coordinate: CLLocationCoordinate2D?
        var place: Place?
        var isSkipped = false

        var id: BeliRow.ID { row.id }
        var isReady: Bool { place != nil && row.problem == nil && !isSkipped }
    }

    /// Apple only lets an app make about 50 searches a minute, so matching waits this long
    /// between rows
    static let delayBetweenRows: Duration = .milliseconds(1300)
    /// The top search result is accepted when it's this close to the address
    static let matchDistance: CLLocationDistance = 300

    let context: AppContext
    private(set) var phase = Phase.intro
    private(set) var entries: [Entry] = []
    private(set) var matchedCount = 0
    var errorMessage: String?

    init(context: AppContext) {
        self.context = context
    }

    var readyCount: Int { entries.count { $0.isReady } }
    var ready: [Entry] { entries.filter(\.isReady) }
    var needsReview: [Entry] { entries.filter { !$0.isReady && !$0.isSkipped } }
    var skipped: [Entry] { entries.filter(\.isSkipped) }

    /// Reads the file the importer picked, then matches every row
    func load(from url: URL) async {
        let isScoped = url.startAccessingSecurityScopedResource()
        defer { if isScoped { url.stopAccessingSecurityScopedResource() } }
        do {
            let text = try String(contentsOf: url, encoding: .utf8)
            let rows = try BeliCSV.parse(text)
            entries = rows.map { Entry(row: $0) }
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
            return
        }

        phase = .matching
        matchedCount = 0
        for index in entries.indices {
            if index > 0 { try? await Task.sleep(for: Self.delayBetweenRows) }
            entries[index] = await match(entries[index])
            matchedCount += 1
        }
        phase = .review
    }

    /// Geocodes the address, then accepts the first of Apple's top results whose name matches and
    /// that's near the address
    private func match(_ entry: Entry) async -> Entry {
        var entry = entry
        let row = entry.row
        entry.coordinate = try? await context.placeStore.coordinate(of: row.address)
        guard let coordinate = entry.coordinate else { return entry }

        let region = MKCoordinateRegion(
            center: coordinate,
            latitudinalMeters: 2000,
            longitudinalMeters: 2000
        )
        let results = (try? await context.placeStore.search(row.name, in: region)) ?? []
        entry.place = results.prefix(3).first {
            Self.namesMatch(row.name, $0.name)
                && Self.distance(from: coordinate, to: $0.coordinate) <= Self.matchDistance
        }
        return entry
    }

    func choose(_ place: Place, for id: Entry.ID) {
        guard let index = entries.firstIndex(where: { $0.id == id }) else { return }
        entries[index].place = place
        entries[index].isSkipped = false
    }

    func setSkipped(_ isSkipped: Bool, for id: Entry.ID) {
        guard let index = entries.firstIndex(where: { $0.id == id }) else { return }
        entries[index].isSkipped = isSkipped
    }

    /// Places near the row's address, for picking a match by hand
    func search(_ query: String, near entry: Entry) async -> [Place] {
        let center = entry.coordinate
            ?? context.locationManager.location?.coordinate
            ?? CLLocationCoordinate2D(latitude: 40.7128, longitude: -74.0060)
        let region = MKCoordinateRegion(center: center, latitudinalMeters: 20_000, longitudinalMeters: 20_000)
        return (try? await context.placeStore.search(query, in: region)) ?? []
    }

    func importReady() async {
        let rankings = Self.makeRankings(
            from: ready.compactMap { entry in entry.place.map { (entry.row, $0) } },
            by: context.currentUserID,
            restaurant: context.restaurant(for:),
            now: .now
        )
        do {
            try await context.rankingStore.importRankings(rankings)
            for ranking in rankings {
                await context.removeMyBookmark(for: ranking.restaurant.mapItemID)
            }
            phase = .done(count: rankings.count)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Groups rows into lists by category and bucket, best Beli score first (ties keep file
    /// order), and numbers them so position 0 is the worst. Several rows for one place keep the
    /// first.
    static func makeRankings(
        from matches: [(row: BeliRow, place: Place)],
        by userID: User.ID,
        restaurant: (Place) -> Restaurant,
        now: Date
    ) -> [Ranking] {
        var seen: Set<Place.ID> = []
        let unique = matches.filter { seen.insert($0.place.id).inserted }
        let lists = Dictionary(grouping: unique) { match in
            ListKey(category: match.row.category ?? .restaurant, bucket: match.row.bucket ?? .fine)
        }

        return lists.flatMap { key, list in
            let bestFirst = list.sorted {
                ($0.row.score ?? 0, -$0.row.id) > ($1.row.score ?? 0, -$1.row.id)
            }
            return bestFirst.enumerated().map { index, match in
                let rankedAt = match.row.date ?? now
                return Ranking(
                    id: UUID(),
                    userID: userID,
                    restaurant: restaurant(match.place),
                    category: key.category,
                    bucket: key.bucket,
                    position: bestFirst.count - 1 - index,
                    notes: match.row.notes,
                    rankedAt: rankedAt,
                    updatedAt: now,
                    importedAt: now
                )
            }
        }
    }

    private struct ListKey: Hashable {
        let category: PlaceCategory
        let bucket: Bucket
    }

    /// Lowercased letters and digits only, without a leading "the", so "The Odeon" matches
    /// "Odeon"
    static func normalized(_ name: String) -> String {
        var text = name.lowercased()
        if text.hasPrefix("the ") { text.removeFirst(4) }
        return String(text.filter { $0.isLetter || $0.isNumber })
    }

    static func namesMatch(_ first: String, _ second: String) -> Bool {
        let first = normalized(first)
        let second = normalized(second)
        guard !first.isEmpty, !second.isEmpty else { return false }
        return first.contains(second) || second.contains(first)
    }

    static func distance(
        from first: CLLocationCoordinate2D,
        to second: CLLocationCoordinate2D
    ) -> CLLocationDistance {
        CLLocation(latitude: first.latitude, longitude: first.longitude)
            .distance(from: CLLocation(latitude: second.latitude, longitude: second.longitude))
    }

}
