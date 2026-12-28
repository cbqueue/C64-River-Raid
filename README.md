# River Raid (C64) — Annotated Reassembly

A byte-identical reassembly of the 1984 Activision/Carol Shaw **River Raid** Commodore 64
game, with fully annotated 6510 source that the cc65 toolchain rebuilds into a ROM image
matching `original/river_raid.rom` byte-for-byte. Three distribution formats are produced:
**cartridge** (`.crt`), **program** (`.prg`), and **1541 disk** (`.d64`).

## Build and Run

Toolchain: make, ca65 + ld65 (cc65), cartconv + c1541 (VICE)

```
make all       # build everything: .crt, .prg, .d64
make crt       # convert river_raid.bin into cartridge image, river_raid.crt
make prg       # wrap river_raid.bin as a loadable program, river_raid.prg
make d64       # package river_raid.prg in a 1541 disk image, river_raid.d64
make compare   # byte-compare river_raid.bin against original/river_raid.rom
make clean     # remove build artifacts (*.o, *.bin, .crt, .prg, .d64)
```

The build runs in two passes:

1. **Base pass** — `river_raid_base.asm` (the annotated source, including
   `includes/`, `code/`, and `data/`) is assembled once by `river_raid_base.cfg`,
   which emits `river_raid_code.bin` (`$8000–$9FFF`) and `river_raid_data.bin`
   (`$A000–$BFFF`) via its `rom_lo`/`rom_hi` `file=` attributes.
2. **Final pass** — `river_raid.asm` embeds both bins by `river_raid.cfg` and adds the
   `CODE2` duplicate: `$B400–$BE1E` is a byte-identical +$2000 copy of `$9400–$9E1E`
   (the original's second game state, never entered by anything). It is embedded
   from `river_raid_code.bin` with `.incbin`, not maintained as separate source.

## Files

- `river_raid_base.asm` — annotated source: includes all `includes/`, `code/`, and `data/` files in order
- `river_raid_base.cfg` — base-pass ld65 config (emits the code/data bins)
- `river_raid.asm` — final assembly: embeds the base-pass bins and the CODE2 duplicate
- `river_raid.cfg` — final-pass ld65 config
- `river_raid_prg.asm` — no-cartridge program loader (wraps `river_raid.bin`)
- `river_raid_prg.cfg` — the PRG's ld65 config file
- `includes/` — hardware registers and memory equates (zero page, RAM)
- `code/` — annotated 6510 code, one file per subsystem
- `data/` — data tables: level tables, glyphs, sprite shapes, charsets
- `original/river_raid.rom` — 16K reference ROM
- `Makefile` — the Makefile
