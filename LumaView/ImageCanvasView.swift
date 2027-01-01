import AppKit
import ImageIO
import SwiftUI

private struct CanvasRenderTask: Hashable {
    let request: ImageRenderRequest
    let isSuspended: Bool
}

private struct CanvasHDRLoadTask: Hashable {
    let url: URL?
    let selectionGeneration: Int
    let isSuspended: Bool
}

private struct LoadedHDRPhoto {
    let source: HDRPhotoSource
    let url: URL
    let generation: Int
}

// Older AppKit SDKs do not annotate NSImage as Sendable. The decoder finishes
// constructing this image before publication; neither the canvas nor the cache
// mutates it afterward. Keep that immutable handoff local to the render path.
struct DecodedCanvasImage: @unchecked Sendable {
    let image: NSImage?
}

@globalActor
actor AnimatedImageDecodeActor {
    static let shared = AnimatedImageDecodeActor()
}

// Each playback owns one reader. The shared actor serializes source creation,
// header reads and frame decoding across windows, away from the main actor.
@AnimatedImageDecodeActor
final class AnimatedImageReader {
    private let source: CGImageSource
    nonisolated let count: Int
    nonisolated let loops: Int
    private let dictionaryKey: String

    init?(url: URL) {
        let ext = url.pathExtension.lowercased()
        guard !Task.isCancelled, ext == "gif" || ext == "webp",
              let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              CGImageSourceGetCount(source) > 1 else { return nil }
        self.source = source
        self.count = CGImageSourceGetCount(source)
        self.dictionaryKey = ext == "gif" ? "{GIF}" : "{WebP}"
        let props = CGImageSourceCopyProperties(source, nil) as? [String: Any]
        let format = props?[self.dictionaryKey] as? [String: Any]
        self.loops = (format?["LoopCount"] as? NSNumber)?.intValue ?? 1
    }

    func delay(at index: Int) -> Double {
        let props = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [String: Any]
        let format = props?[dictionaryKey] as? [String: Any]
        let value = ((format?["UnclampedDelayTime"] ?? format?["DelayTime"]) as? NSNumber)?.doubleValue ?? 0.1
        return value.isFinite && value >= 0.02 ? min(value, 60) : 0.1
    }

    func frame(at index: Int, maxPixelSize: Int) -> DecodedCanvasImage {
        guard !Task.isCancelled, (0..<count).contains(index) else { return DecodedCanvasImage(image: nil) }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: min(max(maxPixelSize, 1), 2048)
        ]
        let frame = CGImageSourceCreateThumbnailAtIndex(source, index, options as CFDictionary)
        return DecodedCanvasImage(image: frame.map { NSImage(cgImage: $0, size: .zero) })
    }
}

private struct CanvasAnimationTask: Hashable {
    let render: CanvasRenderTask
    let reduceMotion: Bool
}

private struct CanvasViewport: Equatable {
    let zoom: CGFloat
    let rotation: QuarterTurn
    let revision: UInt64
}

private struct PresentedCanvasFrame {
    let image: NSImage
    let request: ImageRenderRequest
    let documentOpenRevision: UInt64
    let isDecoded: Bool
    var viewport: CanvasViewport

    func matches(_ selection: ImageRenderRequest) -> Bool {
        request.url == selection.url && request.selectionGeneration == selection.selectionGeneration
    }
}

private struct PendingCanvasFrame {
    let decoded: RenderedImageFrame
    let request: ImageRenderRequest
}

struct ImageCanvasView: View {
    @ObservedObject var browser: ImageBrowserStore
    let l: L10n
    var showPDFPagePicker: (L10n) -> Void = { _ in }
    var fitPresentedSelection: ((ImageRenderRequest) -> Void)?
    @Environment(\.displayScale) private var displayScale
    @AppStorage(CanvasPreferenceKey.panDirection) private var panDirectionRaw = CanvasPanDirection.followFingers.rawValue
    @AppStorage(CanvasPreferenceKey.navigationAxis) private var navigationAxisRaw = TrackpadNavigationAxis.vertical.rawValue
    @AppStorage(CanvasPreferenceKey.mouseWheelNavigation)
    private var mouseWheelNavigationEnabled = CanvasPreferenceKey.defaultMouseWheelNavigationEnabled
    @AppStorage(CanvasPreferenceKey.mouseWheelSensitivity)
    private var mouseWheelSensitivity = MouseWheelSensitivity.defaultLevel
    @AppStorage(CanvasPreferenceKey.mouseDragZoom)
    private var mouseDragZoomEnabled = CanvasPreferenceKey.defaultMouseDragZoomEnabled
    @AppStorage(CanvasPreferenceKey.mouseZoomButton)
    private var mouseZoomButtonRaw = MouseZoomButton.left.rawValue
    @AppStorage(CanvasPreferenceKey.imageTransitionStyle)
    private var imageTransitionStyleRaw = ImageTransitionStyle.crossfade.rawValue
    @AppStorage(CanvasPreferenceKey.canvasPaddingPercent)
    private var canvasPaddingPercent = ImageViewportGeometry.defaultCanvasPaddingPercent
    @State private var presentedFrame: PresentedCanvasFrame?
    @State private var pendingFrame: PendingCanvasFrame?
    @State private var animatedImage: NSImage?
    @State private var animatedGeneration: Int?
    @State private var hdrPhoto: LoadedHDRPhoto?
    /// Pinch zoom lives in the native canvas until the gesture commits. This
    /// transient value lets the status line reflect every magnification event
    /// without changing the persisted/browser zoom or restarting image decode.
    @State private var liveMagnificationZoom: CGFloat?
    @State private var isLoading = false
    @State private var loadingIndicatorGeneration: Int?
    @State private var activeRequest: ImageRenderRequest?
    @State private var previewSuppressedGeneration: Int?
    @State private var metricsWindow = UUID()
    @State private var statusIsRecent = true
    @State private var statusIsHovered = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let validationAnimationReduceMotion: Bool? = {
        guard Bundle.main.bundleIdentifier == "com.lumaview.validation.LumaView" else { return nil }
        switch ProcessInfo.processInfo.environment["LUMAVIEW_UI_TEST_REDUCE_MOTION"] {
        case "1": return true
        case "0": return false
        default: return nil
        }
    }()

    private var showsStatus: Bool {
        statusIsRecent || statusIsHovered || browser.keepsStatusVisible
            || NSWorkspace.shared.isVoiceOverEnabled || browser.isScanning
            || browser.displayStatusMessage(l) != nil
            || liveMagnificationZoom != nil
    }
    private var currentViewport: CanvasViewport {
        CanvasViewport(zoom: browser.zoom, rotation: browser.quarterTurn, revision: browser.canvasPresentationRevision)
    }
    private var panDirection: CanvasPanDirection {
        CanvasPanDirection(rawValue: panDirectionRaw) ?? .followFingers
    }
    private var navigationAxis: TrackpadNavigationAxis {
        TrackpadNavigationAxis(rawValue: navigationAxisRaw) ?? .vertical
    }
    private var mouseZoomButton: MouseZoomButton {
        MouseZoomButton(rawValue: mouseZoomButtonRaw) ?? .left
    }
    private var transitionStyle: ImageTransitionStyle {
        ImageTransitionStyle(rawValue: imageTransitionStyleRaw) ?? .crossfade
    }
    private var canvasScale: CGFloat {
        ImageViewportGeometry.canvasScale(forExtraPercent: canvasPaddingPercent)
    }

    var body: some View {
        GeometryReader { geometry in
            // `canvasPresentationRevision` is changed only after rotation is
            // stored. Reading both values here creates one stable snapshot for
            // the transform, its geometry and AX state, even though
            // `Published`'s regular notification is sent before assignment.
            let viewport = currentViewport
            let request = renderRequest(for: geometry.size)
            let renderTask = CanvasRenderTask(
                request: request,
                isSuspended: browser.isCanvasRenderingSuspended
            )
            let reduceAnimationMotion = Self.validationAnimationReduceMotion ?? reduceMotion
            let hdrLoadTask = CanvasHDRLoadTask(
                url: request.url,
                selectionGeneration: request.selectionGeneration,
                isSuspended: renderTask.isSuspended
            )
            let isCurrentImage = presentedFrame?.matches(request) == true
            let isTrashAnimating = presentedFrame.map {
                browser.trashAnimatingSelection == browser.trashSelection
                    && browser.trashSelection?.url == $0.request.url
                    && browser.trashSelection?.generation == $0.request.selectionGeneration
            } ?? false
            // Keep the local value distinct from the helper method. Swift 5.10
            // otherwise resolves the name to itself inside `flatMap`, which
            // breaks a documented Xcode 15 source build.
            let renderedZoomPercent = isCurrentImage
                ? presentedFrame.flatMap {
                    absoluteZoomPercent(
                        for: $0.image,
                        in: geometry.size,
                        rotation: viewport.rotation,
                        zoom: liveMagnificationZoom ?? viewport.zoom
                    )
                }
                : nil
            ZStack {
                LumaWindowDragRegion()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .accessibilityHidden(true)
                if renderTask.isSuspended {
                    Color.clear
                        .accessibilityHidden(true)
                } else if let frame = presentedFrame, isCurrentImage || canRetain(frame, for: request) {
                    // Keep the same canvas mounted while the next selection is
                    // pending. Its pixels and transform still belong to the old frame.
                    let shownViewport = isCurrentImage ? viewport : frame.viewport
                    imageViewport(
                        !reduceAnimationMotion && animatedGeneration == frame.request.selectionGeneration
                            ? (animatedImage ?? frame.image) : frame.image,
                        hdrPhoto: hdrPhoto.flatMap {
                            $0.url == frame.request.url
                                && $0.generation == frame.request.selectionGeneration ? $0.source : nil
                        },
                        presentedURL: frame.request.url,
                        presentedGeneration: frame.request.selectionGeneration,
                        in: geometry.size,
                        viewport: shownViewport,
                        absoluteZoomPercent: renderedZoomPercent,
                        animatesImageTransitions: transitionStyle == .crossfade && !reduceAnimationMotion
                    )
                    .allowsHitTesting(isCurrentImage)
                    .accessibilityHidden(!isCurrentImage)
                    .opacity(isTrashAnimating ? 0 : 1)
                    .scaleEffect(isTrashAnimating && !reduceAnimationMotion ? 0.96 : 1)
                    .animation(
                        reduceAnimationMotion
                            ? .easeOut(duration: 0.14)
                            : .easeOut(duration: 0.16),
                        value: isTrashAnimating
                    )
                } else if browser.isScanning && browser.selectedURL == nil {
                    ProgressView(l.text("status.indexingFolder"))
                } else if isLoading || (browser.selectedURL != nil && !browser.imageLoadFailed) {
                    Color.clear
                        .overlay {
                            if loadingIndicatorGeneration == request.selectionGeneration {
                                ProgressView()
                                    .controlSize(.small)
                                    .tint(.secondary)
                            }
                        }
                        .task(id: request.selectionGeneration) {
                            // Give the first frame a chance to arrive before AppKit
                            // creates and paints an indeterminate progress indicator.
                            do { try await Task.sleep(nanoseconds: 120_000_000) }
                            catch { return }
                            loadingIndicatorGeneration = request.selectionGeneration
                        }
                } else {
                    emptyCanvas
                }

                if let notice = browser.navigationBoundaryNotice {
                    let message = l.text(notice.rawValue)
                    let label = Text(message)
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                    LumaGlassSurface(role: .standard, shape: Capsule()) {
                        label
                    } legacy: { content in
                        content
                            .background(.ultraThinMaterial, in: Capsule())
                            .overlay {
                                Capsule().strokeBorder(Color.primary.opacity(0.09), lineWidth: 0.5)
                            }
                    }
                        .shadow(color: .black.opacity(0.22), radius: 16, y: 7)
                        .padding(24)
                        .allowsHitTesting(false)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(message)
                        .accessibilityIdentifier("canvas.boundaryNotice")
                        .transition(
                            reduceAnimationMotion
                                ? .opacity
                                : .scale(scale: 0.92).combined(with: .opacity)
                        )
                }

                VStack {
                    Spacer()
                    statusLine(
                        absoluteZoomPercent: renderedZoomPercent,
                        availableWidth: geometry.size.width
                    )
                        .opacity(showsStatus ? 1 : 0)
                        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: showsStatus)
                        .allowsHitTesting(showsStatus)
                        .accessibilityHidden(!showsStatus)
                }
                VStack {
                    Spacer()
                    StatusHoverRegion { statusIsHovered = $0 }
                        .frame(height: browser.hasMultiplePDFPages ? 90 : 60)
                }
                .accessibilityHidden(true)
            }
            .animation(
                reduceAnimationMotion ? nil : .easeOut(duration: 0.16),
                value: browser.navigationBoundaryNotice
            )
            .task(id: "\(browser.selectionGeneration)-\(browser.zoom)-\(browser.quarterTurn.rawValue)") {
                statusIsRecent = true
                do { try await Task.sleep(nanoseconds: 2_500_000_000) }
                catch { return }
                statusIsRecent = false
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onChange(of: viewport) { viewport in
                if presentedFrame?.matches(request) == true { presentedFrame?.viewport = viewport }
            }
            .onChange(of: browser.sizeReadGeneration) { generation in
                guard let activeRequest, generation == activeRequest.selectionGeneration,
                      !browser.isCanvasRenderingSuspended, !browser.imageLoadFailed,
                      browser.selectionGeneration == generation,
                      browser.selectedURL == activeRequest.url else { return }
                if let pendingFrame, pendingFrame.request.selectionGeneration == generation {
                    self.pendingFrame = nil
                    presentDecoded(pendingFrame.decoded, for: pendingFrame.request)
                } else if presentedFrame?.matches(activeRequest) != true,
                          let preview = navigationPreview(for: activeRequest) {
                    present(preview, for: activeRequest, isDecoded: false)
                }
            }
            .task(id: renderTask) {
                guard !Task.isCancelled else { return }
                guard !renderTask.isSuspended else {
                    releaseDisplayedImage()
                    return
                }
                guard request.url != nil else {
                    prepareImageLoad(for: request)
                    return
                }
                let hasDecodedFrame = presentedFrame?.isDecoded == true && presentedFrame?.matches(request) == true
                browser.updateRenderBucket(request.maxPixelSize, generation: request.selectionGeneration)
                prepareImageLoad(for: request)
                // Wait for resize or zoom updates only while a decoded frame
                // is already visible. A new selection can render immediately.
                if hasDecodedFrame {
                    do { try await Task.sleep(nanoseconds: 55_000_000) }
                    catch { return }
                }
                await loadImage(for: request)
            }
            .task(id: CanvasAnimationTask(render: renderTask, reduceMotion: reduceAnimationMotion)) {
                guard !Task.isCancelled else { return }
                animatedImage = nil
                animatedGeneration = nil
                guard !reduceAnimationMotion, !renderTask.isSuspended, let url = request.url,
                      let reader = await AnimatedImageReader(url: url), !Task.isCancelled else { return }
                let count = reader.count
                let loops = reader.loops
                var index = 0
                var completed = 0
                while !Task.isCancelled {
                    let delay = await reader.delay(at: index)
                    do { try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000)) }
                    catch { return }
                    index += 1
                    if index == count {
                        completed += 1
                        if loops > 0 && completed >= loops { return }
                        index = 0
                    }
                    let frame = await reader.frame(at: index, maxPixelSize: request.maxPixelSize)
                    guard !Task.isCancelled, browser.selectedURL == url,
                          browser.selectionGeneration == request.selectionGeneration else { return }
                    guard let next = frame.image else { return }
                    animatedImage = next
                    animatedGeneration = request.selectionGeneration
                }
            }
            .task(id: hdrLoadTask) {
                guard !Task.isCancelled else { return }
                guard !hdrLoadTask.isSuspended, let url = hdrLoadTask.url else {
                    hdrPhoto = nil
                    browser.reportHDRSource(nil, url: hdrLoadTask.url,
                                            generation: hdrLoadTask.selectionGeneration)
                    return
                }
                let loaded = await Task.detached(priority: .userInitiated) {
                    HDRPhotoDecoder.load(from: url)
                }.value
                guard !Task.isCancelled, browser.selectedURL == url,
                      browser.selectionGeneration == hdrLoadTask.selectionGeneration else { return }
                hdrPhoto = loaded.map {
                    LoadedHDRPhoto(source: $0, url: url, generation: hdrLoadTask.selectionGeneration)
                }
                browser.reportHDRSource(
                    loaded?.description, url: url,
                    generation: hdrLoadTask.selectionGeneration
                )
            }
            .onDisappear { releaseDisplayedImage() }
        }
    }

    private func imageViewport(
        _ image: NSImage,
        hdrPhoto: HDRPhotoSource?,
        presentedURL: URL?,
        presentedGeneration: Int,
        in container: CGSize,
        viewport: CanvasViewport,
        absoluteZoomPercent: Int?,
        animatesImageTransitions: Bool
    ) -> some View {
        let rotation = viewport.rotation

        return Group {
            if ViewerGeometry.decodedSize(for: image) != nil {
                InteractiveImageView(
                    image: image,
                    hdrPhoto: hdrPhoto.map {
                        HDRPhotoPresentation(
                            source: $0,
                            imageSize: $0.imageSize,
                            allowsHDR: browser.showsHDR,
                            isActive: true
                        )
                    },
                    onHDRDisplayOutcome: { outcome in
                        browser.reportHDRDisplayOutcome(
                            outcome,
                            url: presentedURL,
                            generation: presentedGeneration
                        )
                    },
                    rotation: rotation,
                    committedZoom: viewport.zoom,
                    documentURL: presentedURL,
                    animatesTransitions: animatesImageTransitions,
                    panDirection: panDirection,
                    navigationAxis: navigationAxis,
                    mouseWheelNavigationEnabled: mouseWheelNavigationEnabled,
                    mouseWheelSensitivity: mouseWheelSensitivity,
                    mouseDragZoomEnabled: mouseDragZoomEnabled,
                    mouseZoomButton: mouseZoomButton,
                    canvasScale: canvasScale,
                    onZoomCommit: { zoom in
                        browser.zoom = ImageViewportGeometry.clampedZoom(zoom)
                        liveMagnificationZoom = nil
                    },
                    onPrevious: { browser.previous() },
                    onNext: { browser.next() },
                    onFit: { browser.fitImage() },
                    onZoomPreview: { zoom in
                        liveMagnificationZoom = zoom
                        if zoom != nil { statusIsRecent = true }
                    }
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                emptyCanvas
            }
        }
        .accessibilityElement(children: .ignore)
        // Scroll views do not reliably expose an AXValue on every macOS release.
        // Put the rotation in the accessible name as well, so VoiceOver and UI
        // regression tests can both observe the state change after a toolbar action.
        .accessibilityLabel("\(browser.selectedFile?.name ?? "LumaView2"), \(Int(rotation.degrees))°" + (browser.hasMultiplePDFPages ? ", " + l.text("pdf.pagePosition", browser.pdfPageIndex + 1, browser.pdfPageCount) : ""))
        .accessibilityValue("\(absoluteZoomPercent ?? Int((browser.zoom * 100).rounded()))%, \(Int(rotation.degrees))°")
        .accessibilityIdentifier("image.rendered.\(browser.selectedFile?.name ?? "unknown")")
    }

    private var emptyCanvas: some View {
        Group {
            if let selected = browser.selectedFile {
                unavailableCanvas(for: selected)
            } else {
                welcomeCanvas
            }
        }
    }

    private var welcomeCanvas: some View {
        VStack(spacing: 14) {
            // Render the canonical high-resolution logo at its final size.
            LumaMark(size: 116)
                .accessibilityHidden(true)
                .padding(.bottom, 4)
            Text("LumaView2")
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .tracking(-0.7)
                .foregroundStyle(.primary)
            Text(l.text("canvas.drop"))
                .font(.system(size: 12, weight: .regular, design: .rounded))
                .foregroundStyle(.secondary)
            Button(action: { browser.chooseImage(l) }) {
                HStack(spacing: 6) {
                    LumaIcon(kind: .image, size: 14, color: .white)
                    Text(l.text("button.openImage"))
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .frame(height: 32)
                .background(Color.accentColor, in: Capsule())
            }
            .buttonStyle(.plain)
            .padding(.top, 3)
        }
        .padding(30)
        .accessibilityIdentifier("canvas.welcome")
    }

    /// A failed decode is not an empty library. Keeping the selected file visible in
    /// the state and giving it an explicit error prevents the welcome screen from
    /// suggesting that a valid file was never opened.
    private func unavailableCanvas(for selected: ImageFile) -> some View {
        VStack(spacing: 12) {
            LumaIcon(kind: .image, size: 32, color: .secondary)
                .padding(16)
                .background(Color.secondary.opacity(0.10), in: Circle())
            Text(l.text("canvas.noPreview"))
                .font(.system(size: 16, weight: .semibold, design: .rounded))
            Text(selected.name)
                .font(.system(size: 12, weight: .regular, design: .rounded))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
                .frame(maxWidth: 320)
            Text(l.text((browser.previewFailure ?? .cannotDecode).rawValue))
                .font(.callout).foregroundStyle(.secondary)
                .multilineTextAlignment(.center).frame(maxWidth: 360)
            HStack {
                Button(l.text("menu.reveal")) { browser.revealInFinder() }
                Button(l.text("button.openImage")) { browser.chooseImage(l) }
            }
            .buttonStyle(.bordered).controlSize(.small)
        }
        .padding(30)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(l.text("canvas.noPreview")) \(selected.name). \(l.text((browser.previewFailure ?? .cannotDecode).rawValue))")
        .accessibilityIdentifier("canvas.unavailable.\(selected.name)")
    }

    private func statusLine(absoluteZoomPercent: Int?, availableWidth: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: 18)
        return LumaGlassSurface(role: .standard, shape: shape) {
            VStack(spacing: 2) {
                if browser.hasMultiplePDFPages {
                    HStack(spacing: 8) {
                        LumaIconButton(kind: .previousPage, label: l.text("pdf.previousPage")) { browser.previousPage() }
                            .disabled(!browser.hasPreviousPage)
                            .help(l.text("pdf.previousPage") + " (↑ / Fn + ↑)")
                            .accessibilityIdentifier("pdf.previousPage")
                        Button {
                            showPDFPagePicker(l)
                        } label: {
                            Text(l.text("pdf.pagePosition", browser.pdfPageIndex + 1, browser.pdfPageCount))
                                .font(.system(size: 12, weight: .medium))
                                .monospacedDigit()
                        }
                        .controlSize(.small)
                        .help(l.text("pdf.goToPage"))
                        .accessibilityHint(l.text("pdf.goToPage"))
                        .accessibilityIdentifier("pdf.pagePosition")
                        LumaIconButton(kind: .nextPage, label: l.text("pdf.nextPage")) { browser.nextPage() }
                            .disabled(!browser.hasNextPage)
                            .help(l.text("pdf.nextPage") + " (↓ / Fn + ↓)")
                            .accessibilityIdentifier("pdf.nextPage")
                    }
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("pdf.navigation")
                }
                fileStatusLine(absoluteZoomPercent: absoluteZoomPercent)
            }
            // Keep the capsule anchored while filenames, positions, zoom values and
            // HDR availability change during navigation. Only window resizing may
            // change its width.
            .frame(width: statusContentWidth(in: availableWidth))
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        } legacy: { content in
            content.background(.ultraThinMaterial, in: shape)
        }
        .padding(14)
        .opacity(browser.selectedFile == nil && browser.displayStatusMessage(l) == nil ? 0 : 1)
    }

    private func fileStatusLine(absoluteZoomPercent: Int?) -> some View {
        HStack(spacing: 8) {
            if let selected = browser.selectedFile {
                Text(selected.name)
                    .lineLimit(1)
                    .truncationMode(.middle)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if !browser.hasMultiplePDFPages {
                    statusDot
                    Text(browser.isScanning ? "…" : browser.folderPosition(l))
                        .monospacedDigit()
                        .frame(width: 54, alignment: .center)
                }
                statusDot
                Text(absoluteZoomPercent.map { "\($0)%" } ?? "—")
                    .monospacedDigit()
                    .frame(width: 36, alignment: .trailing)
                HDRSwitchSlot(
                    isShown: showsHDRToggle,
                    isOn: browser.showsHDR,
                    help: l.text("hdr.toggleHelp"),
                    label: l.text("menu.showHDR"),
                    value: l.text(browser.showsHDR ? "hdr.switch.on" : "hdr.switch.off"),
                    action: { browser.toggleHDRDisplay() }
                )
                if let message = browser.displayStatusMessage(l) {
                    statusDot
                    Text(message)
                        .lineLimit(1)
                }
            } else if let message = browser.displayStatusMessage(l) {
                Text(message)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .font(.system(size: 10.5, weight: .medium, design: .rounded))
        .foregroundStyle(.secondary)
        // A combined status line gives VoiceOver one concise announcement and
        // gives the multi-window UI gate a stable way to wait for folder
        // indexing before it sends a navigation command.
        .accessibilityElement(children: showsHDRToggle ? .contain : .combine)
        .accessibilityIdentifier("image.status")
        .accessibilityLabel(browser.statusAccessibilityLabel(l))
        .accessibilityValue(absoluteZoomPercent.map { "\($0)%" } ?? "")
    }

    private var statusDot: some View {
        Circle().fill(.secondary.opacity(0.45)).frame(width: 2.5, height: 2.5)
    }

    private var showsHDRToggle: Bool {
        browser.hdrPhotoDescription != nil
    }

    /// A fixed content width prevents the centered capsule from moving while
    /// navigating. It still responds to resizing, with a compact minimum for
    /// the smallest supported document windows.
    private func statusContentWidth(in availableWidth: CGFloat) -> CGFloat {
        guard availableWidth.isFinite, availableWidth > 0 else { return 340 }
        let preferred = min(440, max(340, availableWidth * 0.42))
        return min(preferred, max(280, availableWidth - 28))
    }

    /// `zoom == 1` means “fit this window”; it is not inherently 100%. The value shown
    /// to the user instead compares current on-screen image pixels with the source file's
    /// original pixel dimensions, so it remains meaningful across differently sized photos.
    private func absoluteZoomPercent(
        for image: NSImage,
        in container: CGSize,
        rotation: QuarterTurn,
        zoom: CGFloat
    ) -> Int? {
        guard let original = browser.originalPixelSize,
              original.width > 0, original.height > 0 else { return nil }
        guard let decodedSize = ViewerGeometry.decodedSize(for: image),
              let fitted = ViewerGeometry.canvasLayout(
                  imageSize: decodedSize,
                  viewportSize: container,
                  rotation: rotation,
                  zoom: zoom,
                  canvasScale: canvasScale
              )?.unrotatedImageSize else { return nil }
        let displayed = CGSize(
            // SwiftUI layout uses points; the source dimensions are physical
            // pixels. Include the display backing scale for an absolute value.
            width: fitted.width * (browser.isPDF ? 1 : displayScale),
            height: fitted.height * (browser.isPDF ? 1 : displayScale)
        )
        let scale = min(displayed.width / original.width, displayed.height / original.height)
        guard scale.isFinite, scale >= 0 else { return nil }
        return Int((scale * 100).rounded())
    }

    private func renderRequest(for container: CGSize) -> ImageRenderRequest {
        let url = browser.selectedURL
        let sourceSize = browser.originalPixelSize
        let limit = ImageRenderRequest.pixelLimit(for: url, sourcePixelSize: sourceSize)
        let zoomDemand = min(max(browser.zoom, 1), 4)
        var demand = max(container.width, container.height) * displayScale * zoomDemand * 1.25
        if limit > ImageRenderRequest.standardPixelLimit, let sourceSize,
           let layout = ViewerGeometry.canvasLayout(imageSize: sourceSize,
               viewportSize: container, rotation: browser.quarterTurn, zoom: browser.zoom,
               canvasScale: canvasScale) {
            // A narrow screenshot can fill the viewport height without
            // filling its width. Scale the requested pixels with the image,
            // including the part outside the viewport that can be scrolled to.
            demand = max(layout.unrotatedImageSize.width, layout.unrotatedImageSize.height) * displayScale
        }
        let calculatedTarget = demand.isFinite ? Int(min(CGFloat(limit), max(1_024, demand.rounded(.up)))) : 1_024
        return ImageRenderRequest(
            url: url,
            maxPixelSize: calculatedTarget,
            selectionGeneration: browser.selectionGeneration,
            pageIndex: browser.pdfPageIndex,
            sourcePixelSize: sourceSize
        )
    }

    private func prepareImageLoad(for request: ImageRenderRequest) {
        guard activeRequest != request else { return }
        if pendingFrame?.request.selectionGeneration != request.selectionGeneration { pendingFrame = nil }
        if activeRequest?.url == request.url,
           activeRequest?.selectionGeneration != request.selectionGeneration {
            // A same-path reopen may follow an external edit. Do not stamp an
            // optimistic old preview with the new selection's identity. Keep
            // this decision through the metadata-driven window resize too.
            previewSuppressedGeneration = request.selectionGeneration
        }
        activeRequest = request
        guard request.url != nil else {
            presentedFrame = nil
            isLoading = false
            return
        }

        if presentedFrame?.matches(request) != true {
            if canPresentSelection(for: request), let preview = navigationPreview(for: request) {
                present(preview, for: request, isDecoded: false)
            } else if let frame = presentedFrame, !canRetain(frame, for: request) {
                presentedFrame = nil
            }
        }
        isLoading = true
    }

    private func navigationPreview(for request: ImageRenderRequest) -> NSImage? {
        guard browser.isSequentialSelection, previewSuppressedGeneration != request.selectionGeneration,
              request.pageIndex == 0, let url = request.url else { return nil }
        return ImageMemoryCache.shared.hotNavigationPreview(for: url)
    }

    private func canRetain(_ frame: PresentedCanvasFrame, for request: ImageRenderRequest) -> Bool {
        browser.isSequentialSelection && !browser.imageLoadFailed && request.url != nil
            && frame.documentOpenRevision == browser.documentOpenRevision
    }

    private func canPresentSelection(for request: ImageRenderRequest) -> Bool {
        fitPresentedSelection == nil || browser.sizeReadGeneration == request.selectionGeneration
    }

    private func present(_ image: NSImage, for request: ImageRenderRequest, isDecoded: Bool) {
        let startsSelection = presentedFrame?.matches(request) != true
        presentedFrame = PresentedCanvasFrame(image: image, request: request,
                                              documentOpenRevision: browser.documentOpenRevision,
                                              isDecoded: isDecoded, viewport: currentViewport)
        if startsSelection { fitPresentedSelection?(request) }
    }

    private func presentDecoded(_ decoded: RenderedImageFrame, for request: ImageRenderRequest) {
        present(decoded.image, for: request, isDecoded: true)
        browser.reportDisplayedFingerprint(decoded.sourceFingerprint)
        browser.reportImageLoadResult(isAvailable: true)
    }

    private func releaseDisplayedImage() {
        activeRequest = nil
        presentedFrame = nil
        pendingFrame = nil
        animatedImage = nil
        animatedGeneration = nil
        liveMagnificationZoom = nil
        isLoading = false
        loadingIndicatorGeneration = nil
    }

    private func loadImage(for request: ImageRenderRequest) async {
        let selection = ImageRenderMetrics.Selection(window: metricsWindow, generation: request.selectionGeneration)
        let outcome = await ImageRenderCoordinator.shared.render(request, selection: selection)
        guard !Task.isCancelled, activeRequest == request, !browser.isCanvasRenderingSuspended,
              browser.selectionGeneration == request.selectionGeneration,
              browser.selectedURL == request.url else { return }
        switch outcome {
        case .rendered(let decoded):
            if canPresentSelection(for: request) {
                pendingFrame = nil
                presentDecoded(decoded, for: request)
            } else {
                // The existing canvas can stay visible until both pixels and
                // window geometry are ready for the same selection.
                pendingFrame = PendingCanvasFrame(decoded: decoded, request: request)
            }
        case .failed(let failure, let fingerprint):
            pendingFrame = nil
            // A failed resolution upgrade leaves an already decoded image usable.
            let hasDecodedFrame = presentedFrame?.isDecoded == true && presentedFrame?.matches(request) == true
            if !hasDecodedFrame {
                presentedFrame = nil
                // A visible error state also identifies the file being shown,
                // so a damaged but still present image can be moved to Trash.
                browser.reportDisplayedFingerprint(fingerprint)
            }
            browser.reportImageLoadResult(isAvailable: hasDecodedFrame, failure: failure)
        case .cancelled:
            return
        }
        isLoading = false
    }
}

/// A dedicated vector badge rather than ordinary status text. It stays visible
/// for every recognized HDR photo and doubles as a bright/dim on-off control.
private struct HDRStatusBadgeIcon: View {
    let isOn: Bool

    var body: some View {
        // Draw the badge with SwiftUI primitives instead of a catalog lookup.
        // This keeps the status control visible in the Command Line Tools
        // release build, which does not run actool, as well as in Xcode builds.
        Text("HDR")
            .font(.system(size: 7.2, weight: .black, design: .rounded))
            .tracking(-0.2)
            .foregroundStyle(isOn ? Color.primary : Color.secondary)
            .frame(width: 24, height: 13)
            .overlay {
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .strokeBorder(
                        isOn ? Color.primary : Color.secondary,
                        lineWidth: 1.15
                    )
            }
            .opacity(isOn ? 1 : 0.48)
            .accessibilityHidden(true)
    }
}

/// Reserves the same trailing width for HDR and non-HDR neighbours. Without the
/// reservation, crossing into an HDR photo would move the zoom and position
/// fields even though the outer capsule itself had a fixed width.
private struct HDRSwitchSlot: View {
    let isShown: Bool
    let isOn: Bool
    let help: String
    let label: String
    let value: String
    let action: () -> Void

    var body: some View {
        Group {
            if isShown {
                HStack(spacing: 8) {
                    Circle()
                        .fill(.secondary.opacity(0.45))
                        .frame(width: 2.5, height: 2.5)
                    Button(action: action) {
                        HDRStatusBadgeIcon(isOn: isOn)
                    }
                    .buttonStyle(.plain)
                    .help(help)
                    .accessibilityLabel(label)
                    .accessibilityValue(value)
                    .accessibilityIdentifier("image.hdrToggle")
                }
            } else {
                Color.clear
                    .accessibilityHidden(true)
            }
        }
        .frame(width: 35, height: 18, alignment: .trailing)
    }
}

/// Track the bottom edge without intercepting image clicks, scrolling or keys.
/// NSTrackingArea is available on Monterey; no application-wide monitor is needed.
private struct StatusHoverRegion: NSViewRepresentable {
    var onHover: (Bool) -> Void
    func makeNSView(context: Context) -> TrackingView { TrackingView(onHover: onHover) }
    func updateNSView(_ view: TrackingView, context: Context) { view.onHover = onHover }

    final class TrackingView: NSView {
        var onHover: (Bool) -> Void
        init(onHover: @escaping (Bool) -> Void) { self.onHover = onHover; super.init(frame: .zero) }
        required init?(coder: NSCoder) { nil }
        override func hitTest(_ point: NSPoint) -> NSView? { nil }
        override func updateTrackingAreas() {
            super.updateTrackingAreas()
            trackingAreas.forEach(removeTrackingArea)
            addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect], owner: self))
        }
        override func mouseEntered(with event: NSEvent) { onHover(true) }
        override func mouseExited(with event: NSEvent) { onHover(false) }
    }
}
