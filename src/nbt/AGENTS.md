# nbt module

Port of `net.minecraft.nbt`: the tag tree (`tag.blood`), the memory/depth
`NbtAccounter` (`nbt_accounter.blood`), binary and gzip I/O (`nbt_io.blood`),
compact string/SNBT output (`string_visitor.blood`), multi-line pretty
printing (`snbt_printer.blood`), and SNBT parsing (`snbt_parser.blood`). Tests
run standalone.

## Rules

- **Java fidelity is the contract.** Check `decompiled/net/minecraft/nbt/`
  before changing behavior. Compound iteration is the one intentional
  deviation: Blood maps have no insertion order, so both the binary writer and
  `tag_to_string` sort keys by `std.text.cmp` to keep output deterministic.
  Java orders hash maps by insertion/hash; round-trip tests compare decoded
  tags, not raw bytes for multi-key compounds.
- Reads/writes use byte slices (`std.bytes.Reader`/`Writer`), not files.
  Path-based `NbtIo` helpers are not ported yet.
- `NbtError` is the single error type. `NbtError.Snbt { message }` carries
  parser failures; messages are descriptive text, not the upstream
  translation keys.
- `NbtAccounter` charges the same sizes as upstream (compound base 48, entry
  key 28 + UTF-16 length, list base 36, pay payload sizes, etc.). Root tag id
  and root name are not charged. Depth limit is 512.
- Lists remember their element type in the binary format. A heterogeneous
  `Tag.List` is written as a list of compounds with a single wrapper key, as
  upstream does; homogeneous lists write the element tag type directly.
- Numeric tags use Java conversion semantics (truncation toward zero,
  saturating byte/short/int/long casts, NaN -> 0); `as_bool` is true for any
  non-zero number, including NaN.
- Binary strings use modified UTF-8 (1/2/3-byte forms, NUL as `C0 80`).
  Supplementary characters are written as two 3-byte surrogate units; the
  reader combines valid surrogate pairs back into one scalar and replaces
  lone surrogate units with U+FFFD because Blood strings are valid UTF-8.
- Java float/double text follows JDK rules (`1.0E7`, `1.0E-4`, `Infinity`,
  `NaN`), normalized from `std.text.show`.
- SNBT parser checks grammar behavior against `SnbtGrammar.java`, including
  Brigadier's whitespace-skipping between terminals (so `1 . 5 e 1` is
  `15.0`), suffix ordering (`ub`, `sb`, bare `b/s/i/l`), leading-zero
  rejection, typed-array backtracking, builtins `bool(...)`/`uuid(...)`, and
  JDK 25 `UUID.fromString`'s canonical fast path and lenient 5-part slow path.
- Known SNBT limitations: `\N{...}` Unicode-name escapes and unpaired
  surrogate escapes (`\uD800`) are rejected; Blood `str` cannot hold invalid
  surrogate code units. `tag_to_string` emits compact SNBT;
  `pretty_tag_to_string` ports `SnbtPrinterTagVisitor` (four-space indent,
  `KEY_ORDER`/`NO_INDENTATION` paths, simple-key handling).
- Blood quirks: locals use `let x = ...` (no `let mut`); mutate through
  parameters with `fn f(mut p: u64)` and call with `mut p`. Recursive parser
  helpers take `mut pos` so the cursor advances in the caller.
