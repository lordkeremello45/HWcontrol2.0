# C++20 Modernization Specification

**Project:** HWcontrol2.0  
**Status:** Active implementation baseline  
**Research baseline:** 2027-01-02  
**Scope:** First-party native C++ code and CMake integration

## 1. Decision

HWcontrol2.0 keeps **C++20 as its first-party native language baseline**. This does not propose an architecture rewrite. Flutter/Dart, the authenticated localhost Go Bridge, the native C++ engine, and platform hardware APIs remain in place.

The repository already applies C++20 to first-party native targets. The root build deliberately configures the pinned upstream llama.cpp dependency before switching project-owned targets to C++20. The upstream dependency remains on its compatible C++17 baseline. Do not change that exception without a separate upstream compatibility test.

This document corrects an inaccurate statement in the initial research summary: **AI Core's own targets are C++20**. Only the upstream llama.cpp/ggml dependency is intentionally kept on C++17.

## 2. Implementation principles

1. Adopt a C++20 feature only when it improves an existing interface, invariant, lifecycle, or measurable implementation concern.
2. Preserve existing public APIs where practical; add safer overloads before considering breaking replacements.
3. Do not allocate, lock, log, block, or perform I/O on the real-time audio callback.
4. Do not assume a C++ language feature automatically improves runtime performance.
5. Keep platform APIs and hardware access in their existing platform-specific layers.
6. Validate compiler and standard-library support. The C++20 language mode alone does not prove every library feature is available.
7. Keep C++20 use portable across MSVC, GCC/libstdc++, and Apple Clang/libc++.

## 3. C++20 feature decisions

| Feature | Decision | HWcontrol2.0 application |
|---|---|---|
| Concepts / requires | Adopted | Constrain GPU bitmask operators to the two intended usage enums; compile-time negative tests reject unrelated enums |
| std::span | Adopt | Audio/DSP input and output buffers; avoids pointer/length mismatch |
| std::jthread / stop_token | Adopt | Audio analysis worker lifecycle and cooperative shutdown |
| Ranges algorithms | Adopt selectively | Render-graph dependency sorting/deduplication |
| std::chrono | Continue using | Sampling intervals, timeouts, callback timing and scheduling |
| std::source_location | Adopted | GraphicsResult captures the factory call site for backend failure diagnostics without formatting or logging on the hot path |
| std::format | Defer | Verify standard-library support on all release toolchains first; not required for correctness |
| Coroutines | Defer | No project-wide coroutine task/executor contract currently exists |
| Modules | Defer | Toolchain/build-system integration and third-party header ecosystem do not justify migration yet |
| consteval / constinit | Selective | Compile-time constants or initialization-order problems only |
| Three-way comparison | Selective | Value types that need a coherent total/partial ordering |
| atomic shared_ptr / atomic_ref | Defer | Use only after a specific ownership or synchronization problem is identified |
| barrier / latch / semaphore | Defer | Existing worker does not require multi-party phase coordination |

## 4. Changes applied

### 4.1 Audio buffer views

The audio API now has std::span overloads for:

- AudioEngine::process(std::span<float>)
- AudioAnalyzer::analyze(std::span<const float>, ...)
- LoudnessMeter::process(std::span<const float>)

The existing pointer-plus-frame-count overloads remain available for compatibility. The span overloads derive the stereo frame count from the buffer length and reject incomplete stereo frames. The analyzer requires exactly one complete FFT frame.

The audio device host uses the span overloads for its owned scratch and analysis buffers. This keeps buffer extent attached to the view at the call boundary without transferring ownership or adding allocations.

### 4.2 Cooperative worker shutdown

The audio analysis worker now uses std::jthread and receives a std::stop_token. stopAnalysisWorker() explicitly requests cancellation and joins the worker. The worker drains already-published queue entries and exits once the queue is empty and stop has been requested.

The real-time callback remains independent of this worker and does not wait for analysis capacity. The queue's existing drop-on-full behavior is preserved.

### 4.3 Concepts in Game Core

The GPU bitmask helpers are constrained with a named C++20 concept that permits only BufferUsage and TextureUsage. The previous requires-expression accepted any type that could be cast to uint32_t, which was broader than the intended API. Compile-time assertions verify that the two usage enums are accepted and unrelated enums are rejected.

### 4.4 Source-location diagnostics

GraphicsResult::success and GraphicsResult::failure capture the caller's std::source_location by default. This preserves the file, line, and function metadata with the result so backend failures can be traced to their creation site. The metadata is not automatically logged or exposed in UI text; consumers decide how to use it. The feature smoke test checks the standard-library facility.

### 4.5 Ranges in render graph

Render-graph dependency lists use std::ranges::sort and std::ranges::unique. The final vector erase remains explicit. This is a local readability improvement; it is not claimed to be a runtime performance optimization.

### 4.6 Cross-platform standard-library smoke test

The root CMake build now registers tests/cpp20_feature_smoke.cpp when BUILD_TESTING is enabled. It compiles and executes the adopted C++20 standard-library surface: std::span, std::ranges algorithms/views, std::jthread, std::stop_token, and std::source_location. This catches toolchain/standard-library gaps in CI instead of assuming that the language mode flag is sufficient.

### 4.7 Audio unit tests

Audio unit tests cover:
- span-based DSP processing and frame-count derivation;
- acceptance of a correctly sized FFT frame;
- rejection of an incomplete stereo FFT frame;
- span-based loudness input.

Existing pointer-based API tests remain, protecting compatibility.

## 5. Module-level application map

### AI Core
- Keep AI Core's own targets on C++20.
- Keep llama.cpp/ggml on the upstream-compatible standard.
- Consider Concepts only if reusable adapter/template contracts are added.
- Do not introduce coroutines around llama.cpp until cancellation, ownership, and executor semantics are specified.

### ARGON Audio / audio_core
- Use span-based APIs for contiguous sample buffers.
- Use jthread/stop_token for worker lifecycle.
- Preserve real-time callback constraints.
- Benchmark DSP changes separately; no ranges or format operations in the callback.

### Game Core
- Use ranges algorithms for collection operations where they improve clarity.
- Keep deterministic render-graph ordering.
- Use span for future non-owning vertex/index/resource views only when ownership boundaries are clear.
- Do not add generic Concepts without actual generic interfaces.

### HWVision
- Consider span for image planes and pixel buffers after validating stride, lifetime, and ownership rules.
- Keep vector ownership in RgbaImage.
- Avoid lazy ranges in pixel hot loops unless benchmarks show no regression.
- Preserve explicit buffer-size and overflow checks.

### Shared infrastructure
- std::chrono remains the time representation.
- std::source_location should be introduced alongside a real logging/diagnostic API, not as an isolated helper.
- Avoid a new shared abstraction layer that merely wraps standard-library types without enforcing a useful invariant.

## 6. CMake and dependency policy

- Root CMake minimum remains 3.21, matching CMakePresets.json.
- First-party native targets require C++20 and disable compiler extensions.
- The root project configures pinned llama.cpp before switching project-owned targets to C++20.
- Keep the llama.cpp exception local and documented; do not globally force all fetched dependencies to C++20.
- New first-party targets must declare target_compile_features(target PUBLIC|PRIVATE cxx_std_20) and CXX_EXTENSIONS OFF.
- Standalone subprojects must preserve their own supported minimum CMake version and must not assume root-project variables exist.

## 7. Cross-platform validation

| Target | Compiler family | Required validation |
|---|---|---|
| Windows 10/11 x64 | MSVC / Visual Studio 2022 | Configure, build, CTest, audio lifecycle tests, package smoke test |
| Linux x64 | GCC/libstdc++; Clang/libstdc++ or libc++ where supported | Configure, build, CTest, ASan/UBSan where supported, package install/remove |
| macOS 14+ Apple Silicon | Apple Clang/libc++ | arm64 configure/build, CTest, app/PKG/DMG smoke tests |

For every C++20 standard-library feature, test the actual CI toolchain and standard library. Do not rely solely on compiler feature-mode flags. In particular, defer std::format until the minimum supported release toolchains have a consistent implementation.

## 8. Verification requirements

A change is not considered verified until the following are complete:

1. Configure all available CMake presets.
2. Build all first-party native targets.
3. Run CTest with failure output.
4. Run sanitizer-enabled tests where supported.
5. Run Go tests and build for bridge changes (none are made by this C++20 update).
6. Run Flutter analyze/test/build where native integration could affect packaging.
7. Validate Linux DEB install/remove and portable archive contents.
8. Validate macOS arm64 app/PKG/DMG and signing/notarization separately.
9. Validate Windows installer/portable artifacts and runtime launch separately.
10. Confirm CI results for the exact commit.

Physical hardware behavior (sensors, fan control, device permissions, and actual audio devices) requires hardware-backed validation and cannot be proven by compilation or container CI alone.

## 9. Risks and mitigations

- **Thread shutdown:** stop token does not forcibly interrupt arbitrary blocking calls. Keep worker operations bounded and non-blocking; join from the control thread.
- **Audio real-time safety:** span is a view, not an ownership or lifetime guarantee. The caller must keep the buffer alive for the call. Do not allocate or block in callback paths.
- **API compatibility:** retain pointer overloads until downstream callers are migrated and a deliberate API-breaking release is planned.
- **Compiler/library drift:** use the exact CI toolchain matrix and feature probes for optional standard-library facilities.
- **Performance assumptions:** benchmark hot paths before and after changes.
- **Hardware claims:** no C++20 language change establishes new sensor or fan-control support.

## 10. Deferred work and acceptance criteria

The following are intentionally not added in this pass:

- A generic Concepts framework beyond the concrete GPU bitmask contract.
- A new logging framework solely to use source_location.
- Modules or coroutines without a build/runtime architecture.
- std::format before the minimum compiler/stdlib matrix is fixed.
- Blanket pointer-to-span replacement across C APIs and third-party boundaries.
- Ranges pipelines in DSP/image hot loops without benchmark evidence.

A later change can adopt these only with a concrete use case, tests, and cross-platform CI evidence.

## 11. References

- C++ working draft: https://eel.is/c++draft/
- C++20 feature overview: https://en.cppreference.com/w/cpp/20
- Compiler support matrix: https://en.cppreference.com/w/cpp/compiler_support
- std::span: https://en.cppreference.com/w/cpp/container/span
- std::jthread: https://en.cppreference.com/w/cpp/thread/jthread
- std::stop_token: https://en.cppreference.com/w/cpp/thread/stop_token
- Ranges: https://en.cppreference.com/w/cpp/ranges
- CMake compile features: https://cmake.org/cmake/help/latest/command/target_compile_features.html
- Project root build: https://github.com/lordkeremello45/HWcontrol2.0/blob/main/CMakeLists.txt
- Audio core: https://github.com/lordkeremello45/HWcontrol2.0/tree/main/audio_core
- Game Core render graph: https://github.com/lordkeremello45/HWcontrol2.0/tree/main/hw_game_core
- HWVision native: https://github.com/lordkeremello45/HWcontrol2.0/tree/main/hwvision/native
