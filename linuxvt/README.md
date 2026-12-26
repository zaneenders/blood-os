# Linux console graphics

Blood OS and the graphical greeter use this display driver on little-endian LP64 Linux. Standalone Rex uses the separate [VT input driver](input/) and the shared [console package](../platform/console/) to handle input without opening a display.

## Keyboard and recovery

The `vtinput` package handles physical keys, LEDs, VT activation and the recovery pipe. `Keyboard.prepare` reads the keymap before raw mode. `Keyboard.start` starts a guard process that waits for the parent to finish. On an unexpected exit, the display driver restores the scanout before restoring the keyboard. A text client only restores the keyboard and terminal settings. `Keyboard.leave` retires the guard on a clean exit.

## Display ownership

Provide `linuxvt.Native`, `std.Unsafe` and `std.os.Libc` around `linuxvt.Driver`. Keep the console lifecycle on one thread. Each driver owns the font, display, saved keyboard state and recovery pipe for one session.

1. Call `Console.prepare` before raw mode. It saves termios and the translated keyboard layout.
2. Put the host in raw mode. Call `Console.open` with four words for width and height in pixels, followed by cell width and height. The desktop uses these dimensions to size its windows.
3. Call `Console.enter` before `Console.start`. The guard inherits the original CRTC and DRM file description before the modeset. Start GPU work after this step so worker threads inherit the blocked VT signals.
4. In the input loop, call `Console.poll`. A positive result requests a full redraw after reacquiring the VT. A negative result requires cleanup. `Console.present` copies XRGB8888 rows using the framebuffer pitch. To update a rectangle, pass the complete source frame, its stride in pixels, and the rectangle to `Console.present_region`. The driver clips the rectangle to the source bounds.
5. Close the display, leave the keyboard and restore host termios in that order. A clean shutdown retires the guard. If the parent dies, the guard checks display ownership and restores the console.

## Offscreen rendering

The embedded Rex terminal uses HarfBuzz and FreeType to render wide emoji clusters in color. Install Noto Color Emoji where Fontconfig can find it and restart Blood OS. Run `fc-match "Noto Color Emoji"` to check which font is selected. The renderer caches up to 128 scaled images per font size and falls back to the regular terminal renderer for unsupported clusters.

`Console.offscreen` loads the monospace face without opening a DRM device or taking a VT. Use `Console.glyph` to blend into a CPU buffer. The cache holds up to 95 printable ASCII masks for each of four styles and resets on close. `Typeface` uses the same FreeType layouts for proportional text. Its glyphs own their coverage bytes.

Run `blood test --release linuxvt/input linuxvt` from the Blood OS root. The tests use FreeType, anonymous mapped memory and blocked signals. The integration suite runs a private console simulation. A real modeset and VT handoff still require a foreground Linux console.
