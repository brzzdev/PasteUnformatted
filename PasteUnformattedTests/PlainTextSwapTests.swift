import AppKit
import Testing

struct PlainTextSwapTests {
	@Test(arguments: Original.allCases)
	func `repeated pastes restore the original contents`(_ original: Original) throws {
		let pasteboard = NSPasteboard.withUniqueName()
		defer { pasteboard.releaseGlobally() }
		original.write(to: pasteboard)
		let originalContents = try contents(of: pasteboard)
		let string = try #require(pasteboard.string(forType: .string))
		let transientType = NSPasteboard.PasteboardType("org.nspasteboard.TransientType")
		let swap = PlainTextSwap(pasteboard: pasteboard)

		#expect(swap.begin())
		#expect(swap.begin())
		#expect(pasteboard.pasteboardItems?.count == 1)
		#expect(pasteboard.string(forType: .string) == string)
		#expect(pasteboard.string(forType: .rtf) == nil)
		#expect(pasteboard.data(forType: transientType) != nil)

		swap.restore()
		#expect(try contents(of: pasteboard) == originalContents)
	}

	@Test
	func `a copy made during the paste survives the restore`() {
		let pasteboard = NSPasteboard.withUniqueName()
		defer { pasteboard.releaseGlobally() }
		pasteboard.clearContents()
		pasteboard.setString("old", forType: .string)
		let swap = PlainTextSwap(pasteboard: pasteboard)

		#expect(swap.begin())
		pasteboard.clearContents()
		pasteboard.setString("new", forType: .string)
		swap.restore()

		#expect(pasteboard.string(forType: .string) == "new")
	}

	@Test
	func `a copy made while the original is read survives`() {
		let pasteboard = NSPasteboard.withUniqueName()
		defer { pasteboard.releaseGlobally() }
		let provider = CopyingProvider(pasteboard: pasteboard)
		let item = NSPasteboardItem()
		item.setString("old", forType: .string)
		item.setDataProvider(provider, forTypes: [.html])
		pasteboard.clearContents()
		pasteboard.writeObjects([item])
		let swap = PlainTextSwap(pasteboard: pasteboard)

		#expect(!swap.begin())
		swap.restore()

		#expect(pasteboard.string(forType: .string) == "new")
	}

	private func contents(of pasteboard: NSPasteboard) throws -> [[TypeContents]] {
		try #require(pasteboard.pasteboardItems).map { item in
			item.types.map { TypeContents(data: item.data(forType: $0), type: $0) }
		}
	}
}

enum Original: CaseIterable {
	case files
	case richText

	func write(to pasteboard: NSPasteboard) {
		switch self {
		case .files:
			let items = ["a", "b"].map { name in
				let item = NSPasteboardItem()
				item.setString("file:///missing/\(name)", forType: .fileURL)
				item.setString(name, forType: .string)
				return item
			}
			// The item type of NSFilenamesPboardType, from which AppKit recreates an item per file.
			let filenamesType = NSPasteboard
				.PasteboardType("dyn.ah62d4rv4gu8y6y4grf0gn5xbrzw1gydcr7u1e3cytf2gn")
			items[0].setPropertyList(["/missing/a", "/missing/b"], forType: filenamesType)
			pasteboard.clearContents()
			pasteboard.writeObjects(items)

		case .richText:
			let concealedType = NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType")
			pasteboard.declareTypes([.rtf, .html, .string, concealedType], owner: nil)
			pasteboard.setString("{\\rtf1 hi}", forType: .rtf)
			pasteboard.setString("<b>hi</b>", forType: .html)
			pasteboard.setString("hi", forType: .string)
		}
	}
}

private struct TypeContents: Equatable {
	let data: Data?
	let type: NSPasteboard.PasteboardType
}

private final class CopyingProvider: NSObject, NSPasteboardItemDataProvider {
	private let pasteboard: NSPasteboard

	init(pasteboard: NSPasteboard) {
		self.pasteboard = pasteboard
	}

	func pasteboard(
		_: NSPasteboard?,
		item: NSPasteboardItem,
		provideDataForType type: NSPasteboard.PasteboardType,
	) {
		item.setString("<b>old</b>", forType: type)
		pasteboard.clearContents()
		pasteboard.setString("new", forType: .string)
	}
}
