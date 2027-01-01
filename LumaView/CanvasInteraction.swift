import CoreGraphics
import Foundation

enum CanvasPreferenceKey {
    static let panDirection = "luma.canvasPanDirection"
    static let navigationAxis = "luma.trackpadNavigationAxis"
    static let mouseWheelNavigation = "luma.mouseWheelNavigationEnabled"
    static let mouseWheelSensitivity = "luma.mouseWheelSensitivity"
    static let mouseDragZoom = "luma.mouseDragZoomEnabled"
    static let mouseZoomButton = "luma.mouseZoomButton"
    static let canvasPaddingPercent = "luma.canvasPaddingPercent"
    static let windowContentWidth = "luma.unifiedWindowContentWidth"
    static let windowContentHeight = "luma.unifiedWindowContentHeight"
    static let imageTransitionStyle = "luma.imageTransitionStyle"
    static let showsHDR = "luma.showsHDR"
    static let defaultWindowContentWidth = 700
    static let defaultWindowContentHeight = 480
    static let defaultMouseWheelNavigationEnabled = true
    static let defaultMouseDragZoomEnabled = true
    static let minimumWindowContentWidth = 560
    static let minimumWindowContentHeight = 380
    static let maximumWindowContentDimension = 4_000
}

/// Maps vertical mouse travel to a smooth zoom change. The native canvas is
/// flipped, so dragging upward produces a negative value and enlarges the
/// image; dragging downward shrinks it. A fixed distance doubles or halves
/// the current zoom so the gesture feels equally controllable at every scale.
enum MouseDragZoomGeometry {
    static let activationDistance: CGFloat = 3
    static let pointsForZoomDoubling: CGFloat = 180
    private static let maximumExponent: CGFloat = 8

    static func zoom(startingAt zoom: CGFloat, verticalTravel: CGFloat) -> CGFloat {
        let startZoom = ImageViewportGeometry.clampedZoom(zoom)
        guard verticalTravel.isFinite else { return startZoom }
        let exponent = min(max(-verticalTravel / pointsForZoomDoubling, -maximumExponent), maximumExponent)
        return ImageViewportGeometry.clampedZoom(startZoom * pow(2, exponent))
    }
}

enum MouseZoomButton: String, CaseIterable, Identifiable, Sendable {
    case left
    case right

    var id: String { rawValue }

    var handButton: Self {
        self == .left ? .right : .left
    }
}

enum ImageLeftMouseDragIntent: Equatable {
    case dragZoom
    case handPan
    case moveWindow
}

/// Resolves the left button before the native canvas starts a gesture.
/// Dragging only becomes window movement when the pointer is outside the
/// displayed bitmap or button-drag zoom is disabled. Inside the image, the
/// person's existing zoom/hand button assignment remains authoritative.
enum ImageMouseDragPolicy {
    static func leftButtonIntent(
        isInsideImage: Bool,
        dragZoomEnabled: Bool,
        zoomButton: MouseZoomButton
    ) -> ImageLeftMouseDragIntent {
        guard dragZoomEnabled, isInsideImage else { return .moveWindow }
        return zoomButton == .left ? .dragZoom : .handPan
    }
}

enum MouseHandPanGeometry {
    static let activationDistance: CGFloat = 2

    /// Moves the viewport so the image follows the hand exactly like content
    /// dragged by a finger. The starting viewport prevents accumulated
    /// rounding or clamp wind-up during a long drag.
    static func state(
        startingAt state: ImageViewportState,
        pointerDelta: CGPoint,
        imageSize: CGSize,
        viewportSize: CGSize,
        rotation: QuarterTurn,
        canvasScale: CGFloat = 1
    ) -> ImageViewportState {
        let centerDelta = CanvasPanDirection.followFingers.centerDelta(
            forPhysicalFingerDelta: pointerDelta
        )
        return ImageViewportGeometry.pannedState(
            state,
            byScrollingDelta: centerDelta,
            imageSize: imageSize,
            viewportSize: viewportSize,
            rotation: rotation,
            canvasScale: canvasScale
        )
    }
}

/// Maps the wheel sensitivity slider to the distance needed for one image
/// step and the minimum interval between steps. The default level preserves
/// the original one-line, 80 ms behavior.
struct MouseWheelSensitivity: Equatable, Sendable {
    static let minimumLevel = 1.0
    static let maximumLevel = 10.0
    static let defaultLevel = 5.0
    static let `default` = MouseWheelSensitivity(level: defaultLevel)

    let level: Double

    init(level: Double) {
        self.level = level.isFinite
            ? min(max(level, Self.minimumLevel), Self.maximumLevel)
            : Self.defaultLevel
    }

    var triggerDistance: CGFloat {
        if level >= Self.defaultLevel {
            return max(0.5, 1 - CGFloat(level - Self.defaultLevel) * 0.1)
        }
        return 1 + CGFloat(Self.defaultLevel - level) * 0.25
    }

    var minimumTriggerInterval: TimeInterval {
        if level >= Self.defaultLevel {
            return 0.08 * pow(0.6, level - Self.defaultLevel)
        }
        return 0.08 * (1 + 0.6 * (Self.defaultLevel - level))
    }
}

enum CanvasPanDirection: String, CaseIterable, Identifiable, Sendable {
    case followFingers
    case reverse

    var id: String { rawValue }

    /// Converts physical finger travel into the normalized-center delta used
    /// by `pannedState`. Moving content with the fingers requires the viewport
    /// center to travel in the opposite image direction.
    func centerDelta(forPhysicalFingerDelta delta: CGPoint) -> CGPoint {
        let sign: CGFloat = self == .followFingers ? -1 : 1
        return CGPoint(x: delta.x * sign, y: delta.y * sign)
    }
}

enum TrackpadNavigationAxis: String, CaseIterable, Identifiable, Sendable {
    case vertical
    case horizontal

    var id: String { rawValue }
}

enum ImageTransitionStyle: String, CaseIterable, Identifiable, Sendable {
    case crossfade
    case none

    var id: String { rawValue }

    static let crossfadeDuration: TimeInterval = 0.15

    static func crossfadeProgress(after elapsed: TimeInterval) -> CGFloat {
        guard elapsed.isFinite else { return elapsed > 0 ? 1 : 0 }
        let linear = min(max(elapsed / crossfadeDuration, 0), 1)
        return CGFloat(1 - pow(1 - linear, 2))
    }
}

/// The part of the canvas presentation that pointer gestures manipulate.
///
/// `zoom == 1` fits the complete canvas to the viewport. The canvas can be
/// larger than the displayed image, leaving a configurable buffer around it.
/// `center` is the normalized point in the *displayed* (rotated) image that
/// appears at the center of the viewport. Keeping the center normalized makes
/// the viewport stable while the window or decoded frame changes size.
struct ImageViewportState: Equatable, Sendable {
    static let minimumZoom: CGFloat = 0.15
    static let maximumZoom: CGFloat = 12
    static let zoomRange = minimumZoom...maximumZoom
    static let centered = ImageViewportState(zoom: 1, center: CGPoint(x: 0.5, y: 0.5))

    var zoom: CGFloat
    var center: CGPoint
}

/// Pure viewport geometry shared by the AppKit canvas and its regression tests.
///
/// Viewport coordinates use a top-left origin, matching a flipped AppKit view.
/// Pointer anchoring keeps the image point below the cursor at the same
/// viewport location as the zoom changes. Axes that cannot scroll stay centered
/// and axes that can scroll are clamped so the image never exposes a blank gap.
enum ImageViewportGeometry {
    static let defaultCanvasPaddingPercent = 20.0

    static func clampedZoom(_ zoom: CGFloat) -> CGFloat {
        guard zoom.isFinite else { return 1 }
        return min(max(zoom, ImageViewportState.minimumZoom), ImageViewportState.maximumZoom)
    }

    /// Converts the customizable extra canvas percentage into a linear scale.
    /// 20% means a canvas whose width and height are each 1.2 times the image.
    static func canvasScale(forExtraPercent percent: Double) -> CGFloat {
        let value = percent.isFinite
            ? min(max(percent, 0), 100)
            : defaultCanvasPaddingPercent
        return 1 + CGFloat(value) / 100
    }

    static func clampedCanvasScale(_ scale: CGFloat) -> CGFloat {
        guard scale.isFinite else { return canvasScale(forExtraPercent: defaultCanvasPaddingPercent) }
        return min(max(scale, 1), 2)
    }

    static func layout(
        imageSize: CGSize,
        viewportSize: CGSize,
        rotation: QuarterTurn,
        zoom: CGFloat,
        canvasScale: CGFloat = 1
    ) -> ViewerGeometry.CanvasLayout? {
        ViewerGeometry.canvasLayout(
            imageSize: imageSize,
            viewportSize: viewportSize,
            rotation: rotation,
            zoom: clampedZoom(zoom),
            canvasScale: clampedCanvasScale(canvasScale)
        )
    }

    /// Returns the view rectangle occupied by the displayed, rotated image.
    static func imageRect(
        imageSize: CGSize,
        viewportSize: CGSize,
        rotation: QuarterTurn,
        state: ImageViewportState,
        canvasScale: CGFloat = 1
    ) -> CGRect? {
        guard let layout = layout(imageSize: imageSize, viewportSize: viewportSize,
                                  rotation: rotation, zoom: state.zoom,
                                  canvasScale: canvasScale) else { return nil }
        let displayed = layout.displayedImageSize
        let center = clampedCenter(state.center, displayedSize: displayed,
                                   viewportSize: viewportSize, canvasScale: canvasScale)
        return CGRect(
            x: viewportSize.width / 2 - center.x * displayed.width,
            y: viewportSize.height / 2 - center.y * displayed.height,
            width: displayed.width,
            height: displayed.height
        )
    }

    /// Converts a viewport point to normalized displayed-image coordinates.
    static func normalizedPoint(
        at viewportPoint: CGPoint,
        imageSize: CGSize,
        viewportSize: CGSize,
        rotation: QuarterTurn,
        state: ImageViewportState,
        canvasScale: CGFloat = 1
    ) -> CGPoint? {
        guard let layout = layout(imageSize: imageSize, viewportSize: viewportSize,
                                  rotation: rotation, zoom: state.zoom,
                                  canvasScale: canvasScale) else { return nil }
        let displayed = layout.displayedImageSize
        let center = clampedCenter(state.center, displayedSize: displayed,
                                   viewportSize: viewportSize, canvasScale: canvasScale)
        return CGPoint(
            x: center.x + (viewportPoint.x - viewportSize.width / 2) / displayed.width,
            y: center.y + (viewportPoint.y - viewportSize.height / 2) / displayed.height
        )
    }

    /// Converts normalized displayed-image coordinates back into viewport points.
    static func viewportPoint(
        for normalizedPoint: CGPoint,
        imageSize: CGSize,
        viewportSize: CGSize,
        rotation: QuarterTurn,
        state: ImageViewportState,
        canvasScale: CGFloat = 1
    ) -> CGPoint? {
        guard let layout = layout(imageSize: imageSize, viewportSize: viewportSize,
                                  rotation: rotation, zoom: state.zoom,
                                  canvasScale: canvasScale) else { return nil }
        let displayed = layout.displayedImageSize
        let center = clampedCenter(state.center, displayedSize: displayed,
                                   viewportSize: viewportSize, canvasScale: canvasScale)
        return CGPoint(
            x: viewportSize.width / 2 + (normalizedPoint.x - center.x) * displayed.width,
            y: viewportSize.height / 2 + (normalizedPoint.y - center.y) * displayed.height
        )
    }

    /// Applies a magnification change while keeping the image point below
    /// `anchor` stationary whenever the viewport bounds permit it.
    static func anchoredState(
        startingAt state: ImageViewportState,
        zoom newZoom: CGFloat,
        anchor: CGPoint,
        imageSize: CGSize,
        viewportSize: CGSize,
        rotation: QuarterTurn,
        canvasScale: CGFloat = 1
    ) -> ImageViewportState {
        let startZoom = clampedZoom(state.zoom)
        guard let startLayout = layout(imageSize: imageSize, viewportSize: viewportSize,
                                       rotation: rotation, zoom: startZoom,
                                       canvasScale: canvasScale) else {
            return ImageViewportState(zoom: clampedZoom(newZoom), center: CGPoint(x: 0.5, y: 0.5))
        }
        let startDisplayed = startLayout.displayedImageSize
        let startCenter = clampedCenter(state.center, displayedSize: startDisplayed,
                                        viewportSize: viewportSize, canvasScale: canvasScale)
        let viewportCenter = CGPoint(x: viewportSize.width / 2, y: viewportSize.height / 2)

        // The caller normally supplies a point on the image. Clamp the
        // normalized point as a defensive fallback for points in letterboxing.
        let u = CGPoint(
            x: min(max(startCenter.x + (anchor.x - viewportCenter.x) / startDisplayed.width, 0), 1),
            y: min(max(startCenter.y + (anchor.y - viewportCenter.y) / startDisplayed.height, 0), 1)
        )

        let targetZoom = clampedZoom(newZoom)
        guard let targetLayout = layout(imageSize: imageSize, viewportSize: viewportSize,
                                        rotation: rotation, zoom: targetZoom,
                                        canvasScale: canvasScale) else {
            return ImageViewportState(zoom: targetZoom, center: CGPoint(x: 0.5, y: 0.5))
        }
        let targetDisplayed = targetLayout.displayedImageSize
        let proposed = CGPoint(
            x: u.x - (anchor.x - viewportCenter.x) / targetDisplayed.width,
            y: u.y - (anchor.y - viewportCenter.y) / targetDisplayed.height
        )
        return ImageViewportState(
            zoom: targetZoom,
            center: clampedCenter(proposed, displayedSize: targetDisplayed,
                                  viewportSize: viewportSize, canvasScale: canvasScale)
        )
    }

    /// Moves the viewport center by a normalized delta. Positive values move
    /// toward larger image coordinates. The clamp permits panning to every
    /// edge of the configured canvas, including its surrounding buffer.
    static func pannedState(
        _ state: ImageViewportState,
        byScrollingDelta delta: CGPoint,
        imageSize: CGSize,
        viewportSize: CGSize,
        rotation: QuarterTurn,
        canvasScale: CGFloat = 1
    ) -> ImageViewportState {
        let zoom = clampedZoom(state.zoom)
        guard let layout = layout(imageSize: imageSize, viewportSize: viewportSize,
                                  rotation: rotation, zoom: zoom,
                                  canvasScale: canvasScale) else { return state }
        let displayed = layout.displayedImageSize
        guard displayed.width > 0, displayed.height > 0,
              delta.x.isFinite, delta.y.isFinite else { return state }
        let proposed = CGPoint(
            x: state.center.x + delta.x / displayed.width,
            y: state.center.y + delta.y / displayed.height
        )
        return ImageViewportState(
            zoom: zoom,
            center: clampedCenter(proposed, displayedSize: displayed,
                                  viewportSize: viewportSize, canvasScale: canvasScale)
        )
    }

    /// Keeps the viewport's existing center when an external control changes
    /// zoom, only reclamping it for the newly displayed image dimensions.
    static func state(
        preservingCenterOf state: ImageViewportState,
        zoom: CGFloat,
        imageSize: CGSize,
        viewportSize: CGSize,
        rotation: QuarterTurn,
        canvasScale: CGFloat = 1
    ) -> ImageViewportState {
        let zoom = clampedZoom(zoom)
        guard let layout = layout(imageSize: imageSize, viewportSize: viewportSize,
                                  rotation: rotation, zoom: zoom,
                                  canvasScale: canvasScale) else {
            return ImageViewportState(zoom: zoom, center: CGPoint(x: 0.5, y: 0.5))
        }
        return ImageViewportState(
            zoom: zoom,
            center: clampedCenter(state.center, displayedSize: layout.displayedImageSize,
                                  viewportSize: viewportSize, canvasScale: canvasScale)
        )
    }

    static func clampedCenter(
        _ center: CGPoint,
        displayedSize: CGSize,
        viewportSize: CGSize,
        canvasScale: CGFloat = 1
    ) -> CGPoint {
        guard center.x.isFinite, center.y.isFinite,
              displayedSize.width > 0, displayedSize.height > 0,
              viewportSize.width > 0, viewportSize.height > 0 else {
            return CGPoint(x: 0.5, y: 0.5)
        }
        let canvasFactor = clampedCanvasScale(canvasScale)
        func clampAxis(_ value: CGFloat, image: CGFloat, viewport: CGFloat) -> CGFloat {
            let canvas = image * canvasFactor
            guard canvas > viewport else { return 0.5 }
            let margin = (canvas - viewport) / (2 * image)
            return min(max(value, 0.5 - margin), 0.5 + margin)
        }
        return CGPoint(
            x: clampAxis(center.x, image: displayedSize.width, viewport: viewportSize.width),
            y: clampAxis(center.y, image: displayedSize.height, viewport: viewportSize.height)
        )
    }
}

/// Recognizes one deliberate two-finger swipe on a preferred axis. Samples use
/// physical finger deltas: a negative primary delta (left or up) advances to
/// the next image. It is independent of event delivery so phases, diagonals,
/// momentum and thresholds can be tested without a trackpad.
struct TrackpadNavigationRecognizer: Sendable {
    enum Direction: Equatable, Sendable {
        case previous
        case next
    }

    enum Phase: Equatable, Sendable {
        case began
        case changed
        case ended
        case cancelled
        case momentum
        case none
    }

    struct Sample: Equatable, Sendable {
        var deltaX: CGFloat
        var deltaY: CGFloat
        var phase: Phase
        var hasPreciseDeltas: Bool
    }

    private enum Axis {
        case primary
        case secondary
    }

    // Tuned for a responsive two-finger flick without turning incidental
    // diagonal motion into navigation. The committed distance is measured in
    // trackpad points; momentum is still ignored so one flick switches once.
    static let axisLockDistance: CGFloat = 6
    static let navigationDistance: CGFloat = 30
    static let primaryAxisBias: CGFloat = 1.25

    private var preferredAxis: TrackpadNavigationAxis = .horizontal
    private var tracking = false
    private var didTrigger = false
    private var axis: Axis?
    private var accumulated = CGPoint.zero

    mutating func reset() {
        tracking = false
        didTrigger = false
        axis = nil
        accumulated = .zero
    }

    mutating func setPreferredAxis(_ axis: TrackpadNavigationAxis) {
        guard preferredAxis != axis else { return }
        preferredAxis = axis
        reset()
    }

    /// Suppresses the remainder of an in-flight gesture without allowing the
    /// next `.changed` event to begin a second recognition cycle. Used when
    /// the document changes while the fingers that caused the switch are still
    /// on the trackpad. The next `.began` (or `.ended`) restores a clean state.
    mutating func interruptUntilNextGesture() {
        tracking = true
        didTrigger = true
        axis = nil
        accumulated = .zero
    }

    mutating func consume(_ sample: Sample) -> Direction? {
        guard sample.hasPreciseDeltas else { return nil }
        switch sample.phase {
        case .cancelled:
            reset()
            return nil
        case .momentum, .none:
            return nil
        case .began:
            reset()
            tracking = true
        case .changed:
            // A mid-gesture `.changed` can belong to fingers that started on a
            // previous document or native view. Only an observed `.began`
            // starts recognition; this also prevents a recreated canvas from
            // switching a second image from residual movement.
            guard tracking else { return nil }
        case .ended:
            guard tracking else { return nil }
        }

        let physicalPrimary = preferredAxis == .horizontal ? sample.deltaX : sample.deltaY
        let physicalSecondary = preferredAxis == .horizontal ? sample.deltaY : sample.deltaX
        let primary = physicalPrimary.isFinite ? -physicalPrimary : 0
        let secondary = physicalSecondary.isFinite ? physicalSecondary : 0
        accumulated.x += primary
        accumulated.y += secondary

        if !didTrigger, axis == nil {
            let primaryTravel = abs(accumulated.x)
            let secondaryTravel = abs(accumulated.y)
            guard primaryTravel + secondaryTravel >= Self.axisLockDistance else {
                if sample.phase == .ended { reset() }
                return nil
            }
            axis = primaryTravel >= secondaryTravel * Self.primaryAxisBias ? .primary : .secondary
        }

        var direction: Direction?
        if !didTrigger, axis == .primary, abs(accumulated.x) >= Self.navigationDistance {
            didTrigger = true
            direction = accumulated.x > 0 ? .next : .previous
        }

        if sample.phase == .ended {
            reset()
        }
        return direction
    }
}

/// Converts ordinary mouse-wheel events into deliberate previous/next steps.
/// The canvas supplies a physical vertical delta normalized so that positive
/// values mean downward wheel travel. Configurable distance and timing prevent
/// one wheel detent reported as several events from skipping multiple images.
struct MouseWheelNavigationRecognizer: Sendable {
    typealias Direction = TrackpadNavigationRecognizer.Direction

    private var sensitivity = MouseWheelSensitivity.default
    private var accumulated: CGFloat = 0
    private var lastTriggerTime: TimeInterval?

    mutating func setSensitivity(level: Double) {
        let next = MouseWheelSensitivity(level: level)
        guard next != sensitivity else { return }
        sensitivity = next
        reset()
    }

    mutating func reset() {
        accumulated = 0
        lastTriggerTime = nil
    }

    mutating func consume(verticalDelta deltaY: CGFloat, timestamp: TimeInterval) -> Direction? {
        guard deltaY.isFinite, timestamp.isFinite else {
            reset()
            return nil
        }
        if let lastTriggerTime {
            if timestamp < lastTriggerTime {
                reset()
            } else if timestamp - lastTriggerTime < sensitivity.minimumTriggerInterval {
                return nil
            }
        }
        guard deltaY != 0 else { return nil }

        // Reversing before a step commits starts a fresh measurement instead
        // of allowing leftover travel to cancel the new direction.
        if accumulated != 0, accumulated.sign != deltaY.sign {
            accumulated = 0
        }
        accumulated += deltaY
        guard abs(accumulated) >= sensitivity.triggerDistance else { return nil }

        let direction: Direction = accumulated > 0 ? .next : .previous
        accumulated = 0
        lastTriggerTime = timestamp
        return direction
    }
}
