//
//  FilmRoll.swift
//  Lampa
//
//  The charming constraint: a roll holds a finite number of exposures. You
//  watch the counter tick down, then "develop" the roll to review it. It is
//  entirely optional — Unlimited mode turns it off.
//

import Foundation

struct FilmRoll: Equatable, Sendable {
    var size: Int
    var remaining: Int

    var exposed: Int { max(0, size - remaining) }
    var isEmpty: Bool { remaining <= 0 }
    var progress: Double { size > 0 ? Double(exposed) / Double(size) : 0 }

    mutating func advance() {
        if remaining > 0 { remaining -= 1 }
    }

    mutating func reload(size newSize: Int? = nil) {
        if let newSize { size = newSize }
        remaining = size
    }

    static let sizeOptions = [12, 24, 36]
}
