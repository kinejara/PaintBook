//
//  ContentView.swift
//  PaintBook
//
//  Created by Jorge Villanueva on 11/13/26.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Paint.createdAt, order: .reverse) private var paints: [Paint]
    @Query(sort: \Room.name) private var rooms: [Room]

    @State private var showingNewPaint = false
    @State private var showingColorMatch = false
    @State private var searchText = ""
    @State private var roomFilter: Room?
    @State private var sheenFilter: Sheen?
    @AppStorage(SettingsKey.paintSort) private var paintSort: PaintSort = .newest
    @AppStorage(SettingsKey.paintLayout) private var layout: PaintLayout = .stack
    @State private var listWidth: CGFloat = 0

    private var isFiltering: Bool {
        roomFilter != nil || sheenFilter != nil
    }

    private var filteredPaints: [Paint] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        return paintSort.sorted(paints.live).filter { paint in
            if let roomFilter, paint.room != roomFilter { return false }
            if let sheenFilter, paint.sheen != sheenFilter { return false }
            guard !query.isEmpty else { return true }
            return [paint.colorName, paint.brand, paint.code, paint.notes, paint.room?.name ?? ""]
                .contains { $0.localizedStandardContains(query) }
        }
    }

    var body: some View {
        NavigationViewWrapper {
            Group {
                switch layout {
                case .stack: chipStack
                case .grid: cardGrid
                case .list: paintList
                }
            }
            .animation(.snappy, value: filteredPaints.map(\.persistentModelID))
            .overlay { emptyState }
            .appBackground()
            .navigationTitle("Paints")
            .searchable(text: $searchText, prompt: "Name, brand, code or room")
#if os(macOS)
            .navigationSplitViewColumnWidth(min: 220, ideal: 260)
#endif
            .toolbar {
#if os(iOS)
                if layout == .list {
                    ToolbarItem(placement: .topBarLeading) {
                        EditButton()
                    }
                }
#endif
                ToolbarItem {
                    filterMenu
                }
                ToolbarItem {
                    Button {
                        showingColorMatch = true
                    } label: {
                        Label("Match a Color", systemImage: "eyedropper")
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingNewPaint = true
                    } label: {
                        Label("Add Paint", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingNewPaint) {
                PaintForm()
            }
            .sheet(isPresented: $showingColorMatch) {
                ColorMatchView()
            }
            .onChange(of: rooms) { _, rooms in
                // Clear the filter if its room was deleted.
                if let roomFilter, !rooms.contains(roomFilter) { self.roomFilter = nil }
            }
        }
    }

    /// Paint chips stacked like a store fan deck: each card overlaps the one above it,
    /// leaving that card's top strip (name, brand, code) visible.
    /// On wide screens (an unfolded iPhone Duo, iPad, Mac) the paints are split into
    /// several stacks side by side, so each chip keeps a paint-chip shape.
    private var chipStack: some View {
        let paints = filteredPaints.live
        let columns = PaintChip.columnCount(forWidth: listWidth)
        let perColumn = max(1, Int((Double(paints.count) / Double(columns)).rounded(.up)))
        let stacks = stride(from: 0, to: paints.count, by: perColumn).map {
            Array(paints[$0..<min($0 + perColumn, paints.count)])
        }
        return ScrollView {
            HStack(alignment: .top, spacing: 20) {
                ForEach(Array(stacks.enumerated()), id: \.offset) { _, stack in
                    chipColumn(stack)
                }
                // Keep columns the same width when the last one has fewer chips.
                ForEach(stacks.count..<max(columns, stacks.count), id: \.self) { _ in
                    Color.clear.frame(maxWidth: .infinity, maxHeight: 0)
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 12)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { listWidth = $0 }
    }

    private func chipColumn(_ paints: [Paint]) -> some View {
        VStack(spacing: -PaintChip.overlap) {
            ForEach(Array(paints.enumerated()), id: \.element.persistentModelID) { index, paint in
                NavigationLink {
                    PaintDetailView(paint: paint)
                } label: {
                    PaintChip(paint: paint)
                }
                .buttonStyle(ChipPressStyle())
                .zIndex(Double(index)) // later chips sit on top of earlier ones
                .contextMenu {
                    Button("Delete", systemImage: "trash", role: .destructive) {
                        withAnimation { modelContext.delete(paint) }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .top)
    }

    private var cardGrid: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                ForEach(filteredPaints) { paint in
                    if paint.modelContext != nil && !paint.isDeleted {
                        NavigationLink {
                            PaintDetailView(paint: paint)
                        } label: {
                            PaintCard(paint: paint)
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            Button("Delete", systemImage: "trash", role: .destructive) {
                                withAnimation { modelContext.delete(paint) }
                            }
                        }
                    }
                }
            }
            .padding()
        }
    }

    private var paintList: some View {
        List {
            Group {
                ForEach(filteredPaints) { paint in
                    NavigationLink {
                        PaintDetailView(paint: paint)
                    } label: {
                        PaintRow(paint: paint)
                    }
                }
                .onDelete(perform: deletePaints)
            }
            .appRowBackground()
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        if paints.isEmpty {
            ContentUnavailableView("No Paints Yet",
                                   systemImage: "paintpalette",
                                   description: Text("Tap + to add your first paint."))
        } else if filteredPaints.isEmpty {
            if searchText.isEmpty {
                ContentUnavailableView {
                    Label("No Matching Paints", systemImage: "line.3.horizontal.decrease.circle")
                } description: {
                    Text("No paints match the current filters.")
                } actions: {
                    Button("Clear Filters") { clearFilters() }
                }
            } else {
                ContentUnavailableView.search(text: searchText)
            }
        }
    }

    private var filterMenu: some View {
        Menu {
            Picker("Layout", selection: $layout) {
                ForEach(PaintLayout.allCases) { layout in
                    Label(layout.rawValue, systemImage: layout.systemImage).tag(layout)
                }
            }
            .pickerStyle(.inline)
            Divider()
            Picker("Sort By", selection: $paintSort) {
                ForEach(PaintSort.allCases) { sort in
                    Text(sort.rawValue).tag(sort)
                }
            }
            Divider()
            Picker("Room", selection: $roomFilter) {
                Text("All Rooms").tag(nil as Room?)
                ForEach(rooms.live) { room in
                    Label(room.displayName, systemImage: room.icon).tag(room as Room?)
                }
            }
            Picker("Sheen", selection: $sheenFilter) {
                Text("All Sheens").tag(nil as Sheen?)
                ForEach(Sheen.allCases) { sheen in
                    Text(sheen.rawValue).tag(sheen as Sheen?)
                }
            }
            if isFiltering {
                Divider()
                Button("Clear Filters", systemImage: "xmark") { clearFilters() }
            }
        } label: {
            Label("View Options", systemImage: isFiltering
                  ? "line.3.horizontal.decrease.circle.fill"
                  : "line.3.horizontal.decrease.circle")
        }
    }

    private func clearFilters() {
        roomFilter = nil
        sheenFilter = nil
    }

    private func deletePaints(offsets: IndexSet) {
        let visible = filteredPaints
        withAnimation {
            for index in offsets {
                modelContext.delete(visible[index])
            }
        }
    }
}

struct NavigationViewWrapper<Content: View>: View {
    let content: () -> Content

    var body: some View {
#if os(macOS)
        NavigationSplitView {
            content()
        } detail: {
            Text("Select a paint")
        }
#else
        NavigationStack {
            content()
        }
#endif
    }
}

#Preview {
    ContentView()
        .modelContainer(for: Paint.self, inMemory: true)
}
