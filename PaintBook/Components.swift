//
//  Components.swift
//  PaintBook
//
//  Small views shared across screens.
//

import SwiftUI
import SwiftData
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

extension Array where Element: PersistentModel {
    /// Drops models that were deleted (for example by "Replace Everything" in a restore).
    /// Views can still hold them for a moment, and reading their properties then crashes.
    var live: [Element] {
        filter { $0.modelContext != nil && !$0.isDeleted }
    }
}

/// A colour chip with a faint outline so white and very light colours stay visible.
struct SwatchView: View {
    let color: Color
    var cornerRadius: CGFloat = 8

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(color)
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .strokeBorder(.secondary.opacity(0.3))
            )
    }
}

/// A paint-chip style card: filled with the colour, text on top in black or white
/// depending on how light the colour is.
struct PaintCard: View {
    var name: String
    var subtitle: String
    var sheen: String
    var room: String?
    var rgb: RGB
    var minHeight: CGFloat = 140

    private var foreground: Color {
        rgb.isLight ? Color.black.opacity(0.82) : .white
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            if let room {
                Label(room, systemImage: "house")
                    .font(.caption2.weight(.semibold))
                    .labelStyle(.titleAndIcon)
                    .opacity(0.85)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            Text(name)
                .font(.headline)
                .lineLimit(2)
            if !subtitle.isEmpty {
                Text(subtitle)
                    .font(.caption)
                    .opacity(0.85)
                    .lineLimit(1)
            }
            Text(sheen.uppercased())
                .font(.caption2.weight(.bold))
                .kerning(0.5)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(foreground.opacity(0.16), in: Capsule())
                .padding(.top, 4)
        }
        .foregroundStyle(foreground)
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .topLeading)
        .background(rgb.color, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(.secondary.opacity(0.25))
        )
        .shadow(color: .black.opacity(0.08), radius: 6, y: 3)
        .accessibilityElement(children: .combine)
    }
}

extension PaintCard {
    init(paint: Paint) {
        self.init(name: paint.displayName,
                  subtitle: paint.subtitle,
                  sheen: paint.sheen.rawValue,
                  room: paint.room?.displayName,
                  rgb: paint.swatchRGB)
    }
}

/// A rounded label used for sheen, base and room on the detail screen.
struct InfoChip: View {
    let text: String
    var systemImage: String?

    var body: some View {
        Group {
            if let systemImage {
                Label(text, systemImage: systemImage)
            } else {
                Text(text)
            }
        }
        .font(.subheadline.weight(.semibold))
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(.ultraThinMaterial, in: Capsule())
    }
}

enum Clipboard {
    static func copy(_ text: String) {
#if os(iOS)
        UIPasteboard.general.string = text
#elseif os(macOS)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
#endif
    }
}

/// A button that copies `text` and briefly shows a checkmark.
struct CopyButton: View {
    let text: String
    @State private var copied = false

    var body: some View {
        Button {
            Clipboard.copy(text)
            copied = true
            Task {
                try? await Task.sleep(for: .seconds(1.5))
                copied = false
            }
        } label: {
            Image(systemName: copied ? "checkmark" : "doc.on.doc")
                .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(copied ? "Copied" : "Copy \(text)")
        .sensoryFeedback(.success, trigger: copied) { _, new in new }
    }
}

struct PaintRow: View {
    let paint: Paint
    var showsRoom = true

    var body: some View {
        // SwiftUI can redraw a row once more after its paint is deleted.
        if paint.modelContext == nil || paint.isDeleted {
            EmptyView()
        } else {
            content
        }
    }

    private var content: some View {
        HStack(spacing: 12) {
            SwatchView(color: paint.swatch, cornerRadius: 18)
                .frame(width: 36, height: 36)

            VStack(alignment: .leading, spacing: 2) {
                Text(paint.displayName)
                    .font(.headline)
                if !paint.subtitle.isEmpty {
                    Text(paint.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(paint.sheen.rawValue)
                if showsRoom, let room = paint.room {
                    Text(room.displayName)
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }
}

/// Adds an alert that asks for a room name and saves the new room.
private struct NewRoomAlert: ViewModifier {
    @Binding var isPresented: Bool
    var onCreate: (Room) -> Void

    @Environment(\.modelContext) private var modelContext
    @State private var name = ""

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func body(content: Content) -> some View {
        content.alert("New Room", isPresented: $isPresented) {
            TextField("Name", text: $name)
            Button("Cancel", role: .cancel) { name = "" }
            // Alerts don't refresh a button's disabled state while typing,
            // so an empty name is ignored here instead.
            Button("Add") {
                guard !trimmedName.isEmpty else { return }
                let room = Room(name: trimmedName)
                modelContext.insert(room)
                onCreate(room)
                name = ""
            }
        } message: {
            Text("For example Kitchen or Guest Bedroom.")
        }
    }
}

/// Adds an alert that renames `room` while it's set, prefilled with the current name.
private struct RenameRoomAlert: ViewModifier {
    @Binding var room: Room?
    @State private var name = ""

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func body(content: Content) -> some View {
        content
            .alert("Rename Room", isPresented: Binding(
                get: { room != nil },
                set: { if !$0 { room = nil } }
            )) {
                TextField("Name", text: $name)
                Button("Cancel", role: .cancel) {}
                // An empty name is ignored (alerts don't refresh a disabled state while typing).
                Button("Save") {
                    guard !trimmedName.isEmpty else { return }
                    room?.name = trimmedName
                }
            }
            .onChange(of: room, initial: true) { _, room in
                name = room?.name ?? ""
            }
    }
}

extension View {
    func renameRoomAlert(room: Binding<Room?>) -> some View {
        modifier(RenameRoomAlert(room: room))
    }

    func newRoomAlert(isPresented: Binding<Bool>,
                      onCreate: @escaping (Room) -> Void = { _ in }) -> some View {
        modifier(NewRoomAlert(isPresented: isPresented, onCreate: onCreate))
    }
}
