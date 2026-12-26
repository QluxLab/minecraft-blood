# world module

Port of the `net.minecraft.world.item` payload types and enums the component
subset needs: `Rarity`, `DyeColor` (16 variants), `SwingAnimationType` in
`item/`; `SwingAnimation`, `CustomModelData`, `TooltipDisplay`, `UseCooldown`,
`Weapon`, `DyedItemColor`, `OminousBottleAmplifier`, `MapPostProcessing` in
`item/component/`; and `MapId` in `level/saveddata/maps/` (26.4 made it a
bare int record). Tests run standalone in `item/component/payload_tests.blood`.

## Rules

- **Java fidelity is the contract.** Check `decompiled/net/minecraft/world/item/`
  before changing behavior.
- StringRepresentable enums (Rarity, DyeColor, SwingAnimationType) store their
  serialized name in the NBT form (`Tag.String`) and go on the wire as a
  varint id (`ByteBufCodecs.enumCodec` semantics). `byName(name, default)`
  keeps no default parameter.
- ExtraCodecs validation lives in `from_tag`/decode: POSITIVE_FLOAT for
  UseCooldown seconds, NON_NEGATIVE_INT/FLOAT for Weapon and SwingAnimation
  duration, intRange(0, 4) for OminousBottleAmplifier. Plain-codec types
  (DyedItemColor via RGB_COLOR_CODEC, MapId via Codec.INT) validate nothing.
- Java's `type` record field is a Blood keyword slot: `SwingAnimation` names
  it `animation_type`.
- Java's `DEFAULT`/`EMPTY` constants become `default()`/`empty()` fns when
  they would call `Vec.new()`/`Map.new()` (consts cannot call fns).
- Deviations: `TooltipDisplay` stores hidden components as network ids
  (`Vec<u32>`) internally — the port's fn fields cannot capture the
  DataComponents table — but its NBT form resolves ids back to component-name
  strings (vanilla `byNameCodec` form) via a call back into
  `minecraft.core.component`, and the wire form writes varint ids as Java
  does; `DyedItemColor.applyDyes` is deferred with the texture-tint color
  tables; `MapPostProcessing` is transient in Java (no persistent codec) and
  its minimal Int tag form only fills the type's fn fields.
- ItemStack itself, and the item/block Component-payload types (Food, Tool,
  Equippable, ...), are deferred with the Codec framework.
