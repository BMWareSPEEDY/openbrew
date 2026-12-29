import Foundation
import UserNotifications
import AppKit

final class NotificationService {
    static let shared = NotificationService()
    
    private init() {
        requestAuthorization()
    }
    
    func requestAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
            if let error = error {
                print("Notification authorization failed: \(error.localizedDescription)")
            }
        }
    }
    
    func sendNotification(title: String, subtitle: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.subtitle = subtitle
        content.body = body
        content.sound = .default
        
        // Add a category for actions if needed later
        // content.categoryIdentifier = "BREW_ACTION"
        
        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: nil // Immediate
        )
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Error sending notification: \(error.localizedDescription)")
            }
        }
    }
    
    func notifyOperationComplete(id: String, success: Bool) {
        let title = success ? "Task Completed" : "Task Failed"
        let subtitle = id
        let body = success ? "The operation was successful." : "There was an error during the process. Check the app console for details."
        
        sendNotification(title: title, subtitle: subtitle, body: body)
    }
}
