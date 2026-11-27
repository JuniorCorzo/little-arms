<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/brand/little-arms-lockup-dark.svg">
  <img alt="Little Arms" src="docs/brand/little-arms-lockup-light.svg" width="320">
</picture>

A native Linux desktop client for [Rex](https://www.superlogical.com/rex/docs/), built for Wayland and right at home on Omarchy.

It's a T. rex joke. It can't reach everything, and it doesn't need to; the Rex server does the heavy lifting, and Little Arms just has to show your sessions and get your keystrokes there fast.

## Status

Early. The scaffold builds and opens a window; the real client is being built on branches. Start with [docs/research.md](docs/research.md) for how Rex works, [docs/design.md](docs/design.md) for how it should look, and [docs/brand.md](docs/brand.md) for the logo and icon files.

## Building

You need Rust, Qt 6.9+ (`qt6-base`, `qt6-declarative`, `qt6-wayland`, `qt6-svg`, `qt6-shadertools`) and Zig 0.17+.

The terminal emulation comes from libghostty-vt, Ghostty's terminal library. It's built from Ghostty's own release and linked in statically, so you don't need Ghostty installed. Build it once, then run the app:

```sh
scripts/build-libghostty-vt.sh
cargo run -p little-arms
```

The script downloads libghostty-vt 1.0.2, checks it against pinned hashes and builds it into `third_party/`. To use a build of your own, point `LIBGHOSTTY_VT_DIR` at a prefix with `include/ghostty/vt.h` and `lib/libghostty-vt.a`.

A Rex server has to be running for there to be anything to show. On Arch, the `rex` package's user unit does it: `systemctl --user enable --now rex.socket`.

## Packaging

`packaging/arch/PKGBUILD` builds `little-arms-git` from this repo, with the `.desktop` entry and icon from `packaging/`.
