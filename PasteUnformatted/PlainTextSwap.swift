import AppKit

final class PlainTextSwap {
	private let pasteboard: NSPasteboard
	private var pending: (changeCount: Int, originalItems: [NSPasteboardItem])?

	init(pasteboard: NSPasteboard) {
		self.pasteboard = pasteboard
	}

	func begin() -> Bool {
		if let pending, pasteboard.changeCount == pending.changeCount { return true }
		guard let string = pasteboard.string(forType: .string) else { return false }

		let originalItems = (pasteboard.pasteboardItems ?? []).map(copy)
		pasteboard.clearContents()
		pasteboard.setString(string, forType: .string)
		pasteboard.setString("", forType: .transient)
		pending = (pasteboard.changeCount, originalItems)
		return true
	}

	func restore() {
		defer { pending = nil }
		guard let pending, pasteboard.changeCount == pending.changeCount else { return }

		pasteboard.clearContents()
		pasteboard.writeObjects(pending.originalItems)
	}

	private func copy(_ item: NSPasteboardItem) -> NSPasteboardItem {
		let copy = NSPasteboardItem()
		for type in item.types {
			guard let data = item.data(forType: type) else { continue }
			copy.setData(data, forType: type)
		}
		return copy
	}
}

extension NSPasteboard.PasteboardType {
	fileprivate static let transient = Self("org.nspasteboard.TransientType")
}
