import Foundation

/// Hammerspoon `hs.hotkey.bind` / `hs.hotkey.new` calls with a literal modifier table and a literal key.
///
/// Bindings built from variables are invisible. Line comments (`--`) and long comments (`--[[ ... ]]`,
/// `--[==[ ... ]==]`) are removed before matching, so a sample in a comment is not reported; `--` inside a
/// quoted string is text, not a comment. The optional string after the key (the message argument) becomes
/// the action.
public enum HammerspoonParser {
    public static func parse(_ source: String) -> [ParsedConfigHotKey] {
        let text = stripComments(source)
        // Inside the quotes a backslash takes the next character with it, so `\"` does not end the string.
        let pattern = #"hs\.hotkey\.(?:bind|new)\s*\(\s*\{([^}]*)\}\s*,\s*(['"])((?:\\.|[^\\])*?)\2(?:\s*,\s*(['"])((?:\\.|[^\\])*?)\4)?"#
        guard let expression = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]) else {
            return []
        }
        let range = NSRange(text.startIndex..., in: text)
        var found: [ParsedConfigHotKey] = []
        for match in expression.matches(in: text, range: range) {
            guard let modifierRange = Range(match.range(at: 1), in: text),
                  let keyRange = Range(match.range(at: 3), in: text) else { continue }
            let modifiers = modifiers(from: String(text[modifierRange]))
            guard let keyCode = keyCode(for: unescaped(String(text[keyRange]))) else { continue }
            let combo = KeyCombo(keyCode: keyCode, modifiers: modifiers)
            guard ConfigFiles.accepts(combo) else { continue }
            let message: String
            if match.range(at: 5).location != NSNotFound, let messageRange = Range(match.range(at: 5), in: text) {
                message = unescaped(String(text[messageRange]))
            } else {
                message = "Hammerspoon shortcut"
            }
            found.append(ParsedConfigHotKey(combo: combo, action: String(message.prefix(160)),
                                            source: "hs.hotkey → \(String(text[keyRange]))"))
        }
        return found
    }

    /// Drops the backslash of an escaped quote or backslash. Other Lua escapes stay as written.
    private static func unescaped(_ literal: String) -> String {
        literal.replacingOccurrences(of: #"\\(["'\\])"#, with: "$1", options: .regularExpression)
    }

    static func modifiers(from table: String) -> ModifierSet {
        var set: ModifierSet = []
        for raw in table.split(separator: ",") {
            let token = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                .trimmingCharacters(in: CharacterSet(charactersIn: "\"'"))
                .lowercased()
            switch token {
            case "cmd", "command", "⌘": set.insert(.command)
            case "alt", "option", "opt": set.insert(.option)
            case "shift": set.insert(.shift)
            case "ctrl", "control": set.insert(.control)
            case "fn": set.insert(.function)
            default: break
            }
        }
        return set
    }

    static func keyCode(for token: String) -> UInt16? {
        let lower = token.lowercased()
        if let code = keypad[lower] { return code }
        return KeyEquivalentParser.keyCode(forToken: lower)
    }

    private static let keypad: [String: UInt16] = [
        "pad0": 82, "pad1": 83, "pad2": 84, "pad3": 85, "pad4": 86, "pad5": 87, "pad6": 88,
        "pad7": 89, "pad8": 91, "pad9": 92, "padclear": 71, "padenter": 76, "padplus": 69,
        "padminus": 78, "padequal": 81, "pad*": 67, "pad/": 75, "pad.": 65,
    ]

    /// Removes Lua comments: `-- line` and long comments of any level (`--[[ ... ]]`, `--[==[ ... ]==]`).
    /// Quoted strings and long strings are copied as they are, so `--` inside a message is not a comment.
    static func stripComments(_ source: String) -> String {
        var result = ""
        var index = source.startIndex
        while index < source.endIndex {
            let char = source[index]
            if char == "\"" || char == "'" {
                let end = quotedStringEnd(source, from: index)
                result += source[index..<end]
                index = end
                continue
            }
            if char == "[", let bracket = longBracket(source, at: index) {
                let end = source.range(of: bracket.close, range: bracket.contentStart..<source.endIndex)?.upperBound
                    ?? source.endIndex
                result += source[index..<end]
                index = end
                continue
            }
            if source[index...].hasPrefix("--") {
                let afterDashes = source.index(index, offsetBy: 2)
                if let bracket = longBracket(source, at: afterDashes),
                   let end = source.range(of: bracket.close, range: bracket.contentStart..<source.endIndex) {
                    index = end.upperBound
                    continue
                }
                if let newline = source[index...].firstIndex(where: \.isNewline) {
                    index = newline
                    continue
                }
                break
            }
            result.append(char)
            index = source.index(after: index)
        }
        return result
    }

    /// End of the quoted string that opens at `start` (just past its closing quote). A backslash escapes the
    /// next character. An unterminated string ends at the line break, as Lua does.
    private static func quotedStringEnd(_ source: String, from start: String.Index) -> String.Index {
        let quote = source[start]
        var index = source.index(after: start)
        while index < source.endIndex {
            let char = source[index]
            if char == "\\" {
                index = source.index(after: index)
                if index < source.endIndex { index = source.index(after: index) }
                continue
            }
            if char.isNewline { return index }
            index = source.index(after: index)
            if char == quote { return index }
        }
        return source.endIndex
    }

    /// A Lua long bracket `[[`, `[=[`, `[==[`, ... at `index`: where its content starts and its closing bracket.
    private static func longBracket(_ source: String, at index: String.Index) -> (contentStart: String.Index, close: String)? {
        guard index < source.endIndex, source[index] == "[" else { return nil }
        var cursor = source.index(after: index)
        var level = 0
        while cursor < source.endIndex, source[cursor] == "=" {
            level += 1
            cursor = source.index(after: cursor)
        }
        guard cursor < source.endIndex, source[cursor] == "[" else { return nil }
        return (source.index(after: cursor), "]" + String(repeating: "=", count: level) + "]")
    }
}
