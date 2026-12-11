import SwiftUI
import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    /// Files dropped on the Dock icon, or opened via Finder's "Open With".
    func application(_ application: NSApplication, open urls: [URL]) {
        AppState.shared.addFiles(urls)
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard AppState.shared.runner.isRunning else { return .terminateNow }
        let alert = NSAlert()
        alert.messageText = "A split is still running"
        alert.informativeText = "Quitting stops it. Stems that are already written stay on disk."
        alert.addButton(withTitle: "Quit")
        alert.addButton(withTitle: "Keep Running")
        return alert.runModal() == .alertFirstButtonReturn ? .terminateNow : .terminateCancel
    }

    func applicationWillTerminate(_ notification: Notification) {
        AppState.shared.runner.killNow()
    }
}

@main
struct StemSplitterApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject private var state = AppState.shared

    var body: some Scene {
        Window("Stem Splitter", id: "main") {
            ContentView(runner: state.runner)
                .environmentObject(state)
        }
        .defaultSize(width: 1020, height: 740)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("Add Audio Files…") { state.openPanel() }
                    .keyboardShortcut("o")
            }
            CommandGroup(after: .newItem) {
                Divider()
                Button("Reload Pipelines") { state.reload() }
                    .keyboardShortcut("r")
                Button("Customize Pipelines…") { state.customizePipelines() }
            }
        }

        Settings {
            SettingsView(settings: state.settings)
                .environmentObject(state)
        }
    }
}
