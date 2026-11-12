package ui

import (
	"os"
	"path/filepath"
	"sync"
	"testing"
	"time"
)

func TestFormatClock(t *testing.T) {
	loc := time.FixedZone("CST", -6*3600)
	cases := []struct {
		hour, min int
		h24       bool
		want      string
	}{
		{0, 5, true, "00:05"},
		{0, 5, false, "12:05 AM"},
		{9, 5, true, "09:05"},
		{9, 5, false, "9:05 AM"},
		{12, 5, true, "12:05"},
		{12, 5, false, "12:05 PM"},
		{16, 5, true, "16:05"},
		{16, 5, false, "4:05 PM"},
		{23, 59, true, "23:59"},
		{23, 59, false, "11:59 PM"},
	}
	for _, c := range cases {
		at := time.Date(2026, 11, 8, c.hour, c.min, 0, 0, loc)
		if got := formatClock(at, c.h24); got != c.want {
			t.Errorf("formatClock(%02d:%02d, h24=%v) = %q, want %q", c.hour, c.min, c.h24, got, c.want)
		}
	}
}

func TestUse24HourClock(t *testing.T) {
	path, once, value := pyUIConfig, clock24Once, clock24Value
	defer func() {
		pyUIConfig, clock24Once, clock24Value = path, once, value
	}()
	pyUIConfig = filepath.Join(t.TempDir(), "py-ui-config.json")
	reset := func() { clock24Once = sync.Once{}; clock24Value = false }

	reset()
	if !use24HourClock() {
		t.Fatal("a missing spruce config should keep the 24-hour default")
	}
	if err := os.WriteFile(pyUIConfig, []byte(`{"use24HourClock": false}`), 0644); err != nil {
		t.Fatal(err)
	}
	reset()
	if use24HourClock() {
		t.Fatal("12-hour setting ignored")
	}
	if err := os.WriteFile(pyUIConfig, []byte(`{"use24HourClock": true}`), 0644); err != nil {
		t.Fatal(err)
	}
	reset()
	if !use24HourClock() {
		t.Fatal("24-hour setting ignored")
	}
}
