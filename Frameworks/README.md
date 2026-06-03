# Transpiler static libraries (reference only)

iOS/macOS transpiler binaries are built by `make libs` / `make libs-ios` into:

- `build/install/` — macOS (MetalToy)
- `build/install-ios/` — iOS device (MetalToyKit)
- `build/install-iossim/` — iOS Simulator (MetalToyKit)

MetalToyKit links them via **Other Linker Flags** (`-lglslang`, …), not as files in this folder.
After `make libs-ios`, Xcode may also show the `build/install-ios/lib` group (optional path).
