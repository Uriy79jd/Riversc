import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
    }
    static let ink = Color(hex: 0x10271A)
    static let note = Color(hex: 0xC9E7CC)
    static let copper = Color(hex: 0xF0965A)
}

extension Font {
    static func till(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .rounded).monospacedDigit()
    }
}

extension Piece {
    /// The color the whole screen leans toward while this pile is being counted.
    var tone: Color {
        switch id {
        case "c1": return Color(hex: 0xF7B98F)
        case "c5": return Color(hex: 0xA9D3E8)
        case "c10": return Color(hex: 0xB9C4F2)
        case "c25": return Color(hex: 0x9FDCD2)
        case "c50": return Color(hex: 0xC5D0DA)
        case "c100": return Color(hex: 0xF5DB8C)
        case "r1": return Color(hex: 0xF3A79C)
        case "r5": return Color(hex: 0xA3C6F3)
        case "r10": return Color(hex: 0xA2DBAF)
        case "r25": return Color(hex: 0xF8C48C)
        case "b1": return Color(hex: 0xBFDDB4)
        case "b2": return Color(hex: 0xDDDA9F)
        case "b5": return Color(hex: 0xD2BCE8)
        case "b10": return Color(hex: 0xF6CE92)
        case "b20": return Color(hex: 0xA3DDB4)
        case "b50": return Color(hex: 0xF1B4BA)
        default: return Color(hex: 0xA0D0EA)
        }
    }
}

/// One piece of money, drawn at any size. `size` is the width of a quarter.
struct PieceArt: View {
    let piece: Piece
    var size: CGFloat = 46
    var body: some View {
        switch piece.kind {
        case .coin: CoinArt(piece: piece, base: size)
        case .roll: RollArt(piece: piece, width: size * 1.45)
        case .bill: BillArt(piece: piece, width: size * 1.8)
        }
    }
}

struct CoinArt: View {
    let piece: Piece
    let base: CGFloat

    // Real relative sizes: a dime is the smallest, a half dollar the biggest.
    private var d: CGFloat {
        switch piece.id {
        case "c1": return base * 0.80
        case "c5": return base * 0.88
        case "c10": return base * 0.75
        case "c50": return base * 1.10
        case "c100": return base * 1.05
        default: return base
        }
    }
    private var tones: (light: Color, mid: Color, dark: Color) {
        switch piece.id {
        case "c1": return (Color(hex: 0xFBC29B), Color(hex: 0xC26B3B), Color(hex: 0x4A200C))
        case "c100": return (Color(hex: 0xFBE6A4), Color(hex: 0xC79B39), Color(hex: 0x4A3508))
        default: return (Color(hex: 0xFCFDFD), Color(hex: 0xA5AFB6), Color(hex: 0x262C30))
        }
    }

    var body: some View {
        let t = tones
        ZStack {
            Circle().fill(t.mid).brightness(-0.25).offset(y: d * 0.07)
            Circle().fill(LinearGradient(colors: [t.light, t.mid], startPoint: .topLeading, endPoint: .bottomTrailing))
            Circle().strokeBorder(
                LinearGradient(colors: [Color.white.opacity(0.95), t.mid], startPoint: .topLeading, endPoint: .bottomTrailing),
                lineWidth: d * 0.055)
            Circle().inset(by: d * 0.1)
                .stroke(t.dark.opacity(0.35), style: StrokeStyle(lineWidth: d * 0.022, lineCap: .round, dash: [0.1, d * 0.055]))
            Circle()
                .fill(LinearGradient(colors: [t.mid.opacity(0.35), t.light.opacity(0.6)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: d * 0.7, height: d * 0.7)
            Text(piece.face).font(.till(d * 0.34, .heavy)).foregroundStyle(t.dark)
                .shadow(color: Color.white.opacity(0.7), radius: 0, y: d * 0.015)
        }
        .frame(width: d, height: d)
    }
}

struct RollArt: View {
    let piece: Piece
    let width: CGFloat

    // The usual US bank wrapper colors.
    private var wrap: Color {
        switch piece.id {
        case "r1": return Color(hex: 0xD9483B)
        case "r5": return Color(hex: 0x3F7FD6)
        case "r10": return Color(hex: 0x3FA35B)
        default: return Color(hex: 0xEE8A2C)
        }
    }

    var body: some View {
        let metal = piece.id == "r1" ? Color(hex: 0xC97A4C) : Color(hex: 0xB9C1C7)
        ZStack {
            RoundedRectangle(cornerRadius: width * 0.07).fill(metal)
            Rectangle().fill(Color(hex: 0xFBF8F0)).padding(.horizontal, width * 0.07)
            HStack(spacing: 0) {
                Rectangle().fill(wrap).frame(width: width * 0.11)
                Spacer(minLength: 0)
                Rectangle().fill(wrap).frame(width: width * 0.11)
            }
            .padding(.horizontal, width * 0.11)
            Text(piece.face).font(.till(width * 0.19, .heavy)).foregroundStyle(Color.ink)
            LinearGradient(colors: [Color.white.opacity(0.5), Color.clear, Color.black.opacity(0.28)], startPoint: .top, endPoint: .bottom)
                .clipShape(RoundedRectangle(cornerRadius: width * 0.07))
        }
        .frame(width: width, height: width * 0.4)
    }
}

struct BillArt: View {
    let piece: Piece
    let width: CGFloat

    var body: some View {
        let h = width * 0.46
        ZStack {
            RoundedRectangle(cornerRadius: width * 0.045)
                .fill(LinearGradient(colors: [piece.tone.mix(with: .white, by: 0.45), piece.tone], startPoint: .topLeading, endPoint: .bottomTrailing))
            // Fine engraved waves, like the background of a banknote.
            Canvas { ctx, box in
                for i in 0..<7 {
                    var line = Path()
                    let mid = box.height * (0.14 + 0.12 * CGFloat(i))
                    line.move(to: CGPoint(x: 0, y: mid))
                    for x in stride(from: CGFloat(0), through: box.width, by: 2) {
                        let wave = sin(x / box.width * .pi * 6 + CGFloat(i) * 0.7) * box.height * 0.05
                        line.addLine(to: CGPoint(x: x, y: mid + wave))
                    }
                    ctx.stroke(line, with: .color(Color.ink.opacity(0.16)), lineWidth: 0.6)
                }
            }
            .padding(width * 0.05)
            RoundedRectangle(cornerRadius: width * 0.02).inset(by: width * 0.04)
                .stroke(Color.ink.opacity(0.45), lineWidth: max(0.8, width * 0.01))
            Ellipse().fill(Color.white.opacity(0.75)).frame(width: width * 0.5, height: h * 0.72)
            Ellipse().stroke(Color.ink.opacity(0.4), lineWidth: 0.8).frame(width: width * 0.46, height: h * 0.64)
            Text(piece.face).font(.till(width * 0.19, .heavy)).foregroundStyle(Color.ink)
            RoundedRectangle(cornerRadius: width * 0.045).strokeBorder(Color.white.opacity(0.6), lineWidth: 0.8)
        }
        .frame(width: width, height: h)
    }
}

/// A piece with more of itself stacked underneath as the count goes up.
struct PileArt: View {
    let piece: Piece
    let count: Int
    var size: CGFloat = 46
    @Environment(\.accessibilityReduceMotion) private var still

    private var layers: Int {
        switch count {
        case ...1: return 0
        case 2...4: return 1
        case 5...14: return 2
        case 15...39: return 3
        default: return 4
        }
    }

    var body: some View {
        ZStack {
            ForEach(Array((0..<layers).reversed()), id: \.self) { i in
                PieceArt(piece: piece, size: size)
                    .brightness(-0.05 * Double(i + 1))
                    .rotationEffect(.degrees(piece.kind == .coin ? 0 : (i.isMultiple(of: 2) ? 3 : -3)))
                    .offset(x: i.isMultiple(of: 2) ? 1.5 : -1.5, y: CGFloat(i + 1) * size * 0.055)
                    .transition(still ? .opacity : .offset(y: -34).combined(with: .opacity))
            }
            PieceArt(piece: piece, size: size)
        }
        .offset(y: -CGFloat(layers) * size * 0.0275)
        .animation(still ? nil : .bouncy(duration: 0.35, extraBounce: 0.12), value: layers)
        .keyframeAnimator(initialValue: Hop(), trigger: still ? 0 : count) { view, hop in
            view.scaleEffect(hop.scale).rotationEffect(.degrees(hop.tilt)).offset(y: hop.y)
        } keyframes: { _ in
            KeyframeTrack(\.y) {
                CubicKeyframe(-7, duration: 0.1)
                SpringKeyframe(0, duration: 0.3, spring: .bouncy)
            }
            KeyframeTrack(\.scale) {
                CubicKeyframe(1.12, duration: 0.1)
                SpringKeyframe(1, duration: 0.3, spring: .bouncy)
            }
            KeyframeTrack(\.tilt) {
                CubicKeyframe(-5, duration: 0.1)
                SpringKeyframe(0, duration: 0.3, spring: .bouncy)
            }
        }
        .shadow(color: Color.black.opacity(0.2), radius: 4, y: 3)
    }

    struct Hop {
        var y: CGFloat = 0
        var scale: CGFloat = 1
        var tilt: Double = 0
    }
}

/// Big soft disks that roll to new places as you move from pile to pile.
/// They sit behind the glass keys so the glass has something to bend.
struct Backdrop: View {
    let piece: Piece
    let step: Int
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        GeometryReader { box in
            ZStack {
                LinearGradient(colors: [piece.tone.mix(with: .white, by: 0.55), piece.tone], startPoint: .top, endPoint: .bottom)
                ForEach(0..<6, id: \.self) { i in
                    let turn = Double(i) * 1.05 + Double(still ? 0 : step) * 0.42
                    let wide = box.size.width * (0.34 + 0.09 * CGFloat(i % 3))
                    Circle()
                        .fill(LinearGradient(colors: [Color.white.opacity(0.55), piece.tone.mix(with: .black, by: 0.14)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: wide)
                        .position(x: box.size.width * (0.5 + 0.52 * CGFloat(cos(turn))),
                                  y: box.size.height * (0.72 + 0.25 * CGFloat(sin(turn * 1.3))))
                        .opacity(0.5)
                }
            }
        }
        .ignoresSafeArea()
        .animation(.smooth(duration: 0.7), value: piece)
        .accessibilityHidden(true)
    }
}
