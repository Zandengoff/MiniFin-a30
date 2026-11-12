package ui

import (
	"image"
	"image/color"
	"testing"
)

// The A30 mapping must match the one the other A30 ports use: logical
// (x, y) goes to panel (y, fbH-1-x), i.e. a 90° counter-clockwise turn.
func TestRotate90CCW(t *testing.T) {
	src := image.NewRGBA(image.Rect(0, 0, W, H))
	corners := map[image.Point]color.RGBA{
		{0, 0}:         {255, 0, 0, 255},
		{W - 1, 0}:     {0, 255, 0, 255},
		{0, H - 1}:     {0, 0, 255, 255},
		{W - 1, H - 1}: {255, 255, 255, 255},
	}
	for p, c := range corners {
		src.SetRGBA(p.X, p.Y, c)
	}
	dst := make([]byte, H*W*4)      // 480x640, same pixel count
	rotate90CCW(dst, src.Pix, H, W) // fbW=480, fbH=640

	at := func(px, py int) color.RGBA {
		i := (py*H + px) * 4
		return color.RGBA{dst[i+2], dst[i+1], dst[i], 255}
	}
	for p, c := range corners {
		px, py := p.Y, W-1-p.X
		if got := at(px, py); got != c {
			t.Errorf("(%d,%d) went to (%d,%d) as %v, want %v", p.X, p.Y, px, py, got, c)
		}
	}

	s := &Screen{rot: rot90ccw, fbW: H, fbH: W}
	for _, p := range []image.Point{{0, 0}, {1, 2}, {W - 1, H - 1}} {
		i := s.fbPixel(1, p.X, p.Y)
		want := W*H + (W-1-p.X)*H + p.Y
		if i != want {
			t.Errorf("fbPixel(1, %d, %d) = %d, want %d", p.X, p.Y, i, want)
		}
	}
}

// Present's A30 path, with one framebuffer page, must turn the logical
// image onto the panel the same way.
func TestPresentA30(t *testing.T) {
	s := &Screen{
		RGBA: image.NewRGBA(image.Rect(0, 0, W, H)),
		rot:  rot90ccw, fbW: H, fbH: W, pageSize: W * H * 4, pages: 1,
		mem: make([]byte, W*H*4), noVsync: true,
	}
	red := color.RGBA{255, 0, 0, 255}
	s.SetRGBA(0, 0, red)
	s.SetRGBA(W-1, H-1, color.RGBA{0, 255, 0, 255})
	s.Present()

	got := func(px, py int) color.RGBA {
		i := (py*H + px) * 4
		return color.RGBA{s.mem[i+2], s.mem[i+1], s.mem[i], 255}
	}
	if c := got(0, W-1); c != red {
		t.Errorf("logical (0,0) shown as %v, want %v", c, red)
	}
	if c := got(H-1, 0); c != (color.RGBA{0, 255, 0, 255}) {
		t.Errorf("logical (%d,%d) shown as %v", W-1, H-1, c)
	}
}
