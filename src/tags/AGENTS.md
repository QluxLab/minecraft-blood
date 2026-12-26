# tags module

Port of `net.minecraft.tags.TagKey` (`tags/TagKey.java`): a small key record
of (registry, location). Tests run standalone in `tags_tests.blood`.

## Rules

- **Java fidelity is the contract.** Check `decompiled/net/minecraft/tags/`
  before changing behavior.
- `create`/`is_for`/`cast` mirror Java; `cast` answers `Option<TagKey>` and
  `None` when the registry does not match.
- The wire form (`tag_key_encode`/`tag_key_decode`) carries only the location
  string: Java's `TagKey.CODEC` pairs the key with its registry at the call
  site, and Blood cannot store capturing closures, so `tag_key_decode` takes
  the `ResourceKey` registry as a parameter.
- Tag loading itself (`Tag` contents, `TagsManager`, datagen) is deferred with
  the registry system; this module is the key type only.
