import XCTest
@testable import LotusPlayer

final class M3UParserTests: XCTestCase {

    func testParsesEXTINFAttributesAndURL() {
        let text = """
        #EXTM3U
        #EXTINF:-1 tvg-name="CH-1" group-title="港澳",示例频道
        https://example.com/live/1.m3u8?token=abc
        """
        let result = M3UParser.parse(text)
        XCTAssertEqual(result.sources.count, 1)
        XCTAssertEqual(result.sources.first?.title, "示例频道")
        XCTAssertEqual(result.sources.first?.group, "港澳")
        XCTAssertEqual(result.sources.first?.urlString, "https://example.com/live/1.m3u8?token=abc")
        XCTAssertTrue(result.sources.first?.isLive == true)
    }

    func testHandlesCRLFCommentsAndInvalidLines() {
        let text = "#EXTM3U\r\n#注释\r\n#EXTINF:-1,标题\r\nhttps://example.com/a.mp4\r\nftp://bad\r\n"
        let result = M3UParser.parse(text)
        XCTAssertEqual(result.sources.count, 1)
        XCTAssertEqual(result.skippedLines, 1)
        XCTAssertFalse(result.sources.first?.isLive ?? true)
    }

    func testDeduplicatesURLs() {
        let text = """
        #EXTM3U
        https://example.com/a.m3u8
        https://example.com/a.m3u8
        """
        XCTAssertEqual(M3UParser.parse(text).sources.count, 1)
    }

    func testEmptyInput() {
        let result = M3UParser.parse("")
        XCTAssertTrue(result.sources.isEmpty)
    }
}

final class SourceValidatorTests: XCTestCase {

    func testRejectsBadURL() {
        XCTAssertNotNil(SourceValidator.validate(title: "A", urlString: "not a url"))
        XCTAssertNotNil(SourceValidator.validate(title: "", urlString: "https://example.com/a.mp4"))
    }

    func testAcceptsHTTPSAndLocalReference() {
        XCTAssertNil(SourceValidator.validate(title: "A", urlString: "https://example.com/a.mp4"))
        XCTAssertNil(SourceValidator.validate(title: "A", urlString: "local:abc-a.mp4"))
    }

    func testRejectsUnsupportedScheme() {
        XCTAssertEqual(SourceValidator.validate(title: "A", urlString: "ftp://example.com/a.mp4"),
                       .unsupportedScheme)
    }
}
