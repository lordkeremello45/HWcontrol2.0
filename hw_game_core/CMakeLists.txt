# This component can be built standalone or included by the root project.
# In the latter case, inherit the root CMake version, policies and project scope.
if(CMAKE_SOURCE_DIR STREQUAL CMAKE_CURRENT_SOURCE_DIR)
  cmake_minimum_required(VERSION 3.20)
  project(HWControlGameCore LANGUAGES CXX)
  include(CTest)
endif()

option(HWCONTROL_GAME_CORE_ENABLE_SANITIZERS
  "Enable AddressSanitizer and UndefinedBehaviorSanitizer for Game Core tests"
  OFF
)

add_library(hwcontrol_game_core STATIC
  src/backend_selection.cpp
  src/render_graph.cpp
)
add_library(HWControl::GameCore ALIAS hwcontrol_game_core)

# The first native renderer sample is intentionally Windows-only. It uses
# the Windows SDK directly and does not add a cross-platform dependency.
if(WIN32)
  option(HWCONTROL_GAME_CORE_BUILD_DX12_TRIANGLE
    "Build the native Direct3D 12 triangle sample" ON)
  if(HWCONTROL_GAME_CORE_BUILD_DX12_TRIANGLE)
    add_executable(hw_game_core_dx12_triangle
      samples/dx12_triangle/main.cpp
    )
    target_link_libraries(hw_game_core_dx12_triangle PRIVATE
      d3d12 dxgi d3dcompiler
    )
    target_compile_features(hw_game_core_dx12_triangle PRIVATE cxx_std_20)
    set_target_properties(hw_game_core_dx12_triangle PROPERTIES
      CXX_EXTENSIONS OFF
    )
    if(MSVC)
      target_compile_options(hw_game_core_dx12_triangle PRIVATE
        /W4 /permissive- /sdl
      )
    endif()
  endif()
endif()

target_include_directories(hwcontrol_game_core
  PUBLIC $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
)
target_compile_features(hwcontrol_game_core PUBLIC cxx_std_20)
set_target_properties(hwcontrol_game_core PROPERTIES
  CXX_EXTENSIONS OFF
  POSITION_INDEPENDENT_CODE ON
)

if(MSVC)
  target_compile_options(hwcontrol_game_core PRIVATE /W4 /permissive- /sdl)
elseif(CMAKE_CXX_COMPILER_ID MATCHES "GNU|Clang|AppleClang")
  target_compile_options(hwcontrol_game_core PRIVATE
    -Wall -Wextra -Wpedantic -Wconversion -Wsign-conversion -Wshadow
    -Wnon-virtual-dtor -fstack-protector-strong
  )
endif()

if(HWCONTROL_GAME_CORE_ENABLE_SANITIZERS)
  if(CMAKE_CXX_COMPILER_ID MATCHES "GNU|Clang|AppleClang")
    target_compile_options(hwcontrol_game_core PRIVATE
      -fsanitize=address,undefined -fno-omit-frame-pointer
    )
  else()
    message(FATAL_ERROR
      "HWCONTROL_GAME_CORE_ENABLE_SANITIZERS requires GCC or Clang"
    )
  endif()
endif()

if(BUILD_TESTING)
  add_executable(hw_game_core_tests tests/game_core_tests.cpp)
  target_link_libraries(hw_game_core_tests PRIVATE HWControl::GameCore)
  target_compile_features(hw_game_core_tests PRIVATE cxx_std_20)
  set_target_properties(hw_game_core_tests PROPERTIES CXX_EXTENSIONS OFF)

  if(MSVC)
    target_compile_options(hw_game_core_tests PRIVATE /W4 /permissive- /sdl)
  elseif(CMAKE_CXX_COMPILER_ID MATCHES "GNU|Clang|AppleClang")
    target_compile_options(hw_game_core_tests PRIVATE
      -Wall -Wextra -Wpedantic -Wconversion -Wsign-conversion -Wshadow
      -fstack-protector-strong
    )
  endif()

  if(HWCONTROL_GAME_CORE_ENABLE_SANITIZERS)
    target_compile_options(hw_game_core_tests PRIVATE
      -fsanitize=address,undefined -fno-omit-frame-pointer
    )
    target_link_options(hw_game_core_tests PRIVATE
      -fsanitize=address,undefined
    )
  endif()

  add_test(NAME hw_game_core_unit COMMAND hw_game_core_tests)

  add_executable(hw_game_core_vendor_sdk_tests tests/vendor_sdk_contract_tests.cpp)
  target_link_libraries(hw_game_core_vendor_sdk_tests PRIVATE HWControl::GameCore)
  target_compile_features(hw_game_core_vendor_sdk_tests PRIVATE cxx_std_20)
  set_target_properties(hw_game_core_vendor_sdk_tests PROPERTIES CXX_EXTENSIONS OFF)
  if(MSVC)
    target_compile_options(hw_game_core_vendor_sdk_tests PRIVATE /W4 /permissive- /sdl)
  elseif(CMAKE_CXX_COMPILER_ID MATCHES "GNU|Clang|AppleClang")
    target_compile_options(hw_game_core_vendor_sdk_tests PRIVATE
      -Wall -Wextra -Wpedantic -Wconversion -Wsign-conversion -Wshadow
      -fstack-protector-strong
    )
  endif()
  if(HWCONTROL_GAME_CORE_ENABLE_SANITIZERS)
    target_compile_options(hw_game_core_vendor_sdk_tests PRIVATE -fsanitize=address,undefined -fno-omit-frame-pointer)
    target_link_options(hw_game_core_vendor_sdk_tests PRIVATE -fsanitize=address,undefined)
  endif()
  add_test(NAME hw_game_core_vendor_sdk_contracts COMMAND hw_game_core_vendor_sdk_tests)
endif()
