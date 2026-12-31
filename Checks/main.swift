// Runs before every build. If any sum is off by a cent, no app is made.
import Foundation

var ran = 0
func check(_ ok: Bool, _ what: String) {
    ran += 1
    if !ok { print("FAILED: \(what)"); exit(1) }
}
func piece(_ id: String) -> Piece { Piece.all.first { $0.id == id }! }

var d = Drawer()
d[piece("c1")] = 25
check(d.total == 25 && Money.text(d.total) == "$0.25", "25 pennies")
d[piece("c25")] = 13; d[piece("b1")] = 47; d[piece("b20")] = 9
check(Money.text(d.total) == "$230.50", "mixed drawer")

for (cents, text) in [(0, "$0.00"), (5, "$0.05"), (100, "$1.00"), (99_999, "$999.99"), (100_000, "$1,000.00"), (123_456_789, "$1,234,567.89"), (-110, "-$1.10")] {
    check(Money.text(cents) == text, text)
}
for (text, cents) in [("200", 20000), ("200.5", 20050), ("200.05", 20005), (".5", 50), ("$1,200.50", 120050), ("0", 0)] as [(String, Int)] {
    check(Money.parse(text, decimal: ".") == cents, text)
}
check(Money.parse("200,50", decimal: ",") == 20050, "comma decimal")
for bad in ["", ".", "1.234", "1.2.3", "abc", "-5"] { check(Money.parse(bad, decimal: ".") == nil, bad) }
for cents in 0...200_000 { check(Money.parse(Money.text(cents), decimal: ".") == cents, "round trip \(cents)") }

for _ in 0..<20_000 {
    var r = Drawer()
    var exact = Decimal(0)
    for p in Piece.all where Bool.random() {
        r[p] = Int.random(in: 0...9_999)
        exact += Decimal(r[p]) * Decimal(p.cents) / 100
    }
    check(Decimal(r.total) / 100 == exact, "random total")
    check(Kind.allCases.reduce(0) { $0 + r.total($1) } == r.total, "parts add up")
}

// Small drawers, compared with trying every possible combination.
for _ in 0..<1_500 {
    var r = Drawer()
    for p in Piece.all.shuffled().prefix(5) { r[p] = Int.random(in: 0...4) }
    guard r.total > 0 else { continue }
    let goal = Int.random(in: 1...r.total)
    var sums: Set<Int> = [0]
    for p in Piece.all where r[p] > 0 {
        sums = Set(sums.flatMap { s in (0...r[p]).map { s + $0 * p.cents } })
    }
    let got = Money.pull(goal, from: r)
    check(got.total == sums.filter { $0 <= goal }.max()!, "take out \(goal)")
    check(Piece.all.allSatisfy { got[$0] >= 0 && got[$0] <= r[$0] }, "never takes more than counted")
}
print("All \(ran) money checks passed")
