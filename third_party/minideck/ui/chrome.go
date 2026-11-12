package ui

import (
	"context"
	"encoding/json"
	"fmt"
	"image"
	"os"
	"os/exec"
	"path/filepath"
	"strconv"
	"strings"
	"sync"
	"time"
)

// ---- status: clock, battery, tailnet ----

var status struct {
	mu       sync.Mutex
	read     time.Time
	battery  int  // -1 unknown
	charging bool // the charger is plugged in and charging
	wifi     int  // 1-3 connected, with that many bars of signal; 0 not; -1 unknown
	tailnet  bool
	loc      *time.Location
	axpBusy  bool // a charging check is running (see readCharging)
}

func onionLocation() *time.Location {
	// spruceOS on the A30 keeps the real zone as an IANA name in a shared
	// JSON file, with the zoneinfo files on the card. Its /etc/localtime is
	// a broken symlink and TZ is unset, so Go's time.Local would otherwise
	// be UTC while the menu shows local time.
	if loc := a30Location(); loc != nil {
		return loc
	}
	// Onion keeps the zone as a POSIX string such as "UTC+04:00", where the
	// sign is inverted: UTC+04:00 is four hours behind UTC.
	for _, p := range []string{"/mnt/SDCARD/.tmp_update/config/.tz", "/etc/TZ", "/tmp/TZ"} {
		b, err := os.ReadFile(p)
		if err != nil {
			continue
		}
		tz := strings.TrimSpace(string(b))
		if !strings.HasPrefix(tz, "UTC") || len(tz) < 4 {
			continue
		}
		sign := 1
		if tz[3] == '+' {
			sign = -1
		}
		var h, m int
		fmt.Sscanf(tz[4:], "%d:%d", &h, &m)
		return time.FixedZone(tz, sign*(h*3600+m*60))
	}
	return time.Local
}

// Location is the zone the status bar uses. Apps also set time.Local to it
// at startup so their log timestamps match the clock.
func Location() *time.Location { return onionLocation() }

// a30Location reads spruceOS's chosen IANA zone from its shared settings
// and loads the matching file from the card's zoneinfo directory. The
// launcher also exports TZ and ZONEINFO; this keeps the clock right when an
// app is started another way.
func a30Location() *time.Location {
	const (
		shared   = "/mnt/SDCARD/Saves/spruce/shared-system.json"
		zoneinfo = "/mnt/SDCARD/spruce/zoneinfo"
	)
	b, err := os.ReadFile(shared)
	if err != nil {
		return nil
	}
	var cfg struct {
		Timezone string `json:"timezone"`
	}
	if json.Unmarshal(b, &cfg) != nil {
		return nil
	}
	zone := cfg.Timezone
	if zone == "" || len(zone) > 64 || strings.Contains(zone, "..") ||
		strings.HasPrefix(zone, "/") || strings.Contains(zone, `\`) {
		return nil
	}
	data, err := os.ReadFile(filepath.Join(zoneinfo, zone))
	if err != nil {
		return nil
	}
	loc, err := time.LoadLocationFromTZData(zone, data)
	if err != nil {
		return nil
	}
	return loc
}

func readStatus() (int, bool, *time.Location) {
	b, _, tn, loc := readStatusAll()
	return b, tn, loc
}

// readStatusAll also reports Wi-Fi (1-3 connected, with that signal; 0
// not; -1 unknown).
func readStatusAll() (int, int, bool, *time.Location) {
	st := readStatusInfo()
	return st.battery, st.wifi, st.tailnet, st.loc
}

// statusInfo is what the status bar shows.
type statusInfo struct {
	battery  int
	charging bool
	wifi     int
	tailnet  bool
	loc      *time.Location
}

// readStatusInfo reads the status, at most every 20 s: Onion's battery
// percentage, whether it is charging, Wi-Fi and its signal, and whether
// MiniScale is running.
func readStatusInfo() statusInfo {
	status.mu.Lock()
	defer status.mu.Unlock()
	if time.Since(status.read) > 20*time.Second {
		status.read = time.Now()
		status.battery = readBattery()
		readCharging()
		status.wifi = -1
		if b, err := os.ReadFile("/sys/class/net/wlan0/operstate"); err == nil {
			status.wifi = 0
			if strings.TrimSpace(string(b)) == "up" {
				status.wifi = 3
				if b, err := os.ReadFile("/proc/net/wireless"); err == nil {
					status.wifi = wifiBars(string(b))
				}
			}
		}
		_, err := os.Stat("/tmp/miniscale/tailscaled.sock")
		status.tailnet = err == nil
		if status.loc == nil {
			status.loc = onionLocation()
		}
	}
	return statusInfo{status.battery, status.charging, status.wifi, status.tailnet, status.loc}
}

// readBattery is the charge percentage: Onion's /tmp/percBat on the Mini
// family, or the kernel's power-supply class (the A30). -1 when unknown.
func readBattery() int {
	paths := append([]string{
		"/tmp/percBat",
		// The A30's AXP22 supply.
		"/sys/devices/platform/axp22_board/axp22-supplyer.20/power_supply/battery/capacity",
	}, powerFiles("capacity")...)
	for _, p := range paths {
		b, err := os.ReadFile(p)
		if err != nil {
			continue
		}
		if v, err := strconv.Atoi(strings.TrimSpace(string(b))); err == nil && v >= 0 && v <= 100 {
			return v
		}
	}
	return -1
}

// powerFiles lists the files called name in the kernel's power supplies.
func powerFiles(name string) []string {
	paths, _ := filepath.Glob("/sys/class/power_supply/*/" + name)
	return paths
}

// wifiBars turns wlan0's link quality in /proc/net/wireless (out of 70)
// into 1-3 bars; 3 if the line isn't there.
func wifiBars(proc string) int {
	for line := range strings.Lines(proc) {
		f := strings.Fields(line)
		if len(f) < 3 || f[0] != "wlan0:" {
			continue
		}
		q, err := strconv.ParseFloat(strings.TrimSuffix(f[2], "."), 64)
		switch {
		case err != nil:
			return 3
		case q >= 45:
			return 3
		case q >= 25:
			return 2
		}
		return 1
	}
	return 3
}

// axpTest is the Mini Plus's power chip tool, which Onion also asks
// whether the battery is charging; on the Mini, GPIO 59 tells.
const (
	axpTest = "/customer/app/axp_test"
	gpio59  = "/sys/devices/gpiochip0/gpio/gpio59/value"
)

// readCharging updates status.charging. The Mini's GPIO is a file read;
// the Mini Plus's tool takes a moment, so it runs in the background and
// the bar shows the answer from then on. The caller holds status.mu.
func readCharging() {
	if _, err := os.Stat(axpTest); err != nil {
		if b, err := os.ReadFile(gpio59); err == nil {
			status.charging = strings.TrimSpace(string(b)) == "1"
			return
		}
		// The A30's AXP22 supply, or the flag its menu leaves.
		if _, err := os.Stat("/tmp/battery_charging"); err == nil {
			status.charging = true
			return
		}
		if b, err := os.ReadFile("/sys/devices/platform/axp22_board/axp22-supplyer.20/power_supply/battery/online"); err == nil {
			status.charging = strings.TrimSpace(string(b)) == "1"
			return
		}
		// Anything else with the kernel's power supply class.
		for _, p := range powerFiles("status") {
			b, err := os.ReadFile(p)
			if err != nil {
				continue
			}
			switch strings.TrimSpace(string(b)) {
			case "Charging", "Full":
				status.charging = true
				return
			case "Discharging":
				status.charging = false
				return
			}
		}
		status.charging = false
		return
	}
	if status.axpBusy {
		return
	}
	status.axpBusy = true
	go func() {
		ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
		defer cancel()
		cmd := exec.CommandContext(ctx, axpTest)
		cmd.Dir = filepath.Dir(axpTest)
		out, err := cmd.Output()
		status.mu.Lock()
		defer status.mu.Unlock()
		status.axpBusy = false
		if err == nil {
			status.charging = axpCharging(string(out))
		}
	}()
}

// axpCharging reads axp_test's answer, such as
// {"battery":97, "voltage":4174, "charging":3}: 3 is charging.
func axpCharging(out string) bool {
	_, after, ok := strings.Cut(out, `"charging":`)
	if !ok {
		return false
	}
	after = strings.TrimSpace(after)
	end := strings.IndexFunc(after, func(r rune) bool { return r < '0' || r > '9' })
	if end < 0 {
		end = len(after)
	}
	return after[:end] == "3"
}

// pyUIConfig is where spruceOS's PyUI keeps the user's clock format. A
// missing file (Onion, or a computer) keeps the old 24-hour display.
var pyUIConfig = "/mnt/SDCARD/App/PyUI/py-ui-config.json"

var (
	clock24Once  sync.Once
	clock24Value bool
)

// use24HourClock reads spruceOS's "24 Hour Clock" setting. Its default is
// the 12-hour clock, which is what the menu shows before the user changes
// it.
func use24HourClock() bool {
	clock24Once.Do(func() {
		b, err := os.ReadFile(pyUIConfig)
		if err != nil {
			clock24Value = true // not spruceOS: MiniDeck's usual 24-hour clock
			return
		}
		var cfg struct {
			Use24 bool `json:"use24HourClock"`
		}
		if json.Unmarshal(b, &cfg) != nil {
			clock24Value = true
			return
		}
		clock24Value = cfg.Use24
	})
	return clock24Value
}

// clockText is the status bar's time, in the format the menu uses.
func clockText(loc *time.Location) string {
	return formatClock(time.Now().In(loc), use24HourClock())
}

// formatClock is split out so the two formats can be tested.
func formatClock(t time.Time, h24 bool) string {
	if h24 {
		return t.Format("15:04")
	}
	return t.Format("3:04 PM")
}

// statusKey changes whenever the status bar would look different.
func statusKey() string {
	st := readStatusInfo()
	return fmt.Sprintf("%d|%v|%d|%v|%s", st.battery, st.charging, st.wifi, st.tailnet, clockText(st.loc))
}

// StaticFrame draws a screen's fixed parts (background, large title,
// subtitle, status bar, button bar) and returns where content starts, like
// Background+Header+Footer. The result is kept, so later frames with the
// same title, subtitle and buttons (and the same clock minute and battery)
// copy it instead of drawing it again; then only the content is drawn.
func (s *Screen) StaticFrame(title, sub string, hints ...Hint) int {
	key := fmt.Sprint(title, "\x00", sub, "\x00", hints, "\x00", s.ticker != "", "\x00", statusKey())
	if s.static != nil && s.staticKey == key {
		copy(s.Pix, s.static.Pix)
		s.bgID = s.staticBg
		s.DrawTicker() // it scrolls: always fresh
		return s.staticTop
	}
	s.Background()
	top := s.Header(title, sub)
	s.Footer(hints...)
	if s.static == nil {
		s.static = image.NewRGBA(s.Rect)
	}
	copy(s.static.Pix, s.Pix)
	s.staticKey, s.staticBg, s.staticTop = key, s.bgID, top
	return top
}
