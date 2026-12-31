import CoreGraphics
import Foundation

/// Lightweight checks for the pure trackpad-canvas math. This target compiles
/// with Command Line Tools alone, so viewport behavior can be verified on a
/// development Mac before a hosted Xcode runner builds the application.
@main
struct CanvasInteractionHarness {
    static func main() throws {
        try checkAnchoredZoom()
        try checkBoundsAndResize()
        try checkCanvasPadding()
        try checkRecognizer()
        try checkMouseControls()
        print("Canvas interaction checks passed.")
    }

    private static func checkAnchoredZoom() throws {
        let image = CGSize(width: 1_600, height: 1_200)
        let viewports = [CGSize(width: 800, height: 600), CGSize(width: 1_100, height: 700)]
        let anchors = [
            CGPoint(x: 0.2, y: 0.25),
            CGPoint(x: 0.5, y: 0.5),
            CGPoint(x: 0.78, y: 0.72)
        ]
        for viewport in viewports {
            for rotation in QuarterTurn.allCases {
                // Start enlarged so the anchors describe points on an image
                // already able to move along every displayed axis. Letterboxed
                // axes are centered until the zoomed image can fill them.
                let fit = ImageViewportGeometry.state(
                    preservingCenterOf: .centered, zoom: 2,
                    imageSize: image, viewportSize: viewport, rotation: rotation
                )
                let frame = try requireUnwrap(ImageViewportGeometry.imageRect(
                    imageSize: image, viewportSize: viewport, rotation: rotation, state: fit
                ), "fit frame")
                for relativeAnchor in anchors {
                    let pointer = CGPoint(
                        x: frame.minX + frame.width * relativeAnchor.x,
                        y: frame.minY + frame.height * relativeAnchor.y
                    )
                    let normalized = try requireUnwrap(ImageViewportGeometry.normalizedPoint(
                        at: pointer, imageSize: image, viewportSize: viewport,
                        rotation: rotation, state: fit
                    ), "normalized point")
                    var state = fit
                    for target in [CGFloat(3), 4.5] {
                        state = ImageViewportGeometry.anchoredState(
                            startingAt: state, zoom: target, anchor: pointer,
                            imageSize: image, viewportSize: viewport, rotation: rotation
                        )
                        try requireClose(state.zoom, target, "zoom target")
                        let projected = try requireUnwrap(ImageViewportGeometry.viewportPoint(
                            for: normalized, imageSize: image, viewportSize: viewport,
                            rotation: rotation, state: state
                        ), "projected point")
                        let displayed = try requireUnwrap(ImageViewportGeometry.layout(
                            imageSize: image, viewportSize: viewport, rotation: rotation, zoom: target
                        ), "target layout").displayedImageSize
                        // An axis that is still smaller than the viewport is
                        // deliberately centered instead of being offset.
                        if displayed.width > viewport.width {
                            try requireClose(projected.x, pointer.x, "anchored x at zoom \(target), \(rotation)")
                        }
                        if displayed.height > viewport.height {
                            try requireClose(projected.y, pointer.y, "anchored y at zoom \(target), \(rotation)")
                        }
                    }
                    for target in [CGFloat(2), 1.5] {
                        state = ImageViewportGeometry.anchoredState(
                            startingAt: state, zoom: target, anchor: pointer,
                            imageSize: image, viewportSize: viewport, rotation: rotation
                        )
                        try requireClose(state.zoom, target, "zoom-out target")
                        let projected = try requireUnwrap(ImageViewportGeometry.viewportPoint(
                            for: normalized, imageSize: image, viewportSize: viewport,
                            rotation: rotation, state: state
                        ), "projected zoom-out point")
                        let displayed = try requireUnwrap(ImageViewportGeometry.layout(
                            imageSize: image, viewportSize: viewport, rotation: rotation, zoom: target
                        ), "zoom-out layout").displayedImageSize
                        if displayed.width > viewport.width {
                            try requireClose(projected.x, pointer.x, "zoom-out anchored x, \(rotation)")
                        }
                        if displayed.height > viewport.height {
                            try requireClose(projected.y, pointer.y, "zoom-out anchored y, \(rotation)")
                        }
                    }
                }
            }
        }
    }

    private static func checkBoundsAndResize() throws {
        let image = CGSize(width: 1_600, height: 1_200)
        let viewport = CGSize(width: 800, height: 600)
        let zoomed = ImageViewportState(zoom: 2, center: CGPoint(x: 0.5, y: 0.5))

        let upperLeft = ImageViewportGeometry.anchoredState(
            startingAt: zoomed, zoom: 8, anchor: .zero,
            imageSize: image, viewportSize: viewport, rotation: .zero
        )
        let upperLeftRect = try requireUnwrap(ImageViewportGeometry.imageRect(
            imageSize: image, viewportSize: viewport, rotation: .zero, state: upperLeft
        ), "upper-left rect")
        try require(upperLeftRect.minX <= 0 && upperLeftRect.maxX >= viewport.width,
                    "upper-left anchor exposed a horizontal gap")
        try require(upperLeftRect.minY <= 0 && upperLeftRect.maxY >= viewport.height,
                    "upper-left anchor exposed a vertical gap")
        let upperLeftPoint = try requireUnwrap(ImageViewportGeometry.viewportPoint(
            for: CGPoint(x: 0.25, y: 0.25), imageSize: image, viewportSize: viewport,
            rotation: .zero, state: upperLeft
        ), "upper-left projection")
        try requireClose(upperLeftPoint.x, 0, "upper-left anchored x")
        try requireClose(upperLeftPoint.y, 0, "upper-left anchored y")

        let lowerRight = ImageViewportGeometry.anchoredState(
            startingAt: zoomed, zoom: 8, anchor: CGPoint(x: viewport.width, y: viewport.height),
            imageSize: image, viewportSize: viewport, rotation: .zero
        )
        let lowerRightRect = try requireUnwrap(ImageViewportGeometry.imageRect(
            imageSize: image, viewportSize: viewport, rotation: .zero, state: lowerRight
        ), "lower-right rect")
        try require(lowerRightRect.minX <= 0 && lowerRightRect.maxX >= viewport.width,
                    "lower-right anchor exposed a horizontal gap")
        try require(lowerRightRect.minY <= 0 && lowerRightRect.maxY >= viewport.height,
                    "lower-right anchor exposed a vertical gap")
        let lowerRightPoint = try requireUnwrap(ImageViewportGeometry.viewportPoint(
            for: CGPoint(x: 0.75, y: 0.75), imageSize: image, viewportSize: viewport,
            rotation: .zero, state: lowerRight
        ), "lower-right projection")
        try requireClose(lowerRightPoint.x, viewport.width, "lower-right anchored x")
        try requireClose(lowerRightPoint.y, viewport.height, "lower-right anchored y")

        let shrunk = ImageViewportGeometry.anchoredState(
            startingAt: zoomed, zoom: 0.5, anchor: CGPoint(x: 20, y: 20),
            imageSize: image, viewportSize: viewport, rotation: .zero
        )
        try requireClose(shrunk.center.x, 0.5, "shrunk x centered")
        try requireClose(shrunk.center.y, 0.5, "shrunk y centered")

        let panned = ImageViewportGeometry.pannedState(
            zoomed, byScrollingDelta: CGPoint(x: 100_000, y: -100_000),
            imageSize: image, viewportSize: viewport, rotation: .zero
        )
        let pannedRect = try requireUnwrap(ImageViewportGeometry.imageRect(
            imageSize: image, viewportSize: viewport, rotation: .zero, state: panned
        ), "panned rect")
        try requireClose(pannedRect.maxX, viewport.width, "pan right boundary")
        try requireClose(pannedRect.minY, 0, "pan top boundary")

        let resized = ImageViewportGeometry.state(
            preservingCenterOf: ImageViewportState(zoom: 2, center: CGPoint(x: 0.25, y: 0.75)),
            zoom: 2, imageSize: image, viewportSize: CGSize(width: 1_200, height: 900), rotation: .zero
        )
        try requireClose(resized.center.x, 0.25, "resize center x")
        try requireClose(resized.center.y, 0.75, "resize center y")

        try requireClose(ImageViewportGeometry.clampedZoom(-10), 0.15, "minimum zoom")
        try requireClose(ImageViewportGeometry.clampedZoom(100), 12, "maximum zoom")
        try requireClose(ImageViewportGeometry.clampedZoom(.nan), 1, "invalid zoom")
    }

    private static func checkRecognizer() throws {
        func sample(_ dx: CGFloat, _ dy: CGFloat,
                    _ phase: TrackpadNavigationRecognizer.Phase,
                    precise: Bool = true) -> TrackpadNavigationRecognizer.Sample {
            .init(deltaX: dx, deltaY: dy, phase: phase, hasPreciseDeltas: precise)
        }

        var recognizer = TrackpadNavigationRecognizer()
        try require(recognizer.consume(sample(0, 0, .began)) == nil, "begin must not switch")
        try require(recognizer.consume(sample(-18, -2, .changed)) == nil, "short horizontal move switched")
        try require(recognizer.consume(sample(-16, -1, .changed)) == .next, "leftward swipe did not advance")
        recognizer.interruptUntilNextGesture()
        try require(recognizer.consume(sample(-120, -2, .changed)) == nil, "one gesture switched twice")
        try require(recognizer.consume(sample(-80, 0, .momentum)) == nil, "momentum switched")
        try require(recognizer.consume(sample(0, 0, .ended)) == nil, "end switched")

        try require(recognizer.consume(sample(0, 0, .began)) == nil, "second begin")
        try require(recognizer.consume(sample(31, 1, .changed)) == .previous, "rightward swipe did not go back")
        try require(recognizer.consume(sample(150, 0, .changed)) == nil, "reverse gesture repeated")
        try require(recognizer.consume(sample(0, 0, .ended)) == nil, "reverse end")

        try require(recognizer.consume(sample(0, 0, .began)) == nil, "short begin")
        try require(recognizer.consume(sample(18, 0, .changed)) == nil, "short move")
        try require(recognizer.consume(sample(10, 0, .ended)) == nil, "short end switched")

        try require(recognizer.consume(sample(0, 0, .began)) == nil, "vertical begin")
        try require(recognizer.consume(sample(2, 18, .changed)) == nil, "vertical opening")
        try require(recognizer.consume(sample(200, 4, .changed)) == nil, "vertical gesture changed axis")
        try require(recognizer.consume(sample(0, 0, .ended)) == nil, "vertical end")

        try require(recognizer.consume(sample(0, 0, .began)) == nil, "diagonal begin")
        try require(recognizer.consume(sample(18, 16, .changed)) == nil, "diagonal opening")
        try require(recognizer.consume(sample(100, 0, .changed)) == nil, "diagonal changed axis")
        try require(recognizer.consume(sample(0, 0, .ended)) == nil, "diagonal end")

        try require(recognizer.consume(sample(0, 0, .began, precise: false)) == nil, "wheel begin")
        try require(recognizer.consume(sample(100, 0, .changed, precise: false)) == nil, "wheel switched")

        try require(recognizer.consume(sample(0, 0, .began)) == nil, "cancel begin")
        try require(recognizer.consume(sample(20, 0, .changed)) == nil, "cancel setup")
        try require(recognizer.consume(sample(0, 0, .cancelled)) == nil, "cancel switched")
        try require(recognizer.consume(sample(200, 0, .momentum)) == nil, "cancel momentum switched")

        recognizer.setPreferredAxis(.vertical)
        try require(recognizer.consume(sample(0, 0, .began)) == nil, "vertical begin")
        try require(recognizer.consume(sample(-2, -18, .changed)) == nil, "short upward swipe switched")
        try require(recognizer.consume(sample(-2, -14, .changed)) == .next, "upward swipe did not advance")
        try require(recognizer.consume(sample(0, 0, .ended)) == nil, "vertical end")
        try require(recognizer.consume(sample(0, 0, .began)) == nil, "downward begin")
        try require(recognizer.consume(sample(1, 31, .changed)) == .previous, "downward swipe did not go back")
        try require(recognizer.consume(sample(0, 0, .ended)) == nil, "downward end")
        try require(recognizer.consume(sample(0, 0, .began)) == nil, "horizontal while vertical")
        try require(recognizer.consume(sample(-200, 1, .changed)) == nil, "horizontal swipe crossed selected vertical axis")
        try require(recognizer.consume(sample(0, 0, .ended)) == nil, "horizontal ignored end")
    }

    private static func checkCanvasPadding() throws {
        let image = CGSize(width: 1_600, height: 1_200)
        let viewport = CGSize(width: 800, height: 600)
        let scale = ImageViewportGeometry.canvasScale(forExtraPercent: 20)
        try requireClose(scale, 1.2, "20 percent canvas scale")
        let fit = try requireUnwrap(ImageViewportGeometry.layout(
            imageSize: image, viewportSize: viewport, rotation: .zero,
            zoom: 1, canvasScale: scale
        ), "padded fit layout")
        try requireClose(fit.displayedImageSize.width, 800 / 1.2, "padded fit width")
        try requireClose(fit.displayedImageSize.height, 600 / 1.2, "padded fit height")
        try requireClose(fit.canvasSize.width, fit.displayedImageSize.width * 1.2, "canvas width ratio")
        try requireClose(fit.canvasSize.height, fit.displayedImageSize.height * 1.2, "canvas height ratio")

        let zoomed = ImageViewportState(zoom: 2, center: CGPoint(x: 0.5, y: 0.5))
        let layout = try requireUnwrap(ImageViewportGeometry.layout(
            imageSize: image, viewportSize: viewport, rotation: .zero,
            zoom: zoomed.zoom, canvasScale: scale
        ), "padded zoom layout")
        try requireClose(layout.canvasSize.width, layout.displayedImageSize.width * 1.2, "zoomed canvas width ratio")
        try requireClose(layout.canvasSize.height, layout.displayedImageSize.height * 1.2, "zoomed canvas height ratio")
        let panned = ImageViewportGeometry.pannedState(
            zoomed, byScrollingDelta: CGPoint(x: 100_000, y: -100_000),
            imageSize: image, viewportSize: viewport, rotation: .zero, canvasScale: scale
        )
        try requireClose(panned.center.x, 0.8, "canvas right pan limit")
        try requireClose(panned.center.y, 0.2, "canvas top pan limit")
        let rect = try requireUnwrap(ImageViewportGeometry.imageRect(
            imageSize: image, viewportSize: viewport, rotation: .zero,
            state: panned, canvasScale: scale
        ), "padded panned rect")
        try requireClose(viewport.width - rect.maxX, rect.width * 0.1, "right canvas buffer")
        try requireClose(rect.minY, rect.height * 0.1, "top canvas buffer")

        let pointer = CGPoint(x: 300, y: 200)
        let normalized = try requireUnwrap(ImageViewportGeometry.normalizedPoint(
            at: pointer, imageSize: image, viewportSize: viewport, rotation: .zero,
            state: zoomed, canvasScale: scale
        ), "padded normalized pointer")
        let anchored = ImageViewportGeometry.anchoredState(
            startingAt: zoomed, zoom: 3, anchor: pointer,
            imageSize: image, viewportSize: viewport, rotation: .zero, canvasScale: scale
        )
        let projected = try requireUnwrap(ImageViewportGeometry.viewportPoint(
            for: normalized, imageSize: image, viewportSize: viewport, rotation: .zero,
            state: anchored, canvasScale: scale
        ), "padded anchored pointer")
        try requireClose(projected.x, pointer.x, "padded anchored x")
        try requireClose(projected.y, pointer.y, "padded anchored y")

        let fingers = CGPoint(x: -10, y: -20)
        let follow = CanvasPanDirection.followFingers.centerDelta(forPhysicalFingerDelta: fingers)
        try requireClose(follow.x, 10, "follow-fingers center x")
        try requireClose(follow.y, 20, "follow-fingers center y")
        let reversed = CanvasPanDirection.reverse.centerDelta(forPhysicalFingerDelta: fingers)
        try requireClose(reversed.x, -10, "reversed center x")
        try requireClose(reversed.y, -20, "reversed center y")
    }

    private static func checkMouseControls() throws {
        var wheel = MouseWheelNavigationRecognizer()
        try require(wheel.consume(verticalDelta: 0.4, timestamp: 10) == nil, "partial wheel step triggered")
        try require(wheel.consume(verticalDelta: 0.6, timestamp: 10.01) == .next, "downward wheel did not advance")
        try require(wheel.consume(verticalDelta: 2, timestamp: 10.02) == nil, "wheel burst skipped an image")
        try require(wheel.consume(verticalDelta: -1, timestamp: 10.09) == .previous, "upward wheel did not go back")

        let lowSensitivity = MouseWheelSensitivity(level: 1)
        let standardSensitivity = MouseWheelSensitivity.default
        let highSensitivity = MouseWheelSensitivity(level: 10)
        try require(lowSensitivity.triggerDistance > standardSensitivity.triggerDistance,
                    "low sensitivity did not require more travel")
        try require(highSensitivity.triggerDistance < standardSensitivity.triggerDistance,
                    "high sensitivity did not reduce travel")
        try require(lowSensitivity.minimumTriggerInterval > standardSensitivity.minimumTriggerInterval,
                    "low sensitivity did not slow repeats")
        try require(highSensitivity.minimumTriggerInterval < standardSensitivity.minimumTriggerInterval,
                    "high sensitivity did not speed repeats")

        var lowWheel = MouseWheelNavigationRecognizer()
        lowWheel.setSensitivity(level: 1)
        try require(lowWheel.consume(verticalDelta: 1, timestamp: 100) == nil,
                    "low sensitivity triggered on one line")
        try require(lowWheel.consume(verticalDelta: 1, timestamp: 100.01) == .next,
                    "low sensitivity did not trigger after two lines")
        try require(lowWheel.consume(verticalDelta: 1, timestamp: 100.10) == nil,
                    "low sensitivity ignored its longer interval")

        var highWheel = MouseWheelNavigationRecognizer()
        highWheel.setSensitivity(level: 10)
        try require(highWheel.consume(verticalDelta: 0.5, timestamp: 200) == .next,
                    "high sensitivity did not accept a small step")
        try require(highWheel.consume(verticalDelta: -0.5, timestamp: 200.01) == .previous,
                    "high sensitivity did not accept a rapid reverse")

        var reversal = MouseWheelNavigationRecognizer()
        try require(reversal.consume(verticalDelta: 0.6, timestamp: 20) == nil, "reversal setup advanced")
        try require(reversal.consume(verticalDelta: -0.8, timestamp: 20.01) == nil, "reversal did not reset")
        try require(reversal.consume(verticalDelta: 0.4, timestamp: 20.02) == nil, "second reversal triggered")
        try require(reversal.consume(verticalDelta: 0.6, timestamp: 20.03) == .next, "fresh direction did not advance")

        try requireClose(MouseDragZoomGeometry.zoom(startingAt: 1, verticalTravel: -180),
                         2, "upward drag zoom")
        try requireClose(MouseDragZoomGeometry.zoom(startingAt: 1, verticalTravel: 180),
                         0.5, "downward drag zoom")
        try require(MouseDragZoomGeometry.zoom(startingAt: 1, verticalTravel: -40) > 1,
                    "upward drag did not enlarge")
        try require(MouseDragZoomGeometry.zoom(startingAt: 1, verticalTravel: 40) < 1,
                    "downward drag did not shrink")
        try requireClose(MouseDragZoomGeometry.zoom(startingAt: 12, verticalTravel: -100_000),
                         ImageViewportState.maximumZoom, "drag maximum zoom")
        try requireClose(MouseDragZoomGeometry.zoom(startingAt: 0.15, verticalTravel: 100_000),
                         ImageViewportState.minimumZoom, "drag minimum zoom")
        try requireClose(MouseDragZoomGeometry.zoom(startingAt: 2, verticalTravel: .nan),
                         2, "invalid drag travel")

        try require(MouseZoomButton.left.handButton == .right, "left zoom did not assign right hand")
        try require(MouseZoomButton.right.handButton == .left, "right zoom did not assign left hand")
        let image = CGSize(width: 1_600, height: 1_200)
        let viewport = CGSize(width: 800, height: 600)
        let start = ImageViewportState(zoom: 2, center: CGPoint(x: 0.5, y: 0.5))
        let startRect = try requireUnwrap(ImageViewportGeometry.imageRect(
            imageSize: image, viewportSize: viewport, rotation: .zero, state: start
        ), "hand start rect")
        let moved = MouseHandPanGeometry.state(
            startingAt: start,
            pointerDelta: CGPoint(x: 40, y: 20),
            imageSize: image,
            viewportSize: viewport,
            rotation: .zero
        )
        let movedRect = try requireUnwrap(ImageViewportGeometry.imageRect(
            imageSize: image, viewportSize: viewport, rotation: .zero, state: moved
        ), "hand moved rect")
        try requireClose(movedRect.minX - startRect.minX, 40, "hand pan x follows pointer")
        try requireClose(movedRect.minY - startRect.minY, 20, "hand pan y follows pointer")
    }

    private static func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
        guard condition() else { throw HarnessError.failed(message) }
    }

    private static func requireUnwrap<T>(_ value: T?, _ message: String) throws -> T {
        guard let value else { throw HarnessError.failed("missing \(message)") }
        return value
    }

    private static func requireClose(_ actual: CGFloat, _ expected: CGFloat,
                                     _ message: String, accuracy: CGFloat = 0.000_01) throws {
        guard actual.isFinite, abs(actual - expected) <= accuracy else {
            throw HarnessError.failed("\(message): expected \(expected), got \(actual)")
        }
    }
}

private enum HarnessError: Error, CustomStringConvertible {
    case failed(String)

    var description: String {
        switch self {
        case .failed(let message): return message
        }
    }
}
