# AGENTS.md — C64 River Raid: Annotated Byte-Identical Reassembly

Instructional context for future sessions. This file describes the repo **as checked
out** (single commit `9a4d305` on `main`); verify claims against the tree before
relying on older notes — in particular, there is **no `*_state2.asm` split** in
this tree. The duplicate second game state is produced only by `.incbin` in the
final assembly (see "ROM map").

## Project overview

A byte-identical reassembly of the 1984 Activision **River Raid** for the
Commodore 64 (game design: Carol Shaw; C64 port: Arty Haratunian). The fully
annotated 6510 source in this repo is assembled with the cc65 toolchain into a
16 KiB ROM image (`$8000–$BFFF`) that matches `original/river_raid.rom`
byte-for-byte, and is then packaged three ways: cartridge (`.crt`), loadable
program (`.prg`), and 1541 disk image (`.d64`).

The project is **not** a from-scratch game: it is a reverse-engineered,
commented listing whose only acceptance criterion is byte-identity with the
reference ROM. There is no test suite, no BASIC source, and no build system
beyond the `Makefile` + three ld65 configs.

Reference ROM fingerprint (verified 2026-12-29):

```
0cc9bffecef2582449141979a3a8bd3e597e353c4d57bc58e7bdbab6cea541a6  original/river_raid.rom
0cc9bffecef2582449141979a3a8bd3e597e353c4d57bc58e7bdbab6cea541a6  river_raid.bin
```

## The one gate: `make compare`

Every change must keep the build byte-identical:

```sh
make clean && make all && make compare
# expected: "IDENTICAL: river_raid.bin matches original/river_raid.rom"
```

`make compare` rebuilds `river_raid.bin` if stale, prints both SHA-256 sums,
and `cmp`s the two files. If it fails, the change is wrong — do not work around
it (no linker-fill tweaks, no reordering, no "close enough" data edits).

## Build and run

Prerequisites (all present on this machine; `ca65` V2.18):

| Tool | Role |
|---|---|
| `make` | Driver |
| `ca65` / `ld65` (cc65) | Assemble + link (`-t c64`) |
| `cartconv` (VICE) | `river_raid.bin` → `river_raid.crt` |
| `c1541` (VICE) | Format `.d64` and write `river_raid.prg` into it |

Targets (default target is `help`):

| Target | Produces |
|---|---|
| `make all` | `river_raid.crt`, `river_raid.prg`, `river_raid.d64` |
| `make crt` | `river_raid.crt` (from `river_raid.bin`) |
| `make prg` | `river_raid.prg` (loader wrapping `river_raid.bin`) |
| `make d64` | `river_raid.d64` (file named `RIVER RAID`, id `river raid,01`) |
| `make compare` | Byte-compare `river_raid.bin` vs `original/river_raid.rom` |
| `make clean` | Remove all build artifacts (`*.o`, `*.bin`, `*.crt`, `*.prg`, `*.d64`) |

Note: `make all` does **not** run `compare`; run it explicitly. The `c1541`
step prints a benign `OPENCBM: opening dynamic library libopencbm.so failed!`
warning — the D64 is still written correctly. All artifacts are gitignored
(see `.gitignore`); never commit them.

### Two-pass build (the load-bearing detail)

The build is deliberately two passes; do not collapse them:

1. **Base pass** — `river_raid_base.asm` (the annotated source: all of
   `includes/`, `code/`, `data/`, in include order) is assembled once.
   `river_raid_base.cfg` splits the output by `file=` attributes into
   `river_raid_code.bin` (`$8000–$9FFF`, fill `$00`) and
   `river_raid_data.bin` (`$A000–$BFFF`, fill `$FF`). The `-o` output is ignored.
2. **Final pass** — `river_raid.asm` `.incbin`s the two bins via
   `river_raid.cfg`, adding the `CODE2` duplicate (below).

The Makefile tracks this correctly: `$(CODE_BIN) $(DATA_BIN)` depend on
`river_raid_base.asm` **plus** every `includes/*.asm`, `code/*.asm`, and
`data/*.asm` (globbed), so editing any include/code/data file rebuilds the
bins. The final bin depends on `river_raid.asm`, `river_raid.cfg`, and both
bins. Editing an `.asm` file without rebuilding silently reuses stale bins
if the dependency is bypassed — always rebuild from `make clean` when in doubt.

### ROM map / segment layout

Cartridge maps ROM to `$8000–$BFFF`. Segment order and sizes are fixed by the
two `.cfg` files and the include order in `river_raid_base.asm`; changing either
breaks byte-identity.

| Region | Address range | Source | Notes |
|---|---|---|---|
| Header | `$8000–$8008` | Inline in `river_raid_base.asm` | Cold/warm vectors (both → `MAIN_ENTRY_POINT` at `$8009`) + `CBM80` autostart signature bytes `$C3,$C2,$CD,$38,$30` at `$8004`. Lives in the **base** assembly, not in `code/main.asm`. |
| `CODE` | `$8000–$9E1E` | `code/*.asm` in include order | State-1 code. |
| (fill) | `$9E1F–$9FFF` | Linker fill `$00` | Not source bytes. |
| `DATA` | `$A000–$B364` | `data/*.asm` in include order | First 4965 bytes of `river_raid_data.bin` are embedded; the rest of the bin is fill. |
| (fill) | `$B365–$B3FF` | Linker fill `$FF` | Not source bytes. |
| `CODE2` | `$B400–$BE1E` | `.incbin "river_raid_code.bin", 5120, 2591` | Byte-identical **+$2000 copy of `$9400–$9E1E`** — the original's second game state. **Never entered by anything; nothing references `$B400–$BE1E`.** It is derived, never maintained as separate source. (The comment in `code/audio.asm` naming `AUDIO2_DISPATCH $BC8F` refers to this copy.) |
| (fill) | `$BE1F–$BFFF` | Linker fill `$FF` | Not source bytes. |

Include order in `river_raid_base.asm` is part of the byte layout (files are
contiguous; no alignment padding is inserted between them). Preserve it exactly.

## Layout

```
river_raid_base.asm    Base assembly (source of truth): header + all includes,
                       CODE then DATA segments.
river_raid_base.cfg    Base-pass ld65 config (rom_lo/rom_hi file= split).
river_raid.asm         Final assembly: embeds bins + CODE2 slice.
river_raid.cfg         Final-pass ld65 config (CODE/DATA/CODE2).
river_raid_prg.asm     No-cartridge PRG loader: copies river_raid.bin to $8000,
                       patches banking/autostart, jumps to $8009.
river_raid_prg.cfg     PRG ld65 config (LOADADDR $07FF / RAM $0801).
Makefile               Two-pass build; see above.
README.md              Short user-facing summary (build, two passes, files).
LICENSE                MIT for this reassembly (Cameron Bean); the game itself
                       remains © 1982/1984 Carol Shaw / Activision.
original/river_raid.rom 16 KiB reference ROM — never modify.
includes/              Documentation-only equates; emit no bytes.
  game_consts.asm      Game constants (modes, object types, timer periods, speeds,
                       fuel/score limits, VIC/CIA/SID init values).
  hw_registers.asm     VIC-II ($D000–$D02E), CIA1 ($DC00), CIA2 ($DD00), SID
                       ($D400–$D418), color RAM. (Its header mentions a
                       `manuals/` directory — that directory does not exist in
                       this repo; do not rely on it.)
  zp_memory.asm        Zero-page variables ($00–$FF), grouped by frame/scroll,
                       player/input, shell/sprites, collisions.
  ram_memory.asm       RAM $0300–$07FF: IRQ/NMI vectors, screen-RAM cells,
                       object tables, frame/period/title counters.
code/                  Annotated 6510 code, one file per subsystem, in
                       include order (see below).
data/                  Data tables in include order (see below).
```

`code/` in include order: `main.asm` (cold boot, `MAIN_ENTRY_POINT` at `$8009`,
`INIT_GAME`), `title_intro.asm`, `main_frame.asm` (frame/IRQ loop),
`river.asm`, `player_physics.asm`, `enemies.asm`, `tank_bullet.asm`,
`levels_spawn.asm`, `input_states.asm`, `hud_score.asm`, `object_logic.asm`,
`sprites.asm`, `objects_fuel.asm`, `audio.asm`.

`data/` in include order: `level_tables.asm` (`$A000–$A124`), `mcm_glyphs.asm`
(`$A130–$AA3A`), `sprite_shapes.asm`, `bank_shape_table.asm`, `sprite_shape_ptrs.asm`,
`charsets.asm`, `title_assets.asm` (ends `$B364`). Address ranges are documented
in each file's header — verify against the header before quoting one; do not
assume the ranges are non-overlapping in the header comments alone.

## Conventions

- **Assembler**: ca65, target `c64`. Hex is `$`-prefixed. Labels are
  `UPPER_SNAKE_CASE`; locals are `@lower_snake_case` (ca65 local scope).
  Labels carry their address in a trailing comment, e.g.
  `MAIN_ENTRY_POINT: ; $8009: main entry point`.
- **Equates are documentation-only**: `includes/*.asm` use plain `NAME = $ADDR`
  assignments that emit no bytes. ZP/RAM equates use `ZP_…` / descriptive names;
  hardware registers are named by chip (e.g. `VIC_RASTER`, `CIA1_TA_LO`,
  `SID_V1_CTRL`). Reuse the existing equate instead of adding a raw address;
  when adding one, follow the grouped, commented style of the file.
- **Annotation style**: every routine opens with a `; ===…===` header block
  stating purpose, inputs/side effects, and ZP variables used; inline comments
  annotate each hardware access (`; VIC-II: …`, `; SID: …`, `; CIA1: …`).
  Preserve this density when touching code — an uncommented change is a
  regression in this repo's purpose. Data tables use one `.byte` line per
  address row with a trailing `; $Axxx` address comment.
- **Unconfirmed knowledge is marked, not guessed**: `[reused]`, `[unconfirmed]`,
  "no other refs found" appear where the original's intent could not be
  proven. Keep such markers accurate; do not "clean up" uncertain
  annotations into assertions.
- **No speculative edits**: this is a byte-identical reassembly, not a
  refactor target. Annotation-only changes are the norm; any code/data byte
  change must be justified by a disassembly-level argument and must still
  pass `make compare`. Do not add features, helpers, or error handling.
- **Commits**: prefer terse, one-line commit subjects (imperative,
  conventional style), e.g. `River Raid annotated reassembly (byte-identical
  ROM verified)`. Including the `byte-identical ROM verified` note in the
  one-liner is fine; avoid multi-line bodies.

## The PRG loader (`river_raid_prg.asm`) — handle with care

`river_raid.prg` is a BASIC stub (`10 SYS 2061`) plus a loader that copies
`river_raid.bin` to `$8000` and then patches it, because the cartridge image
assumes masked ROM at `$8000–$BFFF`. The patches are address-specific and
fragile:

- Sets `$01` to `$36` (RAM at `$A000–$BFFF`, I/O at `$D000`, KERNAL at `$E000`)
  and zeroes the `CBM80` signature at `$8004–$8008` (prevents KERNAL
  autostart re-entry on soft reset).
- Rewrites three immediates: `$803D` and `$80ED` (`LDA #$37` → `LDA #$36`),
  `$80D8` (`LDA #$33` → `LDA #$32`, charset copy).
- Neutralizes a self-modifying store at `$8292` (`STA $8864` → `LDA $8864`)
  so the intro does not corrupt the live post-roll IRQ handler in RAM.
- Jumps to `$8009`.

If any code in `code/main.asm` / `code/title_intro.asm` moves, these patch
addresses must move with it. The loader itself is not byte-verified against
anything — verify it by running the `.prg`/`.d64` in VICE.

## Running / testing

There are no automated tests. Verification is:

1. `make clean && make all && make compare` — the byte-identity gate (above).
2. Manual run of the artifacts in VICE (or hardware via c64bridge) — title
   screen, gameplay, fuel/score, audio. The `.crt` is the cartridge form;
   `.prg`/`.d64` exercise the loader patches above.

When diagnosing a behavioral regression, use the address comments in the
source to map a symptom to a routine, and re-check the ZP/RAM equates in
`includes/zp_memory.asm` / `includes/ram_memory.asm` rather than trusting
memory of the original ROM.

## Things that must not be "fixed"

- The `CODE2` duplicate is dead code by design — do not delete it, do not
  "deduplicate" it into source, and do not split it into `*_state2.asm`
  files; it exists only as the `.incbin` slice in `river_raid.asm`.
- Linker-fill gaps (`$9E1F–$9FFF`, `$B365–$B3FF`, `$BE1F–$BFFF`) are not
  padding to be "optimized"; the `$00`/`$FF` fill values come from the
  `.cfg` files and are part of the byte identity.
- Do not edit `original/river_raid.rom`, and do not commit build artifacts.
- The game writes to its own code in one place (the `$8292` store) — that is
  faithful to the original and is neutralized only in the PRG loader, not in
  the ROM. Leave both as they are unless the byte-identity gate is preserved.
