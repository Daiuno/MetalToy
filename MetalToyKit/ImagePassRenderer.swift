import Foundation
import Metal
import MetalKit
import simd

/// Single Image-pass Shadertoy renderer (no Buffer A–D). Internal to MetalToyKit.
final class ImagePassRenderer: NSObject, MTKViewDelegate {
    private let device: MTLDevice
    private let queue: MTLCommandQueue
    private weak var mtkView: MTKView?

    private var pipeline: MTLRenderPipelineState?
    private let dummyTexture: MTLTexture
    private let vertexBuffer: MTLBuffer
    private let uniformBuffer: MTLBuffer
    private let channelSampler: MTLSamplerState

    private var startTime: CFTimeInterval = 0
    private var lastFrameTime: CFTimeInterval = 0
    private var frameIndex: Int32 = 0
    var mouse: SIMD4<Float> = SIMD4(-1, -1, -1, -1)

    init?(mtkView: MTKView, glslSource: String) {
        let source = glslSource.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !source.isEmpty else { return nil }

        guard let device = MTLCreateSystemDefaultDevice(),
              let queue = device.makeCommandQueue() else { return nil }
        self.device = device
        self.queue = queue
        self.mtkView = mtkView

        let desc = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .bgra8Unorm, width: 1, height: 1, mipmapped: false)
        desc.usage = [.shaderRead]
        guard let dummy = device.makeTexture(descriptor: desc) else { return nil }
        let black: [UInt8] = [0, 0, 0, 255]
        dummy.replace(region: MTLRegionMake2D(0, 0, 1, 1),
                      mipmapLevel: 0, withBytes: black, bytesPerRow: 4)
        self.dummyTexture = dummy

        let vertices: [SIMD2<Float>] = [
            SIMD2(-1, -1), SIMD2(1, -1), SIMD2(-1, 1), SIMD2(1, 1),
        ]
        guard let vbuf = device.makeBuffer(
            bytes: vertices,
            length: MemoryLayout<SIMD2<Float>>.stride * vertices.count,
            options: [.storageModeShared]
        ) else { return nil }
        self.vertexBuffer = vbuf

        guard let ubuf = device.makeBuffer(
            length: MemoryLayout<Uniforms>.stride,
            options: [.storageModeShared]
        ) else { return nil }
        self.uniformBuffer = ubuf

        let samplerDesc = MTLSamplerDescriptor()
        samplerDesc.minFilter = .linear
        samplerDesc.magFilter = .linear
        samplerDesc.sAddressMode = .clampToEdge
        samplerDesc.tAddressMode = .clampToEdge
        guard let sampler = device.makeSamplerState(descriptor: samplerDesc) else { return nil }
        self.channelSampler = sampler

        super.init()

        guard let pipeline = Self.compilePipeline(
            device: device,
            source: source,
            pixelFormat: mtkView.colorPixelFormat
        ) else { return nil }
        self.pipeline = pipeline

        mtkView.device = device
        mtkView.colorPixelFormat = .bgra8Unorm
        mtkView.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1)
        mtkView.framebufferOnly = true
        mtkView.preferredFramesPerSecond = 60
        mtkView.enableSetNeedsDisplay = false
        mtkView.isPaused = true
        mtkView.delegate = self
    }

    private static func compilePipeline(
        device: MTLDevice,
        source: String,
        pixelFormat: MTLPixelFormat
    ) -> MTLRenderPipelineState? {
        let (msl, error) = SPIRVTranslator.compileToMSL(source)
        guard let fullMSL = msl else {
            NSLog("MetalToyKit transpile failed: %@", error ?? "unknown")
            return nil
        }
        do {
            let library = try device.makeLibrary(source: fullMSL, options: nil)
            guard let vfn = library.makeFunction(name: "vertexShader"),
                  let ffn = library.makeFunction(name: "fragmentShader") else {
                NSLog("MetalToyKit: missing vertexShader/fragmentShader entry points")
                return nil
            }
            let desc = MTLRenderPipelineDescriptor()
            desc.vertexFunction = vfn
            desc.fragmentFunction = ffn
            desc.colorAttachments[0].pixelFormat = pixelFormat
            return try device.makeRenderPipelineState(descriptor: desc)
        } catch {
            NSLog("MetalToyKit Metal compile failed: %@", "\(error)")
            return nil
        }
    }

    func resetPlaybackClock() {
        let now = CACurrentMediaTime()
        startTime = now
        lastFrameTime = now
        frameIndex = 0
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

    func draw(in view: MTKView) {
        guard let pipeline,
              let drawable = view.currentDrawable,
              let cmd = queue.makeCommandBuffer(),
              let rpd = view.currentRenderPassDescriptor,
              let enc = cmd.makeRenderCommandEncoder(descriptor: rpd) else { return }

        let now = CACurrentMediaTime()
        let elapsed = now - startTime
        let dt = now - lastFrameTime
        lastFrameTime = now
        frameIndex += 1

        let size = view.drawableSize
        var u = Uniforms()
        u.iResolution = (Float(size.width), Float(size.height), 1.0)
        u.iTime = Float(elapsed)
        u.iTimeDelta = Float(dt)
        u.iFrame = frameIndex
        u.iMouse = mouse
        u.iOffset = .zero
        u.iSampleRate = 44100
        u.iChannelTime = SIMD4(repeating: Float(elapsed))
        u.iDate = .zero
        let dummyRes = Uniforms.channelResolution(for: dummyTexture)
        u.iChannelResolution = (dummyRes, dummyRes, dummyRes, dummyRes)
        memcpy(uniformBuffer.contents(), &u, MemoryLayout<Uniforms>.size)

        enc.setRenderPipelineState(pipeline)
        enc.setVertexBuffer(vertexBuffer, offset: 0, index: 0)
        enc.setVertexBuffer(uniformBuffer, offset: 0, index: 1)
        enc.setFragmentBuffer(uniformBuffer, offset: 0, index: 0)
        for i in 0..<4 {
            enc.setFragmentTexture(dummyTexture, index: i)
            enc.setFragmentSamplerState(channelSampler, index: i)
        }
        enc.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
        enc.endEncoding()

        cmd.present(drawable)
        cmd.commit()
    }
}
