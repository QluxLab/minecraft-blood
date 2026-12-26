# locale module

Port of `net.minecraft.locale`: the translation table the chat render path
consults for translatable components. One file (`language.blood`) plus
`language_tests.blood`; tests run standalone.

## Rules

- **Java fidelity is the contract.** Check
  `decompiled/net/minecraft/locale/Language.java` before changing behavior.
- `Language` is a value struct (`entries: std.Map<str, str>` + a
  `right_to_left` flag that is always false; no RTL locale data is ported).
  Java holds a mutable global instance (`getInstance`/`inject`); Blood has no
  mutable globals, so the Language is threaded explicitly through the text
  module's collectors and getters (`plain_parts`, `styled_parts`,
  `get_string`, ...). `Language.empty()` stands in for the pre-load state:
  every lookup misses and `get_or_default` returns the key or the fallback,
  exactly like Java before a lang file loads.
- Java's `DEFAULT_INSTANCE` parses `/assets/minecraft/lang/en_us.json` from
  the jar. Vanilla assets may not be bundled (repo legal boundary), so the
  port has no default data; load user-provided files with `from_json_text`
  or `load_file`.
- `from_json_text` mirrors `Language.loadFromJson`: strict JSON parse (the
  root must be an object), every value converted with
  `GsonHelper.convertToString` semantics (primitives only; the type names in
  `LocaleError.ExpectedString.found` follow `GsonHelper.getType`), then the
  `%(\d+\$)?[\d.]*[df]` -> `%$1s` sanitization (a hand-rolled scanner with
  the regex's greedy backtracking). Deviation: Gson returns the raw literal
  text of numeric primitives; the port's `JsonValue` normalizes numbers at
  parse time (`1.50` renders as `1.5`). Lang files use strings in practice.
- `get_or_default(lang, key, default)` collapses Java's two `getOrDefault`
  overloads: `default` `.None` is the single-argument form (defaults to the
  key).
- `DeprecatedTranslationsInfo` (deprecated-key remapping from default
  resources) and `getVisualOrder` (visual-order text) stay deferred with the
  rest of the resource/render stack.

## Verification

`blood check` and `blood test` must pass. Tests cover the sanitization
patterns (including the non-matching shapes the regex leaves alone),
`get_or_default`/`has`, primitive conversion and the typed error variants,
document-level errors, and multi-byte UTF-8 values surviving the scanner.
`load_file` is a thin `read_text` + `from_json_text` wrapper and is not
tested (tests have no `{ std.sys.Fs }` host; same posture as the NBT file
helpers).
