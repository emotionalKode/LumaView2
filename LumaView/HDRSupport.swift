import AppKit
import CoreImage
import CoreImage.CIFilterBuiltins
import ImageIO
import Metal
import QuartzCore

/// The dynamic-range classification comes from Core Image's successful HDR
/// expansion, never from a filename alone. A normal high-bit-depth or wide-gamut
/// image therefore remains ordinary SDR content.
enum HDRPhotoKind: String, Equatable, Sendable {
    case gainMap
    case native
}

enum HDRDisplayAvailability {
    static let minimumEnhancedHeadroom: CGFloat = 1.01

    static func isAvailable(_ headroom: CGFloat?) -> Bool {
        guard let headroom, headroom.isFinite else { return false }
        return headroom > minimumEnhancedHeadroom
    }
}

/// Lightweight threshold monitor for displays whose EDR headroom becomes
/// available after launch, wake or an HDR mode transition. It is active only
/// while its owner says monitoring is useful and reports only availability
/// transitions, never continuous headroom fluctuations.
@MainActor
final class HDRAvailabilityMonitor {
    private let intervalNanoseconds: UInt64
    private var task: Task<Void, Never>?
    private var observation: Bool?

    init(intervalNanoseconds: UInt64 = 300_000_000) {
        self.intervalNanoseconds = intervalNanoseconds
    }

    deinit {
        task?.cancel()
    }

    func update(
        isEligible: Bool,
        availability: @escaping @MainActor () -> Bool,
        didChange: @escaping @MainActor () -> Void
    ) {
        guard isEligible else {
            stop()
            return
        }
        let current = availability()
        if task == nil {
            observation = current
            start(availability: availability, didChange: didChange)
        } else if current != observation {
            observation = current
            didChange()
        }
    }

    /// Starts a new observation after lifecycle notifications that may have
    /// changed the display environment while polling was suspended.
    func resynchronize(
        isEligible: Bool,
        availability: @escaping @MainActor () -> Bool,
        didChange: @escaping @MainActor () -> Void
    ) {
        stop()
        update(isEligible: isEligible, availability: availability, didChange: didChange)
    }

    func stop() {
        task?.cancel()
        task = nil
        observation = nil
    }

    private func start(
        availability: @escaping @MainActor () -> Bool,
        didChange: @escaping @MainActor () -> Void
    ) {
        let interval = intervalNanoseconds
        task = Task { [weak self] in
            while !Task.isCancelled {
                do { try await Task.sleep(nanoseconds: interval) }
                catch { return }
                guard let self, !Task.isCancelled else { return }
                let current = availability()
                guard current != observation else { continue }
                observation = current
                didChange()
            }
        }
    }
}

struct HDRPhotoDescription: Equatable, Sendable {
    let kind: HDRPhotoKind
    let contentHeadroom: Float
    let hasGainMap: Bool
}

/// Core Image objects are immutable render descriptions. The decoder publishes
/// a fully constructed value and the UI only creates derived images from it.
final class HDRPhotoSource: @unchecked Sendable {
    let image: CIImage
    let description: HDRPhotoDescription
    let imageSize: CGSize
    let identifier = UUID()

    init(image: CIImage, description: HDRPhotoDescription, imageSize: CGSize) {
        self.image = image
        self.description = description
        self.imageSize = imageSize
    }
}

enum HDRPhotoDecoder {
    private final class DescriptionBox: NSObject {
        let value: HDRPhotoDescription
        init(_ value: HDRPhotoDescription) {
            self.value = value
        }
    }

    private final class DescriptionCache: NSCache<NSString, DescriptionBox>, @unchecked Sendable {}

    private static let descriptionCache: DescriptionCache = {
        let cache = DescriptionCache()
        cache.countLimit = 128
        return cache
    }()
    private static let supportedExtensions: Set<String> = [
        "jpg", "jpeg", "jpe", "jfif", "heic", "heif", "avif"
    ]

    /// Expanding to HDR asks the OS to decode and combine any supported gain map.
    /// The reported content headroom is the authority used by the renderer and
    /// inspector. Unsupported extensions and older systems deliberately return no
    /// HDR source, leaving the established ImageIO/AppKit SDR renderer in charge.
    static func load(
        from url: URL,
        isCancelled: @escaping @Sendable () -> Bool = { false }
    ) -> HDRPhotoSource? {
        guard !isCancelled(), #available(macOS 15.0, *),
              supportedExtensions.contains(url.pathExtension.lowercased()) else { return nil }
        let options: [CIImageOption: Any] = [.expandToHDR: true]
        guard let image = CIImage(contentsOf: url, options: options), !isCancelled() else { return nil }
        let headroom = image.contentHeadroom
        guard headroom.isFinite, headroom > 1.01 else { return nil }

        let auxiliary = CIImage(contentsOf: url, options: [.auxiliaryHDRGainMap: true])
        let hasGainMap = auxiliary != nil
        guard !isCancelled() else { return nil }
        let orientation = (image.properties[kCGImagePropertyOrientation as String] as? NSNumber)?.int32Value ?? 1
        let oriented = image.oriented(forExifOrientation: orientation)
        let imageSize = oriented.extent.size
        guard !isCancelled(), imageSize.width > 0, imageSize.height > 0 else { return nil }
        let description = HDRPhotoDescription(
            kind: hasGainMap ? .gainMap : .native,
            contentHeadroom: headroom,
            hasGainMap: hasGainMap
        )
        store(description, for: url)
        return HDRPhotoSource(image: image, description: description, imageSize: imageSize)
    }

    static func probe(
        from url: URL,
        isCancelled: @escaping @Sendable () -> Bool = { false }
    ) -> HDRPhotoDescription? {
        if let key = cacheKey(for: url), let cached = descriptionCache.object(forKey: key) {
            return cached.value
        }
        guard let description = load(from: url, isCancelled: isCancelled)?.description else { return nil }
        store(description, for: url)
        return description
    }

    private static func cacheKey(for url: URL) -> NSString? {
        guard let fingerprint = try? ImageMemoryCache.observedFingerprint(for: url) else { return nil }
        return "\(fingerprint)#\(url.path)" as NSString
    }

    private static func store(_ description: HDRPhotoDescription, for url: URL) {
        guard let key = cacheKey(for: url) else { return }
        descriptionCache.setObject(DescriptionBox(description), forKey: key)
    }
}

enum HDRDisplayFallback: String, Equatable, Sendable {
    case preferenceDisabled
    case windowInactive
    case displayUnavailable
    case rendererUnavailable
    case renderFailed
}

struct HDRDisplayOutcome: Equatable, Sendable {
    let isEnhanced: Bool
    let fallback: HDRDisplayFallback?
}

/// A thin render description passed to the canvas. Geometry and input handling
/// remain in TrackpadImageView; this type only tells its presentation layer what
/// to draw and which system dynamic-range APIs to request.
struct HDRPhotoPresentation: @unchecked Sendable {
    let source: HDRPhotoSource
    let imageSize: CGSize
    let allowsHDR: Bool
    let isActive: Bool
}

private struct HDRRenderKey: Equatable {
    let source: UUID
    let imageSize: CGSize
    let rotation: QuarterTurn
    let viewport: ImageViewportState
    let canvasScale: CGFloat
    let bounds: CGSize
    let backingScale: CGFloat
    let targetHeadroom: Float
}

/// Presents an HDR-capable image into one transparent, floating-point EDR layer.
/// Core Image performs decode, gain-map expansion, tiling and tone mapping. The
/// layer is sized to the view rather than the source, so changing zoom does not
/// allocate another full-resolution source bitmap.
@MainActor
final class HDRMetalPresenter {
    static let sharedDevice = MTLCreateSystemDefaultDevice()

    let layer: CAMetalLayer
    private let context: CIContext
    private let queue: MTLCommandQueue
    private var lastKey: HDRRenderKey?

    init?() {
        guard #available(macOS 15.0, *),
              let device = Self.sharedDevice,
              let queue = device.makeCommandQueue(),
              let workingSpace = CGColorSpace(name: CGColorSpace.extendedLinearSRGB) else { return nil }
        let layer = CAMetalLayer()
        layer.device = device
        layer.pixelFormat = .rgba16Float
        layer.framebufferOnly = false
        layer.isOpaque = false
        layer.maximumDrawableCount = 2
        layer.wantsExtendedDynamicRangeContent = false
        layer.toneMapMode = .never
        self.layer = layer
        self.queue = queue
        self.context = CIContext(mtlDevice: device, options: [
            .workingColorSpace: workingSpace,
            .cacheIntermediates: false
        ])
    }

    func install(in host: NSView) {
        host.wantsLayer = true
        layer.frame = host.bounds
        layer.isHidden = true
        if layer.superlayer !== host.layer {
            host.layer?.addSublayer(layer)
        }
    }

    func remove() {
        layer.removeFromSuperlayer()
        lastKey = nil
    }

    func hide() {
        layer.isHidden = true
    }

    /// Forces the next draw to submit a fresh drawable. Display wake, window
    /// activation and EDR-availability transitions can invalidate a previously
    /// presented CAMetalLayer even when its render key has not changed.
    func invalidate() {
        layer.isHidden = true
        lastKey = nil
    }

    func draw(_ presentation: HDRPhotoPresentation, rotation: QuarterTurn,
              viewport: ImageViewportState, canvasScale: CGFloat,
              hostBounds: CGRect, displayScale: CGFloat,
              availableHeadroom: Float) -> HDRDisplayOutcome {
        guard #available(macOS 15.0, *) else {
            return HDRDisplayOutcome(isEnhanced: false, fallback: .rendererUnavailable)
        }
        guard hostBounds.width > 0, hostBounds.height > 0,
              displayScale.isFinite, displayScale > 0 else {
            return HDRDisplayOutcome(isEnhanced: false, fallback: .rendererUnavailable)
        }
        let maximum = max(1, availableHeadroom)
        let canEnhance = presentation.allowsHDR && presentation.isActive
        let enhanced = canEnhance && maximum > 1.01
        // Keep the full source headroom in the drawable and let QuartzCore map
        // it against the display's live EDR headroom. This also adapts when the
        // screen brightness or HDR mode changes without reading the file again.
        // The explicit Core Image tone map is reserved for the SDR comparison.
        let target = enhanced ? presentation.source.description.contentHeadroom : 1
        let sdrFallback: HDRDisplayFallback? = enhanced ? nil
            : (!presentation.allowsHDR ? .preferenceDisabled
                : (!presentation.isActive ? .windowInactive
                    : (maximum <= 1.01 ? .displayUnavailable : nil)))
        let key = HDRRenderKey(
            source: presentation.source.identifier,
            imageSize: presentation.imageSize,
            rotation: rotation,
            viewport: viewport,
            canvasScale: canvasScale,
            bounds: hostBounds.size,
            backingScale: displayScale,
            targetHeadroom: target
        )
        if key == lastKey, !layer.isHidden {
            layer.frame = hostBounds
            return outcome(enhanced: enhanced, fallback: sdrFallback)
        }
        guard let commandBuffer = queue.makeCommandBuffer(),
              let outputSpace = CGColorSpace(name: enhanced
                ? CGColorSpace.extendedLinearDisplayP3
                : CGColorSpace.sRGB),
              let image = Self.renderedImage(
                presentation.source.image,
                headroom: presentation.source.description.contentHeadroom,
                target: target,
                imageSize: presentation.imageSize,
                rotation: rotation,
                viewport: viewport,
                canvasScale: canvasScale,
                hostBounds: hostBounds,
                displayScale: displayScale
              ) else {
            layer.isHidden = true
            lastKey = nil
            return HDRDisplayOutcome(isEnhanced: false, fallback: .renderFailed)
        }

        let pixelBounds = CGRect(
            x: 0, y: 0,
            width: round(hostBounds.width * displayScale),
            height: round(hostBounds.height * displayScale)
        )
        layer.frame = hostBounds
        layer.contentsScale = displayScale
        layer.drawableSize = pixelBounds.size
        layer.colorspace = outputSpace
        layer.wantsExtendedDynamicRangeContent = enhanced
        layer.toneMapMode = enhanced ? .automatic : .never
        layer.isHidden = false
        guard let drawable = layer.nextDrawable() else {
            layer.isHidden = true
            lastKey = nil
            return HDRDisplayOutcome(isEnhanced: false, fallback: .rendererUnavailable)
        }
        context.render(image, to: drawable.texture, commandBuffer: commandBuffer,
                       bounds: pixelBounds, colorSpace: outputSpace)
        commandBuffer.present(drawable)
        commandBuffer.commit()
        lastKey = key
        return outcome(enhanced: enhanced, fallback: sdrFallback)
    }

    private func outcome(enhanced: Bool, fallback: HDRDisplayFallback?) -> HDRDisplayOutcome {
        if enhanced { return HDRDisplayOutcome(isEnhanced: true, fallback: nil) }
        return HDRDisplayOutcome(isEnhanced: false, fallback: fallback)
    }

    /// Converts a display-ready Core Image graph without ever materializing an
    /// eight-bit source intermediate. System tone mapping is used whenever the
    /// requested display headroom is below the decoded content headroom.
    static func renderedImage(
        _ source: CIImage,
        headroom: Float,
        target: Float,
        imageSize: CGSize,
        rotation: QuarterTurn,
        viewport: ImageViewportState,
        canvasScale: CGFloat,
        hostBounds: CGRect,
        displayScale: CGFloat
    ) -> CIImage? {
        guard #available(macOS 15.0, *) else { return nil }
        guard let layout = ImageViewportGeometry.layout(
            imageSize: imageSize,
            viewportSize: hostBounds.size,
            rotation: rotation,
            zoom: viewport.zoom,
            canvasScale: canvasScale
        ), let displayedRect = ImageViewportGeometry.imageRect(
            imageSize: imageSize,
            viewportSize: hostBounds.size,
            rotation: rotation,
            state: viewport,
            canvasScale: canvasScale
        ) else { return nil }

        var mapped = source
        if headroom > target + 0.001 {
            let toneMap = CIFilter.toneMapHeadroom()
            toneMap.inputImage = source
            toneMap.sourceHeadroom = headroom
            toneMap.targetHeadroom = target
            guard let output = toneMap.outputImage else { return nil }
            mapped = output
        }
        if target <= 1.001 {
            // Tone mapping normalizes luminance to the SDR target. A very
            // saturated component can still land just outside the RGB gamut
            // after matrix conversion; ordinary SDR surfaces clip those
            // components, whereas a floating-point layer would preserve them.
            let clamp = CIFilter.colorClamp()
            clamp.inputImage = mapped
            clamp.minComponents = CIVector(x: 0, y: 0, z: 0, w: 0)
            clamp.maxComponents = CIVector(x: 1, y: 1, z: 1, w: 1)
            guard let output = clamp.outputImage else { return nil }
            mapped = output
        }

        let orientation = (source.properties[kCGImagePropertyOrientation as String] as? NSNumber)?.int32Value ?? 1
        let oriented = mapped.oriented(forExifOrientation: orientation)
        let unrotated = layout.unrotatedImageSize
        let xScale = unrotated.width / imageSize.width * displayScale
        let yScale = unrotated.height / imageSize.height * displayScale
        guard xScale.isFinite, yScale.isFinite, xScale > 0, yScale > 0 else { return nil }

        let outputCenter = CGPoint(
            x: displayedRect.midX * displayScale,
            y: (hostBounds.height - displayedRect.midY) * displayScale
        )
        let transform = CGAffineTransform(translationX: outputCenter.x, y: outputCenter.y)
            .rotated(by: -CGFloat(rotation.rawValue) * .pi / 2)
            .scaledBy(x: xScale, y: yScale)
            .translatedBy(x: -oriented.extent.midX, y: -oriented.extent.midY)
        let placed = oriented.transformed(by: transform)
        let pixelBounds = CGRect(
            x: 0, y: 0,
            width: round(hostBounds.width * displayScale),
            height: round(hostBounds.height * displayScale)
        )
        let clear = CIImage(color: CIColor(red: 0, green: 0, blue: 0, alpha: 0)).cropped(to: pixelBounds)
        return placed.cropped(to: pixelBounds).composited(over: clear)
    }
}
