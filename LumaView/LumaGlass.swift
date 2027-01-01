import AppKit
import SwiftUI

/// The two roles Liquid Glass is allowed to express in LumaView. Content
/// surfaces (the image canvas and settings forms) deliberately have no role.
enum LumaGlassRole {
    /// The surface supplies material only. Controls inside it provide their own
    /// interaction feedback, and non-control areas do not react to the pointer.
    case standard
    /// The glass surface itself is an interactive control.
    case interactive
}

/// Native hit-test target for otherwise empty document-window chrome. Placed
/// behind glass content so buttons and other controls continue to win normally;
/// if an event reaches this transparent view, left-drag moves its owning window.
struct LumaWindowDragRegion: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        DragView()
    }

    func updateNSView(_ nsView: NSView, context: Context) {}

    private final class DragView: NSView {
        override func mouseDown(with event: NSEvent) {
            guard event.buttonNumber == 0,
                  let documentWindow = window as? LumaDocumentWindow,
                  documentWindow.attachedSheet == nil,
                  !documentWindow.styleMask.contains(.fullScreen) else {
                super.mouseDown(with: event)
                return
            }
            documentWindow.performDrag(with: event)
        }
    }
}

/// One compatibility boundary for custom chrome that floats over content.
///
/// macOS 26 renders `content` with the system material. Older systems use the
/// supplied legacy appearance, so they keep their established contrast and
/// layout instead of receiving an imitation of Liquid Glass.
struct LumaGlassSurface<Content: View, Shape: InsettableShape, Legacy: View>: View {
    let role: LumaGlassRole
    let shape: Shape
    let tint: Color?
    let content: Content
    let legacy: (Content) -> Legacy

    init(
        role: LumaGlassRole,
        shape: Shape,
        tint: Color? = nil,
        @ViewBuilder content: () -> Content,
        @ViewBuilder legacy: @escaping (Content) -> Legacy
    ) {
        self.role = role
        self.shape = shape
        self.tint = tint
        self.content = content()
        self.legacy = legacy
    }

    var body: some View {
#if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            content.glassEffect(effect, in: shape)
        } else {
            legacy(content)
        }
#else
        legacy(content)
#endif
    }

#if compiler(>=6.2)
    @available(macOS 26.0, *)
    private var effect: Glass {
        var effect = Glass.regular
        if role == .interactive {
            effect = effect.interactive()
        }
        if let tint {
            effect = effect.tint(tint)
        }
        return effect
    }
#endif
}

/// Gives adjacent overlays to the system so it can coordinate their glass,
/// instead of stacking independently blurred shadows. On older systems this is
/// transparent to layout and presentation.
struct LumaGlassGroup<Content: View>: View {
    let spacing: CGFloat
    let content: Content

    init(spacing: CGFloat = 8, @ViewBuilder content: () -> Content) {
        self.spacing = spacing
        self.content = content()
    }

    var body: some View {
#if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            GlassEffectContainer(spacing: spacing) {
                content
            }
        } else {
            content
        }
#else
        content
#endif
    }
}

/// A full-window native glass surface. On macOS 26 it is placed behind every
/// SwiftUI root (document, Settings, About and sheets); older systems receive
/// an empty view and keep painting their established opaque background.
struct LumaWindowGlassBackdrop: View {
    let legacyColor: Color

    var body: some View {
#if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            // The actual glass view belongs to the AppKit window frame so it
            // also covers the titlebar and unified toolbar. Painting another
            // glass view here would stack two independently blurred surfaces.
            Color.clear
                .ignoresSafeArea()
        } else {
            legacyColor.ignoresSafeArea()
        }
#else
        legacyColor.ignoresSafeArea()
#endif
    }
}

/// Clears the AppKit backing of a macOS 26 window so `NSGlassEffectView` can
/// sample the desktop and windows behind it. Legacy windows stay opaque.
struct LumaWindowGlassConfigurator: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        LumaWindowGlassConfigurationView()
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        (nsView as? LumaWindowGlassConfigurationView)?.configureWindow()
    }
}

private final class LumaWindowGlassConfigurationView: NSView {
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        configureWindow()
    }

    func configureWindow() {
#if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            guard let window, let contentView = window.contentView,
                  let windowFrame = contentView.superview else { return }
            window.isOpaque = false
            window.backgroundColor = .clear

            let identifier = NSUserInterfaceItemIdentifier("com.lumaview.window-glass-backdrop")
            guard !windowFrame.subviews.contains(where: { $0.identifier == identifier }) else { return }

            // NSGlassEffectView must be below every content and titlebar view.
            // Its frame matches the complete window rather than only the
            // SwiftUI safe area, which keeps the top controls on glass too.
            let glass = NSGlassEffectView(frame: windowFrame.bounds)
            glass.identifier = identifier
            glass.style = .regular
            glass.cornerRadius = 0
            glass.autoresizingMask = [.width, .height]
            windowFrame.addSubview(glass, positioned: .below, relativeTo: contentView)
        }
#endif
    }
}

private struct LumaWindowGlassChrome: ViewModifier {
    let legacyColor: Color

    func body(content: Content) -> some View {
        content
            .background {
                LumaWindowGlassBackdrop(legacyColor: legacyColor)
            }
            .background {
                LumaWindowGlassConfigurator()
                    .frame(width: 0, height: 0)
            }
    }
}

/// A control surface that should become transparent over the window glass on
/// macOS 26, while preserving its old opaque fill on earlier systems.
struct LumaLegacyOnlyBackground: View {
    let color: Color

    var body: some View {
#if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            Color.clear
        } else {
            color
        }
#else
        color
#endif
    }
}

extension View {
    func lumaGlassWindowBackground(legacyColor: Color) -> some View {
        modifier(LumaWindowGlassChrome(legacyColor: legacyColor))
    }
}
