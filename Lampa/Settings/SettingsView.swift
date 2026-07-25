//
//  SettingsView.swift
//  Lampa
//

import SwiftUI

struct SettingsView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var settings = settings
        NavigationStack {
            Form {
                Section {
                    Toggle("Film roll", isOn: $settings.rollEnabled)
                    if settings.rollEnabled {
                        Picker("Exposures per roll", selection: rollSizeBinding) {
                            ForEach(FilmRoll.sizeOptions, id: \.self) { Text("\($0)").tag($0) }
                        }
                        HStack {
                            Text("Remaining")
                            Spacer()
                            Text("\(settings.rollRemaining)")
                                .foregroundStyle(Palette.inkSecondary)
                                .monospacedDigit()
                        }
                        Button("Load a fresh roll") {
                            var roll = settings.roll
                            roll.reload()
                            settings.roll = roll
                            Haptics.success()
                        }
                        .foregroundStyle(Palette.amber)
                    }
                } header: {
                    Text("Film Roll")
                } footer: {
                    Text("A finite roll makes you slow down and choose your shots. Turn it off for unlimited captures.")
                }

                Section("Capture") {
                    Toggle("Save to Photos", isOn: $settings.saveToPhotos)
                    Toggle("Shutter haptics", isOn: $settings.shutterHaptics)
                }

                Section {
                    Toggle("Daily golden-hour reminder", isOn: $settings.dailyReminderEnabled)
                        .onChange(of: settings.dailyReminderEnabled) { _, on in
                            if on { NotificationService.enableDailyReminder() }
                            else { NotificationService.disableDailyReminder() }
                        }
                } header: {
                    Text("Reminders")
                } footer: {
                    Text("An optional nudge at 7:00 PM to catch the best light of the day.")
                }

                Section("Film Looks") {
                    ForEach(FilmProfile.all) { profile in
                        HStack(spacing: 12) {
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(LinearGradient(colors: profile.swatch, startPoint: .leading, endPoint: .trailing))
                                .frame(width: 34, height: 20)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(profile.name).font(.system(size: 15, weight: .medium))
                                Text("\(profile.grainNote) · \(profile.toneNote)")
                                    .font(.caption)
                                    .foregroundStyle(Palette.inkSecondary)
                            }
                        }
                    }
                }

                Section {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text(appVersion).foregroundStyle(Palette.inkSecondary)
                    }
                } header: {
                    Text("About")
                } footer: {
                    Text("Halation — a film-inspired camera. Every look is applied on-device and baked into your photos and videos at capture.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Palette.filmBlack.ignoresSafeArea())
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }.fontWeight(.semibold)
                }
            }
        }
        .tint(Palette.amber)
    }

    private var rollSizeBinding: Binding<Int> {
        Binding(
            get: { settings.rollSize },
            set: { newValue in
                settings.rollSize = newValue
                if settings.rollRemaining > newValue { settings.rollRemaining = newValue }
            }
        )
    }

    private var appVersion: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(v) (\(b))"
    }
}
