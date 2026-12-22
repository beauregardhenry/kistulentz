import Foundation
import Network
import XCTest
@testable import Kistulentz

final class NetworkFreeHTMLTests: XCTestCase {
    // MARK: - No network requests

    func testIndexingASavedWebPageMakesNoRequests() async throws {
        let server = try await LoopbackServer.start()
        defer { server.stop() }
        let root = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let html = pageReferringToResources(at: server.baseURL)

        let page = root.appendingPathComponent("page.html")
        try Data(html.utf8).write(to: page)
        let archive = root.appendingPathComponent("page.webarchive")
        try webArchive(Data(html.utf8), encodingName: "UTF-8").write(to: archive)

        for url in [page, archive] {
            let text = try ResearchTextExtractor.extract(from: url, kind: .webArchive)
            XCTAssertTrue(text.contains("Harbor notes"), url.lastPathComponent)
            XCTAssertTrue(text.contains("Last line"), url.lastPathComponent)
        }

        try await assertNoRequests(reached: server)
    }

    func testIndexingAMalformedEPUBChapterMakesNoRequests() async throws {
        let server = try await LoopbackServer.start()
        defer { server.stop() }
        let root = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        // Unclosed and unquoted markup is not valid XHTML, which sends the chapter to the HTML reader.
        let epub = try makeEPUB(chapter: pageReferringToResources(at: server.baseURL), in: root)

        let book = try EPUBProcessor.load(url: epub)

        XCTAssertTrue(book.chapters.first?.text.contains("Harbor notes") == true)
        XCTAssertTrue(book.chapters.first?.text.contains("Last line") == true)
        try await assertNoRequests(reached: server)
    }

    func testImportingAnHTMLDocumentMakesNoRequests() async throws {
        let server = try await LoopbackServer.start()
        defer { server.stop() }
        let root = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let page = root.appendingPathComponent("page.html")
        try Data(pageReferringToResources(at: server.baseURL).utf8).write(to: page)

        let draft = try DocumentImportService.load(from: page)

        XCTAssertTrue(draft.templateMarkdown.contains("Harbor notes"))
        XCTAssertTrue(draft.templateMarkdown.contains("Last line"))
        try await assertNoRequests(reached: server)
    }

    // MARK: - Markup

    func testFormattingIsKeptOnlyWhenAskedFor() {
        let html = #"<p>A <b class=x>bold</b> <a class="y" title='href="no"' HREF="https://a.test/?q=1&amp;r=2" onclick=z>link</a></p>"#
        XCTAssertEqual(NetworkFreeHTML.markup(html), "<p>A bold link</p>")
        XCTAssertEqual(
            NetworkFreeHTML.markup(html, keepingFormatting: true),
            #"<p>A <b>bold</b> <a href="https://a.test/?q=1&amp;r=2">link</a></p>"#
        )
    }

    func testLinkAddressesAreReadSafely() {
        func link(_ tag: String) -> String { NetworkFreeHTML.markup(tag, keepingFormatting: true) }
        XCTAssertEqual(link("<a href=https://a.test/b>"), #"<a href="https://a.test/b">"#)
        XCTAssertEqual(link(#"<a href = 'x"><img src=y>'>"#), #"<a href="x&quot;&gt;&lt;img src=y&gt;">"#)
        for tag in ["<a>", "<a href>", "<a href=''>", "<a name=top =>", "<a href=JavaScript:x()>", "<a href='file:///etc'>"] {
            XCTAssertEqual(link(tag), "<a>", tag)
        }
    }

    func testMarkupKeepsOnlyBareTextTags() {
        XCTAssertEqual(
            NetworkFreeHTML.markup(
                #"<!DOCTYPE html><P CLASS=x STYLE="background:url(http://a.test/b.png)">One <img src=http://a.test/c.png><b>two</b></P>"#
            ),
            "<p>One two</p>"
        )
    }

    func testMarkupIgnoresAngleBracketsInsideQuotedAttributes() {
        XCTAssertEqual(
            NetworkFreeHTML.markup(#"<p title="a > b <img src=x>">Text</p><p title=it's>More</p>"#),
            "<p>Text</p><p>More</p>"
        )
    }

    func testMarkupDropsContentThatIsNotReadableText() {
        XCTAssertEqual(
            NetworkFreeHTML.markup(
                "<title>T</title><style>p{}</style><script>if (a<b) {}</SCRIPT ><!-- <p>no</p> --><svg><text>no</text></svg><p>Yes</p>"
            ),
            "<p>Yes</p>"
        )
    }

    func testMarkupKeepsTextAfterSelfClosingAndUnclosedElements() {
        XCTAssertEqual(
            NetworkFreeHTML.markup(#"<script src="a.js"/><title/><svg><video><p>Still here</p>"#),
            "<p>Still here</p>"
        )
    }

    func testMarkupEscapesStrayAngleBracketsAndSurvivesTruncation() {
        XCTAssertEqual(NetworkFreeHTML.markup("2 < 3 <3 <"), "2 &lt; 3 &lt;3 &lt;")
        XCTAssertEqual(NetworkFreeHTML.markup("Text<p class=\"open"), "Text<p>")
        XCTAssertEqual(NetworkFreeHTML.markup("Text<!-- open"), "Text")
        XCTAssertEqual(NetworkFreeHTML.markup(""), "")
    }

    func testManyUnclosedElementsAreReadQuickly() {
        let html = String(repeating: "<svg><video><canvas>word ", count: 40_000)
        let start = Date()
        XCTAssertTrue(NetworkFreeHTML.markup(html).hasPrefix("word word"))
        XCTAssertLessThan(Date().timeIntervalSince(start), 10)
    }

    func testTextDecodesEntitiesAndSeparatesBlocks() {
        let text = NetworkFreeHTML.text(from: Data(
            "<h1>Caf&eacute; &amp; Bar</h1><p>1 &lt; 2&hellip;</p><ul><li>First</li><li>Second</li></ul>".utf8
        ))
        XCTAssertTrue(text.contains("Café & Bar\n"), text)
        XCTAssertTrue(text.contains("1 < 2…\n"), text)
        XCTAssertTrue(text.contains("First\n"), text)
        XCTAssertTrue(text.contains("Second"), text)
    }

    // MARK: - Encoding

    func testEncodingDeclarationsAreHonored() throws {
        let japanese = "<meta charset=\"shift_jis\"><p>港の記録</p>"
        XCTAssertTrue(NetworkFreeHTML.text(from: try XCTUnwrap(japanese.data(using: .shiftJIS))).contains("港の記録"))

        let older = "<META http-equiv=Content-Type content='text/html; charset=iso-8859-1'><p>“Café” — oui</p>"
        XCTAssertTrue(NetworkFreeHTML.text(from: try XCTUnwrap(older.data(using: .windowsCP1252))).contains("“Café” — oui"))

        let xml = "<?xml version='1.0' encoding='windows-1251'?><p>Гавань</p>"
        XCTAssertTrue(NetworkFreeHTML.text(from: try XCTUnwrap(xml.data(using: .windowsCP1251))).contains("Гавань"))
    }

    func testUndeclaredEncodingsAreRecognized() throws {
        let html = "<p>“Café” ☕</p>"
        XCTAssertTrue(NetworkFreeHTML.text(from: Data(html.utf8)).contains("“Café” ☕"))
        XCTAssertTrue(NetworkFreeHTML.text(from: try XCTUnwrap(html.data(using: .utf16))).contains("“Café” ☕"))
        XCTAssertTrue(NetworkFreeHTML.text(from: Data([0x43, 0x61, 0x66, 0xE9])).contains("Café"))
        // Undefined in Windows-1252, so this reaches the last fallback instead of losing the page.
        XCTAssertTrue(NetworkFreeHTML.decode(Data([0x43, 0x61, 0x66, 0xE9, 0x81])).hasPrefix("Café"))
        XCTAssertEqual(NetworkFreeHTML.decode(Data("<meta charset=utf-16>é".utf8)), "<meta charset=utf-16>é")
        XCTAssertEqual(NetworkFreeHTML.decode(Data("<meta charset=nonsense>é".utf8)), "<meta charset=nonsense>é")
    }

    func testWebArchiveEncodingNameIsHonored() throws {
        let root = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: root) }
        let url = root.appendingPathComponent("page.webarchive")
        let html = try XCTUnwrap("<p>Гавань</p>".data(using: .windowsCP1251))
        try webArchive(html, encodingName: "windows-1251").write(to: url)

        XCTAssertEqual(try ResearchTextExtractor.extract(from: url, kind: .webArchive), "Гавань")
    }

    // MARK: - Helpers

    private func pageReferringToResources(at base: String) -> String {
        """
        <html><head><title>Page</title><base href="\(base)/">
        <link rel="stylesheet" href="\(base)/link.css">
        <style>@import url(\(base)/import.css); body { background: url(\(base)/body.png) }</style>
        <meta http-equiv="refresh" content="0;url=\(base)/refresh"></head>
        <body background=\(base)/background.png><h1>Harbor notes</h1>
        <img src="\(base)/quoted.png"><img src=\(base)/unquoted.png><IMAGE SRC=\(base)/image.png>
        <img srcset="\(base)/set.png 2x"><input type=image src=\(base)/input.png>
        <p style=background:url(\(base)/style.png)>Styled</p>
        <table background=\(base)/table.png><tr><td background=\(base)/cell.png>Cell</td></tr></table>
        <iframe src="\(base)/frame.html"></iframe><script src="\(base)/script.js"></script>
        <object data="\(base)/object"></object><embed src="\(base)/embed">
        <video poster="\(base)/poster.png"><source src="\(base)/video.mp4"></video>
        <svg><image href="\(base)/svg.png"/></svg>
        <p>Last line<br></body></html>
        """
    }

    /// Gives a stray load time to arrive, then proves the server would have noticed one.
    private func assertNoRequests(
        reached server: LoopbackServer,
        file: StaticString = #filePath,
        line: UInt = #line
    ) async throws {
        try await Task.sleep(for: .milliseconds(500))
        XCTAssertEqual(server.requests, [], file: file, line: line)

        let url = try XCTUnwrap(URL(string: server.baseURL + "/control"))
        _ = try await URLSession(configuration: .ephemeral).data(from: url)
        XCTAssertEqual(server.requests, ["GET /control HTTP/1.1"], file: file, line: line)
    }

    private func webArchive(_ html: Data, encodingName: String) throws -> Data {
        try PropertyListSerialization.data(
            fromPropertyList: ["WebMainResource": [
                "WebResourceData": html,
                "WebResourceURL": "https://example.com/",
                "WebResourceMIMEType": "text/html",
                "WebResourceTextEncodingName": encodingName
            ]],
            format: .binary,
            options: 0
        )
    }

    private func makeEPUB(chapter: String, in root: URL) throws -> URL {
        let package = root.appendingPathComponent("package", isDirectory: true)
        let meta = package.appendingPathComponent("META-INF", isDirectory: true)
        try FileManager.default.createDirectory(at: meta, withIntermediateDirectories: true)
        try Data("""
        <?xml version="1.0"?>
        <container xmlns="urn:oasis:names:tc:opendocument:xmlns:container">
          <rootfiles><rootfile full-path="content.opf" media-type="application/oebps-package+xml"/></rootfiles>
        </container>
        """.utf8).write(to: meta.appendingPathComponent("container.xml"))
        try Data("""
        <?xml version="1.0"?>
        <package xmlns="http://www.idpf.org/2007/opf" version="3.0">
          <manifest><item id="one" href="one.xhtml" media-type="application/xhtml+xml"/></manifest>
          <spine><itemref idref="one"/></spine>
        </package>
        """.utf8).write(to: package.appendingPathComponent("content.opf"))
        try Data(chapter.utf8).write(to: package.appendingPathComponent("one.xhtml"))
        let epub = root.appendingPathComponent("book.epub")
        try PublicationArchiveUtility.zip(directory: package, to: epub)
        return epub
    }

    private func temporaryDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("Kistulentz-NetworkFreeHTML-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
}

/// A web server on this Mac that records the first line of every request it receives.
private final class LoopbackServer: @unchecked Sendable {
    private let listener: NWListener
    private let queue = DispatchQueue(label: "KistulentzTests.LoopbackServer")
    private let received = LockedTestValue<[String]>([])

    var requests: [String] { received.value }
    var baseURL: String { "http://127.0.0.1:\(listener.port?.rawValue ?? 0)" }

    static func start() async throws -> LoopbackServer {
        let server = try LoopbackServer()
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            server.listener.stateUpdateHandler = { state in
                switch state {
                case .ready:
                    server.listener.stateUpdateHandler = nil
                    continuation.resume()
                case .failed(let error):
                    server.listener.stateUpdateHandler = nil
                    continuation.resume(throwing: error)
                default:
                    break
                }
            }
            server.listener.start(queue: server.queue)
        }
        return server
    }

    private init() throws {
        let parameters = NWParameters.tcp
        parameters.requiredInterfaceType = .loopback
        listener = try NWListener(using: parameters)
        listener.newConnectionHandler = { [queue, received] connection in
            connection.start(queue: queue)
            connection.receive(minimumIncompleteLength: 1, maximumLength: 65_536) { data, _, _, _ in
                let request = String(decoding: data ?? Data(), as: UTF8.self)
                // Runs only on `queue`, so this read and write cannot interleave with another.
                received.value += [request.components(separatedBy: "\r\n").first ?? ""]
                let response = "HTTP/1.1 200 OK\r\nContent-Length: 0\r\nConnection: close\r\n\r\n"
                connection.send(content: Data(response.utf8), completion: .contentProcessed { _ in
                    connection.cancel()
                })
            }
        }
    }

    func stop() { listener.cancel() }
}
