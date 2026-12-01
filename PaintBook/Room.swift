//
//  Room.swift
//  PaintBook
//

import Foundation
import SwiftData

@Model
final class Room {
    var name: String = ""
    var createdAt: Date = Date.now
    /// SF Symbol name shown for the room (see `RoomIcon.all`).
    var icon: String = RoomIcon.defaultIcon

    /// Deleting a room keeps its paints; they just lose their room.
    @Relationship(deleteRule: .nullify, inverse: \Paint.room)
    var paints: [Paint] = []

    init(name: String, icon: String = RoomIcon.defaultIcon) {
        self.name = name
        self.icon = icon
    }

    var displayName: String {
        name.isEmpty ? "Untitled Room" : name
    }

    var sortedPaints: [Paint] {
        paints.live.sorted { $0.colorName.localizedStandardCompare($1.colorName) == .orderedAscending }
    }

    var shareSummary: String {
        let list = sortedPaints.map { paint in
            "• " + paint.shareSummary.replacingOccurrences(of: "\n", with: "\n  ")
        }
        return ([displayName] + list).joined(separator: "\n")
    }
}

nonisolated enum RoomIcon {
    static let defaultIcon = "house"

    /// Icons offered in the room editor, roughly grouped by kind of space.
    static let all = [
        "house", "sofa", "tv", "fireplace",
        "bed.double", "lamp.table", "teddybear", "figure.and.child.holdinghands",
        "fork.knife", "cup.and.saucer", "refrigerator", "oven",
        "bathtub", "shower", "toilet", "sink",
        "desktopcomputer", "books.vertical", "paintpalette", "dumbbell",
        "washer", "stairs", "door.left.hand.open", "car",
        "tree", "sun.max", "building.2", "star",
    ]

    /// A sensible icon for a room name, used until the person picks one.
    static func suggested(for name: String) -> String? {
        let name = name.lowercased()
        let rules: [(words: [String], icon: String)] = [
            (["kitchen", "pantry"], "fork.knife"),
            (["dining"], "cup.and.saucer"),
            (["bath", "powder", "ensuite"], "bathtub"),
            (["shower"], "shower"),
            (["nursery", "kid", "child", "baby"], "teddybear"),
            (["bed", "guest"], "bed.double"),
            (["living", "family", "lounge", "den"], "sofa"),
            (["tv", "media", "theater", "theatre"], "tv"),
            (["office", "study"], "desktopcomputer"),
            (["library"], "books.vertical"),
            (["gym", "exercise"], "dumbbell"),
            (["laundry", "utility"], "washer"),
            (["stair", "hall", "landing"], "stairs"),
            (["entry", "foyer", "mudroom", "door"], "door.left.hand.open"),
            (["garage"], "car"),
            (["garden", "yard", "exterior", "outside", "patio", "deck", "porch"], "tree"),
            (["studio", "craft", "art"], "paintpalette"),
        ]
        return rules.first { rule in rule.words.contains { name.contains($0) } }?.icon
    }
}
