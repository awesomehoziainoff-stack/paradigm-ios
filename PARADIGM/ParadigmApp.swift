import SwiftUI
import UIKit
import UserNotifications

@main
struct ParadigmApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var store = TaskStore.shared
    @StateObject private var lock = LockManager()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView(store: store, lock: lock)
                .preferredColorScheme(.dark)
                .onAppear {
                    TaskNotifications.shared.configure(store: store)
                    store.autoArchiveExpired()
                    store.refreshAllNotifications()
                }
        }
        .onChange(of: scenePhase) { phase in
            if phase != .active {
                lock.lockNow()
            } else {
                store.autoArchiveExpired()
            }
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = TaskNotifications.shared
        TaskNotifications.shared.store = TaskStore.shared
        return true
    }
}
