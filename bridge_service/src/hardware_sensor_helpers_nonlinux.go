//go:build !linux

package main

// appendUniqueHardwareSensor is shared by telemetry collectors on platforms
// where Linux sysfs discovery is not compiled in. Linux keeps the equivalent
// helper beside its sysfs discovery implementation.
func appendUniqueHardwareSensor(device *HardwareDevice, sensor HardwareSensor) {
	for _, existing := range device.Sensors {
		if existing.ID == sensor.ID {
			return
		}
	}
	device.Sensors = append(device.Sensors, sensor)
}
