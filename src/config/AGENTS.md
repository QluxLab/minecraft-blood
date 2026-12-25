# config module

Bootstrap configuration: launch argument parsing and the GameConfig the client
is built from. Ports the option table of `net.minecraft.client.main.Main`
(joptsimple specs) and `net.minecraft.client.main.GameConfig` from the
decompiled reference.

## Rules

- Keep this module free of windowing, rendering and platform concerns: it is
  plain data plus parsing, and its tests run standalone.
- The option table mirrors the launcher contract. Option names, defaults and
  required flags match upstream; when adding or renaming an option, check
  `Main.java` in the decompiled tree first.
- Parse errors are typed (`LaunchArgsError`); never print or exit here.
  Bootstrap decides how to report them.
- `now_ms` is passed into `parse_launch_args` instead of read from the clock,
  so the default username stays testable.
