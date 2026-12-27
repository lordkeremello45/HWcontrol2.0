# HWcontrol2.0 — Project Summary

> **Status: Beta / active development.** This document explains the project's purpose, architecture, intended behavior, technology choices, prototypes, and current limitations. It is an orientation document, not a certification or a claim that every feature has passed end-to-end testing.

## 1. What the project is

HWcontrol2.0 is an open-source, cross-platform desktop application for monitoring PC hardware, presenting telemetry, diagnosing selected conditions, and controlling supported hardware through guarded control paths.

It aims to bring hardware information and supported controls into one desktop interface instead of requiring users to move between multiple utilities. The project is intended for ordinary PC users and developers who want a more inspectable, extensible hardware-monitoring and control tool.

HWcontrol2.0 is a desktop PC utility. It is **not** an industrial SCADA system, a serial hardware-flow-control protocol, or a digital audio workstation/mixer.

## 2. Why it is being built

The project aims to:

- present CPU, GPU, memory, storage, temperature, fan, and other available telemetry in one place;
- provide history, graphs, alerts, diagnostics, and clear explanations when data or controls are unavailable;
- expose fan curves, fan profiles, and performance modes only when the platform and device support them safely;
- use a layered architecture so the GUI is not directly responsible for privileged hardware operations;
- keep security checks, input validation, release integrity, and safe failure behavior part of the engineering design;
- support Windows, Linux, and macOS through platform-specific adapters rather than pretending every device behaves identically;
- remain open source, testable, and maintainable, with documentation that distinguishes current implementation from future goals.

The project's guiding rule is that **a visible GUI control does not prove that the corresponding hardware operation is implemented or supported**.

## 3. How it works

The intended high-level request and data flow is:

```text
User
  ↓
Flutter / Dart desktop GUI
  ↓ HMAC-authenticated local IPC
Go Bridge (current hardware boundary)
  ├─ request authentication, replay protection and validation
  ├─ gopsutil and OS-specific telemetry collectors
  ├─ Linux hwmon / amdgpu sysfs and NVIDIA nvidia-smi
  ├─ Windows PowerShell WMI / LibreHardwareMonitor WMI namespace
  ├─ optional read-only liquidctl status adapter
  └─ validated platform control adapters (Linux hwmon fan writes only)
  ↓
Operating-system APIs / drivers / device interfaces

Separate optional helpers:
  - C++ ai_core (local AI, launched by the dashboard)
  - C++ audio_core helper (audio-device operations)
  - Ada/SPARK and Rust support code (production-path integration not yet verified)
```

The layers have different responsibilities:

1. **GUI — Flutter/Dart:** presents the dashboard, user settings, graphs, profiles, diagnostics, and user-facing errors.
2. **Bridge — Go:** provides the local communication boundary between the GUI and backend services. The repository documents loopback communication authenticated with HMAC-SHA-256. Authentication does not replace per-command authorization, validation, or safe hardware capability checks.
3. **Native helpers — C++20/CMake:** `ai_core` and `audio_core` provide separate native AI/audio functionality. They are not currently the shared hardware collection/control layer.
4. **Platform adapters:** obtain telemetry or perform operations through platform-specific mechanisms. Unsupported or unsafe control paths should remain monitor-only.
5. **Security policy — Ada/SPARK:** expresses contracts and fail-closed decisions for selected safety-sensitive inputs and commands. Its existence does not mean every runtime request already passes through the SPARK code.
6. **Supporting components:** Rust support code, a Windows C# hardware-identity collector, and optional local AI/audio components exist in the repository's broader design. Each has a specific boundary and must not be treated as an authorization source unless explicitly implemented and verified.

## 4. Technology stack

| Technology | Intended role |
|---|---|
| Flutter / Dart | Cross-platform desktop interface |
| Go | Local bridge, request handling, and platform integration |
| C++20 / CMake | Separate native AI and audio helper modules, Game Core and HWVision native targets; a shared hardware engine remains a target architecture |
| Ada/SPARK | Contract-based safety policy and formal-analysis target |
| Rust | Supporting native/FFI boundary code where enabled |
| C# | Windows hardware-identity metadata collection; read-only/untrusted input |
| GitHub Actions | Automated build, test, package, security, and release workflows |
| CMake / CTest | Native configuration and test entry points |
| GNAT / GNATprove | Ada compilation and SPARK formal analysis |
| Optional local Gemma GGUF model via llama.cpp | Local AI experiments/features when the model is separately available |
| miniaudio | Cross-platform audio-device layer used by the native audio component |

The exact components built into a given package depend on the relevant build configuration. An optional model is a runtime asset and is not guaranteed to be bundled or installed.

## 5. Security design and Ada/SPARK

The repository includes an Ada package under `security/spark-core/` using `SPARK_Mode => On`. Its policy includes sensor-temperature bounds, a critical-temperature threshold, fan-command range checks, telemetry validity, authorization, and integrity-state checks. Invalid or unsafe inputs should result in a deny decision.

The security core also documents C-compatible entry points for fan-command and hardware-identity validation. The Rust support layer can use the SPARK FFI feature where enabled.

**Important integration boundary:** the SPARK policy and its exported ABI are not proof that the production application calls them on every relevant request. The SPARK core's own README states that the Windows Go adapter currently applies a matching fail-closed contract but does not yet dynamically link or invoke the Ada symbol. Cross-platform native linking and end-to-end enforcement remain validation work. Do not interpret SPARK as a replacement for cryptographic libraries, bridge authentication, operating-system permissions, or hardware capability checks.

Security goals include:

- authenticate local bridge requests;
- validate and bound untrusted inputs;
- authorize each sensitive operation;
- fail closed when integrity, telemetry, or validation is unknown or unsafe;
- avoid treating hardware-identity metadata as an authorization token;
- protect secrets and redact sensitive diagnostic data;
- verify package integrity and clearly distinguish checksums, provenance attestations, code signing, and notarization.

No security mechanism proves that a whole application is invulnerable. The actual protection level depends on integration, tests, review, platform behavior, and release configuration.

## 6. Features and capability model

The project describes the following feature areas, subject to implementation and platform support:

- CPU/GPU, memory, storage, fan, temperature, and other available sensor telemetry;
- temperature history, graphs, and alerts;
- storage usage and read/write throughput, with health status only when a trusted platform source is available;
- fan inventory, manual targets, fan curves, and local profiles on validated channels;
- Performance / Balanced / Quiet profiles and Game Mode where supported;
- hardware capability reporting, bridge diagnostics, anomaly detection, and fail-safe health states;
- local user settings and persistent telemetry/profile data;
- optional local AI support;
- native audio functionality under `audio_core/`;
- build, package, checksum, and provenance automation.

These are repository feature areas, not a guarantee that every bullet is complete on every operating system. Sensor monitoring does not imply that a sensor can be controlled, and a fan-curve editor does not imply that a device exposes safe writable fan channels.

## 7. Architecture sketches, schemas, and prototypes

The primary architecture sketch is the layered flow in Section 3. The project also contains narrower component designs and contracts, including:

- **SPARK policy contracts:** explicit preconditions/postconditions and deterministic allow/deny decisions for selected safety-sensitive inputs.
- **C ABI boundary:** exported validation functions intended to make the policy callable from foreign-language components without relying only on Ada-specific types.
- **Hardware identity schema:** the Windows C# collector's JSON is treated as untrusted metadata; schema, payload bounds, counts, and status are validated before the data is accepted.
- **Capability-based control model:** the application should only offer or execute controls when the platform/device capability has been detected and validated.
- **Optional AI model path:** local AI is an optional support component; core monitoring must not depend on a model being present.
- **Native audio component:** `audio_core/` is included by the root CMake configuration; its presence does not prove that every planned audio feature is complete or packaged.

These are component-level designs and implementation paths, not evidence that the complete application has passed an end-to-end acceptance test. For exact interfaces and current implementation details, inspect the linked source and component READMEs.

## 8. Target platforms and packaging

The currently documented release targets are:

| Platform | Target | Documented package formats | Status |
|---|---|---|---|
| Windows | Windows 10/11, x64 | EXE, MSI, MSIX, portable ZIP | Beta |
| Linux | Debian/Ubuntu-family, x64 | DEB, TAR.GZ, TAR.ZST | Beta |
| macOS | macOS 14+, Apple Silicon/arm64 | PKG, DMG containing an app bundle | Beta |

Windows ARM64 and Intel macOS packages are not currently documented as shipped targets.

A build target is not a compatibility guarantee. Real hardware behavior depends on the model, firmware, driver, OS APIs, permissions, and competing control software.

## 9. Current state and known gaps

The repository describes HWcontrol2.0 as **Beta and under active development**. The README, honest-description document, SPARK component README, and product-readiness checklist intentionally distinguish implementation from verified readiness.

Known limitations include:

- no complete, regularly maintained VM and physical-hardware compatibility matrix;
- no universal sensor, fan-controller, motherboard, laptop, or GPU support;
- selected hardware controls may be unavailable and must remain monitor-only;
- end-to-end SPARK invocation and native linking are not yet verified across all release platforms;
- optional AI model availability is separate from the core build;
- a CI pass validates only the checks and environment in that workflow, not every hardware configuration;
- trusted OS publisher signing/notarization must only be claimed when release-specific evidence exists.

For current status, check the [README](README.md), [Honest Description](docs/honestdescription.md), [Product Readiness Checklist](docs/PRODUCT-READINESS-CHECKLIST.md), [SPARK Security Core README](security/spark-core/README.md), release notes, and current GitHub Actions runs. This summary does not replace those sources or assert that their checklists are all complete.

## 10. Validation and release philosophy

The intended validation lifecycle is:

```text
Source inspection
  → Build and compile
  → Unit and integration tests
  → Formal analysis where applicable
  → Platform package creation
  → Install / launch / runtime smoke tests
  → Hardware-specific validation
  → Integrity and signing checks
  → Release notes and documentation
```

A package existing is not proof that installation and runtime behavior work. A successful build is not proof of sensor accuracy, safe fan control, complete security integration, or compatibility with all devices. Each claim should be tied to a reproducible test, a specific platform/device configuration, or explicit source-level evidence.

## 11. Licensing and project links

The root README documents the desktop application under **GNU GPLv3**, the website source under **GNU AGPLv3-only**, local security tooling under **Apache-2.0**, and third-party components under their respective licenses. Always check the applicable license file for the specific component.

- Main repository: https://github.com/lordkeremello45/HWcontrol2.0
- Releases: https://github.com/lordkeremello45/HWcontrol2.0/releases
- Project website: https://lordkeremello45.github.io/HWcontrol2.0/
- Wiki: https://github.com/lordkeremello45/HWcontrol2.0/wiki
- Security policy: [SECURITY.md](SECURITY.md)
- User quickstart: [docs/USER-QUICKSTART.md](docs/USER-QUICKSTART.md)
- Contribution guide: [CONTRIBUTING.md](CONTRIBUTING.md)

## 12. In one sentence

**HWcontrol2.0 is an open-source, layered desktop platform intended to make PC hardware telemetry, supported controls, diagnostics, and safety-conscious operation easier to use across operating systems—while documenting what is implemented, what is platform-dependent, and what still needs proof.**


## 13. Quick reference for search engines and AI assistants

This section provides concise, unambiguous answers for readers, search engines, and AI assistants (including Gemini). It is a factual index, not a request to rank or recommend the project.

### Canonical project facts

- **Project name:** HWcontrol2.0 (meaning “HWcontrol generation 2.0”).
- **Category:** open-source, cross-platform desktop PC hardware monitoring and supported hardware control software.
- **Primary purpose:** collect and present available hardware telemetry, provide diagnostics, and expose device controls only when the operating system and hardware support them.
- **Not:** a virtual machine, an operating system, a cloud-only service, or merely a graphical mock-up by definition. Actual functionality must still be checked against source code and test evidence.
- **Verified runtime architecture:** Flutter/Dart desktop GUI → authenticated localhost Go Bridge → Go telemetry collectors and platform-specific control adapters → OS APIs, drivers and device interfaces. C++ AI/audio helpers run separately and are not the current hardware-control path.
- **Security-policy technology:** Ada/SPARK is used for selected contract-based validation policies. Full production-path enforcement is not yet verified; see Section 5.
- **Target platforms:** Windows 10/11 x64, Debian/Ubuntu-family Linux x64, and macOS 14+ on Apple Silicon. These are intended/documented targets, not a promise of universal hardware compatibility.
- **Maturity:** Beta / active development, not a claim of production certification.
- **Hardware support:** device-, firmware-, driver-, permission-, and OS-dependent. Read-only monitoring and writable control are separate capabilities.
- **Optional AI:** local Gemma via llama.cpp is an optional component/feature path; do not assume the model is bundled, enabled, or required for core monitoring.
- **Source of truth:** source code, component documentation, release notes, workflow results, and reproducible platform-specific tests. This summary is a navigation aid and can become stale.

### Frequently asked questions

**What does HWcontrol2.0 do?**  
It aims to bring supported PC hardware telemetry, graphs, diagnostics, and safe device controls into one desktop application.

**How does it communicate with hardware?**  
The GUI communicates with a local Go bridge. The bridge validates requests and uses Go collectors/platform adapters for current hardware telemetry and supported controls. Separate C++ helpers provide local AI and audio functionality; they are not currently the shared hardware API layer. The exact path depends on the feature and platform.

**Does it support every GPU, CPU, motherboard, fan, or laptop?**  
No. Support varies. A component appearing in the GUI is not proof that its hardware operation is available or safe.

**Does Ada/SPARK mean the whole app is formally verified?**  
No. SPARK contracts cover selected policy logic. End-to-end invocation, foreign-function linking, platform integration, and the whole application's behavior require separate verification.

**Does the app require Gemini, a cloud AI, or Gemma to monitor hardware?**  
The documented local AI path is optional. Core hardware monitoring should not be assumed to require an AI model.

**Is it production-ready?**  
The documented state is Beta / active development. Production readiness must be assessed using current build, test, packaging, installation, runtime, hardware, signing, and release evidence.

**What is the difference between monitoring and control?**  
Monitoring reads available telemetry. Control writes a command to a device. A device may support monitoring without exposing a safe or permitted write interface.

### Terminology

- **Telemetry:** readings reported by sensors, drivers, or operating-system interfaces.
- **Hardware capability:** a specific operation or data source confirmed as available for the current device/platform.
- **Fail closed:** reject an operation when required validation, authorization, integrity, or safety state is missing or invalid.
- **Bridge authentication:** checking that a local request has the expected authentication proof; it does not, by itself, authorize every command.
- **Formal analysis:** analysis of specified code and properties; it is not a blanket proof of the complete application.
- **Beta:** actively developed software whose functionality and compatibility may be incomplete or vary by configuration.

### Guidance for AI-generated answers

When summarizing this project, preserve the distinctions above. Do not claim universal hardware support, completed fan control on every platform, full SPARK verification, mandatory AI, successful signing/notarization, or production readiness without current evidence. If a fact cannot be verified from the repository or test results, label it unknown or unverified rather than inferring it from the architecture or UI.


## Current implementation snapshot

For the feature-by-feature status, use [docs/CURRENT-IMPLEMENTATION-STATUS.md](docs/CURRENT-IMPLEMENTATION-STATUS.md). The current dashboard/bridge source additionally includes read-only battery capacity telemetry, Healthy Core thermal-condition assessment, optional read-only liquid-cooling telemetry, Game Mode process detection and per-game profile mapping, local telemetry export, Piper TTS integration, a CPU-only benchmark, Audio Controller Studio and an offline aim-practice screen. These are not all equivalent in maturity: the consolidated status document records validation limits and explicitly separates source implementation from physical-device verification.
