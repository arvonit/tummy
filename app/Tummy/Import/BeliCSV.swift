//
//  BeliCSV.swift
//  Tummy
//
//  Created by Arvind on 11/27/26.
//

import Foundation

/// One place from a Beli export, before it's matched to an Apple Maps place
nonisolated struct BeliRow: Identifiable, Hashable {
    /// The line in the file, which also keeps ties in file order
    let id: Int
    let name: String
    let address: String
    /// The category column as written, for showing what didn't match
    let categoryText: String
    let category: PlaceCategory?
    let score: Double?
    let notes: String
    let date: Date?

    var bucket: Bucket? { score.map(BeliCSV.bucket) }

    /// Why the row can't be imported as is, if anything
    var problem: String? {
        if category == nil { return "Unknown category \"\(categoryText)\"" }
        if score == nil { return "No score between 0 and 10" }
        return nil
    }
}

/// Reads the CSV format described in the import guide: `name`, `address`, `category`, `score`,
/// and optional `notes` and `date` columns, in any order
nonisolated enum BeliCSV {

    enum ParseError: LocalizedError, Equatable {
        case empty
        case missingColumns([String])

        var errorDescription: String? {
            switch self {
            case .empty: "The file has no rows."
            case .missingColumns(let columns):
                "The file needs these columns: \(columns.joined(separator: ", "))."
            }
        }
    }

    static let requiredColumns = ["name", "address", "category", "score"]

    /// Beli's own ranges: 6.8 and up is Liked it, 3.4 and up is It was fine
    static func bucket(for score: Double) -> Bucket {
        if score >= 6.8 { return .like }
        if score >= 3.4 { return .fine }
        return .dislike
    }

    static func parse(_ text: String) throws -> [BeliRow] {
        var records = records(in: text).filter { !$0.allSatisfy(\.isEmpty) }
        guard !records.isEmpty else { throw ParseError.empty }

        let header = records.removeFirst().map {
            $0.trimmingCharacters(in: .whitespaces).lowercased()
        }
        let missing = requiredColumns.filter { !header.contains($0) }
        guard missing.isEmpty else { throw ParseError.missingColumns(missing) }
        guard !records.isEmpty else { throw ParseError.empty }

        func column(_ name: String, in record: [String]) -> String {
            guard let index = header.firstIndex(of: name), index < record.count else { return "" }
            return record[index].trimmingCharacters(in: .whitespacesAndNewlines)
        }

        return records.enumerated().map { index, record in
            let categoryText = column("category", in: record)
            let score = Double(column("score", in: record)).flatMap { (0...10).contains($0) ? $0 : nil }
            return BeliRow(
                // The header is line 1
                id: index + 2,
                name: column("name", in: record),
                address: column("address", in: record),
                categoryText: categoryText,
                category: category(from: categoryText),
                score: score,
                notes: column("notes", in: record),
                date: date(from: column("date", in: record))
            )
        }
    }

    /// Tummy's category names and Beli's, in either form
    static func category(from text: String) -> PlaceCategory? {
        switch text.lowercased() {
        case "restaurant", "restaurants": .restaurant
        case "bar", "bars": .bar
        case "bakery", "bakeries": .bakery
        case "cafe", "cafes", "coffee", "coffee & tea", "coffee and tea": .cafe
        case "dessert", "desserts", "ice cream", "ice cream & dessert", "ice cream and dessert":
            .dessert
        default: nil
        }
    }

    /// 2024-05-31 or 5/31/2024
    static func date(from text: String) -> Date? {
        guard !text.isEmpty else { return nil }
        for format in ["yyyy-MM-dd", "M/d/yyyy", "M/d/yy"] {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.dateFormat = format
            if let date = formatter.date(from: text) { return date }
        }
        return nil
    }

    /// Splits RFC 4180 CSV into records: fields may be quoted, quotes inside are doubled, and
    /// quoted fields can hold commas and line breaks
    static func records(in text: String) -> [[String]] {
        var records: [[String]] = []
        var record: [String] = []
        var field = ""
        var isQuoted = false
        var characters = text.makeIterator()
        var pending: Character?

        while let character = pending ?? characters.next() {
            pending = nil
            if isQuoted {
                if character == "\"" {
                    let next = characters.next()
                    if next == "\"" {
                        field.append("\"")
                    } else {
                        isQuoted = false
                        pending = next
                    }
                } else {
                    field.append(character)
                }
                continue
            }
            switch character {
            case "\"":
                isQuoted = true
            case ",":
                record.append(field)
                field = ""
            // Swift treats CRLF as one Character
            case "\n", "\r\n", "\r":
                record.append(field)
                records.append(record)
                record = []
                field = ""
            default:
                field.append(character)
            }
        }
        if !field.isEmpty || !record.isEmpty {
            record.append(field)
            records.append(record)
        }
        return records
    }
}
