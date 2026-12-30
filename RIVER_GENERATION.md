# How the River Is Generated

A detailed report on river generation in this byte-identical River Raid
reassembly (1984 Activision; design Carol Shaw, C64 port Arty Haratunian).
All claims are traced to the annotated source in this repo; where the source
comments and the code disagree, or a mechanism is only partially proven, that
is flagged explicitly rather than smoothed over.

## TL;DR

The river is **not** drawn by writing screen codes each frame. Generation
happens in two layers, on two different timescales:

1. **One-time seeding (intro).** The four 1 KiB screen buffers at
   `$4000/$4400/$4800/$4C00` are pre-filled with a repeating gradient of
   character codes, the 96-tile mono charset is copied to `$5500/$5600/$5700`,
   and a fixed 120-byte pattern is copied to `$0500` (`code/title_intro.asm`,
   `@intro_begin` / `@intro_transition`). `$0500` is never regenerated after
   that — it is a static seed.

2. **Per-zone terrain generation.** Once per "zone" (1/32 of a screen, zone
   counter `$3D` = 0–31), the game:
   - advances a procedural width/edge state machine
     (`ZONE_ADVANCE` → `RIVER_SCROLL`, `code/river.asm`);
   - derives this zone's spawn parameters from the scrambled level config
     (`PLAYER_PHYSICS_3`, `code/player_physics.asm`);
   - writes 8-byte character-definition (glyph) data into RAM charset
     banks at `$58xx–$7Bxx` (`ENEMY_MOVE_ENTRY`, `code/enemies.asm`, using
     the `SPAWN_UTIL_*` / `SCATTER_COPY_OBJECTS` helpers);
   - decides which enemies to place in the zone (`SCROLL_OBJECTS_DOWN`,
     `code/object_logic.asm`).

   The visible scroll itself is done by the IRQ handler, which advances the
   raster position (`$04`/`$D012`) in `$20` steps and re-bases `$D018` between
   the pre-filled buffers and the newly generated charset banks
   (`MAIN_FRAME_IRQ_ENTRY` and the roll chain in `code/main_frame.asm`).

So "generation" = **level tables → per-zone width/edge state → glyph data
written into RAM charsets → IRQ re-basing reveals it**. There is no
per-frame screen-code painting of the river.

## 1. Inputs: the level tables

All river behaviour is parameterised by four parallel 4-entry tables in
`data/level_tables.asm` (`$A0C5–$A0D8`), indexed by `$09 >> 1` (the game
mode, 0–7, halved to a level 0–3) in `LEVEL_INIT_ENTRY`
(`code/levels_spawn.asm`):

| Level | `LEVEL_RIVER_WIDTH` `$A0C5` → `$76`/`$B9` | `LEVEL_RIVER_X` `$A0C9` → `$77`/`$BA` | `LEVEL_BANK_CLASS` `$A0CD` → `$78`/`$BB` | `LEVEL_FUEL_RAW` `$A0D1` → `$79`/`$63` | `LEVEL_PHASE` `$A0D5` → `$70` |
|---|---|---|---|---|---|
| 0 | `$E3` | `$D4` | `$F7` | `$20` | `$01` |
| 1 | `$20` | `$83` | `$B5` | `$21` | `$05` |
| 2 | `$80` | `$C1` | `$7F` | `$20` | `$14` |
| 3 | `$B4` | `$6D` | `$C0` | `$21` | `$32` |

`LEVEL_INIT_ENTRY` loads these into the live config `$76–$79` (mirrored to
`$81–$84`), seeds `$70` from `LEVEL_PHASE`, sets the fuel BCD from
`LEVEL_FUEL_BCD` (`$A0D9`), and zeroes the two 24-byte object-state blocks
`$1A–$28` and `$E4–$F2`. In 1-player modes (`$09` even) it first re-runs
`LEVEL_SELECT` to advance the level by score; in 2-player modes the level is
kept for fair turn-taking.

The working copies used by the per-zone machinery are the *staged* values
`$B9` (river width), `$BA` (river X), `$BB` (bank class), `$63` (fuel raw).
`LEVEL_CONFIG_ROTATE` (`code/levels_spawn.asm`) promotes staged → live
(`$B9/$BA/$BB/$63` → `$76/$77/$78/$79`), saving the previous live values to
`$BC–$BF` (so a de-rotate can restore them — see `SPAWN_SETUP` in
`code/input_states.asm`), and increments the phase counter `$70` (clamped
into the `$00–$4F` range, `PHASE_PERIOD = $50`).

Auxiliary per-zone tables in the same file:

| Table | Address | Used by |
|---|---|---|
| `ZONE_X_OFFSET` | `$A0A5` (32 bytes) | `RIVER_SCROLL`: player/spawn X = `table[zone] + $63` (signed) |
| `ZONE_FUEL_CTR` | `$A0F7` (32 bytes) | `RIVER_SCROLL`: `$60` fuel-zone counter by zone (`$00` or `$09`) |
| `SPAWN_INTERVAL` | `$A049` (16 bytes) | `SCROLL_OBJECTS_DOWN`: next-spawn interval = `table[type] + 4` |
| `OBJ_TYPE_LOOKUP` | `$A059` (5 bytes) | `SCROLL_OBJECTS_DOWN`: type = `table[$BA & 7]` |
| `SPAWN_ZONE_MAX` | `$A05E` (11 bytes) | `PLAYER_PHYSICS_3` → `$CE`: zones `< $CE` may spawn |
| `SPAWN_KIND` | `$A069` (19 bytes) | `PLAYER_PHYSICS_3` → `$CD` / `$44` |
| `SPAWN_X_SELECT` | `$A083` (8 bytes) | `PLAYER_PHYSICS_3`: alternate spawn-X index when `table[$B9 & 7] >= 0` |
| `SPAWN_Y_OFFSET` | `$A08B` (19 bytes) | `PLAYER_PHYSICS_3` → `$CC` |
| `SPAWN_X_TABLE` | `$A117` (14 bytes) | respawn/spawn X lookup |

## 2. One-time seeding (intro)

`@intro_begin` in `code/title_intro.asm` prepares the terrain before the
first frame:

1. **Zero** `$4000–$7FFF` (all four screen buffers plus the `$5000–$7FFF`
   sprite/charset DMA area).
2. **Gradient fill of the four screen buffers.** `@loop_intro_sprite_anim`
   writes 40 cells at a time, incrementing the value by 1 per cell, wrapping
   `$79 → $00`. Each buffer starts at a different base — `$78`, `$50`,
   `$28`, `$00` (decrementing by `$28` per buffer) — and fills 21 rows
   (840 cells) per buffer. The result is a diagonal gradient of screen codes
   `0–$78` repeating every 121 cells. The exact visual effect depends on
   which `$D018` base pair is live at which raster line (see §5); the source
   does not document the geometry beyond the fill itself.
3. **Charset load.** `@intro_transition` copies the 96 mono tiles
   (`GAME_TILES_00/20/40`, `data/charsets.asm`) 256 bytes each to
   `$5500`, `$5600`, `$5700`.
4. **Pattern seed.** The same routine copies 120 bytes starting at
   `RIVER_PATTERN_INIT` (`$AC7B`, `data/charsets.asm`) to `$0500`:
   `ldy #$77 … dey / bpl`. That is the 64-byte `RIVER_PATTERN_INIT` proper
   (`$AC7B–$ACBA`) **plus the first 56 bytes of `GAME_TILES_40`**
   (`$ACBB–$ACF2`). This is easy to miss if you only read the
   `RIVER_PATTERN_INIT` header comment, which describes it as "64B → $0500".
5. Sprite shape-pointer slots in each buffer (`$43F8/$47F8/$4BF8/$4FF8` and
   their `+8` siblings) are seeded with `$40` (empty).

`FRAME_STATE_DISPATCH_2` then resets `$0700` (frame counter), `$03` (phase),
`$07` (screen-base latch), `$08` (scroll phase) and `$3D` (zone), runs the
first `RIVER_SCROLL_STEP`, and calls `INPUT_UTIL_ENTRY` + `LEVEL_INIT_ENTRY`
to initialise the object pool and level config. `INPUT_UTIL_ENTRY`
(`code/levels_spawn.asm`) seeds the pool from `OBJ_STATE_TEMPLATE`
(`$A020`, 41 bytes), zeroes `$39–$5D` and `$0578–$05FF` (note: **only**
`$0578` onwards — the `$0500–$0577` seed pattern survives), and sets
`$40 = $13` (spawn-gate countdown), `$5E/$5F = $0B`, `$03 = $05`,
`$32 = $84`.

## 3. The per-zone pipeline

The scroll tick is `@main_frame_zone_calc` in `code/main_frame.asm`. Once the
pre-roll timer expires and the speed accumulator `$3E` carries, it runs:

```text
ZONE_ADVANCE_ENTRY        (code/river.asm)
ENEMY_MOVE_ENTRY          (code/enemies.asm)
SCROLL_OBJECTS_DOWN       (code/object_logic.asm)
$08 = $3D & $07           (scroll phase)
$07 = $00/$10/$20/$30    (screen-base latch, by zone band 0/8/16/24+)
```

### 3.1 `ZONE_ADVANCE` — zone counter and level rotation

`ZONE_ADVANCE_ENTRY` (`$89A1`, `code/river.asm`):

- Classifies the generation phase `$70` into `$C4`: `$06` if `$70 < $09`,
  else `$00`. `$C4` is the "width class" used by the edge state machine.
- Increments the zone counter `$3D` (0–31). On wrap (`$3D >= $20`):
  - advances the 1–5 phase counter `$03` (wraps 5 → 1);
  - resets `$3D`, `$44` (spawn variant), and `$05A2` (river-state flag);
  - `$32 = ($32 & $04) | $10`, `$3A = $6F`;
  - decrements both the level tick `$6A` and the width-phase counter `$6D`.
    When `$6A` hits 0, `@zone_advance_8` decrements `$6D` again and, at 0,
    calls `LEVEL_CONFIG_ROTATE` (next level, `$6D = $10`); when `$6D` hits
    0 on the other path it instead sets the width-phase flag
    `$32 = $80/$84` (from bit 7 of `$70`).
- Non-wrap: if `$32` bit 7 is clear, runs `SCRAMBLE_LEVEL_CFG` (below) and
  then the width-delta tail `@river_scroll_19`; if set, goes straight to the
  width-delta tail. (The `bpl`/`bmi` pair is redundant — both routes converge
  on `@river_scroll_19`; the only difference is whether the scramble runs.)

### 3.2 `SCRAMBLE_LEVEL_CFG` — the "randomiser"

`SCRAMBLE_LEVEL_CFG` (`$9031`, `code/levels_spawn.asm`) is a 3-byte
bit-permutation of the staged config — there is no separate RNG state:

```text
$BA:  asl ×5;  eor $BA;  asl
rol $B9;  rol $BB;  rol $BA
```

Each call rotates the bits of `$B9/$BA/$BB` through one another, so the width,
X and bank-class values used by the width state machine and the spawn
decision tree change from zone to zone while remaining a deterministic
function of the level seed. Everything downstream that reads `$B9/$BA/$BB`
is reading a *scrambled* value, not the table value from §1.

### 3.3 `RIVER_SCROLL` — width and edge state machine

Reached from `@zone_advance_8` (level rotation) and, via `@river_scroll_19`,
from every zone advance. It maintains:

| Variable | Meaning |
|---|---|
| `$3B` | Edge state (0 / `$C0` / `$40`-flagged) |
| `$6F` | Current-zone river width |
| `$42` | Target width × 4 (`$6F << 2`) |
| `$65` | River half-width / edge position (in `$42` units) |
| `$64` | Left bank edge; right edge is `$64 + 2*$65` |
| `$43` | Per-zone delta: `$42 − $65`, clamped to `+$01` / `−$02` for large jumps |
| `$3A` | Width minimum bound (copy of `$6F`) |
| `$C0` | Width maximum (see below) |
| `$C4` | Width class (0 or 6, from §3.1) |

The edge/width state machine (`@river_scroll_3`–`@river_scroll_15`) only runs
when `$6D > 1`. When `$6D == 1` it resets the edge (`$3B = 0`, `$6F = $0D`,
`$42 = $36`). Otherwise:

- `$3B` is advanced by `asl`/`eor` against itself, producing the `$C0`/`$00`
  edge states and a bit-6 flag; the parity of `$70` and the `$B9 & $30`
  field gate which branch runs.
- The new width is taken from `$B9 & $0F`, bumped by `+$02` if below 2,
  then clamped to a maximum `$C0` that is itself reduced by 1 if `$3B`
  bit 7 is set, reduced by 1 if `$70 < $14`, or forced to `$08` if the
  width class `$C4` is set. The result is stored in `$6F` and scaled ×4 into
  the target `$42`.

The width-update tail (`@river_scroll_16`–`@river_scroll_22`) then moves the
actual edge toward the target by at most one step per zone:

```text
$43 = $42 − $65          (clamp: > 0 and ≥ $20 → $01;  < 0 and < $E0 → $FE)
$65 += $43
$64 −= 2 × $43 + 2       (each sbc subtracts the borrow as well)
```

So the river widens/narrows by at most one unit per zone, and the left edge
moves twice as fast as the half-width — the river shifts left as it widens.

The placement tail (`@river_scroll_23`–`@river_scroll_51`) then:

- loads `$60` from `ZONE_FUEL_CTR[zone]` and the spawn X from
  `ZONE_X_OFFSET[zone] + $63`, or clamps `$63` into `[$18, $29]` when
  `$05A2` is set;
- selects spawn limits `$D2`/`$D3` by `$70` band (default `$01`/`$40`;
  `$70 < 3` → `$1C`/`$24`; `$70 ≥ 3` → `$19`/`$28` or `$0D`/`$34` variants);
- derives the bank side `$D1` from `$BB & $0F` (toggle on `$0D`, bounds
  check on `$0F`) and the bank edge `$D6 = max($65, $42)`,
  `$D5 = ($40 − $D6) << 1`;
- checks whether an existing object is already in the bank (type ≥ `$08`,
  X against the computed limit `$C6`); if so it hands off to
  `PLAYER_PHYSICS_ENTRY` (X = `$63 + 1`), otherwise `PLAYER_PHYSICS_2`
  (store X) or `PLAYER_PHYSICS_3` (no-spawn path).

### 3.4 `PLAYER_PHYSICS_3` — spawn parameters for the next zone

Despite the name, this is not player movement; it is the terminal tail of
`RIVER_SCROLL` (`code/player_physics.asm`). It derives spawn parameters
**only** when `$32` bit 7 is clear, the zone is 0, and `$BB` bit 5 is set;
otherwise it returns without changing anything.

The index is chosen by `$70` parity: even → `min($6F, $3A)`; odd →
`SPAWN_X_SELECT[$B9 & 7]` if that byte is `>= 0`, else the same minimum.
The index is clamped (`>= 2`, and `>= 5` — or `+= $0A` — when `$3B` bit 7 is
set), then:

| Output | Source |
|---|---|
| `$CD` (spawn kind) | `SPAWN_KIND[X]` |
| `$CC` (spawn Y offset) | `SPAWN_Y_OFFSET[X]` |
| `$CE` (spawn zone limit) | `SPAWN_ZONE_MAX[X]` |
| `$44` (spawn variant) | `SPAWN_KIND[X] (+ $80 toggle in the outer `$63` window) + 1` |
| `$CA/$CB` | `TITLE_WAIT_START` (the `$826B` physics/velocity table) indexed by `2 × X` |

`$44` is the gate `ENEMY_MOVE` checks before writing terrain glyphs, and
`$CE` is the zone limit (`zone < $CE`). If `$44` ends up a small positive
value but `$CD == 0`, the tail cancels it (`$44 = 0`) — a deliberate
"no spawn" encoding.

### 3.5 `ENEMY_MOVE_ENTRY` — writing the terrain glyphs

This is the actual river *drawing* step, and the most subtle part of the
generator. It runs every scroll tick, immediately after `ZONE_ADVANCE`.

**Destination computation.** `$B6/$B7` (the glyph-write pointer) is built from
the zone and the phase `$03`:

- `$B7` = `MAIN_FRAME_SCROLL_REBASE_2[$03]` + `Y`, where the table is
  `$58, $60, $68, $70, $78` (read at `$8782`) and `Y` is 3/2/1/0 by zone
  band: `[0,8) → 3`, `[8,16) → 2`, `[16,24) → 1`, `[24,32) → 0`;
- `$B6` = X-base (`$C0/$80/$40/$00` by the same bands) + `((zone ^ $07) & $07)`;
- `$D9` is set to `$F0`, or reset together with `$DC/$DD` when the zone is a
  multiple of 16.

So successive zones write into rotating `$58xx–$7Bxx` charset banks, at
positions that advance by 8-byte glyph steps.

**Pattern writes.** The body derives an object X/Y from `$63` (player X),
`$65` (half-width) and `$3B`, then writes glyphs through four helpers
(`code/levels_spawn.asm`, `code/tank_bullet.asm`):

- `FILL_PATTERN_55` — fill value `$55` (river water);
- `FILL_PATTERN_AAFF` — fill value `$AA` if `$60 == 0`, else `$FF`
  (land/bank);
- `FILL_PATTERN_FF` — fill value `$FF`;
- `SPAWN_UTIL_8` — write the fill value to `$C5` slots, each **8 bytes
  apart** (one character definition per slot), accumulating `$C3`;
- `SPAWN_UTIL_ENTRY` — write 2 bytes from the `($B4)` source to two slots
  8 bytes apart (at entry `$B4/$B5` is `DATA_LEVELS`, i.e. `$A000`);
- `SCATTER_COPY_OBJECTS` — copy `$CC` bytes from `($CA)` to 8-byte-strided
  destination slots, advancing the source by `$CC`;
- `WRITE_SLOT_X_TABLE` — record the X position in the `$DA,x` per-slot
  table (`X + $0A + (X & 3)`, bit-0 adjusted).

The `SCATTER_COPY_OBJECTS` calls are gated: they only fire when `$44 != 0`
(or `$44 < 0` on the first path) and `zone < $CE`, and the Y offset is then
adjusted by `$CC` and `$CD`. The unconditional paths always run
`FILL_PATTERN_AAFF` / `SPAWN_UTIL_DISPATCH` / `WRITE_SLOT_X_TABLE`, so every
zone writes *some* glyph data; the gated paths add the enemy/bridge
detail. The routine ends by decrementing `$60` if non-zero.

**Open question — `$A000–$A01F`.** The header of `data/level_tables.asm`
calls the first 32 bytes "screen character codes". But in the only
`SPAWN_UTIL_ENTRY` use traced here they are written 8 bytes at a time into
the `$58xx–$7Bxx` charset area — i.e. they behave as **four 8-byte glyph
definitions** (`$FD,$55,$7F,$AA,$BF,$55,$5F,$EA`, …), not as screen codes.
The header comment should be treated as suspect until a second consumer is
found; the glyph reading is consistent with the stride-8 writes.

### 3.6 `SCROLL_OBJECTS_DOWN` — placing objects on the banks

`SCROLL_OBJECTS_DOWN` (`$940D`, `code/object_logic.asm`) busy-waits for the
frame gate `$06 == 5`, then:

1. scrolls every object down 1 (tank `$48`, shell `$4E`, sprite 3 `$D0`,
   and the 12 object Y slots `$0A–$15`);
2. if the lowest object reaches `Y >= $D4`, shifts the 12 parallel arrays
   (`$0A` Y, `$A8` X, `$51` move bits, `$90`/`$9C` types, `$057E`/`$058A`
   edge cache, `$0596` lifetime) down one slot, bumps the `$26`/`$F0`
   flags, and increments `$5E`/`$5F`/`$62` (capped at 12);
3. decrements the spawn gate `$40`; on underflow forces `$5F = 12`;
4. spawns only when `($3D & $0F) == 0` and `$5E != 0` — i.e. at most once
   per 16 zones.

The spawn decision tree (dense, and worth reading in the source) picks:

- the type: `OBJ_TYPE_LOOKUP[$BA & 7]`, with `$70`-threshold promotion/demotion
  (crosser `$07` → patrol-C `$0D` when `$70 < 5`; patrol-slow `$0C` →
  patrol-A `$08` on zone 0 with `$70 < 3`; patrol-A → patrol-B `$0A` when
  `$6D < $0E`, `$62 >= $0C`, `$BB & $70 == 0` and `$70 >= $0D`);
- the X: from `$6F` vs `$3A` (river centre), the `$70` parity, the patrol
  phase `$C4`, and `$65` (half-width), clamped against the bank edge `$C0`,
  then finalised as `$63 + (X − 4)` with `$63` clamped to `[$18, $28]` when
  `$05A2` bit 7 is set;
- the edge cache from `$DA/$DB` (left bank) or `$DC/$DD` (right bank) into
  `$057E/$058A`, with the X-expand variant subtracting 8 from the edge;
- the Y: `SPAWN_Y` (`$21`) normally, `$2B` on zone 0;
- the next spawn interval `$40 = SPAWN_INTERVAL[type] + 4`.

A plane-down respawn path (zone 0, `($3D | $46) == $40`) re-seeds the tank
sprite (`$46/$47/$48`, `$61/$4F = $FF`) near the bank.

## 4. The bounce-row blit and the blank row

`RIVER_SCROLL_STEP` (`$921B`, `code/input_states.asm`) runs from the main
frame loop and from respawn setup. It copies the static 120-byte `$0500`
pattern to one of two bounce rows in the `$7C00` screen buffer:

- `($0700 == 0 && $08 < 4)` or `($0700 != 0 && $08 == 0)` → copy to
  `$7F70` and zero the `$7F48` row;
- otherwise → copy to `$7F48`.

`$7F70` and `$7F48` are one 40-column row apart. This is the mechanism
that keeps the river scrolling vertically without re-writing the pattern:
the same 3 rows of screen codes are alternately placed in the two bounce
rows, and the VIC re-basing (below) presents them in turn.

It then calls `SCREEN_ROW_FILL` (`code/sprites.asm`), which computes a
16-bit pointer from `MAIN_FRAME_SCROLL_REBASE_2[$03]` (the same `$58/$60/…`
table, nudged when `$3D >= $1D`), a band offset `$00/$40/$80/$C0` selected by
`zone + 3` in bands of 8 (`[0,8) → $C0`, `[8,16) → $80`, `[16,24) → $40`,
`[24,32) → $00`, with a matching high-byte increment), and a
row-within-band offset of `((zone + 3) & $07) ^ $07`. It then writes `$00`
(blank) to 40 cells, stepping by **8 bytes** — i.e. it blanks 40 character
definitions in the new charset bank, preparing it for the glyph writes
`ENEMY_MOVE` will make. The stride is the tell: this is charset RAM, not
screen RAM.

## 5. Presentation: the IRQ scroll

The IRQ handler chain (via `CINV` at `$0314`, not the hardware vector —
the KERNAL is never banked out) presents the generated terrain:

- `MAIN_FRAME_IRQ_ENTRY` (`$8788`): `$D018 ← $07 | MAIN_FRAME_SCROLL_TABLE[x]`
  (`$06,$08,$0A,$0C,$0E`), decrements `$06`; `$04 += $20` (river position,
  `RIVER_POS_STEP`); `$D012 = $04`. When `$04 >= $D3` (`RIVER_POS_ROLL`)
  or the `$06` counter wraps, it hands off to the roll chain.
- `MAIN_FRAME_ROLL_SEQ` → `ROLL_REBASE_ENTRY` (`$87E2`): `$D018 = $F4`,
  `$D011 = $1B`, `$06 = 5`, `CINV ← $8817`, `$D012 = $DC`.
- Roll-complete (`$8817`) → `MAIN_FRAME_POST_ROLL` (`$8864`):
  `$04 = $37 + $3D` (post-roll base), `CINV ← $8788`, `inc $17`.
- `NEXT_FRAME_ENTRY` (`$8976`): `$D018 = $04`, `$D011 = $10`,
  `MAIN_STATE = 2`, `AUDIO_DISPATCH`, then the roll-check tail.

The 4-phase screen-base latch `$07` (0 / `$10` / `$20` / `$30` by zone band)
and the scroll-table OR above select among the four pre-filled screen
buffers and the generated charset banks as the raster advances. The precise
raster-line geometry (which `$D018` pair is live on which scanline) is
documented only in the `mcm_glyphs.asm` header note — that the decoration
rows read the ROM charset at `$A000+code*8` (`$A130–$A42D`) while terrain
rows read the RAM-generated charset (land `[AA ×8]`, river `[55 ×8]`) — and
is not re-derived here. It was confirmed experimentally (zeroing
`$A130–$A42D` in the cart turns the mountains into black rectangles while
the scrolling terrain is untouched), which is why the MCM glyph block is
live despite having no 6502 reader.

## 6. State summary

The complete per-zone state, for reference:

| Variable | Role |
|---|---|
| `$3D` | Zone counter, 0–31 (1/32 of a screen) |
| `$03` | Phase, 1–5 (advances on zone wrap) |
| `$70` | Generation phase / width state (from `LEVEL_PHASE`, `+$1` per rotation) |
| `$32` | Rotate-state flags; bit 7 gates the scramble and spawn-param derivation |
| `$C4` | Width class (0 or 6) |
| `$3B` | Edge state |
| `$6F` / `$42` / `$65` / `$64` / `$43` / `$3A` / `$C0` | Width, target ×4, half-width, left edge, delta, min bound, max |
| `$6A` / `$6D` | Level / width-phase countdowns; `$6D` 0 → `LEVEL_CONFIG_ROTATE` |
| `$B9/$BA/$BB` | Staged (scrambled) width / X / bank class |
| `$76–$79` / `$81–$84` | Live config / mirror |
| `$BC–$BF` | Previous live config (de-rotate stash) |
| `$63` | Fuel raw / player X reference |
| `$60` | Fuel-zone counter (`ZONE_FUEL_CTR[zone]`) |
| `$CD/$CC/$CE/$44` | Spawn kind / Y offset / zone limit / variant |
| `$D2/$D3` | Spawn X limits; `$D1` bank side; `$D5/$D6` bank width/edge |
| `$B6/$B7` | Glyph-write pointer (charset banks `$58xx–$7Bxx`) |
| `$C3` / `$C5` | Glyph slot accumulator / fill count |
| `$04` | River position (scanline zone), `+= $20` per scroll step |
| `$08` | Scroll phase (`$3D & $07`) |
| `$07` | Screen-base latch for `$D018` |
| `$06` | Scroll step counter (5 → roll) |
| `$0500` | Static 120-byte pattern seed (intro only) |
| `$7F48/$7F70` | Bounce rows in the `$7C00` screen buffer |

## 7. How to change it safely

- **Byte-identity is the gate.** Any edit must keep `make clean && make all
  && make compare` passing. The generator has no unit tests; the ROM hash
  is the only regression check.
- **Level shape** lives in the four tables of §1 plus the width state
  machine in `RIVER_SCROLL` — the delta clamp (`+$01`/`−$02`) is what
  keeps the river from jumping; widening it changes gameplay, not just
  appearance.
- **Terrain appearance** lives in the glyph fills (`$55`/`$AA`/`$FF`) and
  the `$A000–$A01F` glyph bytes, plus the intro gradient fill. There is no
  single "river colour" knob.
- **Spawn behaviour** is coupled to the width state through `$B9/$BA/$BB`
  after scrambling — editing the scramble changes object placement as
  well as river width.
- **Do not "fix" the `$A000–$A01F` header comment** or the `$0500`
  64-byte description without tracing a second consumer; both are
  documented inaccuracies, not dead code.
