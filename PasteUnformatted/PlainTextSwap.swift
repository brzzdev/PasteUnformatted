import AppKit

final class PlainTextSwap {
	private typealias Item = [(type: NSPasteboard.PasteboardType, data: Data?)]

	private static let transientType = NSPasteboard.PasteboardType("org.nspasteboard.TransientType")

	private let pasteboard: NSPasteboard
	private var pending: (changeCount: Int, originalItems: [Item])?

	init(pasteboard: NSPasteboard) {
		self.pasteboard = pasteboard
	}

	func begin() -> Bool {
		let changeCount = pasteboard.changeCount
		if pending?.changeCount == changeCount { return true }
		guard let string = pasteboard.string(forType: .string) else { return false }

		let originalItems = (pasteboard.pasteboardItems ?? []).map { item in
			item.types.map { (type: $0, data: item.data(forType: $0)) }
		}
		guard pasteboard.changeCount == changeCount else { return false }

		pending = (pasteboard.clearContents(), originalItems)
		// Other processes can read between these writes, so the marker goes first.
		pasteboard.setString("", forType: Self.transientType)
		pasteboard.setString(string, forType: .string)
		return true
	}

	func restore() {
		defer { pending = nil }
		guard
			let pending,
			pasteboard.changeCount == pending.changeCount,
			let firstItem = pending.originalItems.first
		else { return }

		// Unlike writeObjects, declareTypes keeps the type order and types without data.
		pasteboard.declareTypes(firstItem.map(\.type), owner: nil)
		for case let (type, data?) in firstItem {
			pasteboard.setData(data, forType: type)
		}
		pasteboard.writeObjects(pending.originalItems.dropFirst().map(pasteboardItem))
	}

	private func pasteboardItem(from item: Item) -> NSPasteboardItem {
		let pasteboardItem = NSPasteboardItem()
		for case let (type, data?) in item {
			pasteboardItem.setData(data, forType: type)
		}
		return pasteboardItem
	}
}
