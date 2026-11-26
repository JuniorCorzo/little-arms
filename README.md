# Little Arms

A native Linux desktop client for [Rex](https://www.superlogical.com/rex/docs/), built for Wayland and right at home on Omarchy.

It's a T. rex joke. It can't reach everything, and it doesn't need to; the Rex server does the heavy lifting, and Little Arms just has to show your sessions and get your keystrokes there fast.

## Status

Early. The scaffold builds and opens a window; the real client is being built on branches. Start with [docs/research.md](docs/research.md) for how Rex works and [docs/design.md](docs/design.md) for how it should look.

## Building

You need Rust, Qt 6.9+ (`qt6-base`, `qt6-declarative`, `qt6-wayland`, `qt6-svg`, `qt6-shadertools`) and `libghostty-vt`, which ships with the `ghostty` package on Arch.

```sh
cargo run -p little-arms
```

A Rex server has to be running for there to be anything to show. On Arch, the `rex` package's user unit does it: `systemctl --user enable --now rex.socket`.

## Packaging

`packaging/arch/PKGBUILD` builds `little-arms-git` from this repo, with the `.desktop` entry and icon from `packaging/`.
