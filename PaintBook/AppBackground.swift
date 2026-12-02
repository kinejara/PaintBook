//
//  AppBackground.swift
//  PaintBook
//
//  The app-wide backdrop: neutral warm "paper" so paint colours read true,
//  a faint grain, and a soft accent glow at the top of the main screens.
//

import SwiftUI
import CoreGraphics

struct AppBackground: View {
    /// Shows the accent glow behind the large title. Off for sheets and detail screens.
    var glow = true

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            Color.appBackground

            if glow {
                // Fades out well above the first chip, so nothing tinted sits behind paints.
                RadialGradient(
                    colors: [Color.accentColor.opacity(colorScheme == .dark ? 0.24 : 0.16), .clear],
                    center: UnitPoint(x: 0.15, y: 0),
                    startRadius: 0,
                    endRadius: 360
                )
            }

            if let grain = PaperGrain.image {
                Image(decorative: grain, scale: 2)
                    .resizable(resizingMode: .tile)
                    .opacity(colorScheme == .dark ? 0.05 : 0.035)
                    .blendMode(colorScheme == .dark ? .screen : .multiply)
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// A small tile of random grey noise, made once and repeated across the screen.
private enum PaperGrain {
    static let image: CGImage? = {
        let size = 128
        var pixels = [UInt8](repeating: 0, count: size * size)
        for index in pixels.indices {
            pixels[index] = UInt8.random(in: 0...255)
        }
        guard let provider = CGDataProvider(data: Data(pixels) as CFData) else { return nil }
        return CGImage(
            width: size, height: size,
            bitsPerComponent: 8, bitsPerPixel: 8, bytesPerRow: size,
            space: CGColorSpaceCreateDeviceGray(),
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.none.rawValue),
            provider: provider, decode: nil,
            shouldInterpolate: false, intent: .defaultIntent
        )
    }()
}

extension View {
    /// Puts the paper background behind a screen, replacing the system grey.
    func appBackground(glow: Bool = true) -> some View {
        self
            .scrollContentBackground(.hidden)
            .background { AppBackground(glow: glow) }
    }

    /// Row background for lists and forms drawn on the paper background.
    func appRowBackground() -> some View {
        listRowBackground(Color.appSurface)
    }
}
