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
    var roomIcon: String = RoomIcon.defaultIcon
    var rgb: RGB
    var minHeight: CGFloat = 140

    private var foreground: Color {
        rgb.isLight ? Color.black.opacity(0.82) : .white
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            if let room {
                Label(room, systemImage: roomIcon)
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
                  roomIcon: paint.room?.icon ?? RoomIcon.defaultIcon,
                  rgb: paint.swatchRGB)
    }
}

/// A paint sample chip for the stacked layout. The name and code sit along the top
/// edge, because that strip is all that shows when the next chip overlaps it.
struct PaintChip: View {
    let paint: Paint

    static let height: CGFloat = 150
    /// How much of each chip the next one covers.
    static let overlap: CGFloat = 82
    /// Narrowest a chip gets before the stack drops to fewer columns.
    static let minColumnWidth: CGFloat = 340

    /// Number of side-by-side stacks for a screen width (32pt padding, 20pt between stacks).
    /// iPhone and a closed iPhone Duo: 1. Unfolded Duo: 2. iPad landscape: 3.
    static func columnCount(forWidth width: CGFloat) -> Int {
        max(1, Int((width - 32 + 20) / (minColumnWidth + 20)))
    }

    var body: some View {
        let rgb = paint.swatchRGB
        let foreground: Color = rgb.isLight ? Color.black.opacity(0.82) : .white

        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(paint.displayName)
                        .font(.title3.weight(.semibold))
                        .lineLimit(1)
                    if !paint.brand.isEmpty {
                        Text(paint.brand)
                            .font(.subheadline)
                            .opacity(0.85)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 8)
                if !paint.code.isEmpty {
                    // Like the printed number on a store chip.
                    Text(paint.code)
                        .font(.caption.weight(.bold).monospaced())
                        .foregroundStyle(Color.black.opacity(0.75))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(.white.opacity(0.85), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
            }

            Spacer(minLength: 0)

            HStack(spacing: 8) {
                Text(paint.sheen.rawValue.uppercased())
                    .font(.caption2.weight(.bold))
                    .kerning(0.5)
                if let room = paint.room {
                    Label(room.displayName, systemImage: room.icon)
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                Text(rgb.hex)
                    .font(.caption.monospaced())
            }
            .opacity(0.85)
        }
        .foregroundStyle(foreground)
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: Self.height, maxHeight: Self.height, alignment: .topLeading)
        .background(rgb.color, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(.white.opacity(rgb.isLight ? 0 : 0.12))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(.black.opacity(rgb.isLight ? 0.1 : 0))
        )
        // Shadow cast upward onto the chip underneath.
        .shadow(color: .black.opacity(0.18), radius: 8, y: -3)
        .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// Lifts a chip slightly while it's pressed, like pulling it out of the deck.
struct ChipPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .offset(y: configuration.isPressed ? -10 : 0)
            .animation(.snappy(duration: 0.2), value: configuration.isPressed)
    }
}

/// A rounded label used for sheen, base and room on the detail screen.
struct InfoChip: View {
    let text: String
    var systemImage: String?

    var body: some View {
        Group {
            if let systemImage {
                HStack(spacing: 5) {
                    Image(systemName: systemImage)
                    Text(text)
                }
            } else {
                Text(text)
            }
        }
        .font(.subheadline.weight(.semibold))
        .lineLimit(1)
        .fixedSize()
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

/// Sheet for creating a room or editing one: name plus an icon.
struct RoomEditor: View {
    /// The room to edit, or nil to create a new one.
    var room: Room?
    var onCreate: (Room) -> Void = { _ in }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @State private var name: String
    @State private var icon: String
    /// Once the person taps an icon, stop suggesting one from the name.
    @State private var pickedIcon: Bool

    init(room: Room? = nil, onCreate: @escaping (Room) -> Void = { _ in }) {
        self.room = room
        self.onCreate = onCreate
        _name = State(initialValue: room?.name ?? "")
        _icon = State(initialValue: room?.icon ?? RoomIcon.defaultIcon)
        _pickedIcon = State(initialValue: room != nil)
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                    Section {
                        HStack(spacing: 14) {
                            RoomIconBadge(icon: icon, size: 44)
                            TextField("Name, for example Kitchen", text: $name)
                                .font(.title3)
                        }
                    }

                    Section("Icon") {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 48), spacing: 10)], spacing: 10) {
                            ForEach(RoomIcon.all, id: \.self) { symbol in
                                Button {
                                    icon = symbol
                                    pickedIcon = true
                                } label: {
                                    Image(systemName: symbol)
                                        .font(.title3)
                                        .frame(width: 46, height: 46)
                                        .foregroundStyle(icon == symbol ? Color.white : Color.primary)
                                        .background(icon == symbol ? Color.accentColor : Color.secondary.opacity(0.12),
                                                    in: Circle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(symbol.replacingOccurrences(of: ".", with: " "))
                                .accessibilityAddTraits(icon == symbol ? .isSelected : [])
                            }
                        }
                        .padding(.vertical, 6)
                    }
                }
                .appRowBackground()
            }
            .formStyle(.grouped)
            .readableWidth()
            .appBackground(glow: false)
            .navigationTitle(room == nil ? "New Room" : "Edit Room")
#if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
#endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(room == nil ? "Add" : "Save", action: save)
                        .disabled(trimmedName.isEmpty)
                }
            }
            .onChange(of: name) { _, name in
                if !pickedIcon, let suggestion = RoomIcon.suggested(for: name) {
                    withAnimation(.snappy) { icon = suggestion }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func save() {
        if let room {
            room.name = trimmedName
            room.icon = icon
        } else {
            let room = Room(name: trimmedName, icon: icon)
            modelContext.insert(room)
            onCreate(room)
        }
        dismiss()
    }
}

/// A room's icon in an accent-tinted circle.
struct RoomIconBadge: View {
    let icon: String
    var size: CGFloat = 36

    var body: some View {
        Image(systemName: icon)
            .font(.system(size: size * 0.45, weight: .semibold))
            .foregroundStyle(Color.accentColor)
            .frame(width: size, height: size)
            .background(Color.accentColor.opacity(0.14), in: Circle())
            .accessibilityHidden(true)
    }
}

/// The room's paint colours side by side, like a palette strip.
struct PaletteStrip: View {
    let colors: [Color]
    var height: CGFloat = 44
    var cornerRadius: CGFloat = 10

    var body: some View {
        Group {
            if colors.isEmpty {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(.secondary.opacity(0.4), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                    .overlay {
                        Text("No paints yet")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
            } else {
                HStack(spacing: 0) {
                    ForEach(Array(colors.enumerated()), id: \.offset) { _, color in
                        Rectangle().fill(color)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(.secondary.opacity(0.25))
                )
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

extension View {
    /// Presents the room editor to create a new room.
    func newRoomSheet(isPresented: Binding<Bool>,
                      onCreate: @escaping (Room) -> Void = { _ in }) -> some View {
        sheet(isPresented: isPresented) {
            RoomEditor(onCreate: onCreate)
        }
    }

    /// Presents the room editor for `room` while it's set.
    func editRoomSheet(room: Binding<Room?>) -> some View {
        sheet(item: room) { room in
            RoomEditor(room: room)
        }
    }
}
