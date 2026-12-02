//
//  PaintDetailView.swift
//  PaintBook
//

import SwiftUI
import SwiftData

struct PaintDetailView: View {
    let paint: Paint

    @State private var showingEditor = false

    var body: some View {
        if paint.modelContext == nil || paint.isDeleted {
            ContentUnavailableView("Paint Deleted", systemImage: "trash")
        } else {
            details
        }
    }

    private var details: some View {
        List {
            Group {
                Section {
                    header
                        .listRowInsets(EdgeInsets())
                }

                Section("Color") {
                    LabeledContent("Hex") {
                        HStack(spacing: 10) {
                            Text(paint.swatchRGB.hex).monospaced()
                            CopyButton(text: paint.swatchRGB.hex)
                        }
                    }
                    LabeledContent("RGB") {
                        HStack(spacing: 10) {
                            Text(paint.swatchRGB.rgbText).monospaced()
                            CopyButton(text: paint.swatchRGB.rgbText)
                        }
                    }
                }

                Section("Details") {
                    LabeledContent("Brand", value: display(paint.brand))
                    LabeledContent("Code") {
                        HStack(spacing: 10) {
                            Text(display(paint.code))
                            if !paint.code.isEmpty { CopyButton(text: paint.code) }
                        }
                    }
                    LabeledContent("Room", value: paint.room?.displayName ?? "—")
                    LabeledContent("Added", value: paint.createdAt.formatted(date: .abbreviated, time: .omitted))
                }

                if !paint.photos.isEmpty {
                    Section("Photos") {
                        ScrollView(.horizontal) {
                            HStack(spacing: 10) {
                                ForEach(paint.sortedPhotos) { photo in
                                    PhotoThumbnail(data: photo.data, size: 160)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .scrollIndicators(.hidden)
                    }
                }

                if !paint.notes.isEmpty {
                    Section("Notes") {
                        Text(paint.notes)
                    }
                }

                ShareSection(text: paint.shareSummary,
                             title: paint.displayName,
                             paints: [paint.snapshot])
            }
            .appRowBackground()
        }
        .readableWidth()
        .appBackground(glow: false)
        .navigationTitle(paint.displayName)
#if os(iOS)
        .navigationBarTitleDisplayMode(.inline) // the header already shows the name large
#endif
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") { showingEditor = true }
            }
        }
        .sheet(isPresented: $showingEditor) {
            PaintForm(paint: paint)
        }
    }

    /// The paint's colour filling the top of the screen, with its name and finish on it.
    private var header: some View {
        let foreground: Color = paint.swatchRGB.isLight ? Color.black.opacity(0.82) : .white
        return VStack(alignment: .leading, spacing: 6) {
            Spacer(minLength: 0)
            Text(paint.displayName)
                .font(.largeTitle.bold())
                .lineLimit(2)
                .minimumScaleFactor(0.7)
            if !paint.subtitle.isEmpty {
                Text(paint.subtitle)
                    .font(.title3)
                    .opacity(0.85)
            }
            // All chips on one row when they fit, otherwise the room drops to its own line.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    finishChips
                    roomChip
                }
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) { finishChips }
                    roomChip
                }
            }
            .padding(.top, 6)
        }
        .foregroundStyle(foreground)
        .padding(20)
        .frame(maxWidth: .infinity, minHeight: 260, alignment: .bottomLeading)
        .background(paint.swatch)
    }

    @ViewBuilder
    private var finishChips: some View {
        InfoChip(text: paint.sheen.rawValue)
        InfoChip(text: paint.base.rawValue)
    }

    @ViewBuilder
    private var roomChip: some View {
        if let room = paint.room {
            InfoChip(text: room.displayName, systemImage: room.icon)
        }
    }

    private func display(_ value: String) -> String {
        value.isEmpty ? "—" : value
    }
}
