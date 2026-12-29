import AppKit
import Testing

struct PlainTextSwapTests {
	@Test
	func `repeated pastes restore the original contents`() throws {
		let pasteboard = NSPasteboard.withUniqueName()
		defer { pasteboard.releaseGlobally() }
		let concealedType = NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType")
		let filenamesType = NSPasteboard.PasteboardType("NSFilenamesPboardType")
		let transientType = NSPasteboard.PasteboardType("org.nspasteboard.TransientType")
		pasteboard.declareTypes([filenamesType, .rtf, .html, .string, concealedType], owner: nil)
		pasteboard.setPropertyList(["/missing/a", "/missing/b"], forType: filenamesType)
		pasteboard.setString("{\\rtf1 hi}", forType: .rtf)
		pasteboard.setString("<b>hi</b>", forType: .html)
		pasteboard.setString("hi", forType: .string)
		let lastItem = NSPasteboardItem()
		lastItem.setString("last", forType: .string)
		pasteboard.writeObjects([lastItem])
		let originalTypes = try #require(pasteboard.pasteboardItems).map(\.types)
		let swap = PlainTextSwap(pasteboard: pasteboard)

		#expect(swap.begin())
		#expect(swap.begin())
		#expect(pasteboard.string(forType: .string) == "hi\nlast")
		#expect(pasteboard.string(forType: .rtf) == nil)
		#expect(pasteboard.string(forType: transientType) != nil)

		swap.restore()
		#expect(pasteboard.pasteboardItems?.map(\.types) == originalTypes)
		#expect(pasteboard.pasteboardItems?.first?.string(forType: .rtf) == "{\\rtf1 hi}")
		#expect(pasteboard.pasteboardItems?.last?.string(forType: .string) == "last")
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
