import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
    }
    static let note = Color(hex: 0xC9E7CC)
    static let ink = Color(hex: 0x10271A)
    static let tray = Color(hex: 0x1F2326)
    static let slot = Color(hex: 0x15181A)
    static let key = Color(hex: 0x363C40)
    static let copper = Color(hex: 0xF0965A)
}

extension Font {
    static func till(_ size: CGFloat, _ weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .rounded).monospacedDigit()
    }
}

struct PieceArt: View {
    let piece: Piece
    var body: some View {
        switch piece.kind {
        case .coin: CoinArt(piece: piece)
        case .roll: RollArt(piece: piece)
        case .bill: BillArt(piece: piece)
        }
    }
}

struct CoinArt: View {
    let piece: Piece

    private var size: CGFloat {
        switch piece.id {
        case "c1": return 36
        case "c5": return 39
        case "c10": return 34
        case "c25": return 43
        case "c50": return 46
        default: return 44
        }
    }
    private var tones: (Color, Color, Color) {
        switch piece.id {
        case "c1": return (Color(hex: 0xF6B48A), Color(hex: 0xBF6A3C), Color(hex: 0x4A200C))
        case "c100": return (Color(hex: 0xF7DE94), Color(hex: 0xC59A3A), Color(hex: 0x4A3508))
        default: return (Color(hex: 0xF4F6F7), Color(hex: 0xA3ACB2), Color(hex: 0x262C30))
        }
    }

    var body: some View {
        let t = tones
        ZStack {
            Circle().fill(t.1).offset(y: 3).brightness(-0.22)
            Circle().fill(LinearGradient(colors: [t.0, t.1], startPoint: .topLeading, endPoint: .bottomTrailing))
            Circle().strokeBorder(LinearGradient(colors: [.white.opacity(0.85), t.1], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 2)
            Circle().inset(by: 4).stroke(t.2.opacity(0.28), style: StrokeStyle(lineWidth: 1, dash: [1, 2]))
            Text(piece.face).font(.till(13, .heavy)).foregroundStyle(t.2)
        }
        .frame(width: size, height: size)
        .frame(height: 48)
    }
}

struct RollArt: View {
    let piece: Piece

    // The usual US bank wrapper colors.
    private var wrap: Color {
        switch piece.id {
        case "r1": return Color(hex: 0xD9483B)
        case "r5": return Color(hex: 0x3F7FD6)
        case "r10": return Color(hex: 0x3FA35B)
        default: return Color(hex: 0xEE8A2C)
        }
    }
    private var metal: Color { piece.id == "r1" ? Color(hex: 0xC97A4C) : Color(hex: 0xC3CACF) }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 5).fill(metal)
            Rectangle().fill(Color(hex: 0xF5F1E6)).padding(.horizontal, 5)
            HStack {
                Rectangle().fill(wrap).frame(width: 7)
                Spacer(minLength: 0)
                Rectangle().fill(wrap).frame(width: 7)
            }
            .padding(.horizontal, 8)
            LinearGradient(colors: [.white.opacity(0.35), .clear, .black.opacity(0.25)], startPoint: .top, endPoint: .bottom)
                .clipShape(RoundedRectangle(cornerRadius: 5))
            Text(piece.face).font(.till(12, .heavy)).foregroundStyle(Color.ink)
        }
        .frame(width: 66, height: 26)
        .frame(height: 34)
    }
}

struct BillArt: View {
    let piece: Piece

    private var tone: Color {
        switch piece.id {
        case "b1": return Color(hex: 0xC4D9BE)
        case "b2": return Color(hex: 0xD6D3B0)
        case "b5": return Color(hex: 0xD3C6E0)
        case "b10": return Color(hex: 0xF0D3A6)
        case "b20": return Color(hex: 0xB5DDC0)
        case "b50": return Color(hex: 0xEBC3C6)
        default: return Color(hex: 0xB4D5E6)
        }
    }

    private func note(_ dim: Double) -> some View {
        RoundedRectangle(cornerRadius: 4).fill(tone).brightness(dim)
    }

    var body: some View {
        ZStack {
            note(-0.3).offset(y: 6)
            note(-0.16).offset(y: 3)
            note(0)
            RoundedRectangle(cornerRadius: 2).inset(by: 3).stroke(Color.ink.opacity(0.35), lineWidth: 1)
            Ellipse().fill(.white.opacity(0.5)).frame(width: 36, height: 24)
            Text(piece.face).font(.till(14, .heavy)).foregroundStyle(Color.ink)
        }
        .frame(width: 74, height: 33)
        .frame(height: 44)
    }
}
