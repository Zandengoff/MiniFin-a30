//go:build a30

package main

import "testing"

func TestDeviceNameA30(t *testing.T) {
	if Device != "Miyoo A30" {
		t.Fatalf("Device = %q, want Miyoo A30", Device)
	}
}
