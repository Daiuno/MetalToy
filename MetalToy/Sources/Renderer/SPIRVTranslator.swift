import Foundation

enum SPIRVTranslator {

    static func compileToMSL(_ shadertoyGLSL: String) -> (msl: String?, error: String?) {
        var errorPtr: UnsafeMutablePointer<CChar>?
        let mslPtr = shadertoyGLSL.withCString { glslPtr in
            metaltoy_kit_compile_shadertoy_to_msl(glslPtr, &errorPtr)
        }
        defer {
            if let errorPtr { metaltoy_kit_free_cstring(errorPtr) }
            if let mslPtr {
                metaltoy_kit_free_cstring(UnsafeMutablePointer(mutating: mslPtr))
            }
        }
        if let mslPtr {
            return (String(cString: mslPtr), nil)
        }
        let message = errorPtr.map { String(cString: $0) } ?? "Unknown compilation error"
        return (nil, message)
    }

    static func detectUsedChannels(in source: String) -> [Bool] {
        (0..<4).map { source.contains("iChannel\($0)") }
    }
}
