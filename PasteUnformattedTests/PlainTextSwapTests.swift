import AppKit
import Testing

@MainActor
struct PlainTextSwapTests {
	@Test
	func `repeated pastes restore the original contents`() throws {
		let pasteboard = NSPasteboard.withUniqueName()
		defer { pasteboard.releaseGlobally() }
		let item = NSPasteboardItem()
		item.setString("<b>hi</b>", forType: .html)
		item.setString("{\\rtf1 hi}", forType: .rtf)
		item.setString("hi", forType: .string)
		item.setString("https://example.com", forType: .URL)
		pasteboard.clearContents()
		pasteboard.writeObjects([item])
		let originalTypes = try #require(pasteboard.pasteboardItems).map(\.types)
		let swap = PlainTextSwap(pasteboard: pasteboard)

		#expect(swap.begin())
		#expect(swap.begin())
		#expect(pasteboard.string(forType: .string) == "hi")
		#expect(pasteboard.string(forType: .rtf) == nil)
		#expect(pasteboard
			.string(forType: NSPasteboard.PasteboardType("org.nspasteboard.TransientType")) != nil)

		swap.restore()
		#expect(pasteboard.pasteboardItems?.map(\.types) == originalTypes)
		#expect(pasteboard.string(forType: .rtf) == "{\\rtf1 hi}")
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
}
