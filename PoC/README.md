# PoC

First experiments for the Blood port. Each experiment is its own Blood package.

## cube - native window + 3D cube via pkg/ui

`pkg/ui` renders native windows through wgpu-native (Vulkan backend on Linux). The cube is
CPU-transformed triangle geometry drawn into a `View.canvas` with `Ctx.tri_solid`.

Run from this directory, inside `nix develop` at the repo root:

```sh
blood pkg lock                          # fetch the pinned ui dependency once
blood test                              # headless math + frame tests
blood run                               # interactive window; Escape or close to quit
blood run -- --frames 240               # auto-quits after ~240 presented frames
blood run -- --dump /tmp/cube.bmp       # offscreen headless render, 32-bit BMP out
```

`--dump` is the offline verification path: it pixel-reads the headless surface and writes a
BMP, no window needed.

Native windowed runs additionally need the `pkg/ui` Linux dev stack (wgpu-native, Wayland/XCB
headers). The repo flake provides it through `nix develop`.
