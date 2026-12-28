import Foundation

/// Changes one member of a JSON object in its text, leaving every other byte as it was. Writing the object again would
/// reorder and reformat a file that is not ours.
public enum JSONMemberEditor {
    private struct Member {
        let key: String
        let start: Int  // the key's opening quote
        let value: Range<Int>
    }

    /// The raw text of a member's value.
    public static func value(of key: String, in object: String) -> String? {
        let bytes = Array(object.utf8)
        guard let found = scan(bytes), let member = found.members.first(where: { $0.key == key }) else { return nil }
        return String(decoding: bytes[member.value], as: UTF8.self)
    }

    /// Replaces the member's value, or adds the member after the last one. Nil when the text is not an object.
    public static func setting(_ key: String, to value: String, in object: String) -> String? {
        var bytes = Array(object.utf8)
        guard let found = scan(bytes) else { return nil }
        if let member = found.members.first(where: { $0.key == key }) {
            bytes.replaceSubrange(member.value, with: value.utf8)
        } else if let last = found.members.last {
            // The same indentation as the member above.
            var before = last.start
            while before > 0, isSpace(bytes[before - 1]) { before -= 1 }
            let space = String(decoding: bytes[before..<last.start], as: UTF8.self)
            let gap = space.contains("\n") ? ": " : ":"
            bytes.insert(contentsOf: ",\(space)\(encoded(key))\(gap)\(value)".utf8, at: last.value.upperBound)
        } else {
            bytes.insert(contentsOf: "\(encoded(key)): \(value)".utf8, at: found.open + 1)
        }
        return String(decoding: bytes, as: UTF8.self)
    }

    /// Takes the member out, with its comma. The same text when there is no such member.
    public static func removing(_ key: String, from object: String) -> String? {
        var bytes = Array(object.utf8)
        guard let found = scan(bytes) else { return nil }
        guard let index = found.members.firstIndex(where: { $0.key == key }) else { return object }
        let member = found.members[index]
        if index + 1 < found.members.count {
            bytes.removeSubrange(member.start..<found.members[index + 1].start)
        } else if index > 0 {
            bytes.removeSubrange(found.members[index - 1].value.upperBound..<member.value.upperBound)
        } else {
            bytes.removeSubrange((found.open + 1)..<member.value.upperBound)
        }
        return String(decoding: bytes, as: UTF8.self)
    }

    public static func encoded(_ string: String) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .withoutEscapingSlashes
        return (try? encoder.encode(string)).map { String(decoding: $0, as: UTF8.self) } ?? "\"\""
    }

    // MARK: Scanning

    private static func isSpace(_ byte: UInt8) -> Bool { byte == 0x20 || byte == 0x09 || byte == 0x0A || byte == 0x0D }

    private static func skipSpace(_ bytes: [UInt8], _ i: inout Int) {
        while i < bytes.count, isSpace(bytes[i]) { i += 1 }
    }

    /// The index after the string that opens at `i`.
    private static func endOfString(_ bytes: [UInt8], _ i: Int) -> Int? {
        var j = i + 1
        while j < bytes.count {
            if bytes[j] == UInt8(ascii: "\\") { j += 2; continue }
            if bytes[j] == UInt8(ascii: "\"") { return j + 1 }
            j += 1
        }
        return nil
    }

    /// The index after the value that starts at `i`.
    private static func endOfValue(_ bytes: [UInt8], _ i: Int) -> Int? {
        guard i < bytes.count else { return nil }
        if bytes[i] == UInt8(ascii: "\"") { return endOfString(bytes, i) }
        var depth = 0
        var j = i
        while j < bytes.count {
            switch bytes[j] {
            case UInt8(ascii: "\""):
                guard let end = endOfString(bytes, j) else { return nil }
                j = end
                continue
            case UInt8(ascii: "{"), UInt8(ascii: "["): depth += 1
            case UInt8(ascii: "}"), UInt8(ascii: "]"):
                if depth == 0 { return j > i ? j : nil }
                depth -= 1
                if depth == 0 { return j + 1 }
            case UInt8(ascii: ","):
                if depth == 0 { return j > i ? j : nil }
            default:
                if depth == 0, isSpace(bytes[j]) { return j }
            }
            j += 1
        }
        return nil
    }

    private static func scan(_ bytes: [UInt8]) -> (open: Int, members: [Member])? {
        var i = 0
        skipSpace(bytes, &i)
        guard i < bytes.count, bytes[i] == UInt8(ascii: "{") else { return nil }
        let open = i
        i += 1
        var members: [Member] = []
        while true {
            skipSpace(bytes, &i)
            guard i < bytes.count else { return nil }
            if bytes[i] == UInt8(ascii: "}") { return (open, members) }
            guard bytes[i] == UInt8(ascii: "\""), let keyEnd = endOfString(bytes, i),
                let key = try? JSONDecoder().decode(String.self, from: Data(bytes[i..<keyEnd]))
            else { return nil }
            let start = i
            i = keyEnd
            skipSpace(bytes, &i)
            guard i < bytes.count, bytes[i] == UInt8(ascii: ":") else { return nil }
            i += 1
            skipSpace(bytes, &i)
            guard let end = endOfValue(bytes, i) else { return nil }
            members.append(Member(key: key, start: start, value: i..<end))
            i = end
            skipSpace(bytes, &i)
            if i < bytes.count, bytes[i] == UInt8(ascii: ",") { i += 1 }
        }
    }
}
