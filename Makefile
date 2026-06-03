.PHONY: all libs libs-ios submodules clean distclean help

JOBS := $(shell sysctl -n hw.ncpu 2>/dev/null || echo 4)
ROOT := $(CURDIR)
BUILD := $(ROOT)/build
VENDOR := $(ROOT)/vendor
INSTALL := $(BUILD)/install
INSTALL_IOS := $(BUILD)/install-ios
INSTALL_IOSSIM := $(BUILD)/install-iossim

# Allow override: CMAKE=/path/to/cmake make libs-ios
# Xcode Run Script phases omit mise shims; check mise before Homebrew.
ifndef CMAKE
  ifneq ($(wildcard $(HOME)/.local/share/mise/shims/cmake),)
    CMAKE := $(HOME)/.local/share/mise/shims/cmake
  else ifneq ($(wildcard /opt/homebrew/bin/cmake),)
    CMAKE := /opt/homebrew/bin/cmake
  else ifneq ($(wildcard /usr/local/bin/cmake),)
    CMAKE := /usr/local/bin/cmake
  else
    CMAKE := cmake
  endif
endif

all: libs

help:
	@echo "MetalToy build helpers"
	@echo ""
	@echo "  make submodules  - init vendor/glslang and vendor/SPIRV-Cross (git submodules)"
	@echo "  make libs        - macOS transpiler libs -> build/install"
	@echo "  make libs-ios    - iOS 15+ device + simulator libs (MetalToyKit / MetalToyMobile)"
	@echo "  make clean       - remove build/"
	@echo "  make distclean   - clean + reset vendored trees"

submodules:
	@if [ ! -f $(VENDOR)/glslang/CMakeLists.txt ]; then \
		git submodule update --init --recursive; \
	fi

# SPIRV-Tools is fetched by glslang's update script (not a git submodule).
$(BUILD)/glslang/.deps: submodules
	@mkdir -p $(BUILD)/glslang
	@if [ ! -f $(VENDOR)/glslang/External/spirv-tools/CMakeLists.txt ]; then \
		cd $(VENDOR)/glslang && python3 update_glslang_sources.py; \
	fi
	@touch $@

$(BUILD)/glslang/.built: $(BUILD)/glslang/.deps
	@mkdir -p $(BUILD)/glslang
	$(CMAKE) -S $(VENDOR)/glslang -B $(BUILD)/glslang \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_OSX_ARCHITECTURES="arm64;x86_64" \
		-DCMAKE_OSX_DEPLOYMENT_TARGET=13.0 \
		-DENABLE_SPVREMAPPER=OFF \
		-DENABLE_GLSLANG_BINARIES=OFF \
		-DENABLE_CTEST=OFF \
		-DBUILD_SHARED_LIBS=OFF \
		-DCMAKE_INSTALL_PREFIX=$(INSTALL)
	$(CMAKE) --build $(BUILD)/glslang --config Release -j$(JOBS)
	$(CMAKE) --install $(BUILD)/glslang
	@touch $@

$(BUILD)/spirv-cross/.built: submodules
	@mkdir -p $(BUILD)/spirv-cross
	$(CMAKE) -S $(VENDOR)/SPIRV-Cross -B $(BUILD)/spirv-cross \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_OSX_ARCHITECTURES="arm64;x86_64" \
		-DCMAKE_OSX_DEPLOYMENT_TARGET=13.0 \
		-DSPIRV_CROSS_STATIC=ON \
		-DSPIRV_CROSS_CLI=OFF \
		-DSPIRV_CROSS_ENABLE_TESTS=OFF \
		-DCMAKE_INSTALL_PREFIX=$(INSTALL)
	$(CMAKE) --build $(BUILD)/spirv-cross --config Release -j$(JOBS)
	$(CMAKE) --install $(BUILD)/spirv-cross
	@touch $@

libs: $(BUILD)/glslang/.built $(BUILD)/spirv-cross/.built
	@echo "Transpiler libraries installed to $(INSTALL)"

$(BUILD)/glslang-ios/.built: $(BUILD)/glslang/.deps
	@mkdir -p $(BUILD)/glslang-ios
	$(CMAKE) -S $(VENDOR)/glslang -B $(BUILD)/glslang-ios \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_SYSTEM_NAME=iOS \
		-DCMAKE_OSX_SYSROOT=iphoneos \
		-DCMAKE_OSX_ARCHITECTURES=arm64 \
		-DCMAKE_OSX_DEPLOYMENT_TARGET=15.0 \
		-DENABLE_SPVREMAPPER=OFF \
		-DENABLE_GLSLANG_BINARIES=OFF \
		-DENABLE_CTEST=OFF \
		-DBUILD_SHARED_LIBS=OFF \
		-DCMAKE_INSTALL_PREFIX=$(INSTALL_IOS)
	$(CMAKE) --build $(BUILD)/glslang-ios --config Release -j$(JOBS)
	$(CMAKE) --install $(BUILD)/glslang-ios
	@touch $@

$(BUILD)/spirv-cross-ios/.built: submodules
	@mkdir -p $(BUILD)/spirv-cross-ios
	$(CMAKE) -S $(VENDOR)/SPIRV-Cross -B $(BUILD)/spirv-cross-ios \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_SYSTEM_NAME=iOS \
		-DCMAKE_OSX_SYSROOT=iphoneos \
		-DCMAKE_OSX_ARCHITECTURES=arm64 \
		-DCMAKE_OSX_DEPLOYMENT_TARGET=15.0 \
		-DSPIRV_CROSS_STATIC=ON \
		-DSPIRV_CROSS_CLI=OFF \
		-DSPIRV_CROSS_ENABLE_TESTS=OFF \
		-DCMAKE_INSTALL_PREFIX=$(INSTALL_IOS)
	$(CMAKE) --build $(BUILD)/spirv-cross-ios --config Release -j$(JOBS)
	$(CMAKE) --install $(BUILD)/spirv-cross-ios
	@touch $@

$(BUILD)/glslang-iossim/.built: $(BUILD)/glslang/.deps
	@mkdir -p $(BUILD)/glslang-iossim
	$(CMAKE) -S $(VENDOR)/glslang -B $(BUILD)/glslang-iossim \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_SYSTEM_NAME=iOS \
		-DCMAKE_OSX_SYSROOT=iphonesimulator \
		-DCMAKE_OSX_ARCHITECTURES=arm64 \
		-DCMAKE_OSX_DEPLOYMENT_TARGET=15.0 \
		-DENABLE_SPVREMAPPER=OFF \
		-DENABLE_GLSLANG_BINARIES=OFF \
		-DENABLE_CTEST=OFF \
		-DBUILD_SHARED_LIBS=OFF \
		-DCMAKE_INSTALL_PREFIX=$(INSTALL_IOSSIM)
	$(CMAKE) --build $(BUILD)/glslang-iossim --config Release -j$(JOBS)
	$(CMAKE) --install $(BUILD)/glslang-iossim
	@touch $@

$(BUILD)/spirv-cross-iossim/.built: submodules
	@mkdir -p $(BUILD)/spirv-cross-iossim
	$(CMAKE) -S $(VENDOR)/SPIRV-Cross -B $(BUILD)/spirv-cross-iossim \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_SYSTEM_NAME=iOS \
		-DCMAKE_OSX_SYSROOT=iphonesimulator \
		-DCMAKE_OSX_ARCHITECTURES=arm64 \
		-DCMAKE_OSX_DEPLOYMENT_TARGET=15.0 \
		-DSPIRV_CROSS_STATIC=ON \
		-DSPIRV_CROSS_CLI=OFF \
		-DSPIRV_CROSS_ENABLE_TESTS=OFF \
		-DCMAKE_INSTALL_PREFIX=$(INSTALL_IOSSIM)
	$(CMAKE) --build $(BUILD)/spirv-cross-iossim --config Release -j$(JOBS)
	$(CMAKE) --install $(BUILD)/spirv-cross-iossim
	@touch $@

libs-ios: $(BUILD)/glslang-ios/.built $(BUILD)/spirv-cross-ios/.built \
	$(BUILD)/glslang-iossim/.built $(BUILD)/spirv-cross-iossim/.built
	@echo "iOS device libs: $(INSTALL_IOS)"
	@echo "iOS simulator libs: $(INSTALL_IOSSIM)"

clean:
	rm -rf $(BUILD)

distclean: clean
	@if [ -d $(VENDOR)/glslang/.git ]; then \
		cd $(VENDOR)/glslang && git clean -fdx && git submodule foreach --recursive git clean -fdx; \
	fi
	@if [ -d $(VENDOR)/SPIRV-Cross/.git ]; then \
		cd $(VENDOR)/SPIRV-Cross && git clean -fdx; \
	fi
