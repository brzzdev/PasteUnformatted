import SwiftUI

@main
struct PasteUnformattedApp: App {
	static let isInsertedKey = "isMenuBarItemInserted"

	@NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

	@AppStorage(isInsertedKey) private var isInserted = true

	var body: some Scene {
		// Unless `body` reads the value itself, SwiftUI re-inserts an item the user removes.
		_ = isInserted
		return MenuBarExtra(
			"Paste Unformatted",
			systemImage: "doc.on.clipboard",
			isInserted: $isInserted,
		) {
			LaunchAtLoginToggle()
			Divider()
			Button("Quit") {
				NSApplication.shared.terminate(nil)
			}
			.keyboardShortcut("q")
		}
	}
}
