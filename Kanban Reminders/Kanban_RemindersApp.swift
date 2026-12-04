import EventKit
import SwiftUI

@main
struct Kanban_RemindersApp: App {
    @StateObject private var settings = AppSettings()

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environmentObject(settings)
                .preferredColorScheme(settings.colorMode.colorScheme)
                #if os(macOS)
                .frame(minWidth: 760, idealWidth: 1200, minHeight: 520, idealHeight: 800)
                #endif
        }
        #if os(macOS)
        .defaultSize(width: 1200, height: 800)
        .windowResizability(.automatic)
        #endif
    }
}

struct MainTabView: View {
    @EnvironmentObject private var settings: AppSettings
    @StateObject private var boardViewModel = KanbanBoardViewModel(columns: KanbanColumn.defaultKanban)
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TabView {
            KanbanBoardView(title: "Kanban", columns: settings.kanbanColumns, viewModel: boardViewModel)
                .tabItem { Label("Kanban", systemImage: "rectangle.3.group") }
                .accessibilityIdentifier("KanbanTab")

            EisenhowerMatrixView(viewModel: boardViewModel)
                .tabItem { Label("Matrix", systemImage: "square.grid.2x2") }
                .accessibilityIdentifier("MatrixTab")

            SettingsHelpView()
                .tabItem { Label("Settings", systemImage: "gearshape") }
                .accessibilityIdentifier("SettingsTab")
        }
        .onAppear {
            boardViewModel.updateColumns(settings.kanbanColumns)
        }
        .onChange(of: settings.kanbanColumns) { _, newColumns in
            boardViewModel.updateColumns(newColumns)
            Task { await boardViewModel.load() }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                Task { await boardViewModel.load() }
            }
        }
        // Each window has its own board. Reload when Reminders changes, so an edit in
        // one window (e.g. side by side on iPhone Duo or iPad) shows up in the others,
        // as do edits made in the Reminders app.
        .onReceive(NotificationCenter.default.publisher(for: .EKEventStoreChanged)) { _ in
            Task { await boardViewModel.load() }
        }
    }
}
