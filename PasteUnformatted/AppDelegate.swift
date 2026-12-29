import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
	private var eventTap: CFMachPort?
	private var restoreTask: Task<Void, Error>?
	private let swap = PlainTextSwap(pasteboard: .general)

	func applicationDidFinishLaunching(_ notification: Notification) {
		let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary
		if AXIsProcessTrustedWithOptions(options) {
			setupEventTap()
			return
		}

		Task {
			while !AXIsProcessTrusted() {
				try? await Task.sleep(for: .seconds(1))
			}
			setupEventTap()
		}
	}

	private func scheduleRestore() {
		restoreTask?.cancel()
		restoreTask = Task {
			try await Task.sleep(for: .milliseconds(100))
			swap.restore()
		}
	}

	func applicationShouldHandleReopen(
		_ sender: NSApplication,
		hasVisibleWindows flag: Bool,
	) -> Bool {
		UserDefaults.standard.set(true, forKey: PasteUnformattedApp.isInsertedKey)
		return false
	}

	private func setupEventTap() {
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
		else {
			let alert = NSAlert()
			alert.messageText = "Failed to create event tap"
			alert.informativeText = "Make sure Accessibility is enabled for this app in System Settings → Privacy & Security → Accessibility, then relaunch."
			alert.runModal()
			return
		}

		eventTap = tap
		let runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
		CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
		CGEvent.tapEnable(tap: tap, enable: true)
	}
}
