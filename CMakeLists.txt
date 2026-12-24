cmake_minimum_required(VERSION 3.20)
project(HWControl2_0 C CXX)

# C++ standard
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

# CUDA acceleration for llama.cpp is opt-in so default cross-platform builds
# remain usable without the CUDA toolkit. Enable with -DHWCONTROL_ENABLE_CUDA=ON
# on a supported NVIDIA/CUDA development machine.
option(HWCONTROL_ENABLE_CUDA "Enable CUDA acceleration for the local AI engine" OFF)
set(GGML_CUDA ${HWCONTROL_ENABLE_CUDA} CACHE BOOL "Build llama.cpp with CUDA support" FORCE)
set(GGML_METAL OFF CACHE BOOL "" FORCE)
set(GGML_NATIVE OFF CACHE BOOL "" FORCE)

# Keep the build tree outside the source tree. CMake owns the build directory
# selected by the caller (-B build, -B build-windows, etc.).
# The model is a runtime asset. Do not create source-tree directories or
# download/copy large model files during configuration.
set(MODEL_PATH "${CMAKE_SOURCE_DIR}/ai_core/models/gemma-3-1b-it-Q5_K_M.gguf")
if(NOT EXISTS "${MODEL_PATH}")
  message(STATUS "Model not found: ${MODEL_PATH}. It must be supplied separately for runtime AI features.")
endif()

include(FetchContent)

FetchContent_Declare(
  llama_cpp
  GIT_REPOSITORY https://github.com/ggerganov/llama.cpp
  GIT_TAG        b9789
)

FetchContent_MakeAvailable(llama_cpp)

# miniaudio is a small, permissively licensed cross-platform device layer.
# Pin the version so release builds do not silently pick up upstream changes.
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

# Enable CTest explicitly so native regression tests are available to CI and
# local builds without requiring callers to know the implementation detail.
include(CTest)
if(BUILD_TESTING)
  enable_testing()
endif()

add_subdirectory(ai_core)
add_subdirectory(audio_core)

# The repository-wide native language baseline is C++20. Game Core also
# declares cxx_std_20 explicitly on its public targets.
option(HWCONTROL_BUILD_GAME_CORE "Build the independent Game Core foundation" ON)
if(HWCONTROL_BUILD_GAME_CORE)
  add_subdirectory(hw_game_core)
endif()

# HWVision native targets inherit the repository-wide C++20 standard.
add_subdirectory(hwvision/native)

message(STATUS "HWControl 2.0 configuration completed successfully.")
