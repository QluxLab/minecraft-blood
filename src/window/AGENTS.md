# window module

Window + input backend: the port of `net/minecraft/client/input` (event
records and the InputWithModifiers checks) plus the wire side of the native
event plumbing (`SDLEventHandler.pollEvents`, `Window.handleEvent`): pkg/ui
`HostEvent`s in, `GameInput`s out, in a per-frame `InputBackend` log the
bootstrap drains.

## Rules

- This module is the pkg/ui boundary. Key space, modifiers and buttons are
  pkg/ui's (`ui.KeyIn`, `ui.Mods`, `ui.Button`), not SDL's; the upstream SDL
  scancode/modifier/button values stay as comments at each mapping site so the
  conversion remains auditable against `decompiled/net/minecraft/client/input/`.
- Conversion is pure and total: `InputBackend.ingest` maps one `HostEvent` to
  at most one `GameInput`, never fails, and drops events with no upstream
  counterpart (EV_MODS, EV_HOTKEY, IME until the chat/text seam) with the
  reason documented in `host_event_input`.
- Action values match upstream: key press/repeat/release is 1/-1/0, mouse
  button down/up is 1/0.
- `InputBackend` owns pointer-position tracking (move deltas, first-move
  ignore, leave-marker skip). Consumers drain the log every frame with
  `take_events` -- it is a between-ingest-and-drain mailbox, never a growing
  history.
- KeyboardHandler/MouseHandler consumption (key state, grab, double clicks,
  hotbar scrolling, debug keys) is not ported; it lands with the GUI and
  player modules. `PreeditEvent.to_formatted_text` is ported against the
  Component/text system; the widget that renders it lands with the GUI.
- The bootstrap loop routes each polled event with `Window.route_event_with`
  (not `poll_inputs_with`), so the backend sees every host event while the
  scene keeps bindings/clicks/fields. The route pre-step `poll_inputs_with`
  performs is unneeded while the bootstrap has a single static screen.
- Tests are headless and pure: conversion tests build `HostEvent`s directly;
  the routed-loop test uses `ui.Window.headless` with
  `provide { ui.WindowHost }`.
