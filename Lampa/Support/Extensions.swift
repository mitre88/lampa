//
//  Extensions.swift
//  Lampa
//

import SwiftUI

extension Date {
    var lampaShort: String {
        let f = DateFormatter()
        f.dateFormat = "MMM d · HH:mm"
        return f.string(from: self)
    }
}

extension View {
    /// Run once, the first time the view appears.
    func onFirstAppear(_ action: @escaping () -> Void) -> some View {
        modifier(FirstAppear(action: action))
    }
}

private struct FirstAppear: ViewModifier {
    let action: () -> Void
    @State private var fired = false
    func body(content: Content) -> some View {
        content.onAppear {
            guard !fired else { return }
            fired = true
            action()
        }
    }
}
