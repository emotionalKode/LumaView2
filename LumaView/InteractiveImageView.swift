import AppKit
import SwiftUI

/// Bridges the native gesture canvas into SwiftUI. Rendering, decoding and
/// overlays stay in the existing pipeline; this view owns only presentation
/// and pointer/gesture input for the image currently on screen.
struct InteractiveImageView: NSViewRepresentable {
    let image: NSImage
    var hdrPhoto: HDRPhotoPresentation?
    var onHDRDisplayOutcome: (HDRDisplayOutcome) -> Void = { _ in }
    let rotation: QuarterTurn
    let committedZoom: CGFloat
    let documentURL: URL?
    let animatesTransitions: Bool
    let panDirection: CanvasPanDirection
    let navigationAxis: TrackpadNavigationAxis
    let mouseWheelNavigationEnabled: Bool
    let mouseWheelSensitivity: Double
    let mouseDragZoomEnabled: Bool
    let mouseZoomButton: MouseZoomButton
    let canvasScale: CGFloat
    let onZoomCommit: (CGFloat) -> Void
    let onPrevious: () -> Void
    let onNext: () -> Void
    let onFit: () -> Void
    var onZoomPreview: (CGFloat?) -> Void = { _ in }

    func makeNSView(context: Context) -> TrackpadImageView {
        let view = TrackpadImageView()
        view.apply(
            image: image,
            hdrPhoto: hdrPhoto,
            rotation: rotation,
            committedZoom: committedZoom,
            documentURL: documentURL,
            animatesTransitions: animatesTransitions,
            panDirection: panDirection,
            navigationAxis: navigationAxis,
            mouseWheelNavigationEnabled: mouseWheelNavigationEnabled,
            mouseWheelSensitivity: mouseWheelSensitivity,
            mouseDragZoomEnabled: mouseDragZoomEnabled,
            mouseZoomButton: mouseZoomButton,
            canvasScale: canvasScale,
            onZoomCommit: onZoomCommit,
            onPrevious: onPrevious,
            onNext: onNext,
            onFit: onFit,
            onHDRDisplayOutcome: onHDRDisplayOutcome,
            onZoomPreview: onZoomPreview
        )
        return view
    }

    func updateNSView(_ view: TrackpadImageView, context: Context) {
        view.apply(
            image: image,
            hdrPhoto: hdrPhoto,
            rotation: rotation,
            committedZoom: committedZoom,
            documentURL: documentURL,
            animatesTransitions: animatesTransitions,
            panDirection: panDirection,
            navigationAxis: navigationAxis,
            mouseWheelNavigationEnabled: mouseWheelNavigationEnabled,
            mouseWheelSensitivity: mouseWheelSensitivity,
            mouseDragZoomEnabled: mouseDragZoomEnabled,
            mouseZoomButton: mouseZoomButton,
            canvasScale: canvasScale,
            onZoomCommit: onZoomCommit,
            onPrevious: onPrevious,
            onNext: onNext,
            onFit: onFit,
            onHDRDisplayOutcome: onHDRDisplayOutcome,
            onZoomPreview: onZoomPreview
        )
    }
}

private struct CanvasTransitionFrame {
    let image: NSImage
    let imageSize: CGSize
    let rotation: QuarterTurn
    let viewport: ImageViewportState
    let canvasScale: CGFloat
}

private struct DragZoomSession {
    let startPointer: CGPoint
    let startViewport: ImageViewportState
    let anchor: CGPoint
}

private struct HandPanSession {
    let startPointer: CGPoint
    let startViewport: ImageViewportState
}

/// Native canvas that draws the currently presented bitmap with an explicit
/// normalized viewport. `magnify(with:)` anchors zoom below the pointer;
/// `scrollWheel(with:)` pans while enlarged, recognizes one browsing swipe on
/// the user's preferred axis while the canvas fits, and can turn wheel mice
/// into previous/next steps. Holding the configured mouse button while
/// dragging vertically provides pointer-anchored zoom, while the other button
/// becomes a hand that drags the image to pan.
@MainActor
final class TrackpadImageView: NSView {
    private var image: NSImage?
    private var hdrPhoto: HDRPhotoPresentation?
    private var hdrPresenter: HDRMetalPresenter?
    private var lastHDRDisplayOutcome: HDRDisplayOutcome?
    private var imageSize: CGSize?
    private var rotation: QuarterTurn = .zero
    private var documentURL: URL?
    private var committedZoom: CGFloat = 1
    private var viewport = ImageViewportState.centered
    private var recognizer = TrackpadNavigationRecognizer()
    private var mouseWheelNavigator = MouseWheelNavigationRecognizer()
    private var panDirection: CanvasPanDirection = .followFingers
    private var navigationAxis: TrackpadNavigationAxis = .vertical
    private var mouseWheelNavigationEnabled = true
    private var mouseDragZoomEnabled = true
    private var mouseZoomButton: MouseZoomButton = .left
    private var canvasScale: CGFloat = ImageViewportGeometry.canvasScale(
        forExtraPercent: ImageViewportGeometry.defaultCanvasPaddingPercent
    )

    private var lastPointer: CGPoint?
    private var pointerTrackingArea: NSTrackingArea?
    private var isMagnifying = false
    private var magnificationAnchor = CGPoint.zero
    private var magnificationStartState = ImageViewportState.centered
    private var dragZoomSession: DragZoomSession?
    private var isDragZooming = false
    private var handPanSession: HandPanSession?
    private var isHandPanning = false
    private var handCursorIsPushed = false
    private var animatesTransitions = true
    private var transition: CanvasTransitionFrame?
    private var transitionTask: Task<Void, Never>?
    private var transitionStartedAt: TimeInterval = 0
    private var transitionProgress: CGFloat = 1
    private let hdrAvailabilityMonitor = HDRAvailabilityMonitor()

    private var onZoomCommit: (CGFloat) -> Void = { _ in }
    private var onPrevious: () -> Void = {}
    private var onNext: () -> Void = {}
    private var onFit: () -> Void = {}
    private var onHDRDisplayOutcome: (HDRDisplayOutcome) -> Void = { _ in }
    private var onZoomPreview: (CGFloat?) -> Void = { _ in }

    override var isFlipped: Bool { true }
    override var isOpaque: Bool { false }
    // The canvas decides between zoom/pan and window movement after checking
    // whether the pointer is inside the displayed bitmap. AppKit must not
    // consume a background drag before that policy runs.
    override var mouseDownCanMoveWindow: Bool { false }
    override var acceptsFirstResponder: Bool { true }

    deinit {
        transitionTask?.cancel()
    }

    func apply(
        image: NSImage,
        hdrPhoto: HDRPhotoPresentation? = nil,
        rotation: QuarterTurn,
        committedZoom: CGFloat,
        documentURL: URL?,
        animatesTransitions: Bool,
        panDirection: CanvasPanDirection,
        navigationAxis: TrackpadNavigationAxis,
        mouseWheelNavigationEnabled: Bool,
        mouseWheelSensitivity: Double,
        mouseDragZoomEnabled: Bool,
        mouseZoomButton: MouseZoomButton,
        canvasScale: CGFloat,
        onZoomCommit: @escaping (CGFloat) -> Void,
        onPrevious: @escaping () -> Void,
        onNext: @escaping () -> Void,
        onFit: @escaping () -> Void,
        onHDRDisplayOutcome: @escaping (HDRDisplayOutcome) -> Void = { _ in },
        onZoomPreview: @escaping (CGFloat?) -> Void = { _ in }
    ) {
        self.onZoomCommit = onZoomCommit
        self.onPrevious = onPrevious
        self.onNext = onNext
        self.onFit = onFit
        self.onHDRDisplayOutcome = onHDRDisplayOutcome
        self.onZoomPreview = onZoomPreview

        let nextImageSize = ViewerGeometry.decodedSize(for: image)
        let nextCommittedZoom = ImageViewportGeometry.clampedZoom(committedZoom)
        let nextCanvasScale = ImageViewportGeometry.clampedCanvasScale(canvasScale)
        let didChangeDocument = self.documentURL != documentURL
        let didChangeRotation = self.rotation != rotation
        let didChangeCommittedZoom = abs(nextCommittedZoom - self.committedZoom) > 0.000_1
        let didChangeZoomButton = self.mouseZoomButton != mouseZoomButton
        let previousFrame: CanvasTransitionFrame? = didChangeDocument
            ? self.image.flatMap { previousImage in
                self.imageSize.map { previousSize in
                    CanvasTransitionFrame(
                        image: previousImage,
                        imageSize: previousSize,
                        rotation: self.rotation,
                        viewport: self.viewport,
                        canvasScale: self.canvasScale
                    )
                }
            }
            : nil
        let canAnimateTransition = animatesTransitions && !isMagnifying && !isDragZooming && !isHandPanning

        self.image = image
        if self.hdrPhoto?.source.identifier != hdrPhoto?.source.identifier {
            lastHDRDisplayOutcome = nil
        }
        self.hdrPhoto = hdrPhoto
        if hdrPhoto == nil {
            hdrPresenter?.hide()
        }
        updateHDRAvailabilityMonitoring()
        self.imageSize = nextImageSize
        self.documentURL = documentURL
        self.committedZoom = nextCommittedZoom
        self.panDirection = panDirection
        self.navigationAxis = navigationAxis
        self.mouseWheelNavigationEnabled = mouseWheelNavigationEnabled
        self.mouseDragZoomEnabled = mouseDragZoomEnabled
        self.mouseZoomButton = mouseZoomButton
        self.canvasScale = nextCanvasScale
        self.animatesTransitions = animatesTransitions
        recognizer.setPreferredAxis(navigationAxis)
        mouseWheelNavigator.setSensitivity(level: mouseWheelSensitivity)
        if !mouseWheelNavigationEnabled {
            mouseWheelNavigator.reset()
        }
        if !mouseDragZoomEnabled {
            cancelDragZoom()
            cancelHandPan(restoring: true)
        }
        if didChangeZoomButton {
            cancelDragZoom()
            cancelHandPan(restoring: true)
        }

        if isMagnifying, didChangeDocument || didChangeRotation {
            cancelMagnification()
        }
        if dragZoomSession != nil, didChangeDocument || didChangeRotation {
            cancelDragZoom()
        }
        if handPanSession != nil, didChangeDocument || didChangeRotation {
            cancelHandPan(restoring: true)
        }
        guard !isMagnifying, !isDragZooming, !isHandPanning else {
            // Animation frames and unrelated SwiftUI updates may arrive during
            // a pinch. Keep the live gesture state until it ends or cancels.
            self.rotation = rotation
            needsDisplay = true
            return
        }

        self.rotation = rotation
        if didChangeDocument || didChangeRotation {
            viewport = ImageViewportState(zoom: nextCommittedZoom, center: CGPoint(x: 0.5, y: 0.5))
            // The switching swipe may still be delivering `.changed` events
            // after this update. Suppress them until the physical gesture ends.
            recognizer.interruptUntilNextGesture()
        } else if let imageSize {
            let targetZoom = didChangeCommittedZoom ? nextCommittedZoom : viewport.zoom
            viewport = ImageViewportGeometry.state(
                preservingCenterOf: viewport,
                zoom: targetZoom,
                imageSize: imageSize,
                viewportSize: bounds.size,
                rotation: rotation,
                canvasScale: canvasScale
            )
        }
        if didChangeDocument, canAnimateTransition, let previousFrame {
            beginTransition(from: previousFrame)
        } else if didChangeDocument || didChangeRotation || !animatesTransitions {
            finishTransition()
        }
        needsDisplay = true
    }

    override func layout() {
        super.layout()
        hdrPresenter?.layer.frame = bounds
        guard !isMagnifying, !isDragZooming, !isHandPanning, let imageSize else { return }
        // A live window resize changes the fit scale. The normalized center is
        // retained and clamped to the new scrollable range.
        viewport = ImageViewportGeometry.state(
            preservingCenterOf: viewport,
            zoom: viewport.zoom,
            imageSize: imageSize,
            viewportSize: bounds.size,
            rotation: rotation,
            canvasScale: canvasScale
        )
        needsDisplay = true
    }

    private func beginTransition(from previous: CanvasTransitionFrame) {
        transitionTask?.cancel()
        transition = previous
        transitionProgress = 0
        transitionStartedAt = Date.timeIntervalSinceReferenceDate
        transitionTask = Task { [weak self] in
            while !Task.isCancelled {
                do {
                    try await Task.sleep(nanoseconds: 16_000_000)
                } catch {
                    return
                }
                guard let self else { return }
                let elapsed = Date.timeIntervalSinceReferenceDate - self.transitionStartedAt
                let linear = min(max(elapsed / ImageTransitionStyle.crossfadeDuration, 0), 1)
                self.transitionProgress = ImageTransitionStyle.crossfadeProgress(after: elapsed)
                self.needsDisplay = true
                if linear >= 1 {
                    self.transition = nil
                    self.transitionProgress = 1
                    self.transitionTask = nil
                    return
                }
            }
        }
    }

    private func finishTransition() {
        transitionTask?.cancel()
        transitionTask = nil
        guard transition != nil || transitionProgress < 1 else { return }
        transition = nil
        transitionProgress = 1
        needsDisplay = true
    }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        if newWindow == nil {
            finishTransition()
            if isMagnifying { cancelMagnification() }
            cancelDragZoom()
            cancelHandPan(restoring: true)
            stopHDRAvailabilityMonitoring()
        }
        super.viewWillMove(toWindow: newWindow)
        if newWindow == nil {
            NotificationCenter.default.removeObserver(self)
            NSWorkspace.shared.notificationCenter.removeObserver(self)
            hdrPresenter?.hide()
        }
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        NotificationCenter.default.removeObserver(self)
        guard let window else { return }
        let center = NotificationCenter.default
        for name in [NSWindow.didChangeScreenNotification, NSWindow.didBecomeKeyNotification,
                     NSWindow.didResignKeyNotification] {
            center.addObserver(self, selector: #selector(displayEnvironmentDidChange),
                               name: name, object: window)
        }
        center.addObserver(self, selector: #selector(displayEnvironmentDidChange),
                           name: NSApplication.didChangeScreenParametersNotification, object: nil)
        center.addObserver(self, selector: #selector(displayEnvironmentDidChange),
                           name: NSApplication.didBecomeActiveNotification, object: nil)
        for name in [NSWindow.didChangeOcclusionStateNotification,
                     NSWindow.didMiniaturizeNotification, NSWindow.didDeminiaturizeNotification] {
            center.addObserver(self, selector: #selector(displayEnvironmentDidChange),
                               name: name, object: window)
        }
        for name in [NSApplication.didResignActiveNotification,
                     NSApplication.didHideNotification, NSApplication.didUnhideNotification] {
            center.addObserver(self, selector: #selector(displayEnvironmentDidChange),
                               name: name, object: nil)
        }
        let workspaceCenter = NSWorkspace.shared.notificationCenter
        workspaceCenter.removeObserver(self)
        for name in [NSWorkspace.didWakeNotification, NSWorkspace.screensDidWakeNotification] {
            workspaceCenter.addObserver(self, selector: #selector(displayEnvironmentDidChange),
                                        name: name, object: nil)
        }
        updateHDRAvailabilityMonitoring()
        needsDisplay = true
    }

    @objc private func displayEnvironmentDidChange(_ notification: Notification) {
        let positiveGlobalEvents: Set<Notification.Name> = [
            NSApplication.didBecomeActiveNotification,
            NSApplication.didChangeScreenParametersNotification,
            NSWorkspace.didWakeNotification,
            NSWorkspace.screensDidWakeNotification
        ]
        if positiveGlobalEvents.contains(notification.name),
           window?.isKeyWindow != true {
            return
        }
        // Headroom and EDR presentation can change after a key-window or
        // display transition without altering geometry. Drop the cached
        // drawable so the next display pass reads the current environment.
        if hdrPhoto?.allowsHDR == true {
            hdrPresenter?.invalidate()
        }
        needsDisplay = true
        updateHDRAvailabilityMonitoring(resynchronize: true)
    }

    private var currentHDRAvailability: Bool {
        HDRDisplayAvailability.isAvailable(
            // Current headroom only rises after a render context requests EDR.
            // Capability must be queried from the potential value instead;
            // otherwise HDR can never bootstrap on a capable display.
            window?.screen?.maximumPotentialExtendedDynamicRangeColorComponentValue
        )
    }

    private var shouldMonitorHDRAvailability: Bool {
        guard hdrPhoto?.allowsHDR == true,
              NSApp.isActive,
              let window,
              window.isVisible,
              !window.isMiniaturized else { return false }
        // Do not require key-window or occlusion state here. Popovers, menus
        // and short activation transitions can temporarily invalidate both
        // while the document is still on screen. Stopping the monitor at that
        // point leaves a stale SDR fallback even after headroom recovers.
        return true
    }

    private func updateHDRAvailabilityMonitoring(resynchronize: Bool = false) {
        let availability = { [weak self] in self?.currentHDRAvailability ?? false }
        let didChange = { [weak self] in
            guard let self else { return }
            self.hdrPresenter?.invalidate()
            self.needsDisplay = true
        }
        if resynchronize {
            hdrAvailabilityMonitor.resynchronize(
                isEligible: shouldMonitorHDRAvailability,
                availability: availability,
                didChange: didChange
            )
        } else {
            hdrAvailabilityMonitor.update(
                isEligible: shouldMonitorHDRAvailability,
                availability: availability,
                didChange: didChange
            )
        }
    }

    private func stopHDRAvailabilityMonitoring() {
        hdrAvailabilityMonitor.stop()
    }

    override func viewDidChangeBackingProperties() {
        super.viewDidChangeBackingProperties()
        needsDisplay = true
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let pointerTrackingArea { removeTrackingArea(pointerTrackingArea) }
        let area = NSTrackingArea(
            rect: .zero,
            options: [.mouseMoved, .mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        pointerTrackingArea = area
    }

    override func mouseEntered(with event: NSEvent) {
        updatePointer(with: event)
    }

    override func mouseMoved(with event: NSEvent) {
        updatePointer(with: event)
    }

    override func mouseExited(with event: NSEvent) {
        lastPointer = nil
    }

    override func mouseDown(with event: NSEvent) {
        handleMouseDown(button: .left, event: event)
    }

    override func rightMouseDown(with event: NSEvent) {
        handleMouseDown(button: .right, event: event)
    }

    override func mouseDragged(with event: NSEvent) {
        handleMouseDragged(button: .left, event: event)
    }

    override func rightMouseDragged(with event: NSEvent) {
        handleMouseDragged(button: .right, event: event)
    }

    override func mouseUp(with event: NSEvent) {
        handleMouseUp(button: .left, event: event)
    }

    override func rightMouseUp(with event: NSEvent) {
        handleMouseUp(button: .right, event: event)
    }

    private func handleMouseDown(button: MouseZoomButton, event: NSEvent) {
        finishTransition()
        if button == .left, event.clickCount >= 2 {
            cancelDragZoom()
            cancelHandPan(restoring: false)
            onFit()
            return
        }
        if button == .left, !isMagnifying {
            let pointer = convert(event.locationInWindow, from: nil)
            let imageRect = imageSize.flatMap { imageSize in
                ImageViewportGeometry.imageRect(
                    imageSize: imageSize,
                    viewportSize: bounds.size,
                    rotation: rotation,
                    state: viewport,
                    canvasScale: canvasScale
                )
            }
            let intent = ImageMouseDragPolicy.leftButtonIntent(
                isInsideImage: imageRect?.contains(pointer) == true,
                dragZoomEnabled: mouseDragZoomEnabled,
                zoomButton: mouseZoomButton
            )
            switch intent {
            case .moveWindow:
                cancelDragZoom()
                cancelHandPan(restoring: true)
                if let window {
                    window.performDrag(with: event)
                }
                return
            case .dragZoom:
                cancelHandPan(restoring: true)
                beginDragZoom(with: event)
                return
            case .handPan:
                cancelDragZoom()
                beginHandPan(with: event)
                return
            }
        }
        guard mouseDragZoomEnabled, !isMagnifying else {
            cancelDragZoom()
            cancelHandPan(restoring: true)
            forwardMouseDown(button, event: event)
            return
        }
        if button == mouseZoomButton {
            cancelHandPan(restoring: true)
            beginDragZoom(with: event)
        } else {
            cancelDragZoom()
            beginHandPan(with: event)
        }
    }

    private func handleMouseDragged(button: MouseZoomButton, event: NSEvent) {
        guard mouseDragZoomEnabled, !isMagnifying else {
            forwardMouseDragged(button, event: event)
            return
        }
        if button == mouseZoomButton {
            continueDragZoom(with: event)
        } else {
            continueHandPan(with: event)
        }
    }

    private func handleMouseUp(button: MouseZoomButton, event: NSEvent) {
        guard mouseDragZoomEnabled, !isMagnifying else {
            forwardMouseUp(button, event: event)
            return
        }
        if button == mouseZoomButton {
            endDragZoom(event: event, button: button)
        } else {
            endHandPan(event: event, button: button)
        }
    }

    private func forwardMouseDown(_ button: MouseZoomButton, event: NSEvent) {
        switch button {
        case .left: super.mouseDown(with: event)
        case .right: super.rightMouseDown(with: event)
        }
    }

    private func forwardMouseDragged(_ button: MouseZoomButton, event: NSEvent) {
        switch button {
        case .left: super.mouseDragged(with: event)
        case .right: super.rightMouseDragged(with: event)
        }
    }

    private func forwardMouseUp(_ button: MouseZoomButton, event: NSEvent) {
        switch button {
        case .left: super.mouseUp(with: event)
        case .right: super.rightMouseUp(with: event)
        }
    }

    private func continueDragZoom(with event: NSEvent) {
        guard let session = dragZoomSession, let imageSize else { return }
        let pointer = convert(event.locationInWindow, from: nil)
        let verticalTravel = pointer.y - session.startPointer.y
        guard isDragZooming || abs(verticalTravel) >= MouseDragZoomGeometry.activationDistance else {
            return
        }
        if !isDragZooming {
            isDragZooming = true
            finishTransition()
            recognizer.reset()
        }

        let targetZoom = MouseDragZoomGeometry.zoom(
            startingAt: session.startViewport.zoom,
            verticalTravel: verticalTravel
        )
        let next = ImageViewportGeometry.anchoredState(
            startingAt: session.startViewport,
            zoom: targetZoom,
            anchor: session.anchor,
            imageSize: imageSize,
            viewportSize: bounds.size,
            rotation: rotation,
            canvasScale: canvasScale
        )
        guard next != viewport else { return }
        viewport = next
        onZoomPreview(viewport.zoom)
        needsDisplay = true
    }

    private func endDragZoom(event: NSEvent, button: MouseZoomButton) {
        guard let session = dragZoomSession else {
            forwardMouseUp(button, event: event)
            return
        }
        dragZoomSession = nil
        guard isDragZooming else { return }
        isDragZooming = false
        let didChangeZoom = viewport != session.startViewport
        committedZoom = viewport.zoom
        onZoomPreview(nil)
        if didChangeZoom {
            onZoomCommit(viewport.zoom)
        }
        needsDisplay = true
    }

    private func beginDragZoom(with event: NSEvent) {
        guard let imageSize, bounds.width > 0, bounds.height > 0 else { return }
        let pointer = convert(event.locationInWindow, from: nil)
        let anchor: CGPoint
        if let frame = ImageViewportGeometry.imageRect(
            imageSize: imageSize,
            viewportSize: bounds.size,
            rotation: rotation,
            state: viewport,
            canvasScale: canvasScale
        ), frame.contains(pointer) {
            anchor = pointer
        } else {
            anchor = CGPoint(x: bounds.midX, y: bounds.midY)
        }
        dragZoomSession = DragZoomSession(
            startPointer: pointer,
            startViewport: viewport,
            anchor: anchor
        )
        isDragZooming = false
    }

    private func cancelDragZoom() {
        guard let session = dragZoomSession else { return }
        let wasZooming = isDragZooming
        dragZoomSession = nil
        isDragZooming = false
        guard wasZooming else { return }
        viewport = session.startViewport
        onZoomPreview(nil)
        needsDisplay = true
    }

    private func beginHandPan(with event: NSEvent) {
        guard bounds.width > 0, bounds.height > 0 else { return }
        let pointer = convert(event.locationInWindow, from: nil)
        handPanSession = HandPanSession(startPointer: pointer, startViewport: viewport)
        isHandPanning = false
    }

    private func continueHandPan(with event: NSEvent) {
        guard let session = handPanSession, let imageSize else { return }
        let pointer = convert(event.locationInWindow, from: nil)
        let delta = CGPoint(
            x: pointer.x - session.startPointer.x,
            y: pointer.y - session.startPointer.y
        )
        guard isHandPanning
            || max(abs(delta.x), abs(delta.y)) >= MouseHandPanGeometry.activationDistance else {
            return
        }
        if !isHandPanning {
            isHandPanning = true
            finishTransition()
            recognizer.reset()
            pushClosedHandCursor()
        }
        let next = MouseHandPanGeometry.state(
            startingAt: session.startViewport,
            pointerDelta: delta,
            imageSize: imageSize,
            viewportSize: bounds.size,
            rotation: rotation,
            canvasScale: canvasScale
        )
        guard next != viewport else { return }
        viewport = next
        needsDisplay = true
    }

    private func endHandPan(event: NSEvent, button: MouseZoomButton) {
        guard handPanSession != nil else {
            forwardMouseUp(button, event: event)
            return
        }
        handPanSession = nil
        isHandPanning = false
        popClosedHandCursor()
    }

    private func cancelHandPan(restoring: Bool) {
        let session = handPanSession
        let wasPanning = isHandPanning
        handPanSession = nil
        isHandPanning = false
        popClosedHandCursor()
        guard restoring, wasPanning, let session else { return }
        viewport = session.startViewport
        needsDisplay = true
    }

    private func pushClosedHandCursor() {
        guard !handCursorIsPushed else { return }
        NSCursor.closedHand.push()
        handCursorIsPushed = true
    }

    private func popClosedHandCursor() {
        guard handCursorIsPushed else { return }
        NSCursor.pop()
        handCursorIsPushed = false
    }

    private func updatePointer(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        lastPointer = bounds.contains(point) ? point : nil
    }

    // MARK: - Pointer-anchored magnification

    override func magnify(with event: NSEvent) {
        guard let imageSize else { return }
        switch event.phase {
        case .began:
            beginMagnification(with: event)
            applyMagnification(event, imageSize: imageSize)
        case .changed:
            if !isMagnifying { beginMagnification(with: event) }
            applyMagnification(event, imageSize: imageSize)
        case .ended:
            if !isMagnifying { beginMagnification(with: event) }
            applyMagnification(event, imageSize: imageSize)
            endMagnification()
        case .cancelled:
            cancelMagnification()
        default:
            break
        }
    }

    private func beginMagnification(with event: NSEvent) {
        guard let imageSize else { return }
        cancelDragZoom()
        cancelHandPan(restoring: true)
        finishTransition()
        let pointer = convert(event.locationInWindow, from: nil)
        magnificationStartState = viewport
        isMagnifying = true
        recognizer.reset()

        if let frame = ImageViewportGeometry.imageRect(
            imageSize: imageSize,
            viewportSize: bounds.size,
            rotation: rotation,
            state: viewport,
            canvasScale: canvasScale
        ), frame.contains(pointer) {
            magnificationAnchor = pointer
        } else {
            // The trackpad gesture belongs to this view, but a pointer in the
            // letterboxing is not over an image point. Fall back to centered
            // zoom, matching the toolbar controls.
            magnificationAnchor = CGPoint(x: bounds.midX, y: bounds.midY)
        }
    }

    private func applyMagnification(_ event: NSEvent, imageSize: CGSize) {
        guard event.magnification.isFinite else { return }
        // AppKit reports each event's incremental magnification change.
        // Applying it to the current clamped state avoids wind-up at a limit.
        let factor = max(0.01, 1 + event.magnification)
        viewport = ImageViewportGeometry.anchoredState(
            startingAt: viewport,
            zoom: viewport.zoom * factor,
            anchor: magnificationAnchor,
            imageSize: imageSize,
            viewportSize: bounds.size,
            rotation: rotation,
            canvasScale: canvasScale
        )
        onZoomPreview(viewport.zoom)
        needsDisplay = true
    }

    private func endMagnification() {
        guard isMagnifying else { return }
        isMagnifying = false
        committedZoom = viewport.zoom
        onZoomPreview(nil)
        onZoomCommit(viewport.zoom)
        needsDisplay = true
    }

    private func cancelMagnification() {
        guard isMagnifying else { return }
        isMagnifying = false
        viewport = magnificationStartState
        onZoomPreview(nil)
        needsDisplay = true
    }

    // MARK: - Pan and browsing swipe

    override func scrollWheel(with event: NSEvent) {
        guard let imageSize, bounds.width > 0, bounds.height > 0 else { return }
        guard !isMagnifying, !isDragZooming, !isHandPanning else { return }

        if mouseWheelNavigationEnabled,
           !event.hasPreciseScrollingDeltas,
           event.momentumPhase.isEmpty,
           event.modifierFlags.intersection([.command, .shift, .control, .option]).isEmpty {
            // `physicalDirectionSign` normalizes the wheel's physical travel:
            // rolling down is positive and advances; rolling up goes back.
            let directionSign = physicalDirectionSign(for: event)
            let verticalDelta = event.scrollingDeltaY * directionSign
            let horizontalDelta = event.scrollingDeltaX * directionSign
            if abs(verticalDelta) > abs(horizontalDelta) {
                if let direction = mouseWheelNavigator.consume(
                    verticalDelta: verticalDelta,
                    timestamp: event.timestamp
                ) {
                    switch direction {
                    case .previous: onPrevious()
                    case .next: onNext()
                    }
                }
                return
            }
        }

        if viewport.zoom > 1.000_1 {
            finishTransition()
            let physicalDelta = scrollDelta(for: event)
            let centerDelta = panDirection.centerDelta(forPhysicalFingerDelta: physicalDelta)
            let next = ImageViewportGeometry.pannedState(
                viewport,
                byScrollingDelta: centerDelta,
                imageSize: imageSize,
                viewportSize: bounds.size,
                rotation: rotation,
                canvasScale: canvasScale
            )
            if next != viewport {
                viewport = next
                needsDisplay = true
            }
            return
        }

        // Browsing swipes are unmodified precise trackpad gestures. Modified
        // scroll and momentum tails never change the selection here; ordinary
        // wheel mice use the switchable recognizer above.
        guard event.hasPreciseScrollingDeltas,
              event.modifierFlags.intersection([.command, .shift, .control, .option]).isEmpty else {
            return
        }
        let sample = TrackpadNavigationRecognizer.Sample(
            // `scrollingDeltaX` already follows the user's Natural Scrolling
            // preference. Normalize it back to physical finger direction so
            // gestures behave consistently with the setting on or off.
            deltaX: event.scrollingDeltaX * physicalDirectionSign(for: event),
            deltaY: event.scrollingDeltaY * physicalDirectionSign(for: event),
            phase: navigationPhase(for: event),
            hasPreciseDeltas: true
        )
        guard let direction = recognizer.consume(sample) else { return }
        switch direction {
        case .previous: onPrevious()
        case .next: onNext()
        }
    }

    private func physicalDirectionSign(for event: NSEvent) -> CGFloat {
        event.isDirectionInvertedFromDevice ? 1 : -1
    }

    private func scrollDelta(for event: NSEvent) -> CGPoint {
        let direction = physicalDirectionSign(for: event)
        if event.hasPreciseScrollingDeltas {
            return CGPoint(
                x: event.scrollingDeltaX * direction,
                y: event.scrollingDeltaY * direction
            )
        }
        // Coarse wheel events report line deltas. Convert them to a modest
        // point movement so an external mouse can still pan a zoomed image.
        let lineHeight: CGFloat = 28
        return CGPoint(
            x: event.scrollingDeltaX * lineHeight * direction,
            y: event.scrollingDeltaY * lineHeight * direction
        )
    }

    private func navigationPhase(for event: NSEvent) -> TrackpadNavigationRecognizer.Phase {
        let phase = event.phase
        if phase.contains(.cancelled) { return .cancelled }
        if phase.contains(.ended) { return .ended }
        if phase.contains(.began) { return .began }
        if phase.contains(.changed) { return .changed }
        if !event.momentumPhase.isEmpty { return .momentum }
        return .none
    }

    // MARK: - Drawing

    override func draw(_ dirtyRect: NSRect) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        context.clear(bounds)
        guard let image, let imageSize else { return }
        if hdrPhoto != nil, renderHDRSurface() { return }
        drawImage(image, imageSize: imageSize, rotation: rotation,
                  viewport: viewport, canvasScale: canvasScale, alpha: 1)
        if let transition, transitionProgress < 1 {
            // Keep the new frame beneath and fade the previous presentation
            // above it. The saved viewport includes its old zoom, pan and
            // rotation, so aspect changes dissolve without a layout jump.
            drawImage(transition.image, imageSize: transition.imageSize,
                      rotation: transition.rotation, viewport: transition.viewport,
                      canvasScale: transition.canvasScale, alpha: 1 - transitionProgress)
        }
    }

    /// Called from AppKit's drawing pass so geometry and scale are authoritative.
    /// A renderer failure immediately exposes the ordinary SDR bitmap already
    /// held by the canvas; there is never an empty or blocking error state.
    private func renderHDRSurface() -> Bool {
        guard let photo = hdrPhoto else { return false }
        if hdrPresenter == nil {
            hdrPresenter = HDRMetalPresenter()
            hdrPresenter?.install(in: self)
        }
        guard let presenter = hdrPresenter, let window else {
            reportHDRDisplay(.init(isEnhanced: false, fallback: .rendererUnavailable))
            return false
        }
        let active = HDRPhotoPresentation(
            source: photo.source,
            imageSize: photo.imageSize,
            allowsHDR: photo.allowsHDR,
            isActive: window.isKeyWindow && !window.isMiniaturized
        )
        let screenHeadroom = window.screen?.maximumPotentialExtendedDynamicRangeColorComponentValue ?? 1
        let available = screenHeadroom.isFinite ? Float(min(max(screenHeadroom, 1), 64)) : 1
        let outcome = presenter.draw(
            active,
            rotation: rotation,
            viewport: viewport,
            canvasScale: canvasScale,
            hostBounds: bounds,
            displayScale: window.backingScaleFactor,
            availableHeadroom: available
        )
        let rendered = outcome.fallback != .renderFailed && outcome.fallback != .rendererUnavailable
        if !rendered { presenter.hide() }
        reportHDRDisplay(outcome)
        return rendered
    }

    private func reportHDRDisplay(_ outcome: HDRDisplayOutcome) {
        guard lastHDRDisplayOutcome != outcome else { return }
        lastHDRDisplayOutcome = outcome
        let callback = onHDRDisplayOutcome
        DispatchQueue.main.async { callback(outcome) }
    }

    private func drawImage(
        _ image: NSImage,
        imageSize: CGSize,
        rotation: QuarterTurn,
        viewport: ImageViewportState,
        canvasScale: CGFloat,
        alpha: CGFloat
    ) {
        guard alpha > 0, let context = NSGraphicsContext.current?.cgContext,
              let layout = ImageViewportGeometry.layout(
                imageSize: imageSize,
                viewportSize: bounds.size,
                rotation: rotation,
                zoom: viewport.zoom,
                canvasScale: canvasScale
              ),
              let displayedRect = ImageViewportGeometry.imageRect(
                imageSize: imageSize,
                viewportSize: bounds.size,
                rotation: rotation,
                state: viewport,
                canvasScale: canvasScale
              ) else { return }

        let unrotated = layout.unrotatedImageSize
        guard unrotated.width > 0, unrotated.height > 0 else { return }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current?.imageInterpolation = .high
        context.setAlpha(alpha)

        // The view is flipped (top-left origin). In this coordinate system a
        // positive quarter turn rotates clockwise, matching SwiftUI's former
        // rotationEffect behavior.
        context.translateBy(x: displayedRect.midX, y: displayedRect.midY)
        context.rotate(by: CGFloat(rotation.rawValue) * .pi / 2)
        let destination = CGRect(
            x: -unrotated.width / 2,
            y: -unrotated.height / 2,
            width: unrotated.width,
            height: unrotated.height
        )
        image.draw(
            in: destination,
            from: .zero,
            operation: .sourceOver,
            fraction: alpha,
            respectFlipped: true,
            hints: nil
        )
        NSGraphicsContext.restoreGraphicsState()
    }
}
