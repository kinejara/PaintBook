//
//  RoomsView.swift
//  PaintBook
//

import SwiftUI
import SwiftData

struct RoomsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Room.name) private var rooms: [Room]
    @State private var showingNewRoom = false
    @State private var roomToEdit: Room?

    var body: some View {
        NavigationStack {
            List {
                Group {
                    ForEach(rooms.live) { room in
                        NavigationLink {
                            RoomDetailView(room: room)
                        } label: {
                            RoomRow(room: room)
                        }
                        .swipeActions(edge: .leading) {
                            Button("Edit", systemImage: "pencil") { roomToEdit = room }
                                .tint(.accentColor)
                        }
                        .contextMenu {
                            Button("Edit Room", systemImage: "pencil") { roomToEdit = room }
                        }
                    }
                    .onDelete(perform: deleteRooms)
                }
                .appRowBackground()
            }
            .overlay {
                if rooms.isEmpty {
                    ContentUnavailableView("No Rooms Yet",
                                           systemImage: "house",
                                           description: Text("Add rooms to group the paints used in each space."))
                }
            }
            .readableWidth()
            .appBackground()
            .navigationTitle("Rooms")
            .toolbar {
#if os(iOS)
                ToolbarItem(placement: .topBarLeading) {
                    EditButton()
                }
#endif
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingNewRoom = true
                    } label: {
                        Label("Add Room", systemImage: "plus")
                    }
                }
            }
            .newRoomSheet(isPresented: $showingNewRoom)
            .editRoomSheet(room: $roomToEdit)
        }
    }

    private func deleteRooms(offsets: IndexSet) {
        withAnimation {
            for index in offsets {
                modelContext.delete(rooms.live[index]) // its paints are kept, just unassigned
            }
        }
    }
}

private struct RoomRow: View {
    let room: Room

    var body: some View {
        if room.modelContext == nil || room.isDeleted {
            EmptyView()
        } else {
            content
        }
    }

    private var content: some View {
        let paints = room.sortedPaints
        return VStack(alignment: .leading, spacing: 10) {
            PaletteStrip(colors: paints.prefix(8).map(\.swatch))
            HStack(spacing: 10) {
                RoomIconBadge(icon: room.icon)
                VStack(alignment: .leading, spacing: 1) {
                    Text(room.displayName).font(.headline)
                    Text(paints.count == 1 ? "1 paint" : "\(paints.count) paints")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 6)
    }
}

struct RoomDetailView: View {
    let room: Room
    @State private var showingNewPaint = false
    @State private var roomToEdit: Room?

    var body: some View {
        if room.modelContext == nil || room.isDeleted {
            ContentUnavailableView("Room Deleted", systemImage: "trash")
        } else {
            details
        }
    }

    private var details: some View {
        List {
            Group {
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        PaletteStrip(colors: room.sortedPaints.map(\.swatch), height: 72, cornerRadius: 14)
                        HStack(spacing: 10) {
                            RoomIconBadge(icon: room.icon, size: 40)
                            Text(room.sortedPaints.count == 1 ? "1 paint" : "\(room.sortedPaints.count) paints")
                                .font(.headline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 6)
                }

                if room.sortedPaints.isEmpty {
                    Section {
                        Text("Tap + to add a paint, or pick this room when editing a paint.")
                            .foregroundStyle(.secondary)
                    }
                }

                ForEach(room.sortedPaints) { paint in
                    NavigationLink {
                        PaintDetailView(paint: paint)
                    } label: {
                        PaintRow(paint: paint, showsRoom: false)
                    }
                    .swipeActions {
                        Button("Remove", systemImage: "minus.circle") {
                            withAnimation { paint.room = nil }
                        }
                        .tint(.orange)
                    }
                }

                if !room.paints.isEmpty {
                    ShareSection(text: room.shareSummary,
                                 title: room.displayName,
                                 paints: room.sortedPaints.map(\.snapshot))
                }
            }
            .appRowBackground()
        }
        .readableWidth()
        .appBackground(glow: false)
        .navigationTitle(room.displayName)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") { roomToEdit = room }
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
            PaintForm(room: room)
        }
        .editRoomSheet(room: $roomToEdit)
    }
}
