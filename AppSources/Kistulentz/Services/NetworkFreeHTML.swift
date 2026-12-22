import AppKit
import Foundation

/// Prepares HTML so that reading it never makes macOS load anything the page refers to.
///
/// `NSAttributedString`'s HTML reader fetches a page's remote images and stylesheets while it
/// parses, so opening a saved web page used to contact the site it came from. Rather than look for
/// every attribute and element that can start a load, this rebuilds the page from a list of tags
/// that only structure or format text. They are written without attributes, apart from a link's
/// address, which is not loaded, and everything else is dropped or escaped. Whatever the original
/// markup looked like, the reader is never given anything that refers to a resource to load.
enum NetworkFreeHTML {
    /// `declaredEncoding` is an IANA name supplied by the file's container, such as a web archive.
    static func text(from data: Data, declaredEncoding: String? = nil) -> String {
        let rebuilt = markup(decode(data, declaredEncoding: declaredEncoding))
        guard let attributed = try? NSAttributedString(
            data: Data(rebuilt.utf8),
            options: [
                .documentType: NSAttributedString.DocumentType.html,
                .characterEncoding: String.Encoding.utf8.rawValue
            ],
            documentAttributes: nil
        ) else { return "" }
        return attributed.string
    }

    // MARK: - Markup

    /// Tags that only affect how text is broken up.
    private static let structureTags: Set<String> = [
        "p", "div", "br", "hr", "h1", "h2", "h3", "h4", "h5", "h6", "section", "article", "aside",
        "header", "footer", "main", "nav", "figure", "figcaption", "address", "blockquote", "pre",
        "ul", "ol", "li", "dl", "dt", "dd", "table", "caption", "thead", "tbody", "tfoot", "tr",
        "td", "th", "form", "fieldset", "legend", "details", "summary", "center", "menu", "dir"
    ]

    /// Tags that only affect how text looks.
    private static let formattingTags: Set<String> = [
        "a", "b", "strong", "i", "em", "u", "ins", "s", "strike", "del", "code", "kbd", "samp", "tt",
        "var", "cite", "dfn", "q", "sub", "sup", "small", "big", "mark"
    ]

    /// Elements whose contents are not part of the page's readable text.
    private static let skippedElements: Set<String> = [
        "script", "style", "title", "template", "iframe", "object", "video", "audio", "canvas",
        "svg", "noembed", "noframes"
    ]

    /// Keeps only the page's text structure, plus links and text formatting when asked.
    static func markup(_ html: String, keepingFormatting: Bool = false) -> String {
        let source = Array(html.utf8)
        var output: [UInt8] = []
        output.reserveCapacity(source.count)
        // Names already known to have no closing tag further on, so that a page full of unclosed
        // elements is not searched to its end once for each of them.
        var unclosed: Set<String> = []
        var index = 0

        while index < source.count {
            let byte = source[index]
            guard byte == UInt8(ascii: "<") else {
                output.append(byte)
                index += 1
                continue
            }
            if starts(with: "<!--", in: source, at: index) {
                index = end(of: "-->", in: source, from: index + 4) ?? source.count
                continue
            }
            let next = index + 1 < source.count ? source[index + 1] : 0
            if next == UInt8(ascii: "!") || next == UInt8(ascii: "?") {
                index = end(of: ">", in: source, from: index + 2) ?? source.count
                continue
            }
            let isClosing = next == UInt8(ascii: "/")
            let nameStart = index + (isClosing ? 2 : 1)
            guard nameStart < source.count, isLetter(source[nameStart]) else {
                output.append(contentsOf: Array("&lt;".utf8))
                index += 1
                continue
            }

            var nameEnd = nameStart
            while nameEnd < source.count, !isSpace(source[nameEnd]),
                  source[nameEnd] != UInt8(ascii: ">"), source[nameEnd] != UInt8(ascii: "/") {
                nameEnd += 1
            }
            let name = String(decoding: source[nameStart..<nameEnd], as: UTF8.self).lowercased()
            let tag = endOfTag(in: source, from: nameEnd)
            index = tag.end

            if structureTags.contains(name) || (keepingFormatting && formattingTags.contains(name)) {
                var attributes = ""
                if name == "a", !isClosing, let address = linkAddress(in: source[nameEnd..<index]) {
                    attributes = " href=\"\(address)\""
                }
                output.append(contentsOf: Array("<\(isClosing ? "/" : "")\(name)\(attributes)>".utf8))
            } else if !isClosing, !tag.isSelfClosing, skippedElements.contains(name), !unclosed.contains(name) {
                if let close = closingTag(name, in: source, from: index) {
                    index = close
                } else {
                    unclosed.insert(name)
                }
            }
        }
        return String(decoding: output, as: UTF8.self)
    }

    /// Finds the end of a tag, ignoring any `>` inside a quoted attribute value.
    private static func endOfTag(in source: [UInt8], from start: Int) -> (end: Int, isSelfClosing: Bool) {
        var index = start
        var quote: UInt8?
        var previous: UInt8 = 0
        while index < source.count {
            let byte = source[index]
            if let open = quote {
                if byte == open { quote = nil }
            } else if byte == UInt8(ascii: ">") {
                return (index + 1, previous == UInt8(ascii: "/"))
            } else if previous == UInt8(ascii: "="), byte == UInt8(ascii: "\"") || byte == UInt8(ascii: "'") {
                quote = byte
            }
            if !isSpace(byte) { previous = byte }
            index += 1
        }
        return (source.count, false)
    }

    /// The escaped `href` of a link, read from the part of its tag after the name.
    private static func linkAddress(in tag: ArraySlice<UInt8>) -> String? {
        var rest = tag
        while let first = rest.first {
            guard !isSpace(first), first != UInt8(ascii: "/"), first != UInt8(ascii: ">") else {
                rest = rest.dropFirst()
                continue
            }
            let nameBytes = rest.prefix { !isSpace($0) && !"/>=".utf8.contains($0) }
            let name = String(decoding: nameBytes, as: UTF8.self).lowercased()
            rest = rest.dropFirst(max(nameBytes.count, 1)).drop(while: isSpace)
            guard rest.first == UInt8(ascii: "=") else { continue }
            rest = rest.dropFirst().drop(while: isSpace)

            let value: ArraySlice<UInt8>
            if let quote = rest.first, quote == UInt8(ascii: "\"") || quote == UInt8(ascii: "'") {
                value = rest.dropFirst().prefix { $0 != quote }
                rest = rest.dropFirst(value.count + 2)
            } else {
                value = rest.prefix { !isSpace($0) && $0 != UInt8(ascii: ">") }
                rest = rest.dropFirst(value.count)
            }
            guard name == "href" else { continue }

            let address = String(decoding: value, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
            let blocked = ["javascript:", "data:", "file:", "vbscript:"]
            guard !address.isEmpty, !blocked.contains(where: address.lowercased().hasPrefix) else { return nil }
            return address
                .replacingOccurrences(of: "\"", with: "&quot;")
                .replacingOccurrences(of: "<", with: "&lt;")
                .replacingOccurrences(of: ">", with: "&gt;")
        }
        return nil
    }

    private static func closingTag(_ name: String, in source: [UInt8], from start: Int) -> Int? {
        let pattern = Array("</\(name)".utf8)
        var index = start
        while index + pattern.count <= source.count {
            if source[index] == pattern[0],
               zip(source[index..<(index + pattern.count)], pattern).allSatisfy({ lowercase($0) == $1 }) {
                let after = index + pattern.count
                if after == source.count || isSpace(source[after])
                    || source[after] == UInt8(ascii: ">") || source[after] == UInt8(ascii: "/") {
                    return endOfTag(in: source, from: after).end
                }
            }
            index += 1
        }
        return nil
    }

    private static func starts(with text: String, in source: [UInt8], at index: Int) -> Bool {
        source[index...].starts(with: text.utf8)
    }

    private static func end(of text: String, in source: [UInt8], from start: Int) -> Int? {
        let pattern = Array(text.utf8)
        var index = start
        while index + pattern.count <= source.count {
            if source[index] == pattern[0], source[index...].starts(with: pattern) {
                return index + pattern.count
            }
            index += 1
        }
        return nil
    }

    private static func lowercase(_ byte: UInt8) -> UInt8 {
        (UInt8(ascii: "A")...UInt8(ascii: "Z")).contains(byte) ? byte + 32 : byte
    }

    private static func isLetter(_ byte: UInt8) -> Bool {
        (UInt8(ascii: "a")...UInt8(ascii: "z")).contains(lowercase(byte))
    }

    private static func isSpace(_ byte: UInt8) -> Bool {
        byte == 0x20 || (0x09...0x0D).contains(byte)
    }

    // MARK: - Encoding

    /// Rebuilding the page drops its own encoding declaration, so that has to be honored here.
    static func decode(_ data: Data, declaredEncoding: String? = nil) -> String {
        if data.starts(with: [0xFF, 0xFE]) || data.starts(with: [0xFE, 0xFF]),
           let value = String(data: data, encoding: .utf16) {
            return value
        }
        for name in [declaredEncoding, encodingDeclaredInMarkup(data)] {
            guard let name, let encoding = encoding(named: name),
                  let value = String(data: data, encoding: encoding) else { continue }
            return value
        }
        return String(data: data, encoding: .utf8)
            ?? String(data: data, encoding: .windowsCP1252)
            ?? String(data: data, encoding: .isoLatin1)
            ?? ""
    }

    private static func encodingDeclaredInMarkup(_ data: Data) -> String? {
        guard let head = String(data: Data(data.prefix(4_096)), encoding: .isoLatin1),
              let regex = try? NSRegularExpression(
                pattern: #"(?i)(?:<meta\b[^>]*\bcharset|<\?xml\b[^>]*\bencoding)\s*=\s*["']?\s*([a-z0-9._:-]+)"#
              ),
              let match = regex.firstMatch(in: head, range: NSRange(head.startIndex..., in: head)),
              let range = Range(match.range(at: 1), in: head) else { return nil }
        let name = String(head[range])
        // The declaration was just read as single bytes, so the file cannot really be UTF-16.
        return name.lowercased().hasPrefix("utf-16") ? nil : name
    }

    private static func encoding(named name: String) -> String.Encoding? {
        let cfEncoding = CFStringConvertIANACharSetNameToEncoding(name as CFString)
        guard cfEncoding != kCFStringEncodingInvalidId else { return nil }
        let encoding = String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(cfEncoding))
        // Browsers read pages labeled Latin-1 or ASCII as Windows-1252, which adds curly quotes and
        // dashes. Bytes that Windows-1252 leaves undefined fall through to the caller's defaults.
        return encoding == .isoLatin1 || encoding == .ascii ? .windowsCP1252 : encoding
    }
}
