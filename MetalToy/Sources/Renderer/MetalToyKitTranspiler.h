#pragma once

#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

/// Compile Shadertoy Image-pass GLSL to MSL. Returns heap-allocated UTF-8 string (free with metaltoy_kit_free_cstring).
const char *_Nullable metaltoy_kit_compile_shadertoy_to_msl(
    const char *_Nonnull glsl,
    char *_Nullable *_Nullable errorOut);

void metaltoy_kit_free_cstring(char *_Nullable string);

#ifdef __cplusplus
}
#endif
