import SwiftUI
import UIKit

struct CountScreen: View {
    @Environment(Counter.self) private var counter
    @State private var finishing = false
    @State private var askingNew = false

    var body: some View {
        VStack(spacing: 0) {
            header
            slots
            Keypad { finishing = true }
        }
        .background {
            VStack(spacing: 0) { Color.note; Color.tray }.ignoresSafeArea()
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .sheet(isPresented: $finishing) { FinishSheet() }
        .confirmationDialog("Clear every pile and start over?", isPresented: $askingNew, titleVisibility: .visible) {
            Button("Start a new count", role: .destructive) { counter.newCount() }
        } message: {
            Text("Your starting cash is kept. You can undo this.")
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                Text("In the drawer").font(.till(17))
                Spacer()
                Button { counter.undo(); Haptic.tap() } label: { icon("arrow.uturn.backward") }
                    .disabled(!counter.canUndo)
                    .opacity(counter.canUndo ? 1 : 0.3)
                    .accessibilityLabel("Undo")
                Menu {
                    Toggle("Show coin rolls", isOn: Binding(get: { counter.saved.showRolls }, set: { _ in counter.toggleRolls() }))
                    Toggle("Show $2, 50¢ and $1 coins", isOn: Binding(get: { counter.saved.showRare }, set: { _ in counter.toggleRare() }))
                    Divider()
                    Button("New count", systemImage: "trash", role: .destructive) { askingNew = true }
                        .disabled(counter.drawer.isEmpty)
                } label: { icon("ellipsis") }
                    .accessibilityLabel("Options")
                Button { finishing = true } label: {
                    Text("Finish").font(.till(16, .bold)).foregroundStyle(Color.note)
                        .padding(.horizontal, 16).frame(height: 38)
                        .background(Color.ink, in: Capsule())
                        .frame(height: 44)
                }
            }
            Text(Money.text(counter.drawer.total))
                .font(.till(58, .heavy))
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .contentTransition(.numericText())
                .animation(.snappy(duration: 0.2), value: counter.drawer.total)
                .accessibilityLabel("Total \(Money.text(counter.drawer.total))")
            HStack(spacing: 16) {
                part("Coins", counter.drawer.total(.coin))
                if counter.drawer.total(.roll) > 0 { part("Rolls", counter.drawer.total(.roll)) }
                part("Bills", counter.drawer.total(.bill))
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
        .foregroundStyle(Color.ink)
        .padding(.horizontal, 18)
        .padding(.top, 4)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.note)
    }

    private func icon(_ name: String) -> some View {
        Image(systemName: name).font(.system(size: 18, weight: .bold)).foregroundStyle(Color.ink)
            .frame(width: 44, height: 44).contentShape(Rectangle())
    }

    private func part(_ name: String, _ cents: Int) -> some View {
        HStack(spacing: 5) {
            Text(name).opacity(0.7)
            Text(Money.text(cents)).fontWeight(.bold)
        }
        .font(.till(15))
    }

    private var slots: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 8) {
                    grid(.coin)
                    grid(.roll)
                    grid(.bill)
                }
                .padding(10)
            }
            .scrollIndicators(.hidden)
            .background(Color.tray)
            .onChange(of: counter.saved.selected) { _, id in
                withAnimation(.snappy(duration: 0.2)) { proxy.scrollTo(id) }
            }
        }
    }

    @ViewBuilder
    private func grid(_ kind: Kind) -> some View {
        let list = counter.visible(kind)
        if !list.isEmpty {
            let across = list.count == 5 || list.count == 6 ? 3 : 4
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: across), spacing: 8) {
                ForEach(list) { p in
                    Slot(piece: p, count: counter.drawer[p], on: counter.piece == p) {
                        counter.select(p)
                        Haptic.tap()
                    }
                    .id(p.id)
                }
            }
        }
    }
}

struct Slot: View {
    let piece: Piece
    let count: Int
    let on: Bool
    let tap: () -> Void

    var body: some View {
        Button(action: tap) {
            VStack(spacing: 1) {
                PieceArt(piece: piece)
                Text("\(count)")
                    .font(.till(24, .heavy))
                    .foregroundStyle(count > 0 || on ? Color.white : Color.white.opacity(0.35))
                    .lineLimit(1).minimumScaleFactor(0.6)
                Text(count > 0 ? Money.text(count * piece.cents) : piece.plural)
                    .font(.till(13, .medium))
                    .foregroundStyle(count > 0 ? Color.note : Color.white.opacity(0.65))
                    .lineLimit(1).minimumScaleFactor(0.65)
            }
            .padding(.vertical, 4)
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity)
            .background(on ? Color.key : Color.slot, in: RoundedRectangle(cornerRadius: 14))
            .overlay {
                RoundedRectangle(cornerRadius: 14).strokeBorder(on ? Color.copper : Color.white.opacity(0.07), lineWidth: on ? 3 : 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(piece.plural), \(count), \(Money.text(count * piece.cents))")
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
    }
}

struct Keypad: View {
    @Environment(Counter.self) private var counter
    let finish: () -> Void
    private let gap: CGFloat = 7
    private let tall: CGFloat = 50

    var body: some View {
        VStack(spacing: gap) {
            now
            HStack(spacing: gap) {
                VStack(spacing: gap) {
                    ForEach([[7, 8, 9], [4, 5, 6], [1, 2, 3]], id: \.self) { row in
                        HStack(spacing: gap) { ForEach(row, id: \.self) { number($0) } }
                    }
                    HStack(spacing: gap) {
                        key("Back", size: 17, off: counter.isFirst) { counter.move(-1) }
                        number(0)
                        key("Clear", size: 17, off: counter.drawer[counter.piece] == 0) { counter.zero() }
                    }
                }
                VStack(spacing: gap) {
                    Button { counter.backspace(); Haptic.tap() } label: {
                        Image(systemName: "delete.left.fill").font(.system(size: 21, weight: .semibold))
                    }
                    .buttonStyle(KeyStyle(height: tall))
                    .accessibilityLabel("Delete")
                    Button { counter.plus(); Haptic.tap() } label: {
                        Image(systemName: "plus").font(.system(size: 23, weight: .bold))
                    }
                    .buttonStyle(KeyStyle(height: tall))
                    .accessibilityLabel("Add another stack")
                    Button {
                        if counter.isLast { finish() } else { counter.move(1) }
                        Haptic.firm()
                    } label: {
                        Text(counter.isLast ? "Finish" : "Next").font(.till(20, .heavy))
                    }
                    .buttonStyle(KeyStyle(height: tall * 2 + gap, fill: .copper, ink: .ink))
                }
                .frame(width: 92)
            }
        }
        .padding(.horizontal, 10)
        .padding(.top, 8)
        .padding(.bottom, 6)
        .background(Color.tray.shadow(.drop(color: .black.opacity(0.5), radius: 10, y: -3)))
    }

    private var now: some View {
        let p = counter.piece
        let n = counter.drawer[p]
        return HStack {
            Text(p.plural).foregroundStyle(Color.copper)
            Spacer()
            Text("\(counter.stacking.map { "(\($0))" } ?? "\(n)") × \(p.face) = \(Money.text(n * p.cents))")
                .foregroundStyle(.white)
        }
        .font(.till(17, .bold))
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .padding(.horizontal, 6)
        .frame(height: 24)
    }

    private func number(_ d: Int) -> some View {
        key("\(d)", size: 27) { if !counter.digit(d) { Haptic.no() } }
    }

    private func key(_ label: String, size: CGFloat, off: Bool = false, _ act: @escaping () -> Void) -> some View {
        Button { Haptic.tap(); act() } label: {
            Text(label).font(.till(size, .bold)).opacity(off ? 0.35 : 1)
        }
        .buttonStyle(KeyStyle(height: tall))
        .disabled(off)
    }
}

struct KeyStyle: ButtonStyle {
    var height: CGFloat
    var fill: Color = .key
    var ink: Color = .white

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(ink)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(fill, in: RoundedRectangle(cornerRadius: 13))
            .brightness(configuration.isPressed ? 0.12 : 0)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .contentShape(Rectangle())
    }
}

@MainActor
enum Haptic {
    private static let light = UIImpactFeedbackGenerator(style: .light)
    private static let medium = UIImpactFeedbackGenerator(style: .medium)
    private static let notice = UINotificationFeedbackGenerator()
    static func tap() { light.impactOccurred() }
    static func firm() { medium.impactOccurred() }
    static func no() { notice.notificationOccurred(.error) }
}
