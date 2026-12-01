module github.com/zakijss/minifin

go 1.27

require (
	github.com/zakijss/minideck v1.0.2
	golang.org/x/image v0.48.0
)

// Local fork: the A30's portrait framebuffer needs a rotated display backend
// and its pad arrives on a different evdev node than the Mini's.
replace github.com/zakijss/minideck => ./third_party/minideck

require (
	golang.org/x/crypto/x509roots/fallback v0.0.0-20261020153306-9f2b28d4331a // indirect
	golang.org/x/sys v0.50.0 // indirect
	golang.org/x/text v0.44.0 // indirect
)
