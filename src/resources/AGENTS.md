# resources module

Port of `net.minecraft.resources`: `Identifier` (`resources/Identifier.java`,
the 26.4 rename of `ResourceLocation`) and `ResourceKey`. Tests run standalone
in `resources_tests.blood`.

## Rules

- **Java fidelity is the contract.** Check `decompiled/net/minecraft/resources/`
  before changing behavior. `Identifier` keeps Java's character-set validation
  (`valid_namespace_char` / `valid_path_char`); Blood has no char literals, so
  the checks compare numeric code points (`'a'=97 'z'=122 '0'=48 '9'=57
  '_'=95 '-'=45 '.'=46 '/'=47 ':'=58`).
- `namespace` is a Blood keyword: the struct field is `r#namespace`, and
  locals/params use `ns`. Java's `getNamespace()`/`getPath()` have no direct
  equivalent; the fields are pub instead.
- `str` has no `+`: prefix/suffix helpers (`with_prefix`/`with_suffix`) build
  through interpolation.
- Wire form (`identifier_encode`/`identifier_decode`, wrapped by
  `Identifier.stream_codec()`): varint length + UTF-8 bytes of the full
  "ns:path" string, matching `STRING_UTF8`. `resource_key_encode`/
  `resource_key_decode` carry the registry name then the location the same
  way.
- `ResourceKey` drops Java's phantom type parameter and interning: it is
  non-generic and compared structurally. `ResourceKey.ROOT_REGISTRY_NAME`
  (`minecraft:root`) lives here until `core.registries.Registries` ports.
- Codec-test pattern: encode through the stored `stream_codec()` field or the
  plain `*_encode` fn; decode calls the plain `*_decode` fn (stored fn values
  with `mut` receiver args hit `cannot_mutate_immutable_borrow`).
