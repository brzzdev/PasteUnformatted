import AppKit
import ServiceManagement

final class MenuBarItem: NSObject, NSMenuDelegate {
	private let allowPasteShortcutItem = NSMenuItem(
		title: "Allow Paste Shortcut…",
		action: #selector(AppDelegate.explainAccess),
		keyEquivalent: "",
	)
	private let isAccessMissing: () -> Bool
	private let launchAtLoginItem = NSMenuItem(
		title: "Launch at Login",
		action: #selector(launchAtLoginChosen),
		keyEquivalent: "",
	)
	private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

	init(isAccessMissing: @escaping () -> Bool) {
		self.isAccessMissing = isAccessMissing
		super.init()

		launchAtLoginItem.target = self

		let menu = NSMenu()
		menu.delegate = self
		menu.items = [
			allowPasteShortcutItem,
			launchAtLoginItem,
			.separator(),
			NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate), keyEquivalent: "q"),
		]

		statusItem.behavior = .removalAllowed
		statusItem.button?.image = NSImage(
			systemSymbolName: "doc.on.clipboard",
			accessibilityDescription: "Paste Unformatted",
		)
		statusItem.menu = menu
	}

	func menuNeedsUpdate(_ menu: NSMenu) {
		allowPasteShortcutItem.isHidden = !isAccessMissing()
		launchAtLoginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
	}

	func show() {
		statusItem.isVisible = true
	}

	@objc
	private func launchAtLoginChosen() {
		let service = SMAppService.mainApp
		do {
			if service.status == .enabled {
				try service.unregister()
			} else {
				try service.register()
			}
		} catch {
			if service.status != .requiresApproval {
				NSApplication.shared.activate()
				NSApplication.shared.presentError(error)
			}
		}
		if service.status == .requiresApproval {
			SMAppService.openSystemSettingsLoginItems()
		}
	}
}
