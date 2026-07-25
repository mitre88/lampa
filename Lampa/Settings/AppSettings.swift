//
//  AppSettings.swift
//  Lampa
//
//  Persistent user preferences, observable so the UI reacts live. Backed by
//  UserDefaults with a tiny wrapper so @Observable stays clean.
//

import SwiftUI
import Observation

@MainActor
@Observable
final class AppSettings {
    private let defaults = UserDefaults.standard

    var hasCompletedOnboarding: Bool { didSet { defaults.set(hasCompletedOnboarding, forKey: Keys.onboarding) } }
    var rollEnabled: Bool { didSet { defaults.set(rollEnabled, forKey: Keys.rollEnabled) } }
    var rollSize: Int { didSet { defaults.set(rollSize, forKey: Keys.rollSize) } }
    var rollRemaining: Int { didSet { defaults.set(rollRemaining, forKey: Keys.rollRemaining) } }
    var lastProfileID: String { didSet { defaults.set(lastProfileID, forKey: Keys.lastProfile) } }
    var saveToPhotos: Bool { didSet { defaults.set(saveToPhotos, forKey: Keys.saveToPhotos) } }
    var dailyReminderEnabled: Bool { didSet { defaults.set(dailyReminderEnabled, forKey: Keys.reminder) } }
    var shutterHaptics: Bool { didSet { defaults.set(shutterHaptics, forKey: Keys.haptics) } }

    init() {
        defaults.register(defaults: [
            Keys.rollEnabled: false,
            Keys.rollSize: 24,
            Keys.rollRemaining: 24,
            Keys.saveToPhotos: true,
            Keys.reminder: false,
            Keys.haptics: true,
            Keys.lastProfile: "emulsion"
        ])
        hasCompletedOnboarding = defaults.bool(forKey: Keys.onboarding)
        rollEnabled = defaults.bool(forKey: Keys.rollEnabled)
        rollSize = defaults.integer(forKey: Keys.rollSize)
        rollRemaining = defaults.integer(forKey: Keys.rollRemaining)
        lastProfileID = defaults.string(forKey: Keys.lastProfile) ?? "emulsion"
        saveToPhotos = defaults.bool(forKey: Keys.saveToPhotos)
        dailyReminderEnabled = defaults.bool(forKey: Keys.reminder)
        shutterHaptics = defaults.bool(forKey: Keys.haptics)
    }

    var roll: FilmRoll {
        get { FilmRoll(size: rollSize, remaining: rollRemaining) }
        set { rollSize = newValue.size; rollRemaining = newValue.remaining }
    }

    private enum Keys {
        static let onboarding = "lampa.onboarding.done"
        static let rollEnabled = "lampa.roll.enabled"
        static let rollSize = "lampa.roll.size"
        static let rollRemaining = "lampa.roll.remaining"
        static let lastProfile = "lampa.profile.last"
        static let saveToPhotos = "lampa.save.photos"
        static let reminder = "lampa.reminder.enabled"
        static let haptics = "lampa.haptics"
    }
}
