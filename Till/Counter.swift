import SwiftUI
import Observation

@Observable
final class Counter {
    struct Saved: Codable {
        var drawer = Drawer()
        var selected = "c1"
        var showRolls = false
        var showRare = false
        var start = ""
        var register = ""
        var salesOnly = false
    }
    private struct Step { var drawer: Drawer; var selected: String }

    private(set) var saved: Saved
    private var steps: [Step] = []
    // What is being typed on the selected pile: base + typed. Fresh means the next digit starts over.
    private var base = 0
    private var typed = 0
    private var fresh = true

    static let most = 9_999
    private static let key = "till.v1"

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.key),
           let old = try? JSONDecoder().decode(Saved.self, from: data) {
            saved = old
        } else {
            saved = Saved()
        }
        keepSelectionVisible()
    }

    var drawer: Drawer { saved.drawer }
    var piece: Piece { Piece.all.first { $0.id == saved.selected } ?? Piece.all[0] }
    var canUndo: Bool { steps.contains { $0.drawer != drawer } }
    var isLast: Bool { visible.last == piece }
    var isFirst: Bool { visible.first == piece }

    /// Anything with a count always stays on screen, so nothing hidden can be in the total.
    var visible: [Piece] {
        Piece.all.filter { p in
            if drawer[p] > 0 { return true }
            if p.kind == .roll { return saved.showRolls }
            return !p.rare || saved.showRare
        }
    }
    func visible(_ kind: Kind) -> [Piece] { visible.filter { $0.kind == kind } }

    /// "25 + 13" while adding stacks.
    var stacking: String? {
        guard !fresh, base > 0 else { return nil }
        return "\(base) + \(typed > 0 ? String(typed) : "…")"
    }

    // MARK: Moving around

    func select(_ p: Piece) {
        saved.selected = p.id
        fresh = true
        base = 0
        typed = 0
        save()
    }

    func move(_ by: Int) {
        let list = visible
        guard let i = list.firstIndex(of: piece), list.indices.contains(i + by) else { return }
        select(list[i + by])
    }

    // MARK: Keys

    @discardableResult
    func digit(_ d: Int) -> Bool {
        if fresh { begin(); base = 0; typed = 0 }
        let next = typed * 10 + d
        guard base + next <= Self.most else { return false }
        typed = next
        commit()
        return true
    }

    func plus() {
        guard drawer[piece] > 0 else { return }
        if fresh { begin(); base = drawer[piece] } else { base += typed }
        typed = 0
    }

    func backspace() {
        if fresh {
            guard drawer[piece] > 0 else { return }
            let n = drawer[piece]
            begin()
            base = 0
            typed = n
        }
        if typed > 0 { typed /= 10 } else { typed = base; base = 0 }
        commit()
    }

    func zero() {
        guard drawer[piece] > 0 else { return }
        if fresh { begin() }
        base = 0
        typed = 0
        commit()
    }

    func undo() {
        while let step = steps.popLast() {
            guard step.drawer != drawer else { continue }
            saved.drawer = step.drawer
            saved.selected = step.selected
            fresh = true
            base = 0
            typed = 0
            keepSelectionVisible()
            save()
            return
        }
    }

    func newCount() {
        begin()
        saved.drawer = Drawer()
        saved.register = ""
        select(visible[0])
    }

    // MARK: Options

    func toggleRolls() { saved.showRolls.toggle(); keepSelectionVisible(); save() }
    func toggleRare() { saved.showRare.toggle(); keepSelectionVisible(); save() }
    func set(start: String) { saved.start = start; save() }
    func set(register: String) { saved.register = register; save() }
    func set(salesOnly: Bool) { saved.salesOnly = salesOnly; save() }

    // MARK: Results

    var start: Int? { Money.parse(saved.start) }

    /// What should be in the drawer. Nil until there is enough to know.
    var expected: Int? {
        guard let n = Money.parse(saved.register) else { return nil }
        guard saved.salesOnly else { return n }
        guard let start else { return nil }
        return n + start
    }

    var summary: String {
        var lines = ["Drawer count: \(Money.text(drawer.total))", ""]
        for p in Piece.all where drawer[p] > 0 {
            lines.append("\(p.plural): \(drawer[p]) = \(Money.text(drawer[p] * p.cents))")
        }
        lines.append("")
        if let start { lines.append("Starting cash: \(Money.text(start))") }
        if let expected {
            lines.append("Should be: \(Money.text(expected))")
            let gap = drawer.total - expected
            lines.append(gap == 0 ? "Matches exactly" : "\(Money.text(abs(gap))) \(gap > 0 ? "over" : "short")")
        }
        return lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: Private

    private func begin() {
        steps.append(Step(drawer: drawer, selected: saved.selected))
        if steps.count > 100 { steps.removeFirst() }
        fresh = false
    }

    private func commit() {
        let p = piece
        saved.drawer[p] = base + typed
        save()
    }

    private func keepSelectionVisible() {
        if !visible.contains(piece) {
            saved.selected = visible[0].id
            fresh = true
            base = 0
            typed = 0
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(saved) {
            UserDefaults.standard.set(data, forKey: Self.key)
        }
    }
}
