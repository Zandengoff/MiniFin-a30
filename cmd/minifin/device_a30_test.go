//go:build a30

package main

import (
	"path/filepath"
	"testing"
)

func TestDeviceNameA30(t *testing.T) {
	if Device != "Miyoo A30" {
		t.Fatalf("Device = %q, want Miyoo A30", Device)
	}
}

func TestA30DownloadDir(t *testing.T) {
	app := "/mnt/SDCARD/App/MiniFin"
	if got := (Settings{}).downloadDir(app, true); got != filepath.Join(app, "downloads") {
		t.Fatalf("default download dir = %q, want app downloads", got)
	}
	if got := (Settings{Downloads: "app"}).downloadDir(app, true); got != filepath.Join(app, "downloads") {
		t.Fatalf("app download dir = %q", got)
	}
	if got := (Settings{Downloads: "media"}).downloadDir(app, true); got != mediaDir {
		t.Fatalf("media download dir = %q, want %q", got, mediaDir)
	}
	if got := (Settings{Downloads: "videos"}).downloadDir(app, true); got != mediaDir {
		t.Fatalf("legacy videos download dir = %q, want %q", got, mediaDir)
	}
}
