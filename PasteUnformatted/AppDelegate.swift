import AppKit

class AppDelegate: NSObject, NSApplicationDelegate {
	private var eventTap: CFMachPort?

	func applicationDidFinishLaunching(_ notification: Notification) {
		if !AXIsProcessTrusted() {
			let options = [kAXTrustedCheckOptionPrompt.takeRetainedValue(): true] as CFDictionary
			AXIsProcessTrustedWithOptions(options)
		}

		setupEventTap()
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

					guard isV, hasRequired else {
						return Unmanaged.passUnretained(event)
					}

					let pasteboard = NSPasteboard.general
					guard let string = pasteboard.string(forType: .string) else {
						return Unmanaged.passUnretained(event)
					}

					let savedItems = (pasteboard.pasteboardItems ?? [])
						.map { item in
							var dict = [NSPasteboard.PasteboardType: Data]()
							for type in item.types {
								if let data = item.data(forType: type) {
									dict[type] = data
								}
							}
							return dict
						}
						.filter { !$0.isEmpty }

					pasteboard.clearContents()
					pasteboard.setString(string, forType: .string)

					DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
						pasteboard.clearContents()
						for itemData in savedItems {
							let item = NSPasteboardItem()
							for (type, data) in itemData {
								item.setData(data, forType: type)
							}
							pasteboard.writeObjects([item])
						}
					}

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
