import SwiftUI

struct FinishSheet: View {
    @Environment(Counter.self) private var counter
    @Environment(\.dismiss) private var dismiss
    @FocusState private var typing: Bool
    @State private var take: Drawer?

    private var total: Int { counter.drawer.total }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    result
                    amounts
                    drop
                    piles
                }
                .padding(18)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.white)
            .foregroundStyle(Color.ink)
            .navigationTitle("Finish the count")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Back") { dismiss() } }
                ToolbarItem(placement: .primaryAction) { ShareLink(item: counter.summary) }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { typing = false }
                }
            }
        }
        .tint(Color.ink)
        .task(id: goal) {
            take = nil
            guard let goal else { return }
            let drawer = counter.drawer
            let found = await Task.detached { Money.pull(goal, from: drawer) }.value
            if !Task.isCancelled { withAnimation(.bouncy(duration: 0.4)) { take = found } }
        }
    }

    /// How much to take out so only the starting cash is left.
    private var goal: Int? {
        guard let start = counter.start, total > start else { return nil }
        return total - start
    }

    private var result: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("You counted").font(.till(16))
            Text(Money.text(total)).font(.till(48, .heavy)).lineLimit(1).minimumScaleFactor(0.5)
            if let expected = counter.expected {
                let gap = total - expected
                HStack(spacing: 8) {
                    if gap == 0 {
                        Image(systemName: "checkmark.circle.fill").symbolEffect(.bounce, options: .nonRepeating)
                    }
                    Text(gap == 0 ? "Matches exactly" : "\(Money.text(abs(gap))) \(gap > 0 ? "over" : "short")")
                        .contentTransition(.numericText())
                }
                .font(.till(22, .heavy))
                Text("It should be \(Money.text(expected)).").font(.till(15))
                if gap != 0 {
                    Text("Before you worry, recount the pile you're least sure of.").font(.till(15, .medium))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background((counter.expected ?? total) == total ? Color.note : Color.copper, in: RoundedRectangle(cornerRadius: 20))
        .animation(.bouncy(duration: 0.4), value: counter.expected)
    }

    private var amounts: some View {
        VStack(alignment: .leading, spacing: 16) {
            field("Starting cash", hint: "What the drawer opens with", text: Binding(get: { counter.saved.start }, set: { counter.set(start: $0) }))
            field("Register says", hint: "Cash amount from your report", text: Binding(get: { counter.saved.register }, set: { counter.set(register: $0) }))
            Toggle(isOn: Binding(get: { counter.saved.salesOnly }, set: { counter.set(salesOnly: $0) })) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("That number is cash sales only").font(.till(16))
                    Text("Turn on if it leaves out the starting cash.").font(.till(14, .regular)).opacity(0.75)
                }
            }
            .tint(Color(hex: 0x2F7D47))
            if counter.saved.salesOnly, counter.start == nil, Money.parse(counter.saved.register) != nil {
                Text("Enter your starting cash to compare.").font(.till(15))
            }
        }
    }

    private func field(_ name: String, hint: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(name).font(.till(16, .bold))
            HStack(spacing: 4) {
                Text("$").opacity(0.6)
                TextField(hint, text: text)
                    .keyboardType(.decimalPad)
                    .focused($typing)
                    .accessibilityLabel(name)
            }
            .font(.till(19))
            .padding(.horizontal, 14)
            .frame(height: 52)
            .background(Color.note.opacity(0.35), in: RoundedRectangle(cornerRadius: 13))
            if !text.wrappedValue.isEmpty, Money.parse(text.wrappedValue) == nil {
                Text("Enter an amount like 200 or 200.50.").font(.till(14)).foregroundStyle(Color(hex: 0xA8321B))
            }
        }
    }

    @ViewBuilder
    private var drop: some View {
        if let start = counter.start, total < start {
            Text("The drawer has \(Money.text(start - total)) less than your starting cash.").font(.till(17))
        } else if let goal, let take {
            VStack(alignment: .leading, spacing: 10) {
                Text("Take out \(Money.text(take.total))").font(.till(24, .heavy))
                Text(take.total == goal
                     ? "That leaves \(Money.text(total - goal)) in the drawer."
                     : "You can't make exactly \(Money.text(goal)) from what's here. This leaves \(Money.text(total - take.total)).")
                    .font(.till(16))
                rows(take, reversed: true)
            }
        }
    }

    @ViewBuilder
    private var piles: some View {
        if !counter.drawer.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("Everything you counted").font(.till(20, .heavy))
                rows(counter.drawer, reversed: false)
            }
        }
    }

    private func rows(_ drawer: Drawer, reversed: Bool) -> some View {
        let list = Piece.all.filter { drawer[$0] > 0 }
        return VStack(spacing: 0) {
            ForEach(reversed ? Array(list.reversed()) : list) { p in
                HStack(spacing: 12) {
                    PieceArt(piece: p, size: 38).frame(width: 72, height: 42)
                    Text(verbatim: "\(drawer[p])").font(.till(20, .heavy))
                    Text(p.plural).font(.till(16))
                    Spacer()
                    Text(Money.text(drawer[p] * p.cents)).font(.till(17, .bold))
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.vertical, 5)
                .accessibilityElement(children: .combine)
                Divider()
            }
        }
    }
}
