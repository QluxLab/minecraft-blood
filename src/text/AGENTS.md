# text module

Port of `net.minecraft.network.chat`: the component value model and its JSON
layer. Tests run standalone (`blood test`). Files:

- `chat_formatting.blood` - `ChatFormatting` enum, `strip_formatting`,
  `get_by_code`.
- `text_color.blood` - `TextColor` struct, 16 named constants, `parse_color`
  (names + `#RRGGBB`), `serialize`, `TextColorError`.
- `font_description.blood` - `FontDescription` (Resource / AtlasSprite).
- `click_event.blood` - `ClickAction`, `ClickEvent` (untrusted-URI scheme
  check included).
- `hover_event.blood` - `HoverAction`, `HoverEvent.ShowText`.
- `style.blood` - `Style` (11 fields), `with_*`/`without_*`/`apply_*`,
  `to_string`.
- `contents.blood` - `Contents` (Plain/Translatable/Keybind), `TranslatableArg`,
  `FormatPart`, `TranslatableFormatError`, `decompose_template`,
  `find_format`, `get_argument`.
- `component.blood` - `Component` (contents + siblings + style), factories,
  mutators (`append`, `append_text`, `set_style`), pure `with_*` forms,
  `plain_parts`/`styled_parts` collectors, `get_string`.
- `component_utils.blood` - `ComponentUtils` (format lists, merge styles,
  copy-on-click, square-bracket wrapping).
- `common_components.blood` - `CommonComponents` constants/factories.
- `number_format.blood` - `NumberFormat` (Blank/Fixed/Styled) + `format`.
- `component_serialization.blood` - JSON codec layer
  (`ComponentSerializationError`, `decode_json`, `encode`).
- `text_tests.blood`, `serialization_tests.blood` - the tests.

## Rules

- **Java fidelity is the contract.** Check
  `decompiled/net/minecraft/network/chat/` before changing behavior.
- **`Component`/`MutableComponent` collapse into one value struct**
  `{contents, siblings, style}`. Java's mutating methods are free functions
  taking `mut` parameters (`Component.append(mut c, child)`,
  `Component.set_style(mut c, s)`); pure forms return new values
  (`with_style`, `with_format`, ...). Java's `Style.EMPTY` singleton-collapse
  machinery (`create`/`checkEmptyAfterChange`) is unobservable under value
  semantics: an all-`None` `Style` *is* `Style.EMPTY`, so it does not exist.
- **The visitor tree is replaced by concrete collectors.** `plain_parts` is
  the unstyled walk (`Vec<str>`, the `getString` shape); `styled_parts`
  yields `(Style, str)` chunks (siblings inherit the self style as parent,
  matching Java's styled visit). Both stop at `DEFAULT_MAX_ITERATION`
  (65536); `get_string` applies `STRING_SIZE_LIMIT` (1048576), counting
  UTF-16 code units like Java (a 4-byte UTF-8 sequence is exactly the astral
  plane, worth 2 units). A chunk cut mid-surrogate-pair drops the split
  character, where Java's `substring` would keep a lone surrogate that
  Blood's valid-UTF-8 strings cannot hold.
- **Errors are typed `fails` enums with reference-verbatim messages**:
  `TextColorError`, `TranslatableFormatError`, `ComponentSerializationError`.
  Where the upstream wording depends on the unported codec framework
  (`JavaOps`/`NbtOps`), the message is descriptive and marked in the file.
- **Translatable rendering consults `minecraft.locale.Language`** exactly
  like Java's `TranslatableContents.decompose()`: the translation of the key,
  falling back to the fallback (or the key when there is none). Deviation:
  Java reads a mutable global instance (`Language.getInstance()`); Blood has
  no mutable globals, so the Language is an explicit parameter of the
  collectors and getters (`plain_parts`, `styled_parts`, `get_string`,
  `get_string_default`). `Language.empty()` behaves like Java's pre-load
  state.
- **JSON layer** (`component_serialization.blood`): contents keys at the
  root (`text`, `translate`/`fallback`/`with`, `keybind`), `extra` only when
  non-empty, optional `style` object omitted when empty (the framework's
  optional/required split for `style` is unverifiable - documented
  assumption). Style fields are snake_case (`shadow_color`, `click_event`,
  ...). Decoding uses `fails` + `try/catch`; `try_collapse_to_string` (plain
  contents, no siblings, empty style) gates component-valued translatable
  args on the encode side.
- **Untrusted-URI check** (`ClickEvent.is_allowed_untrusted_uri`): manual
  ASCII scheme check requiring `http`/`https`; `java.net.URI`'s full RFC
  validation is deferred.

## Deferred seams

Not ported because their dependencies are not in the repo:

- Chat protocol: signing, `ChatType`, `FilterMask`, `ChatDecorator`,
  `ChatSession` (network/protocol + security modules unported).
- `Score`, `Selector`, `Nbt`, `Object` contents and the `contents/data/*` +
  `contents/objects/*` helper types (entity/brigadier/data-resolution
  unported).
- `ResolutionContext` and every `resolve` path (registry resolution for
  item/entity contents).
- `PlayerSprite` / `ResolvableProfile` (profile system unported).
- `ClickEvent.ShowDialog` / `ClickEvent.Custom` (need `NbtOps` conversion);
  `HoverEvent.ShowItem` / `ShowEntity` (item/entity systems unported).
- `flatRestrictedCodec`, the stream codecs (`StreamCodec` framework absent),
  the `translationArg` family, `Component.fromMessage` (brigadier),
  `isTranslationResolvable`, visual-order text, and the `shadow_color`
  vector4f alternative shape.
- `NumberFormat.type()` / registry codecs (registry unported); the enum and
  `format` are ported.

## Verification

`blood check` and `blood test` must pass before finishing. The test suites
cover: formatting codes + stripping, color parse/serialize round trips and
error messages, style field behavior, click/hover events, the translatable
template engine (positional indexes, `%%`, error shapes), component
construction/mutation/visits, `ComponentUtils`, `CommonComponents`,
`NumberFormat`, JSON decode/encode round trips with the reference error
messages, and translatable rendering through a loaded Language (the locale
module itself is tested in `src/locale/`).

## Gotchas found while porting (Blood-specific)

- A bare `match` (or any expression) used as a *statement* compiles but its
  value is silently discarded - the `format_list` single-item fast path lost
  its `return` this way. Always bind or return.
- An enum constructor (`.Variant(...)`) directly as an `==` operand is
  rejected (`dot_call`); compare via `match` or wrap in parentheses.
- Inside `catch` arms, `Vec.new()` needs an explicit type argument
  (`Vec.new<FormatPart>()`) - inference does not flow into the arm.
- Enum declarations use bare variant names (`Str(str),`); the dot prefix is
  construction/match syntax only.
- String escapes are standard: source `"\n"` is a newline (1 char), source
  `"\\n"` is backslash + `n` (2 chars). When generating Blood source from
  Python, remember Python's own escaping layer.

