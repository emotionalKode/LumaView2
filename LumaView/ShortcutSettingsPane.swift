import AppKit
import SwiftUI

/// Settings surface for editable viewer commands. Recording, conflict
/// replacement and persistence all go through KeyboardShortcutStore so menu
/// display and keyboard execution can never diverge.
struct KeyboardShortcutSettingsPane: View {
    @ObservedObject var store: KeyboardShortcutStore
    let l: L10n

    @State private var recording: ShortcutCommand?
    @State private var pendingConflict: PendingConflict?
    @State private var messageKey: String?

    private struct PendingConflict: Identifiable {
        let command: ShortcutCommand
        let chord: ShortcutChord
        let owner: ShortcutCommand
        var id: ShortcutCommand { command }
    }

    var body: some View {
        VStack(spacing: 12) {
            Text(l.text("shortcuts.instructions"))
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)

            if let messageKey {
                Text(l.text(messageKey))
                    .font(.caption)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityIdentifier("shortcuts.validationMessage")
            }

            if let conflict = pendingConflict {
                HStack(spacing: 8) {
                    Text(l.text("shortcuts.conflict",
                                l.text(conflict.owner.titleKey),
                                conflict.chord.display))
                    Spacer(minLength: 8)
                    Button(l.text("shortcuts.replace")) {
                        _ = store.assign(conflict.chord, to: conflict.command)
                        pendingConflict = nil
                    }
                    Button(l.text("button.cancel")) { pendingConflict = nil }
                        .keyboardShortcut(.cancelAction)
                }
                .font(.caption)
                .padding(10)
                .background(.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 8))
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("shortcuts.conflict")
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(ShortcutGroup.allCases) { group in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(l.text(group.titleKey))
                                .font(.headline)
                            VStack(spacing: 0) {
                                let commands = ShortcutCommand.allCases.filter { $0.group == group }
                                ForEach(Array(commands.enumerated()), id: \.element.id) { index, command in
                                    commandRow(command)
                                    if index < commands.count - 1 { Divider() }
                                }
                            }
                            .padding(.horizontal, 10)
                            .background(.primary.opacity(0.035), in: RoundedRectangle(cornerRadius: 10))
                        }
                    }
                }
                .padding(.vertical, 2)
            }
            .accessibilityIdentifier("shortcuts.list")

            HStack {
                Text(l.text("shortcuts.instructions.short"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button(l.text("shortcuts.resetAll")) {
                    stopRecording()
                    pendingConflict = nil
                    messageKey = nil
                    store.resetAll()
                }
                .accessibilityIdentifier("shortcuts.resetAll")
            }
        }
        .background {
            ShortcutKeyMonitor(isActive: recording != nil) { event in
                handleKey(event)
            }
        }
        .onDisappear { stopRecording() }
    }

    private func commandRow(_ command: ShortcutCommand) -> some View {
        let binding = store.binding(for: command)
        return HStack(spacing: 8) {
            Text(l.text(command.titleKey))
                .lineLimit(1)
                .truncationMode(.middle)
            Spacer(minLength: 8)
            Button {
                messageKey = nil
                pendingConflict = nil
                if recording == command {
                    stopRecording()
                } else {
                    recording = command
                    store.beginRecording()
                }
            } label: {
                Text(recording == command
                     ? l.text("shortcuts.recording")
                     : binding?.display ?? l.text("shortcuts.notSet"))
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .frame(width: 98)
                    .lineLimit(1)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .accessibilityLabel(l.text("shortcuts.button", l.text(command.titleKey)))
            .accessibilityValue(binding?.display ?? l.text("shortcuts.notSet"))
            .accessibilityIdentifier("shortcuts.record.\(command.rawValue)")

            Button {
                stopRecording()
                store.clear(command)
            } label: {
                Image(systemName: "xmark")
            }
            .buttonStyle(.borderless)
            .disabled(binding == nil)
            .help(l.text("shortcuts.clear"))
            .accessibilityLabel(l.text("shortcuts.clear"))

            Button {
                stopRecording()
                store.reset(command)
            } label: {
                Image(systemName: "arrow.counterclockwise")
            }
            .buttonStyle(.borderless)
            .disabled(store.isDefault(command))
            .help(l.text("shortcuts.reset"))
            .accessibilityLabel(l.text("shortcuts.reset"))
        }
        .frame(minHeight: 32)
        .accessibilityElement(children: .contain)
    }

    private func handleKey(_ event: NSEvent) {
        guard let command = recording else { return }
        if event.keyCode == 53, ShortcutChord.normalized(event.modifierFlags).isEmpty {
            stopRecording()
            messageKey = nil
            pendingConflict = nil
            return
        }
        switch store.recordingResult(for: event, command: command) {
        case let .accepted(chord):
            if let owner = store.conflict(for: chord, excluding: command) {
                pendingConflict = PendingConflict(command: command, chord: chord, owner: owner)
                messageKey = nil
            } else {
                _ = store.assign(chord, to: command)
                pendingConflict = nil
                messageKey = nil
            }
            stopRecording()
        case let .rejected(key):
            messageKey = key
        case nil:
            break
        }
    }

    private func stopRecording() {
        recording = nil
        store.endRecording()
    }
}

/// Installs one window-local key monitor only while the shortcut pane exists.
/// The callback returns normally without modifiers being treated as a chord.
private struct ShortcutKeyMonitor: NSViewRepresentable {
    let isActive: Bool
    let onKeyDown: (NSEvent) -> Void

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSView {
        context.coordinator.install()
        return NSView(frame: .zero)
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        context.coordinator.isActive = isActive
        context.coordinator.onKeyDown = onKeyDown
    }

    static func dismantleNSView(_ nsView: NSView, coordinator: Coordinator) {
        coordinator.remove()
    }

    final class Coordinator {
        var isActive = false
        var onKeyDown: ((NSEvent) -> Void)?
        private var monitor: Any?

        func install() {
            guard monitor == nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                guard let self, isActive else { return event }
                onKeyDown?(event)
                return nil
            }
        }

        func remove() {
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
        }

        deinit {
            if let monitor { NSEvent.removeMonitor(monitor) }
        }
    }
}
