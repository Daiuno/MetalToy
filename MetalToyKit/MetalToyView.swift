import MetalKit
import simd
import UIKit

/// Public entry point for embedding a single-pass Shadertoy Image shader in UIKit.
///
/// Playback is driven by `MTKView` display sync. Use `start()` / `pause()` / `stop()` to control rendering.
@objc(MTKMetalToyView)
public final class MetalToyView: UIView {
    private let metalView: MTKView
    private let renderer: ImagePassRenderer?

    /// `true` when GLSL transpiled and the Metal pipeline was created successfully.
    public private(set) var isShaderReady: Bool = false

    /// Last transpile or Metal compile error message, if any.
    public private(set) var lastCompileError: String?

    /// Shadertoy `iMouse` (pixels, origin bottom-left). Default `(-1,-1,-1,-1)`.
    public var mouse: SIMD4<Float> {
        get { renderer?.mouse ?? SIMD4(-1, -1, -1, -1) }
        set { renderer?.mouse = newValue }
    }

    /// Target display refresh rate for the underlying `MTKView`.
    public var preferredFramesPerSecond: Int {
        get { metalView.preferredFramesPerSecond }
        set { metalView.preferredFramesPerSecond = newValue }
    }

    /// Create a view that renders one Shadertoy Image-pass GLSL source.
    /// - Parameters:
    ///   - frame: Initial frame in the superview coordinate system.
    ///   - glslSource: Full GLSL including `mainImage` (Image tab body).
    public init(frame: CGRect, glslSource: String) {
        let device = MTLCreateSystemDefaultDevice()
        let mtkView = MTKView(frame: frame, device: device)
        self.metalView = mtkView

        if let renderer = ImagePassRenderer(mtkView: mtkView, glslSource: glslSource) {
            self.renderer = renderer
            self.isShaderReady = true
            self.lastCompileError = nil
        } else {
            self.renderer = nil
            self.isShaderReady = false
            self.lastCompileError = Self.compileFailureMessage(for: glslSource)
        }

        super.init(frame: frame)
        backgroundColor = .black
        metalView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        metalView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(metalView)
        NSLayoutConstraint.activate([
            metalView.leadingAnchor.constraint(equalTo: leadingAnchor),
            metalView.trailingAnchor.constraint(equalTo: trailingAnchor),
            metalView.topAnchor.constraint(equalTo: topAnchor),
            metalView.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])
    }

    public convenience init(glslSource: String) {
        self.init(frame: .zero, glslSource: glslSource)
    }

    @available(*, unavailable)
    public required init?(coder: NSCoder) {
        fatalError("MetalToyView does not support init(coder:)")
    }

    /// Begin display-linked rendering. Resumes from pause; after `stop()`, time restarts from zero.
    public func start() {
        guard isShaderReady else { return }
        renderer?.resetPlaybackClock()
        metalView.isPaused = false
    }

    /// Pause rendering; `iTime` stops advancing until `start()` is called again.
    public func pause() {
        metalView.isPaused = true
    }

    /// Stop rendering and reset the playback clock. Does not release GPU resources.
    public func stop() {
        metalView.isPaused = true
        renderer?.resetPlaybackClock()
    }

    private static func compileFailureMessage(for glslSource: String) -> String {
        let trimmed = glslSource.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return "GLSL source is empty." }
        let (_, err) = SPIRVTranslator.compileToMSL(trimmed)
        return err ?? "Failed to compile shader."
    }
}
