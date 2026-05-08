//
//  AppDelegate.swift
//  ThriveUp
//
//  Created on 12/11/25.
//

import UIKit
import Firebase
import FirebaseAuth
import FirebaseFirestore
import UserNotifications

#if canImport(GoogleSignIn)
import GoogleSignIn
#endif

class AppDelegate: NSObject, UIApplicationDelegate {
    private var eventStatusListener: EventStatusListener?
    
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        
        // Clear bookmarked events (legacy from UIKit version)
        clearBookmarkedEvents()
        
        // Set up event status listener
        eventStatusListener = EventStatusListener()
        eventStatusListener?.startListening()
        
        // Set up message notifications
        setupMessageNotifications(application)
        
        return true
    }
    
    func applicationWillTerminate(_ application: UIApplication) {
        eventStatusListener?.stopListening()
    }

    // MARK: - URL routing (OAuth redirects, e.g. Google Sign-In)

    func application(_ app: UIApplication,
                     open url: URL,
                     options: [UIApplication.OpenURLOptionsKey: Any] = [:]) -> Bool {
        #if canImport(GoogleSignIn)
        if GIDSignIn.sharedInstance.handle(url) {
            return true
        }
        #endif
        return false
    }
    
    // MARK: - Notification Setup
    
    private func setupMessageNotifications(_ application: UIApplication) {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if granted {
                DispatchQueue.main.async {
                    application.registerForRemoteNotifications()
                }
            }
            
            if let error = error {
                print("Error requesting notification authorization: \(error.localizedDescription)")
            }
        }
        
        center.delegate = self
        
        // Listen for user authentication
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(userDidAuthenticate),
            name: .userDidLogin,
            object: nil
        )
    }
    
    @objc private func userDidAuthenticate() {
        MessageNotificationService.shared.startListeningForNewMessages()
    }
    
    // MARK: - Push Notifications
    
    func application(_ application: UIApplication,
                     didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        let tokenString = deviceToken.map { String(format: "%02.2hhx", $0) }.joined()
        
        guard let userId = Auth.auth().currentUser?.uid else { return }
        
        let db = Firestore.firestore()
        db.collection("users").document(userId).updateData([
            "deviceToken": tokenString,
            "deviceTokenUpdatedAt": FieldValue.serverTimestamp()
        ]) { error in
            if let error = error {
                print("Error updating device token: \(error.localizedDescription)")
            } else {
                print("Device token updated successfully")
            }
        }
    }
    
    func application(_ application: UIApplication,
                     didFailToRegisterForRemoteNotificationsWithError error: Error) {
        print("Failed to register for remote notifications: \(error.localizedDescription)")
    }
    
    private func clearBookmarkedEvents() {
        UserDefaults.standard.removeObject(forKey: "bookmarkedEvents1")
    }
}

// MARK: - UNUserNotificationCenterDelegate

extension AppDelegate: UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                               willPresent notification: UNNotification,
                               withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound, .badge])
    }
    
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                               didReceive response: UNNotificationResponse,
                               withCompletionHandler completionHandler: @escaping () -> Void) {
        let userInfo = response.notification.request.content.userInfo
        
        if let chatId = userInfo["chatId"] as? String {
            handleChatNotificationTap(chatId: chatId)
        }
        
        completionHandler()
    }
    
    private func handleChatNotificationTap(chatId: String) {
        NotificationCenter.default.post(
            name: .navigateToChat,
            object: nil,
            userInfo: ["chatId": chatId]
        )
    }
}

// MARK: - Notification Names

extension Notification.Name {
    static let userDidLogin = Notification.Name("userDidLogin")
    static let navigateToChat = Notification.Name("navigateToChat")
}
