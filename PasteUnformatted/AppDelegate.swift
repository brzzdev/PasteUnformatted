import AppKit

@main
final class AppDelegate: NSObject, NSApplicationDelegate {
	private var eventTap: CFMachPort?
	private var menuBarItem: MenuBarItem?
	private var restoreTask: Task<Void, Error>?
	private let swap = PlainTextSwap(pasteboard: .general)

	private var isAccessMissing: Bool {
		// macOS disables the tap when access is removed.
		eventTap.map { !CGEvent.tapIsEnabled(tap: $0) } ?? true
	}

	static func main() {
		let appDelegate = AppDelegate()
		NSApplication.shared.delegate = appDelegate
		withExtendedLifetime(appDelegate) {
			NSApplication.shared.run()
		}
	}

	func applicationDidFinishLaunching(_ notification: Notification) {
		menuBarItem = MenuBarItem(isAccessMissing: { [weak self] in self?.isAccessMissing == true })

		Task {
			if startEventTap() { return }

			explainAccess()
			// Trust checks stay false in a running process after the grant, but creating the tap works.
			while !startEventTap() {
				try? await Task.sleep(for: .seconds(1))
			}
		}
	}

	func applicationShouldHandleReopen(
		_ sender: NSApplication,
		hasVisibleWindows flag: Bool,
	) -> Bool {
		menuBarItem?.show()
		return false
	}

	func applicationWillTerminate(_ notification: Notification) {
		swap.restore()
	}

	@objc
	func explainAccess() {
		let alert = NSAlert()
		alert.messageText = "PasteUnformatted needs your permission"
		alert.informativeText = "To catch the paste shortcut, go to Privacy & Security > Accessibility in System Settings, click +, choose PasteUnformatted, then Override System Protections."
		alert.addButton(withTitle: "Open System Settings")
		alert.addButton(withTitle: "Not Now")
		NSApplication.shared.activate()
		guard
			alert.runModal() == .alertFirstButtonReturn,
			let settings =
			URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")
		else { return }
		NSWorkspace.shared.open(settings)
	}

	private func scheduleRestore() {
		restoreTask?.cancel()
		restoreTask = Task {
			try await Task.sleep(for: .milliseconds(100))
			// A sleep that has already finished doesn't throw when the next press cancels it.
			try Task.checkCancellation()
			swap.restore()
		}
	}

	private func startEventTap() -> Bool {
		let eventMask = CGEventMask(1 << CGEventType.keyDown.rawValue)

		let tapRef = Unmanaged.passUnretained(self).toOpaque()

		guard
			let tap = CGEvent.tapCreate(
				tap: .cgSessionEventTap,
				place: .headInsertEventTap,
				options: .defaultTap,
				eventsOfInterest: eventMask,
				callback: { _, type, event, userInfo -> Unmanaged<CGEvent>? in
					guard let userInfo else { return Unmanaged.passUnretained(event) }
					let appDelegate = Unmanaged<AppDelegate>.fromOpaque(userInfo).takeUnretainedValue()

					if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
						if let tap = appDelegate.eventTap {
							CGEvent.tapEnable(tap: tap, enable: true)
						}
						return Unmanaged.passUnretained(event)
					}

					let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
					let flags = event.flags

					let isV = keyCode == 9
					let hasRequired = flags.contains([.maskControl, .maskShift, .maskAlternate, .maskCommand])

					guard isV, hasRequired, appDelegate.swap.begin() else {
						return Unmanaged.passUnretained(event)
					}
					appDelegate.scheduleRestore()

					event.flags = .maskCommand
					return Unmanaged.passUnretained(event)
				},
				userInfo: tapRef,
			)
		else { return false }

		eventTap = tap
		let runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
		CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
		CGEvent.tapEnable(tap: tap, enable: true)
		return true
	}
}
