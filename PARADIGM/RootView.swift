import SwiftUI

enum RootScreen: Equatable {
    case timeline, settings, archive
}

struct RootView: View {
    @ObservedObject var store: TaskStore
    @ObservedObject var lock: LockManager
    @State private var screen: RootScreen = .timeline
    @State private var archiveReturn: RootScreen = .timeline

    var body: some View {
        ZStack {
            ParadigmColors.bg.ignoresSafeArea()
            if lock.isEnabled && lock.isLocked {
                LockView(lock: lock)
                    .transition(.opacity)
            } else {
                switch screen {
                case .timeline:
                    TimelineScreen(
                        store: store,
                        lock: lock,
                        onSettings: { screen = .settings },
                        onArchive: {
                            archiveReturn = .timeline
                            screen = .archive
                        }
                    )
                    .transition(.opacity)
                case .settings:
                    SettingsView(
                        store: store,
                        lock: lock,
                        onBack: { screen = .timeline },
                        onArchive: {
                            archiveReturn = .settings
                            screen = .archive
                        }
                    )
                    .transition(.opacity)
                case .archive:
                    ArchiveView(
                        store: store,
                        onBack: { screen = archiveReturn }
                    )
                    .transition(.opacity)
                }
            }
        }
        .animation(.easeInOut(duration: 0.2), value: lock.isLocked)
        .animation(.easeInOut(duration: 0.2), value: screen)
    }
}
