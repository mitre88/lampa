//
//  NotificationService.swift
//  Lampa
//
//  An optional, opt-in daily nudge to go shoot at golden hour. Off by default
//  — a camera shouldn't nag.
//

import Foundation
import UserNotifications

enum NotificationService {
    private static let reminderID = "lampa.daily.goldenhour"

    static func enableDailyReminder() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { return }
            schedule()
        }
    }

    static func disableDailyReminder() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [reminderID])
    }

    private static func schedule() {
        let content = UNMutableNotificationContent()
        content.title = "Golden hour"
        content.body = "The light's about to get good. Load a roll and go shoot."
        content.sound = .default

        var components = DateComponents()
        components.hour = 19
        components.minute = 0
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: reminderID, content: content, trigger: trigger)

        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [reminderID])
        center.add(request)
    }
}
