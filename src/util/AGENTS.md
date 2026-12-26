# util module

Shared math and utility ports: `Mth`, `Vec3`/`Vec2`/`Vec3i`, the JOML types the
game uses (`Vec3f`, `Quaternionf`, ...), `StreamCodec`/`ByteBufCodecs` over
`std.bytes`, JSON reading, string hash codes, and `LegacyRandomSource`. These
are the primitives every other module builds on; tests run standalone.

## Rules

- **Java fidelity is the contract.** Check the decompiled reference
  (`net/minecraft/util/Mth.java`, `world/phys/Vec3.java`, JOML sources) before
  changing behavior. Integer arithmetic wraps (`std.i32.wrapping_*`), and
  double-to-int casts follow JLS 5.1.3 (NaN -> 0, out-of-range saturates to
  MAX/MIN, otherwise truncate toward zero) via the `java_f64_to_i32` /
  `java_f64_to_i64` helpers in `mth.blood`.
- `Mth.sin`/`cos` use the quantized 65536-entry table, not `std` trig;
  `sqrt`/`tan` evaluate in double and round back to float, matching JOML.
  `Mth.atan2` is a table refinement of Java's algorithm -- it is only
  accurate to ~1e-5, so never assert it bit-exact.
- **Tests are generated, never hand-edited.** `util_goldens.blood` comes from
  a Java mirror of every function (`work/goldens/Gen.java`, needs JDK 25+,
  run from the repo root):
  ```sh
  javac work/goldens/Gen.java -d work/goldens && java -cp work/goldens Gen
  { echo "namespace minecraft.util"; echo; cat work/goldens/util_goldens.blood; } \
    > src/util/util_goldens.blood
  ```
  `RandomSupport.seedFromHashOf` goldens live in `random_goldens.blood`,
  generated the same way from `work/goldens/GenRandomSeeds.java` (a mirror of
  that one function):
  ```sh
  javac work/goldens/GenRandomSeeds.java -d work/goldens && java -cp work/goldens GenRandomSeeds > work/goldens/random_goldens.blood
  { echo "namespace minecraft.util"; echo; cat work/goldens/random_goldens.blood; } \
    > src/util/random_goldens.blood
  ```
  The mirror replicates Java semantics exactly (LCG state, float rounding,
  `(int)` cast saturation), so a failing golden means the port diverged from
  Java -- fix the port, not the golden. Golden values are computed in the
  generator; never type them by hand.
- **Blood quirks this module relies on:**
  - `mut` parameters write back to the caller; call sites write `mut x`
    (never `let mut`, which is rejected).
  - A *stored* fn value cannot take a `mut` argument whose type holds a view
    (`cannot_mutate_immutable_borrow` on `std.bytes.Reader`). Chained decode
    calls the plain functions directly (`read_var_int(mut r)`), not
    `codec.decode(mut r)`; the encode side works through struct fields.
  - Shifts of 64 or more trap; guard them (`read_var_long`).
  - Float specials are `std.f32.NAN`/`.INFINITY`/`.NEG_INFINITY`; string
    escapes use the braced form `\u{1F600}`.
- Keep new primitives here only when more than one module needs them; module
  logic stays in its own module.

- `unit.blood` ports `net.minecraft.util.Unit`: a field-less struct singleton
  (`UNIT`) with the zero-byte stream codec and the empty-compound NBT form
  (`Unit.to_tag`/`from_tag`) the data-component layer uses.
