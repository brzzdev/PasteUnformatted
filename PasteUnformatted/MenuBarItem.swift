import AppKit
import ServiceManagement

final class MenuBarItem: NSObject, NSMenuDelegate {
	var isAccessMissing = false {
		didSet { allowPasteShortcutItem.isHidden = !isAccessMissing }
	}

	private let allowPasteShortcutItem = NSMenuItem(
		title: "Allow Paste Shortcut…",
		action: #selector(AppDelegate.explainAccess),
		keyEquivalent: "",
	)
	private let launchAtLoginItem = NSMenuItem(
		title: "Launch at Login",
		action: #selector(launchAtLoginChosen),
		keyEquivalent: "",
	)
	private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

	override init() {
		super.init()

		allowPasteShortcutItem.isHidden = true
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
			guard service.status == .requiresApproval else {
				NSApplication.shared.presentError(error)
				return
			}
		}
		if service.status == .requiresApproval {
			SMAppService.openSystemSettingsLoginItems()
		}
	}
}
