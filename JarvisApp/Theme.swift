import SwiftUI

/// ジャービス風HUDの共通テーマ（オリジナル表現）。
enum HUDTheme {
    static let background = Color(red: 0.008, green: 0.043, blue: 0.078)
    static let panel = Color(red: 0.02, green: 0.10, blue: 0.16).opacity(0.72)
    static let accent = Color(red: 0.25, green: 0.85, blue: 1.0)
    static let accentDim = Color(red: 0.25, green: 0.85, blue: 1.0).opacity(0.35)
    static let textPrimary = Color.white
    static let textSecondary = Color(red: 0.65, green: 0.82, blue: 0.92)
}

struct HUDPanel<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(HUDTheme.panel)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(HUDTheme.accentDim, lineWidth: 1)
            )
    }
}

struct HUDSectionTitle: View {
    let title: String
    let systemImage: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: systemImage)
                .foregroundStyle(HUDTheme.accent)
            Text(title)
                .font(.headline)
                .foregroundStyle(HUDTheme.textPrimary)
            Spacer()
        }
    }
}

/// 回転するリングを持つアークリアクター風コア（図形のみのオリジナル表現）。
struct ArcCoreView: View {
    var size: CGFloat = 150

    @State private var rotation: Double = 0
    @State private var pulse = false

    var body: some View {
        ZStack {
            Circle()
                .stroke(HUDTheme.accent.opacity(0.18), lineWidth: size * 0.10)
                .frame(width: size, height: size)
                .blur(radius: 6)

            Circle()
                .trim(from: 0, to: 0.72)
                .stroke(
                    HUDTheme.accent,
                    style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [10, 7])
                )
                .frame(width: size, height: size)
                .rotationEffect(.degrees(rotation))

            Circle()
                .trim(from: 0.15, to: 0.85)
                .stroke(HUDTheme.accent.opacity(0.65), style: StrokeStyle(lineWidth: 2, lineCap: .round))
                .frame(width: size * 0.78, height: size * 0.78)
                .rotationEffect(.degrees(-rotation * 0.7))

            Circle()
                .stroke(HUDTheme.accent.opacity(0.5), lineWidth: 1.5)
                .frame(width: size * 0.58, height: size * 0.58)

            Circle()
                .fill(
                    RadialGradient(
                        colors: [.white, HUDTheme.accent, HUDTheme.accent.opacity(0.15)],
                        center: .center,
                        startRadius: 0,
                        endRadius: size * 0.24
                    )
                )
                .frame(width: size * 0.42, height: size * 0.42)
                .scaleEffect(pulse ? 1.06 : 0.96)
                .shadow(color: HUDTheme.accent.opacity(0.85), radius: 18)
        }
        .frame(width: size * 1.15, height: size * 1.15)
        .onAppear {
            withAnimation(.linear(duration: 14).repeatForever(autoreverses: false)) {
                rotation = 360
            }
            withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
        .accessibilityHidden(true)
    }
}

struct HUDBackground: View {
    var body: some View {
        ZStack {
            HUDTheme.background
            RadialGradient(
                colors: [HUDTheme.accent.opacity(0.16), .clear],
                center: .top,
                startRadius: 0,
                endRadius: 520
            )
        }
        .ignoresSafeArea()
    }
}
