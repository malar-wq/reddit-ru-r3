import Foundation

/// Preserve URL spans and paragraph boundaries, including empty lines.
public struct Segments {
    private static let protected = try! NSRegularExpression(
        pattern: #"(?i)^(?:\[[^\]\r\n]{1,28}\]){1,8}|[ \t]+\|[ \t]+|(?:https?://|www\.)[^\s<>]+|[\r\n\u2028\u2029]+"#)
    private var pieces: [(String, Bool)] = []
    public var requests: [String] { pieces.compactMap { $0.1 ? $0.0 : nil } }
    public init(_ text: String) {
        let ns = text as NSString
        var offset = 0
        for match in Self.protected.matches(in: text, range: NSRange(location: 0, length: ns.length)) {
            appendProse(ns.substring(with: NSRange(location: offset, length: match.range.location - offset)))
            pieces.append((ns.substring(with: match.range), false))
            offset = NSMaxRange(match.range)
        }
        appendProse(ns.substring(from: offset))
    }

    private mutating func appendProse(_ input: String) {
        var rest = input[...]
        while !rest.isEmpty {
            let blanks = rest.prefix(while: { $0.isWhitespace })
            if !blanks.isEmpty {
                pieces.append((String(blanks), false))
                rest = rest.dropFirst(blanks.count)
                continue
            }
            var stop = rest.index(rest.startIndex, offsetBy: 750, limitedBy: rest.endIndex) ?? rest.endIndex
            if stop < rest.endIndex,
               let gap = rest[..<stop].lastIndex(where: { $0.isWhitespace }) {
                stop = gap
            }
            let part = String(rest[..<stop]).trimmingCharacters(in: .whitespacesAndNewlines)
            if !part.isEmpty {
                let latin = part.utf8.contains { (65...90).contains($0) || (97...122).contains($0) }
                pieces.append((part, latin))
                rest = rest.dropFirst(part.count)
            } else {
                pieces.append((String(rest[..<stop]), false))
                rest = rest[stop...]
            }
        }
    }

    public func joined(_ translations: [String:String]) -> String {
        pieces.map { value, translate in
            if translate, let result = translations[value], !result.isEmpty { return result }
            return value
        }.joined()
    }
}
