import SwiftUI

@main
struct PasteUnformattedApp: App {
	@NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

	@State private var isInserted = true

	var body: some Scene {
		MenuBarExtra("Paste Unformatted", systemImage: "doc.on.clipboard", isInserted: $isInserted) {
			LaunchAtLoginToggle()
			Divider()
			Button("Quit") {
				NSApplication.shared.terminate(nil)
			}
			.keyboardShortcut("q")
		}
	}
}
