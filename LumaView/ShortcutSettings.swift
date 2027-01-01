import AppKit
import Combine
import SwiftUI

enum ShortcutGroup: String, CaseIterable, Identifiable {
    case files, browsing, image, window
    var id: String { rawValue }
    var titleKey: String {
        switch self {
        case .files: "shortcuts.group.files"
        case .browsing: "shortcuts.group.browsing"
        case .image: "shortcuts.group.image"
        case .window: "shortcuts.group.window"
        }
    }
}

enum ShortcutCommand: String, CaseIterable, Codable, Identifiable, Sendable {
    case open, openInNewWindow
    case previous, next, previousPage, nextPage, goToPage, reveal, moveToTrash
    case zoomIn, zoomOut, fit, rotateLeft, rotateRight, showInformation
    case toggleStatus, toggleHDR, toggleFullScreen, print

    var id: String { rawValue }
    var group: ShortcutGroup {
        switch self {
        case .open, .openInNewWindow, .reveal, .moveToTrash, .print: .files
        case .previous, .next, .previousPage, .nextPage, .goToPage: .browsing
        case .zoomIn, .zoomOut, .fit, .rotateLeft, .rotateRight, .showInformation: .image
        case .toggleStatus, .toggleHDR, .toggleFullScreen: .window
        }
    }
    var titleKey: String {
        switch self {
        case .open: "menu.openImage"
        case .openInNewWindow: "menu.openNewWindows"
        case .previous: "command.previous"
        case .next: "command.next"
        case .previousPage: "pdf.previousPage"
        case .nextPage: "pdf.nextPage"
        case .goToPage: "pdf.goToPage"
        case .reveal: "menu.reveal"
        case .moveToTrash: "menu.moveToTrash"
        case .zoomIn: "command.zoomIn"
        case .zoomOut: "command.zoomOut"
        case .fit: "command.fit"
        case .rotateLeft: "command.rotateLeft"
        case .rotateRight: "command.rotateRight"
        case .showInformation: "command.showInformation"
        case .toggleStatus: "menu.keepStatusVisible"
        case .toggleHDR: "menu.showHDR"
        case .toggleFullScreen: "system.item.enterFullScreen"
        case .print: "menu.printImage"
        }
    }
    var viewerCommand: ViewerCommand {
        switch self {
        case .open: .open
        case .openInNewWindow: .openInNewWindow
        case .previous: .previous
        case .next: .next
        case .previousPage: .previousPage
        case .nextPage: .nextPage
        case .goToPage: .goToPage
        case .reveal: .revealInFinder
        case .moveToTrash: .moveToTrash
        case .zoomIn: .zoomIn
        case .zoomOut: .zoomOut
        case .fit: .fit
        case .rotateLeft: .rotateLeft
        case .rotateRight: .rotateRight
        case .showInformation: .showInformation
        case .toggleStatus: .toggleStatus
        case .toggleHDR: .toggleHDR
        case .toggleFullScreen: .toggleFullScreen
        case .print: .print
        }
    }
}

struct ShortcutChord: Codable, Hashable, Sendable {
    let key: String?
    let keyCode: UInt16?
    let modifiersRaw: UInt

    var modifiers: NSEvent.ModifierFlags {
        NSEvent.ModifierFlags(rawValue: modifiersRaw)
    }

    static let allowedModifiers: NSEvent.ModifierFlags = [.command, .shift, .control, .option]
    static let specialKeyCodes: Set<UInt16> = [
        123, 124, 125, 126, 116, 121, 51, 117, 115, 119,
        122, 120, 99, 118, 96, 97, 98, 100, 101, 109, 103, 111, 105, 107, 113, 106, 64, 79, 80, 90
    ]

    static func normalized(_ flags: NSEvent.ModifierFlags) -> NSEvent.ModifierFlags {
        flags.intersection(allowedModifiers)
    }

    static func printable(_ key: String, modifiers: NSEvent.ModifierFlags = [.command]) -> Self {
        Self(key: key.lowercased(), keyCode: nil, modifiersRaw: normalized(modifiers).rawValue)
    }

    static func special(_ keyCode: UInt16, modifiers: NSEvent.ModifierFlags = []) -> Self {
        Self(key: nil, keyCode: keyCode, modifiersRaw: normalized(modifiers).rawValue)
    }

    var display: String {
        var value = ""
        if modifiers.contains(.control) { value += "⌃" }
        if modifiers.contains(.option) { value += "⌥" }
        if modifiers.contains(.shift) { value += "⇧" }
        if modifiers.contains(.command) { value += "⌘" }
        return value + keyDisplay
    }

    var keyDisplay: String {
        if let keyCode {
            switch keyCode {
            case 123: return "←"
            case 124: return "→"
            case 125: return "↓"
            case 126: return "↑"
            case 116: return "Page Up"
            case 121: return "Page Down"
            case 51: return "⌫"
            case 117: return "⌦"
            case 115: return "Home"
            case 119: return "End"
            case 122: return "F1"
            case 120: return "F2"
            case 99: return "F3"
            case 118: return "F4"
            case 96: return "F5"
            case 97: return "F6"
            case 98: return "F7"
            case 100: return "F8"
            case 101: return "F9"
            case 109: return "F10"
            case 103: return "F11"
            case 111: return "F12"
            case 105: return "F13"
            case 107: return "F14"
            case 113: return "F15"
            case 106: return "F16"
            case 64: return "F17"
            case 79: return "F18"
            case 80: return "F19"
            case 90: return "F20"
            default: return "Key \(keyCode)"
            }
        }
        return key?.uppercased() ?? ""
    }

    var menuShortcut: KeyboardShortcut? {
        guard let keyEquivalent else { return nil }
        var modifiers: EventModifiers = []
        if self.modifiers.contains(.shift) { modifiers.insert(.shift) }
        if self.modifiers.contains(.control) { modifiers.insert(.control) }
        if self.modifiers.contains(.option) { modifiers.insert(.option) }
        if self.modifiers.contains(.command) { modifiers.insert(.command) }
        return KeyboardShortcut(keyEquivalent, modifiers: modifiers)
    }

    private var keyEquivalent: KeyEquivalent? {
        if let keyCode {
            switch keyCode {
            case 123: return .leftArrow
            case 124: return .rightArrow
            case 125: return .downArrow
            case 126: return .upArrow
            case 116: return .pageUp
            case 121: return .pageDown
            case 51: return .delete
            case 117: return .deleteForward
            case 115: return .home
            case 119: return .end
            case 122: return functionKey(NSF1FunctionKey)
            case 120: return functionKey(NSF2FunctionKey)
            case 99: return functionKey(NSF3FunctionKey)
            case 118: return functionKey(NSF4FunctionKey)
            case 96: return functionKey(NSF5FunctionKey)
            case 97: return functionKey(NSF6FunctionKey)
            case 98: return functionKey(NSF7FunctionKey)
            case 100: return functionKey(NSF8FunctionKey)
            case 101: return functionKey(NSF9FunctionKey)
            case 109: return functionKey(NSF10FunctionKey)
            case 103: return functionKey(NSF11FunctionKey)
            case 111: return functionKey(NSF12FunctionKey)
            case 105: return functionKey(NSF13FunctionKey)
            case 107: return functionKey(NSF14FunctionKey)
            case 113: return functionKey(NSF15FunctionKey)
            case 106: return functionKey(NSF16FunctionKey)
            case 64: return functionKey(NSF17FunctionKey)
            case 79: return functionKey(NSF18FunctionKey)
            case 80: return functionKey(NSF19FunctionKey)
            case 90: return functionKey(NSF20FunctionKey)
            default: return nil
            }
        }
        guard let first = key?.first else { return nil }
        return KeyEquivalent(first)
    }

    private func functionKey(_ value: Int) -> KeyEquivalent? {
        guard let scalar = UnicodeScalar(value) else { return nil }
        return KeyEquivalent(Character(scalar))
    }

    static func isValid(_ chord: Self, for command: ShortcutCommand) -> Bool {
        guard chord.modifiersRaw & ~allowedModifiers.rawValue == 0 else { return false }
        let hasPrintableKey = chord.key != nil
        let hasSpecialKey = chord.keyCode != nil
        guard hasPrintableKey != hasSpecialKey else { return false }
        if let key = chord.key {
            guard key.count == 1, key == key.lowercased(),
                  !["\t", "\r", "\u{1b}", " "].contains(key),
                  !chord.modifiers.intersection([.command, .control, .option]).isEmpty else {
                return false
            }
            return true
        }
        guard let keyCode = chord.keyCode, specialKeyCodes.contains(keyCode) else { return false }
        if keyCode == 51, chord.modifiers.isEmpty, command != .moveToTrash { return false }
        return true
    }

    func matches(_ event: NSEvent) -> Bool {
        guard event.type == .keyDown else { return false }
        let eventModifiers = Self.normalized(event.modifierFlags)
        let implicitShift = keyCode == nil && modifiers.contains(.shift) == false
            && eventModifiers == modifiers.union(.shift)
            && key?.first?.isLetter == false
        guard eventModifiers == modifiers || implicitShift else { return false }
        if let keyCode { return event.keyCode == keyCode }
        guard let key else { return false }
        let keys = [event.charactersIgnoringModifiers, event.characters]
            .compactMap { $0?.lowercased() }
        return keys.contains(key.lowercased())
    }
}

enum ShortcutRecordingResult: Equatable {
    case accepted(ShortcutChord)
    case rejected(String)
}

enum ShortcutAssignmentResult: Equatable {
    case assigned
    case replaced(ShortcutCommand)
    case reserved
}

@MainActor
final class KeyboardShortcutStore: ObservableObject {
    static let shared = KeyboardShortcutStore()
    static let storageKey = "luma.keyboardShortcutBindings.v1"

    @Published private(set) var bindings: [ShortcutCommand: ShortcutChord]
    @Published private(set) var isRecording = false
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        bindings = Self.defaultBindings
        if let data = defaults.data(forKey: Self.storageKey) {
            if let payload = try? JSONDecoder().decode(Payload.self, from: data),
               payload.version == 1,
               let restored = Self.restore(payload.bindings) {
                bindings = restored
            } else {
                defaults.removeObject(forKey: Self.storageKey)
            }
        }
    }

    private static let reservedFixedShortcuts: [ShortcutChord] = {
        [
            .printable("q"), .printable("w"),
            .printable("c"), .printable("v"), .printable("x"), .printable("a"),
            .printable("z"), .printable("z", modifiers: [.command, .shift]),
            .printable("s"), .printable("f"), .printable("h"), .printable("m"),
            .printable("h", modifiers: [.command, .option]),
            .printable(","), .printable("`"),
            .printable("/", modifiers: [.command, .shift])
        ]
    }()

    var fixedShortcuts: [ShortcutChord] { Self.reservedFixedShortcuts }

    func binding(for command: ShortcutCommand) -> ShortcutChord? { bindings[command] }
    func beginRecording() { isRecording = true }
    func endRecording() { isRecording = false }
    func isDefault(_ command: ShortcutCommand) -> Bool {
        bindings[command] == Self.defaultBindings[command]
    }
    func menuShortcut(for command: ShortcutCommand) -> KeyboardShortcut? {
        binding(for: command)?.menuShortcut
    }
    func conflict(for chord: ShortcutChord, excluding command: ShortcutCommand) -> ShortcutCommand? {
        bindings.first { $0.key != command && $0.value == chord }?.key
    }
    func isFixedShortcut(_ chord: ShortcutChord) -> Bool {
        fixedShortcuts.contains(chord)
    }

    @discardableResult
    func assign(_ chord: ShortcutChord, to command: ShortcutCommand) -> ShortcutAssignmentResult {
        if isFixedShortcut(chord) { return .reserved }
        if let owner = conflict(for: chord, excluding: command) {
            bindings.removeValue(forKey: owner)
            bindings[command] = chord
            persist()
            return .replaced(owner)
        }
        bindings[command] = chord
        persist()
        return .assigned
    }

    func clear(_ command: ShortcutCommand) {
        bindings.removeValue(forKey: command)
        persist()
    }

    func reset(_ command: ShortcutCommand) {
        if let chord = Self.defaultBindings[command] {
            if let owner = conflict(for: chord, excluding: command) { bindings.removeValue(forKey: owner) }
            bindings[command] = chord
        } else {
            bindings.removeValue(forKey: command)
        }
        persist()
    }

    func resetAll() {
        bindings = Self.defaultBindings
        persist()
    }

    func recordingResult(for event: NSEvent, command: ShortcutCommand) -> ShortcutRecordingResult? {
        guard event.type == .keyDown else { return nil }
        let flags = ShortcutChord.normalized(event.modifierFlags)
        if event.keyCode == 53, flags.isEmpty { return nil } // Escape cancels recording.
        if flags.isEmpty || flags == [.shift], !ShortcutChord.specialKeyCodes.contains(event.keyCode) {
            return .rejected("shortcuts.error.printable")
        }
        guard let chord = ShortcutChord.recorded(from: event) else {
            return .rejected("shortcuts.error.key")
        }
        if chord.keyCode == 51, flags.isEmpty, command != .moveToTrash {
            return .rejected("shortcuts.error.delete")
        }
        if isFixedShortcut(chord) { return .rejected("shortcuts.error.reserved") }
        return .accepted(chord)
    }

    func match(_ event: NSEvent) -> ShortcutCommand? {
        guard event.type == .keyDown else { return nil }
        if let match = bindings.first(where: { $0.value.matches(event) })?.key { return match }
        // Preserve layout-friendly aliases of the default bindings.
        let flags = ShortcutChord.normalized(event.modifierFlags)
        let keys = [event.charactersIgnoringModifiers, event.characters].compactMap { $0?.lowercased() }
        if binding(for: .zoomIn) == Self.defaultBindings[.zoomIn],
           (flags == [.command] || flags == [.command, .shift]),
           keys.contains("=") || keys.contains("+") { return .zoomIn }
        if flags.contains(.command), !flags.contains(.control),
           event.characters != event.charactersIgnoringModifiers {
            if binding(for: .zoomIn) == Self.defaultBindings[.zoomIn], event.characters == "+" { return .zoomIn }
            if binding(for: .zoomOut) == Self.defaultBindings[.zoomOut], event.characters == "-" { return .zoomOut }
            if binding(for: .rotateLeft) == Self.defaultBindings[.rotateLeft], event.characters == "[" { return .rotateLeft }
            if binding(for: .rotateRight) == Self.defaultBindings[.rotateRight], event.characters == "]" { return .rotateRight }
        }
        if binding(for: .previousPage) == Self.defaultBindings[.previousPage],
           flags.isEmpty, [116, 126].contains(Int(event.keyCode)) { return .previousPage }
        if binding(for: .nextPage) == Self.defaultBindings[.nextPage],
           flags.isEmpty, [121, 125].contains(Int(event.keyCode)) { return .nextPage }
        return nil
    }

    private func persist() {
        let payload = Payload(version: 1,
                              bindings: Dictionary(uniqueKeysWithValues: bindings.map { ($0.key.rawValue, $0.value) }))
        defaults.set(try? JSONEncoder().encode(payload), forKey: Self.storageKey)
    }

    private struct Payload: Codable {
        let version: Int
        let bindings: [String: ShortcutChord]
    }

    private static func restore(_ raw: [String: ShortcutChord]) -> [ShortcutCommand: ShortcutChord]? {
        var restored: [ShortcutCommand: ShortcutChord] = [:]
        var seen: Set<ShortcutChord> = []
        for (identifier, chord) in raw {
            guard let command = ShortcutCommand(rawValue: identifier),
                  !reservedFixedShortcuts.contains(chord),
                  ShortcutChord.isValid(chord, for: command),
                  seen.insert(chord).inserted else { return nil }
            restored[command] = chord
        }
        return restored
    }

    private static let defaultBindings: [ShortcutCommand: ShortcutChord] = [
        .open: .printable("o"),
        .openInNewWindow: .printable("o", modifiers: [.command, .shift]),
        .toggleStatus: .printable("i", modifiers: [.command, .control]),
        .toggleFullScreen: .printable("f", modifiers: [.command, .control]),
        .previous: .special(123), .next: .special(124),
        .previousPage: .special(116), .nextPage: .special(121),
        .zoomIn: .printable("+"), .zoomOut: .printable("-"), .fit: .printable("0"),
        .rotateLeft: .printable("["), .rotateRight: .printable("]"),
        .reveal: .printable("r", modifiers: [.command, .shift]),
        .showInformation: .printable("i"),
        .print: .printable("p"),
        .moveToTrash: .special(51)
    ]
}

private extension ShortcutChord {
    static func recorded(from event: NSEvent) -> Self? {
        let flags = normalized(event.modifierFlags)
        if ShortcutChord.specialKeyCodes.contains(event.keyCode) {
            return .special(event.keyCode, modifiers: flags)
        }
        guard let key = event.charactersIgnoringModifiers?.lowercased(), key.count == 1,
              !["\t", "\r", "\u{1b}", " "].contains(key) else { return nil }
        return .printable(key, modifiers: flags)
    }
}

extension View {
    @ViewBuilder
    func lumaKeyboardShortcut(_ shortcut: KeyboardShortcut?) -> some View {
        if let shortcut {
            keyboardShortcut(shortcut.key, modifiers: shortcut.modifiers)
        } else {
            self
        }
    }
}

