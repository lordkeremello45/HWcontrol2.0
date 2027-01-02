cmake_minimum_required(VERSION 3.21)

project(HWControl2_0 LANGUAGES C CXX)

# First-party native targets use C++20. Keep the upstream llama.cpp dependency
# on its compatible C++17 baseline: its pinned revision uses UTF-8 literals
# that become char8_t in C++20 and fail on current MSVC.
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

include(CTest)

# llama.cpp backend selection. Keep hardware-specific acceleration opt-in,
# while allowing Metal by default on Apple platforms.
option(HWCONTROL_ENABLE_CUDA
  "Enable CUDA acceleration for the local AI engine (Windows/Linux with CUDA)"
  OFF
)
if(APPLE)
  set(_hwcontrol_metal_default ON)
else()
  set(_hwcontrol_metal_default OFF)
endif()
option(HWCONTROL_ENABLE_METAL
  "Enable Metal acceleration for llama.cpp (Apple platforms)"
  ${_hwcontrol_metal_default}
)
option(HWCONTROL_ENABLE_NATIVE_OPTIMIZATION
  "Allow llama.cpp to optimize for the build host CPU (not portable across CPUs)"
  OFF
)

if(HWCONTROL_ENABLE_CUDA AND APPLE)
  message(FATAL_ERROR "HWCONTROL_ENABLE_CUDA is not supported by this project on Apple platforms.")
endif()
if(HWCONTROL_ENABLE_METAL AND NOT APPLE)
  message(FATAL_ERROR "HWCONTROL_ENABLE_METAL can only be enabled on Apple platforms.")
endif()

# These are the upstream llama.cpp cache switches. FORCE is intentional here:
# the HWCONTROL_* options above are the single supported project interface.
set(GGML_CUDA "${HWCONTROL_ENABLE_CUDA}" CACHE BOOL "Build llama.cpp with CUDA support" FORCE)
set(GGML_METAL "${HWCONTROL_ENABLE_METAL}" CACHE BOOL "Build llama.cpp with Metal support" FORCE)
set(GGML_NATIVE "${HWCONTROL_ENABLE_NATIVE_OPTIMIZATION}" CACHE BOOL "Optimize llama.cpp for the build host CPU" FORCE)

# The model is a runtime asset, not a configure-time download. PROJECT_SOURCE_DIR
# remains correct if this project is later embedded as a subproject.
set(MODEL_PATH "${PROJECT_SOURCE_DIR}/ai_core/models/gemma-3-1b-it-Q5_K_M.gguf")
if(NOT EXISTS "${MODEL_PATH}")
  message(STATUS "Model not found: ${MODEL_PATH}. It must be supplied separately for runtime AI features.")
endif()

include(FetchContent)

# Keep upstream revisions pinned. Do not replace these refs with moving branches.
FetchContent_Declare(
  llama_cpp
  GIT_REPOSITORY https://github.com/ggerganov/llama.cpp
  GIT_TAG        b9789
)

FetchContent_MakeAvailable(llama_cpp)

# From this point onward, project-owned native targets are created with C++20.
# The llama.cpp targets above retain their upstream-compatible standard.
set(CMAKE_CXX_STANDARD 20)

# miniaudio is consumed as headers/source by audio_core; populating it without
# adding its upstream project prevents unrelated upstream targets entering our build.
FetchContent_Declare(
  miniaudio
  GIT_REPOSITORY https://github.com/mackron/miniaudio.git
  GIT_TAG        0.11.22
  GIT_SHALLOW    TRUE
)
FetchContent_GetProperties(miniaudio)
if(NOT miniaudio_POPULATED)
  FetchContent_Populate(miniaudio)
endif()

find_package(Threads REQUIRED)

add_subdirectory(ai_core)
add_subdirectory(audio_core)

option(HWCONTROL_BUILD_GAME_CORE
  "Build the independent Game Core foundation"
  ON
)
if(HWCONTROL_BUILD_GAME_CORE)
  add_subdirectory(hw_game_core)
endif()

add_subdirectory(hwvision/native)

# Compile and execute a small cross-platform contract test for the C++20
# standard-library facilities used by first-party native targets.
if(BUILD_TESTING)
  add_executable(hwcontrol_cpp20_feature_smoke tests/cpp20_feature_smoke.cpp)
  target_compile_features(hwcontrol_cpp20_feature_smoke PRIVATE cxx_std_20)
  set_target_properties(hwcontrol_cpp20_feature_smoke PROPERTIES CXX_EXTENSIONS OFF)
  add_test(NAME hwcontrol_cpp20_feature_smoke COMMAND hwcontrol_cpp20_feature_smoke)
endif()

message(STATUS "HWControl native configuration:")
message(STATUS "  C++ standard: C++${CMAKE_CXX_STANDARD}")
message(STATUS "  Build testing: ${BUILD_TESTING}")
message(STATUS "  CUDA backend: ${HWCONTROL_ENABLE_CUDA}")
message(STATUS "  Metal backend: ${HWCONTROL_ENABLE_METAL}")
message(STATUS "  Native CPU optimization: ${HWCONTROL_ENABLE_NATIVE_OPTIMIZATION}")
message(STATUS "HWControl 2.0 configuration completed successfully.")
