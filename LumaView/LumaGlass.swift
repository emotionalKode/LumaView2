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
