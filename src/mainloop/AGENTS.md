# mainloop module

Client main-loop scheduling: the fixed-timestep game-time accumulator
(DeltaTracker.Timer), display frame pacing (FramerateLimiter) and the per-frame
loop control flow (Minecraft.run / Minecraft.runTick).

## Rules

- Keep this module free of pkg/ui and platform concerns: timing and loop
  control only, so its tests run standalone against `std.sys.Clock.Test`.
- Time here is milliseconds like upstream (ns at the edges, converted once);
  the clock is monotonic - time moving backwards counts as no time.
- The virtual test clock never advances while `limit_display_fps` spin-waits
  its tail, so full-loop pacing tests must use the native clock; virtual-clock
  tests cover the deterministic paths (zero limit, past deadline, unpaced
  frames).
- Subsystems the loop schedules but does not own yet (window poll, world tick,
  GUI, render frame) stay as marked seams in `run_tick`; do not invent
  placeholders for them beyond those seams.
