# core module

Port of `net.minecraft.core`: `Lifecycle`, `RegistrationInfo`, `IdMapper`,
`Holder`/`HolderRef`, `HolderSet`, the non-intrusive `MappedRegistry`
subset, and `UUIDUtil`'s offline-UUID factory (`uuid_util.blood`; its
codecs and wire readers stay deferred with the Codec framework and network
layer), plus the `component/` subdirectory (`DataComponentType`,
`DataComponentMap`, `DataComponentPatch`, and the 36-type `DataComponents`
table). Tests run standalone in `core_tests.blood` and
`component/component_tests.blood`.

## Rules

- **Java fidelity is the contract.** Check `decompiled/net/minecraft/core/`
  before changing behavior. Every deviation is documented in the file header;
  keep it that way when editing.
- Blood has no module state: Java's static fields and constants become plain
  fns (`MappedRegistry.new`, `DataComponents.max_stack_size()`, ...). Codecs
  are built by fns too (`X.stream_codec()`), following `util/codec.blood`.
- `Lifecycle` is from `com.mojang.serialization` (not in the decompiled
  tree); only the two states `MappedRegistry` uses are kept.
- `RegistrationInfo` keeps only the lifecycle half (Java's `KnownPack` belongs
  to the pack system and is deferred).
- `Holder`/`HolderRef`/`HolderSet` use value semantics: the owner is stored as
  a `ResourceKey` and `can_serialize_in`/`is_key` compare keys (Java compares
  identity). `bind_*` rebuild and return; Java mutates in place. Unbound-state
  predicates answer false/empty where Java throws.
- `MappedRegistry` keeps one source of truth (`by_id: Vec<HolderRef<V>>`) with
  index maps beside it. `register`/`freeze` take `mut` parameters (call sites
  write `mut`); they mutate the caller's registry in place. Unlike Java,
  `register` binds the value immediately (Java defers binding to `freeze` to
  catch dangling lookups; the port has no intrusive holders or HolderGetter
  lookups, so the deferred state is unobservable).
- `DataComponentType<V: std.Clone>` stores `to_tag: fn(V) -> Tag` and
  `from_tag: fn(move Tag) -> Option<V>` — the move convention is required: a
  view-convention fn(Tag) call returns a result that borrows the argument,
  which cannot outlive the match binding it came from. Codec-rule validation
  (ExtraCodecs ranges) lives in the named `*_from_tag` fns.
- Component network ids are Java's absolute ids from `DataComponents.java`
  registration order (custom_data is 0, max_stack_size is 1, ..., cushion/color
  is 122), kept sparse: unported ids are simply absent from the table, so a
  missed lookup means "not ported". Wire bytes (varint ids) stay
  vanilla-compatible once registry sync lands.
- `DataComponentMap` keys by network id in a `std.OrderedMap` with NBT `Tag`
  values; `DataComponentPatch` stores the removed sentinel as a `.None`
  entry. Typed access goes through `get_typed`/`get` with the concrete type.
- Deferred seams (documented per file): Codec/DataResult framework,
  CustomData, COMMON_ITEM_COMPONENTS, PatchedDataComponentMap,
  DataComponentLookup/TypedDataComponent, RegistryAccess/BuiltInRegistries,
  tag loading, HolderLookup/HolderGetter, DefaultedRegistry, intrusive
  holders, map/patch wire streaming, cacheEncoding.
