; *** R I V E R   R A I D  (Commodore 64) ***
; Copyright © 1982, 1984 by Carol Shaw / Activision
; Designer: Carol Shaw
; C64 port by Arty Haratunian (also credited as Arti Haroutunian)
;
; DISCLAIMER:
; This annotated listing is provided as-is, without warranty of any kind,
; for educational and personal (non-commercial) use only. All rights in
; the game and its code remain with their owners.
;
; Base assembly: the single source of truth, assembled once by
; river_raid_base.cfg into river_raid_code.bin ($8000-$9FFF) and
; river_raid_data.bin ($A000-$BFFF) via the rom_lo/rom_hi file=
; attributes. The final assembly (river_raid.asm) embeds both bins and
; adds the CODE2 duplicate ($B400-$BE1E) from the code bin.
;   segments: CODE $8000 / DATA $A000, over regions rom_lo $8000-$9FFF
;   (fill $00) and rom_hi $A000-$BFFF (fill $FF) — the $9E1F-$9FFF,
;   $B365-$B3FF and $BE1F-$BFFF padding ranges are linker fill, not
;   source bytes.

.include "includes/game_consts.asm"
.include "includes/hw_registers.asm"
.include "includes/zp_memory.asm"
.include "includes/ram_memory.asm"

    .segment "CODE"                 ; state-1 code + header, $8000-$9E1E (cartridge maps ROM to $8000-$BFFF)

; ---------------------------------------------------------------------------
; Cartridge header  $8000-$8008  (auto-start ROM: boot vectors + 'CBM80' tag)
; ---------------------------------------------------------------------------
    .word   MAIN_ENTRY_POINT        ; $8000: cold start vector
    .word   MAIN_ENTRY_POINT        ; $8002: warm start vector
    .byte   $C3,$C2,$CD,$38,$30     ; $8004: PETSCII "CBM80" autostart signature (KERNAL A0INT (JSR $FD02) scans $8004-$8008 for it)

.include "code/main.asm"
.include "code/title_intro.asm"
.include "code/main_frame.asm"
.include "code/river.asm"
.include "code/player_physics.asm"
.include "code/enemies.asm"
.include "code/tank_bullet.asm"
.include "code/levels_spawn.asm"
.include "code/input_states.asm"
.include "code/hud_score.asm"
.include "code/object_logic.asm"
.include "code/sprites.asm"
.include "code/objects_fuel.asm"
.include "code/audio.asm"

; ---------------------------------------------------------------------------
; PADDING: region rom_lo, filled with $00 between the CODE and DATA segments.
; ---------------------------------------------------------------------------

    .segment "DATA"                 ; data tables, $A000-$B364

.include "data/level_tables.asm"
.include "data/mcm_glyphs.asm"
.include "data/sprite_shapes.asm"
.include "data/bank_shape_table.asm"
.include "data/sprite_shape_ptrs.asm"
.include "data/charsets.asm"
.include "data/title_assets.asm"
