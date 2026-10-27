import SwiftUI

enum Palette {
    static let navy = Color(red: 14/255, green: 29/255, blue: 45/255)
    static let blue = Color(red: 22/255, green: 58/255, blue: 77/255)
    static let text = Color(red: 237/255, green: 246/255, blue: 250/255)
    static let quiet = Color(red: 179/255, green: 203/255, blue: 211/255)
    static let accent = Color(red: 155/255, green: 203/255, blue: 215/255)
    static let neon = Color(red: 138/255, green: 229/255, blue: 218/255)
    static let danger = Color(red: 255/255, green: 178/255, blue: 178/255)
}

struct GlassCard<Content: View>: View {
    var padding: CGFloat = 14
    var tint: Color = Palette.accent
    let content: Content

    init(padding: CGFloat = 14, tint: Color = Palette.accent, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.tint = tint
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Palette.blue.opacity(0.70), in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18)
                .stroke(tint.opacity(0.28), lineWidth: 1))
    }
}

struct NeonButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .fontWeight(.semibold)
            .foregroundStyle(Palette.navy)
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Palette.neon.opacity(configuration.isPressed ? 0.72 : 1),
                        in: RoundedRectangle(cornerRadius: 12))
            .shadow(color: Palette.neon.opacity(configuration.isPressed ? 0.06 : 0.19), radius: 8)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

struct RainBackground: View {
    let enabled: Bool
    @Environment(\.accessibilityReduceMotion) private var reducedMotion

    var body: some View {
        if enabled && !reducedMotion {
            TimelineView(.animation(minimumInterval: 1.0/24.0)) { timeline in
                Canvas(opaque: false) { context, size in
                    let seconds = timeline.date.timeIntervalSinceReferenceDate
                    for i in 0..<52 {
                        let seed = Double(i)
                        let x = CGFloat((seed * 0.61803398875 + 0.13).truncatingRemainder(dividingBy: 1)) * size.width
                        let speed = 72.0 + (seed * 11.73).truncatingRemainder(dividingBy: 48)
                        let y = CGFloat((seconds * speed + seed * 77.3)
                            .truncatingRemainder(dividingBy: Double(size.height + 70))) - 50
                        var line = Path()
                        line.move(to: CGPoint(x: x, y: y))
                        line.addLine(to: CGPoint(x: x-5, y: y+25))
                        context.stroke(line, with: .color(Palette.accent.opacity(0.15)), lineWidth: 1)
                    }
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}

extension View {
    func darkInput() -> some View {
        self
            .foregroundStyle(Palette.text)
            .tint(Palette.neon)
            .padding(12)
            .background(Palette.navy.opacity(0.55), in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Palette.accent.opacity(0.45)))
    }
}
