//
//  ReadableWidth.swift
//  PaintBook
//
//  Keeps lists and forms at a comfortable width on wide screens
//  (unfolded iPhone Duo, iPad, Mac) instead of stretching edge to edge.
//

import SwiftUI

private struct ReadableWidth: ViewModifier {
    var maxWidth: CGFloat
    @State private var width: CGFloat = 0

    func body(content: Content) -> some View {
        Group {
            // Only set margins on wide screens. Setting any value (even 0) replaces the
            // system's own list margins, which would put rows edge to edge on phones.
            if width > maxWidth {
                content.contentMargins(.horizontal, (width - maxWidth) / 2, for: .scrollContent)
            } else {
                content
            }
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }
}

extension View {
    func readableWidth(_ maxWidth: CGFloat = 680) -> some View {
        modifier(ReadableWidth(maxWidth: maxWidth))
    }
}
