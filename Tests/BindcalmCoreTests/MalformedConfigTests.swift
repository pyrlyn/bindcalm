import XCTest
@testable import BindcalmCore

/// Malformed config values must be skipped, never crash the scan or invent a shortcut.
final class MalformedConfigTests: XCTestCase {
    func testAlfredNegativeModifierMaskIsSkipped() throws {
        let workflow = try plist("""
        <?xml version="1.0" encoding="UTF-8"?>
        <plist version="1.0"><dict>
          <key>name</key><string>Broken</string>
          <key>objects</key>
          <array>
            <dict>
              <key>type</key><string>alfred.workflow.trigger.hotkey</string>
              <key>config</key>
              <dict>
                <key>hotkey</key><integer>49</integer>
                <key>hotmod</key><integer>-1</integer>
                <key>hotstring</key><string>Space</string>
              </dict>
            </dict>
            <dict>
              <key>type</key><string>alfred.workflow.trigger.hotkey</string>
              <key>config</key>
              <dict>
                <key>hotkey</key><integer>40</integer>
                <key>hotmod</key><integer>1048576</integer>
                <key>hotstring</key><string>K</string>
              </dict>
            </dict>
          </array>
        </dict></plist>
        """)
        let parsed = AlfredParser.parseWorkflow(try XCTUnwrap(workflow as? [String: Any]))
        XCTAssertEqual(parsed.map(\.combo), [KeyCombo(keyCode: 40, modifiers: [.command])])

        let prefs = try plist("""
        <?xml version="1.0" encoding="UTF-8"?>
        <plist version="1.0"><dict>
          <key>default</key>
          <dict>
            <key>key</key><integer>13</integer>
            <key>mod</key><integer>-1048576</integer>
            <key>string</key><string>W</string>
          </dict>
        </dict></plist>
        """)
        let launcher = AlfredParser.parseHotkeyPreferences(prefs, sourceName: "hotkey/prefs.plist")
        XCTAssertTrue(launcher.isEmpty)
    }

    func testBetterTouchToolNegativeModifierMaskIsSkipped() throws {
        let root = try json("""
        {
          "BTTPresetContent": [
            {
              "BTTTriggerClass": "BTTTriggerTypeKeyboardShortcut",
              "BTTShortcutKeyCode": 49,
              "BTTShortcutModifierKeys": -1
            },
            {
              "BTTTriggerClass": "BTTTriggerTypeKeyboardShortcut",
              "BTTShortcutKeyCode": 40,
              "BTTShortcutModifierKeys": 1048576
            }
          ]
        }
        """)
        let parsed = BetterTouchToolParser.parse(root)
        XCTAssertEqual(parsed.map(\.combo), [KeyCombo(keyCode: 40, modifiers: [.command])])
    }

    func testRaycastNegativeModifierMaskIsSkipped() throws {
        let root = try json(#"{"hotkey": {"keyCode": 49, "modifiers": -1}}"#)
        XCTAssertTrue(RaycastParser.parse(root).isEmpty)
        let flags = try json(#"{"hotkey": {"keyCode": 49, "modifierFlags": -131072}}"#)
        XCTAssertTrue(RaycastParser.parse(flags).isEmpty)
    }

    func testRaycastNegativeKeyCodeIsNotClampedToA() throws {
        let negative = try json(#"{"hotkey": {"keyCode": -5, "modifiers": 1048576}}"#)
        XCTAssertTrue(RaycastParser.parse(negative).isEmpty)
        let tooLarge = try json(#"{"hotkey": {"keyCode": 500, "modifiers": 1048576}}"#)
        XCTAssertTrue(RaycastParser.parse(tooLarge).isEmpty)
        let valid = try json(#"{"hotkey": {"keyCode": 0, "modifiers": 1048576}}"#)
        XCTAssertEqual(
            RaycastParser.parse(valid).map(\.combo),
            [KeyCombo(keyCode: 0, modifiers: [.command])]
        )
    }

    func testIntegersOutsideTheIntRangeAreRefused() {
        XCTAssertNil(ConfigFiles.int(NSNumber(value: UInt64(1) << 63)))
        XCTAssertNil(ConfigFiles.int(NSNumber(value: 0x1p63)))
        XCTAssertNil(ConfigFiles.int(NSNumber(value: -0x1p64)))
        XCTAssertEqual(ConfigFiles.int(NSNumber(value: 0x1p62)), 1 << 62)
        XCTAssertEqual(ConfigFiles.int(NSNumber(value: Int.min)), Int.min)
    }

    private func json(_ text: String) throws -> Any {
        try JSONSerialization.jsonObject(with: Data(text.utf8))
    }

    private func plist(_ xml: String) throws -> Any {
        try PropertyListSerialization.propertyList(from: Data(xml.utf8), format: nil)
    }
}
