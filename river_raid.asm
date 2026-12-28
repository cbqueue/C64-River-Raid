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
; Final assembly: embeds the base pass's outputs (river_raid_base.asm,
; assembled once by river_raid_base.cfg) and adds the CODE2 duplicate.
;   CODE  ($8000-$9FFF): river_raid_code.bin, whole
;   DATA  ($A000-$B364): first 4965 bytes of river_raid_data.bin
;   CODE2 ($B400-$BE1E): a byte-identical +$2000 copy of $9400-$9E1E,
;     embedded from river_raid_code.bin (skip 5120, length 2591), not
;     assembled from source. The original's second game state was never
;     entered; nothing references $B400-$BE1E. The $B365-$B3FF and
;     $BE1F-$BFFF gaps are rom_hi $FF fill.

    .segment "CODE"                 ; state-1 code + header, $8000-$9E1E (cartridge maps ROM to $8000-$BFFF)
    .incbin "river_raid_code.bin"

    .segment "DATA"                 ; data tables, $A000-$B364
    .incbin "river_raid_data.bin", 0, 4965

    .segment "CODE2"                ; state-2 copy, $B400-$BE1E
    .incbin "river_raid_code.bin", 5120, 2591
