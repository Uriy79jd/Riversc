import Foundation

// All money in this app is a whole number of cents. No floating point anywhere.

enum Kind: String, CaseIterable { case coin, roll, bill }

struct Piece: Identifiable, Hashable {
    let id: String
    let plural: String
    let face: String
    let cents: Int
    let kind: Kind
    var rare = false

    static let all: [Piece] = [
        Piece(id: "c1", plural: "Pennies", face: "1¢", cents: 1, kind: .coin),
        Piece(id: "c5", plural: "Nickels", face: "5¢", cents: 5, kind: .coin),
        Piece(id: "c10", plural: "Dimes", face: "10¢", cents: 10, kind: .coin),
        Piece(id: "c25", plural: "Quarters", face: "25¢", cents: 25, kind: .coin),
        Piece(id: "c50", plural: "Half dollars", face: "50¢", cents: 50, kind: .coin, rare: true),
        Piece(id: "c100", plural: "Dollar coins", face: "$1", cents: 100, kind: .coin, rare: true),
        Piece(id: "r1", plural: "Penny rolls", face: "50¢", cents: 50, kind: .roll),
        Piece(id: "r5", plural: "Nickel rolls", face: "$2", cents: 200, kind: .roll),
        Piece(id: "r10", plural: "Dime rolls", face: "$5", cents: 500, kind: .roll),
        Piece(id: "r25", plural: "Quarter rolls", face: "$10", cents: 1000, kind: .roll),
        Piece(id: "b1", plural: "Ones", face: "$1", cents: 100, kind: .bill),
        Piece(id: "b2", plural: "Twos", face: "$2", cents: 200, kind: .bill, rare: true),
        Piece(id: "b5", plural: "Fives", face: "$5", cents: 500, kind: .bill),
        Piece(id: "b10", plural: "Tens", face: "$10", cents: 1000, kind: .bill),
        Piece(id: "b20", plural: "Twenties", face: "$20", cents: 2000, kind: .bill),
        Piece(id: "b50", plural: "Fifties", face: "$50", cents: 5000, kind: .bill),
        Piece(id: "b100", plural: "Hundreds", face: "$100", cents: 10000, kind: .bill),
    ]
}

struct Drawer: Codable, Equatable {
    var counts: [String: Int] = [:]

    subscript(_ piece: Piece) -> Int {
        get { counts[piece.id] ?? 0 }
        set { counts[piece.id] = newValue == 0 ? nil : newValue }
    }

    var isEmpty: Bool { counts.isEmpty }
    var total: Int { Piece.all.reduce(0) { $0 + $1.cents * self[$1] } }
    func total(_ kind: Kind) -> Int {
        Piece.all.filter { $0.kind == kind }.reduce(0) { $0 + $1.cents * self[$1] }
    }
}

enum Money {
    static func text(_ cents: Int) -> String {
        let size = abs(cents)
        var whole = String(size / 100)
        var grouped = ""
        while whole.count > 3 {
            grouped = "," + String(whole.suffix(3)) + grouped
            whole = String(whole.dropLast(3))
        }
        let rest = size % 100
        return (cents < 0 ? "-$" : "$") + whole + grouped + "." + (rest < 10 ? "0" : "") + String(rest)
    }

    /// Reads "200", "200.5", "$1,200.50". Returns nil for anything unclear instead of guessing.
    static func parse(_ input: String, decimal: String = Locale.current.decimalSeparator ?? ".") -> Int? {
        var s = input.replacingOccurrences(of: "$", with: "").replacingOccurrences(of: " ", with: "")
        if decimal == "," {
            s = s.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".")
        } else {
            s = s.replacingOccurrences(of: ",", with: "")
        }
        let parts = s.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
        guard parts.count == 1 || parts.count == 2 else { return nil }
        let whole = parts[0]
        let part = parts.count == 2 ? parts[1] : ""
        guard !(whole.isEmpty && part.isEmpty), whole.count <= 7, part.count <= 2,
              (whole + part).allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }
        let cents = part.count == 1 ? part + "0" : part
        return (Int(whole) ?? 0) * 100 + (Int(cents) ?? 0)
    }

    /// Picks what to take out to reach `goal`, biggest first, using only what was counted.
    /// If the exact amount can't be made, it takes the closest amount below it.
    static func pull(_ goal: Int, from drawer: Drawer) -> Drawer {
        var out = Drawer()
        guard goal > 0 else { return out }
        let pieces = Piece.all.filter { drawer[$0] > 0 }.sorted { $0.cents > $1.cents }

        var left = goal
        for p in pieces {
            let n = min(drawer[p], left / p.cents)
            out[p] = n
            left -= n * p.cents
        }
        if left == 0 { return out }

        // Biggest-first missed. Search every combination for the last $2,000 or so.
        out = Drawer()
        left = goal
        let window = 200_000
        for p in pieces where left > window {
            let n = min(drawer[p], (left - window + p.cents - 1) / p.cents, left / p.cents)
            out[p] = n
            left -= n * p.cents
        }
        // used[i][a]: fewest of piece i needed to make a from pieces 0...i, or -1.
        var used: [[Int32]] = []
        var reach = [Bool](repeating: false, count: left + 1)
        reach[0] = true
        for p in pieces {
            let have = Int32(drawer[p] - out[p])
            var row = [Int32](repeating: -1, count: left + 1)
            for a in 0...left {
                if reach[a] {
                    row[a] = 0
                } else if a >= p.cents, row[a - p.cents] >= 0, row[a - p.cents] < have {
                    row[a] = row[a - p.cents] + 1
                }
            }
            for a in 0...left { reach[a] = row[a] >= 0 }
            used.append(row)
        }
        var a = left
        while !reach[a] { a -= 1 }
        for i in pieces.indices.reversed() {
            let n = Int(used[i][a])
            out[pieces[i]] += n
            a -= n * pieces[i].cents
        }
        return out
    }
}
