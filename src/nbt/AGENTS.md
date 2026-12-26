# nbt module

Port of `net.minecraft.nbt`: the tag tree (`tag.blood`), the memory/depth
`NbtAccounter` (`nbt_accounter.blood`), binary and gzip I/O (`nbt_io.blood`),
compact string/SNBT output (`string_visitor.blood`), multi-line pretty
printing (`snbt_printer.blood`), and SNBT parsing (`snbt_parser.blood`). Tests
run standalone.
The helper layers are `nbt_ops.blood` (Blood-native `NbtOps` operations) and
`nbt_utils.blood` (`NbtUtils` comparison, structure-template, block-state, and
data-version helpers).

## Rules

- **Java fidelity is the contract.** Check `decompiled/net/minecraft/nbt/`
  before changing behavior. Compound iteration is the one intentional
  deviation: `std.Map` iteration follows insertion order until removal fills
  holes, but the binary writer and `tag_to_string` still sort keys by
  `std.text.cmp` to keep output deterministic. Round-trip tests compare
  decoded tags, not raw bytes for multi-key compounds.
- Binary reads/writes use byte slices (`std.bytes.Reader`/`Writer`). The
  file-path helpers `read_nbt_file`, `read_compressed_nbt_file`,
  `write_compressed_nbt_file`, and `write_nbt_file` require
  `{ std.sys.Fs }` and fail with `std.sys.IoError` plus `NbtError`.
  `read_nbt_file` answers `Option<Tag>`: a missing file is `.None`, matching
  Java `NbtIo.read(Path)`.
- `NbtError` is the single error type. `NbtError.Snbt { message }` carries
  parser failures; messages are descriptive text, not the upstream
  translation keys. `NbtOps` and `NbtUtils` failures use the other typed
  variants (`NotNumber`, `NotString`, `NotList`, `NotMap`, `NonStringKey`,
  `MissingValue`, `MissingCompound`, `MissingPaletteEntry`,
  `InvalidBlockState`, `DuplicatePaletteKey`, and the existing structural
  errors).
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
- `nbt_ops.blood` ports the operations that work directly on `Tag`; there is
  no `DynamicOps`/`DataResult` framework here, so `convertTo` is omitted.
  `NbtRecordBuilder` and the list/map collectors mirror Java's collector
  behavior, including generic-list conversion when a typed array becomes mixed.
- `nbt_utils.blood` ports `compareNbt`, data-version helpers, block-state
  packing/unpacking, and structure-template packing/unpacking.
  `CURRENT_DATA_VERSION` is `5136`, copied from the 26.4 reference's
  `SharedConstants.WORLD_VERSION` until `SharedConstants` is ported.
  `readBlockState`, `writeBlockState`, and `toPrettyComponent` are deferred
  with the block registry and component modules.
- Known SNBT limitations: `\N{...}` Unicode-name escapes and unpaired
  surrogate escapes (`\uD800`) are rejected; Blood `str` cannot hold invalid
  surrogate code units. `tag_to_string` emits compact SNBT;
  `pretty_tag_to_string` ports `SnbtPrinterTagVisitor` (four-space indent,
  `KEY_ORDER`/`NO_INDENTATION` paths, simple-key handling).
- Blood quirks: locals use `let x = ...` (no `let mut`); mutate through
  parameters with `fn f(mut p: u64)` and call with `mut p`. Recursive parser
  helpers take `mut pos` so the cursor advances in the caller.
