import SwiftUI
import UIKit

struct CountScreen: View {
    @Environment(Counter.self) private var counter
    @Namespace private var glass
    @State private var finishing = false
    @State private var askingNew = false

    var body: some View {
        VStack(spacing: 8) {
            header
            slots
            Keypad { finishing = true }
        }
        .background { Backdrop(piece: counter.piece, step: counter.visible.firstIndex(of: counter.piece) ?? 0) }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .sheet(isPresented: $finishing) { FinishSheet() }
        .confirmationDialog("Clear every pile and start over?", isPresented: $askingNew, titleVisibility: .visible) {
            Button("Start a new count", role: .destructive) { counter.newCount() }
        } message: {
            Text("Your starting cash is kept. You can undo this.")
        }
        #if DEBUG
        .onAppear { finishing = UserDefaults.standard.bool(forKey: "openFinish") }
        #endif
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Text("In the drawer").font(.till(17))
                Spacer()
                Button { Haptic.tap(); counter.undo() } label: { icon("arrow.uturn.backward") }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.interactive(), in: .circle)
                    .disabled(!counter.canUndo)
                    .opacity(counter.canUndo ? 1 : 0.45)
                    .accessibilityLabel("Undo")
                Menu {
                    Toggle("Show coin rolls", isOn: Binding(get: { counter.saved.showRolls }, set: { _ in withAnimation(.bouncy) { counter.toggleRolls() } }))
                    Toggle("Show $2, 50¢ and $1 coins", isOn: Binding(get: { counter.saved.showRare }, set: { _ in withAnimation(.bouncy) { counter.toggleRare() } }))
                    Divider()
                    Button("New count", systemImage: "trash", role: .destructive) { askingNew = true }
                        .disabled(counter.drawer.isEmpty)
                } label: { icon("ellipsis") }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.interactive(), in: .circle)
                    .accessibilityLabel("Options")
                Button { finishing = true } label: {
                    Text("Finish").font(.till(16, .bold)).foregroundStyle(Color.white)
                        .padding(.horizontal, 17).frame(height: 44).contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .glassEffect(.regular.tint(Color.ink).interactive(), in: .capsule)
            }
            Text(Money.text(counter.drawer.total))
                .font(.till(58, .heavy))
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .contentTransition(.numericText(value: Double(counter.drawer.total)))
                .animation(.snappy(duration: 0.28), value: counter.drawer.total)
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
        .padding(.horizontal, 16)
        .padding(.top, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func icon(_ name: String) -> some View {
        Image(systemName: name).font(.system(size: 17, weight: .bold)).foregroundStyle(Color.ink)
            .frame(width: 44, height: 44).contentShape(Circle())
    }

    private func part(_ name: String, _ cents: Int) -> some View {
        HStack(spacing: 5) {
            Text(name).opacity(0.75)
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
                .padding(.horizontal, 10)
                .padding(.vertical, 3)
                .animation(.bouncy(duration: 0.32), value: counter.saved.selected)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)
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
                    Slot(piece: p, count: counter.drawer[p], on: counter.piece == p, art: across == 4 && kind == .bill ? 40 : kind == .coin ? 43 : 47, ring: glass) {
                        Haptic.tap()
                        counter.select(p)
                    }
                    .id(p.id)
                }
            }
            .transition(.scale(scale: 0.9).combined(with: .opacity))
        }
    }
}

struct Slot: View {
    let piece: Piece
    let count: Int
    let on: Bool
    let art: CGFloat
    let ring: Namespace.ID
    let tap: () -> Void

    var body: some View {
        Button(action: tap) {
            VStack(spacing: 0) {
                PileArt(piece: piece, count: count, size: art).frame(height: 52)
                Text(verbatim: "\(count)")
                    .font(.till(25, .heavy))
                    .contentTransition(.numericText(value: Double(count)))
                    .animation(.snappy(duration: 0.22), value: count)
                    .opacity(count > 0 || on ? 1 : 0.4)
                Text(count > 0 ? Money.text(count * piece.cents) : piece.plural)
                    .font(.till(13, count > 0 ? .bold : .medium))
                    .opacity(0.85)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.65)
            .foregroundStyle(Color.ink)
            .padding(.vertical, 5)
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity)
            .background(Color.white.opacity(on ? 0.85 : 0.42), in: RoundedRectangle(cornerRadius: 18))
            .overlay {
                if on {
                    RoundedRectangle(cornerRadius: 18).strokeBorder(Color.ink, lineWidth: 3)
                        .matchedGeometryEffect(id: "ring", in: ring)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain)
        .zIndex(on ? 1 : 0)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(piece.plural), \(count), \(Money.text(count * piece.cents))")
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction { tap() }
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
            GlassEffectContainer(spacing: 2) {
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
                        Button { Haptic.tap(); counter.backspace() } label: {
                            Image(systemName: "delete.left.fill").font(.system(size: 21, weight: .semibold))
                        }
                        .buttonStyle(GlassKey(height: tall))
                        .accessibilityLabel("Delete")
                        Button { Haptic.tap(); counter.plus() } label: {
                            Image(systemName: "plus").font(.system(size: 23, weight: .bold))
                        }
                        .buttonStyle(GlassKey(height: tall))
                        .accessibilityLabel("Add another stack")
                        Button {
                            Haptic.firm()
                            if counter.isLast { finish() } else { counter.move(1) }
                        } label: {
                            Text(counter.isLast ? "Finish" : "Next").font(.till(20, .heavy))
                                .contentTransition(.interpolate)
                        }
                        .buttonStyle(GlassKey(height: tall * 2 + gap, tint: Color.ink, label: Color.white))
                    }
                    .frame(width: 92)
                }
            }
        }
        .padding(.horizontal, 10)
        .padding(.bottom, 4)
    }

    private var now: some View {
        let p = counter.piece
        let n = counter.drawer[p]
        let how = counter.stacking.map { "(" + $0 + ")" } ?? String(n)
        return HStack {
            Text(p.plural)
            Spacer()
            Text(verbatim: "\(how) × \(p.face) = \(Money.text(n * p.cents))")
        }
        .font(.till(17, .bold))
        .foregroundStyle(Color.ink)
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .padding(.horizontal, 8)
        .frame(height: 24)
    }

    private func number(_ d: Int) -> some View {
        key(String(d), size: 27) { if !counter.digit(d) { Haptic.no() } }
    }

    private func key(_ label: String, size: CGFloat, off: Bool = false, _ act: @escaping () -> Void) -> some View {
        Button { Haptic.tap(); act() } label: {
            Text(label).font(.till(size, .bold)).opacity(off ? 0.4 : 1)
        }
        .buttonStyle(GlassKey(height: tall))
        .disabled(off)
    }
}

struct GlassKey: ButtonStyle {
    var height: CGFloat
    var tint: Color? = nil
    var label: Color = .ink

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(label)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .contentShape(RoundedRectangle(cornerRadius: 18))
            .glassEffect(.regular.tint(tint).interactive(), in: .rect(cornerRadius: 18))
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
