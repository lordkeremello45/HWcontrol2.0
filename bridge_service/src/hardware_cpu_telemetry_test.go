package main

import (
	"strings"
	"testing"
	"time"
)

func TestAttachCPUPlatformSensorsBuildsValidatedCPURecord(t *testing.T) {
	observed := time.Date(2026, 11, 27, 12, 0, 0, 0, time.UTC)
	metrics := HardwareMetrics{
		CPUManufacturer: "GenuineIntel", CPUModel: "Example CPU",
		CPUUsage: 0, CPUUsageSource: "gopsutil-cpu",
		CPUFrequencyMHz: 4200, CPUFrequencySource: "gopsutil-cpu-info",
		CPUTemperature: 54, CPUTemperatureSource: "coretemp",
	}
	got := attachCPUPlatformSensors(nil, metrics, observed)
	if len(got) != 1 {
		t.Fatalf("expected one CPU device, got %d", len(got))
	}
	if got[0].Identity.DeviceClass != "cpu" || got[0].Identity.Vendor != "GenuineIntel" {
		t.Fatalf("unexpected CPU identity: %+v", got[0].Identity)
	}
	if len(got[0].Sensors) != 3 {
		t.Fatalf("expected utilization, frequency and temperature sensors: %+v", got[0].Sensors)
	}
	if got[0].Sensors[0].Value != 0 {
		t.Fatalf("0%% CPU utilization must remain a valid reading: %+v", got[0].Sensors[0])
	}
	if err := got[0].Validate(); err != nil {
		t.Fatalf("CPU device validation failed: %v", err)
	}
}

func TestAttachCPUPlatformSensorsDoesNotInventSensorCapabilities(t *testing.T) {
	got := attachCPUPlatformSensors(nil, HardwareMetrics{
		CPUManufacturer: "Intel", CPUModel: "Model only",
	}, time.Now())
	if len(got) != 1 {
		t.Fatalf("expected identity-only CPU record, got %d", len(got))
	}
	if len(got[0].Sensors) != 0 || len(got[0].Capabilities) != 0 {
		t.Fatalf("identity alone must not create sensors/capabilities: %+v", got[0])
	}
}

func TestAttachCPUPlatformSensorsUsesStableOpaqueID(t *testing.T) {
	metrics := HardwareMetrics{CPUManufacturer: "AMD", CPUModel: "Example"}
	first := attachCPUPlatformSensors(nil, metrics, time.Now())
	second := attachCPUPlatformSensors(nil, metrics, time.Now())
	if first[0].ID != second[0].ID || len(first[0].ID) != 16 {
		t.Fatalf("CPU ID is not stable/opaque: %q %q", first[0].ID, second[0].ID)
	}
}

func TestAttachMotherboardIdentityEnrichesOnlyMotherboardControllers(t *testing.T) {
	devices := []HardwareDevice{
		{
			ID:       "0123456789abcdef",
			Identity: HardwareDeviceIdentity{Vendor: "Unknown", DeviceClass: "motherboard-controller", Model: "nct6775"},
			Backend:  "linux-hwmon",
		},
		{
			ID:       "fedcba9876543210",
			Identity: HardwareDeviceIdentity{Vendor: "AMD", DeviceClass: "gpu", Model: "GPU"},
			Backend:  "linux-sysfs",
		},
	}
	got := attachMotherboardIdentity(devices, HardwareMetrics{
		MotherboardVendor: "ASUSTeK", MotherboardModel: "Example Board",
	})
	if got[0].Identity.Vendor != "ASUSTeK" || !strings.Contains(got[0].Identity.Model, "Example Board") {
		t.Fatalf("motherboard controller identity was not enriched: %+v", got[0].Identity)
	}
	if got[1].Identity.Vendor != "AMD" || got[1].Identity.Model != "GPU" {
		t.Fatalf("non-motherboard identity was modified: %+v", got[1].Identity)
	}
}

func TestAttachMemoryPlatformSensorsUsesMeasuredBytes(t *testing.T) {
	metrics := HardwareMetrics{
		MemoryUsage: 37.5, MemoryUsageSource: "gopsutil-memory",
		MemoryUsedBytes: 3000, MemoryTotalBytes: 8000,
	}
	got := attachMemoryPlatformSensors(nil, metrics, time.Now())
	if len(got) != 1 || got[0].Identity.DeviceClass != "memory" {
		t.Fatalf("expected one memory device: %+v", got)
	}
	if len(got[0].Sensors) != 3 {
		t.Fatalf("expected usage, used and total sensors: %+v", got[0].Sensors)
	}
	if got[0].Sensors[1].Value != 3000 || got[0].Sensors[2].Value != 8000 {
		t.Fatalf("memory byte readings were not preserved: %+v", got[0].Sensors)
	}
	if err := got[0].Validate(); err != nil {
		t.Fatalf("memory device validation failed: %v", err)
	}
}

func TestAttachMemoryPlatformSensorsDoesNotInferWhenUnavailable(t *testing.T) {
	got := attachMemoryPlatformSensors(nil, HardwareMetrics{
		MemoryUsage: 50, MemoryTotalBytes: 8192,
	}, time.Now())
	if len(got) != 0 {
		t.Fatalf("memory telemetry without source marker must not be published: %+v", got)
	}
}

func TestAttachMemoryPlatformSensorsRejectsInconsistentCounters(t *testing.T) {
	cases := []HardwareMetrics{
		{MemoryUsage: 101, MemoryUsageSource: "gopsutil-memory", MemoryTotalBytes: 100, MemoryUsedBytes: 50},
		{MemoryUsage: 50, MemoryUsageSource: "gopsutil-memory", MemoryTotalBytes: 100, MemoryUsedBytes: 101},
	}
	for _, metrics := range cases {
		if got := attachMemoryPlatformSensors(nil, metrics, time.Now()); len(got) != 0 {
			t.Fatalf("inconsistent memory counters must be rejected: %+v", got)
		}
	}
}

func TestAttachCPUPlatformSensorsPreservesZeroAndSubzeroTemperatures(t *testing.T) {
	for _, temperature := range []float64{0, -5} {
		got := attachCPUPlatformSensors(nil, HardwareMetrics{
			CPUManufacturer: "Intel", CPUModel: "Test CPU",
			CPUTemperature: temperature, CPUTemperatureSource: "test-temperature",
		}, time.Now())
		if len(got) != 1 || len(got[0].Sensors) != 1 || got[0].Sensors[0].Value != temperature {
			t.Fatalf("valid CPU temperature %v was not preserved: %+v", temperature, got)
		}
	}
}

func TestAttachCPUPlatformSensorsCreatesRecordForSubzeroTelemetryWithoutIdentity(t *testing.T) {
	got := attachCPUPlatformSensors(nil, HardwareMetrics{
		CPUTemperature: -5, CPUTemperatureSource: "test-temperature",
	}, time.Now())
	if len(got) != 1 || len(got[0].Sensors) != 1 || got[0].Sensors[0].Value != -5 {
		t.Fatalf("valid subzero CPU telemetry without identity was dropped: %+v", got)
	}
}

func TestAttachCPUPlatformSensorsUpdatesExistingDeviceAndPreservesOthers(t *testing.T) {
	identityOnly := HardwareMetrics{
		CPUManufacturer: "Intel", CPUModel: "Example CPU",
	}
	cpuDevices := attachCPUPlatformSensors(nil, identityOnly, time.Now().UTC())
	if len(cpuDevices) != 1 {
		t.Fatalf("expected identity-only CPU device, got %d", len(cpuDevices))
	}
	cpuID := cpuDevices[0].ID
	otherID := "fedcba9876543210"
	devices := append(cpuDevices, HardwareDevice{
		ID: otherID,
		Identity: HardwareDeviceIdentity{
			Vendor: "NVIDIA", DeviceClass: "gpu", Model: "Example GPU",
		},
		Backend: "test",
	})
	metrics := identityOnly
	metrics.CPUUsage = 42
	metrics.CPUUsageSource = "test-cpu"

	got := attachCPUPlatformSensors(devices, metrics, time.Now().UTC())
	if len(got) != 2 {
		t.Fatalf("existing CPU enrichment changed device count: %d", len(got))
	}
	if got[0].ID != cpuID || len(got[0].Sensors) != 1 {
		t.Fatalf("existing CPU device was not updated: %+v", got[0])
	}
	if got[1].ID != otherID || got[1].Identity.DeviceClass != "gpu" {
		t.Fatalf("unrelated device was not preserved: %+v", got[1])
	}
}
