; ============================================================
; DATA: DATA_LEVELS
; Level config: river patterns, spawn tables, zone data
; Range: $A000–$A124 (293 bytes)
; NOTE: The sub-tables (OBJ_STATE_TEMPLATE..SPAWN_X_TABLE) ARE read by the CPU
;       (spawn / level / shell logic); the $A000–$A01F river-pattern bytes are
;       used as 8-byte glyph definitions (four of them), written 8 bytes apart
;       into the $58xx–$7Bxx charset banks by SPAWN_UTIL_ENTRY via ($B4) —
;       not as screen character codes. The region sits in the cartridge ROM
;       bank ($A000–$BFFF), not the VIC-II character-graphics ROM.
; ============================================================
DATA_LEVELS:                        ; $A000
    .byte   $FD,$55,$7F,$AA,$BF,$55,$5F,$EA ; $A000
    .byte   $AF,$D5,$57,$FA,$AB,$F5,$55,$FE ; $A008
    .byte   $FD,$55,$FF,$FF,$FF,$55,$5F,$FF ; $A010
    .byte   $FF,$D5,$57,$FF,$FF,$F5,$55,$FF ; $A018
OBJ_STATE_TEMPLATE:                 ; $A020  object-state template (INPUT_UTIL seeds $5E,+)
    .byte   $0C,$0C,$02,$FF,$0C,$20,$14,$36 ; $A020
    .byte   $01,$00,$00,$FE,$01,$FF,$FF,$11 ; $A028
    .byte   $00,$0D,$01,$00,$00,$00,$00,$00 ; $A030
    .byte   $00,$00,$00,$00,$04,$01,$00,$00 ; $A038
    .byte   $00,$00,$00,$00,$00,$00,$00,$04 ; $A040
    .byte   $80                     ; $A048
SPAWN_INTERVAL:                     ; $A049  next-spawn interval per type ($40 = table[type]+4)
    .byte   $17,$05,$05,$05,$05,$05,$05,$05 ; $A049
    .byte   $09,$09,$09,$09,$13,$07,$13,$17 ; $A051
OBJ_TYPE_LOOKUP:                    ; $A059  type = table[$BA&7] (@object_logic_22); idx 5-7 spill into SPAWN_ZONE_MAX
    .byte   $0D,$08,$0D,$08,$07     ; $A059
SPAWN_ZONE_MAX:                     ; $A05E  -> $CE spawn gate (zone < $CE)
    .byte   $0D,$08,$0C,$0C,$0C,$14,$0E,$0E ; $A05E
    .byte   $16,$16,$1E             ; $A066
SPAWN_KIND:                         ; $A069  -> $CD spawn kind/index
    .byte   $00,$00,$00,$00,$00,$00,$01,$00 ; $A069
    .byte   $01,$00,$03,$04,$02,$04,$05,$06 ; $A071
    .byte   $13,$12,$11,$10,$0F,$11,$0F,$0E ; $A079
    .byte   $10,$11                 ; $A081
SPAWN_X_SELECT:                     ; $A083  if table[$B9&7] >= 0, use as spawn X
    .byte   $03,$00,$04,$02,$02,$00,$01,$00 ; $A083
SPAWN_Y_OFFSET:                     ; $A08B  -> $CC spawn Y offset
    .byte   $05,$08,$03,$04,$05,$06,$06,$08 ; $A08B
    .byte   $08,$0A,$08,$08,$0A,$0A,$0A,$0A ; $A093
    .byte   $03,$05,$06,$08,$08,$08,$0A,$0A ; $A09B
    .byte   $0A,$0A                 ; $A0A3
ZONE_X_OFFSET:                      ; $A0A5  X = table[zone] + $63 (signed)
    .byte   $FF,$FF,$00,$01,$00,$FF,$00,$01 ; $A0A5
    .byte   $FF,$00,$00,$01,$00,$00,$00,$FF ; $A0AD
    .byte   $00,$00,$01,$FF,$00,$00,$01,$00 ; $A0B5
    .byte   $00,$00,$FF,$FF,$01,$01,$00,$FF ; $A0BD
LEVEL_RIVER_WIDTH:                  ; $A0C5  -> $76/$B9 river width base (by level)
    .byte   $E3,$20,$80,$B4         ; $A0C5
LEVEL_RIVER_X:                      ; $A0C9  -> $77/$BA river X position (by level)
    .byte   $D4,$83,$C1,$6D         ; $A0C9
LEVEL_BANK_CLASS:                   ; $A0CD  -> $78/$BB bank class/edge bits (by level)
    .byte   $F7,$B5,$7F,$C0         ; $A0CD
LEVEL_FUEL_RAW:                     ; $A0D1  -> $79/$63 fuel raw (by level)
    .byte   $20,$21,$20,$21         ; $A0D1
LEVEL_PHASE:                        ; $A0D5  -> $70/$7B level phase (by level)
    .byte   $01,$05,$14,$32         ; $A0D5
LEVEL_FUEL_BCD:                     ; $A0D9  -> $72/$7D fuel BCD lo (by level)
    .byte   $01,$05,$20,$50         ; $A0D9
RESPAWN_XVEL:                       ; $A0DD  -> $4C respawn X velocity; interleaved pair with RESPAWN_YVEL
    .byte   $01                     ; $A0DD
RESPAWN_YVEL:                       ; $A0DE  -> $4D respawn Y velocity; interleaved pair with RESPAWN_XVEL
    .byte   $80,$01,$80,$01,$80,$02,$00,$04 ; $A0DE
SHELL_Y_STEP:                       ; $A0E6  Y += table[$61]; shell vertical step
    .byte   $00,$FF,$00,$FF,$00,$01,$00,$01 ; $A0E6
    .byte   $00,$01,$00,$01,$00,$01,$00,$01 ; $A0EE
    .byte   $00                     ; $A0F6
ZONE_FUEL_CTR:                      ; $A0F7  -> $60 fuel-zone counter (by zone)
    .byte   $00,$09,$00,$00,$09,$09,$09,$09 ; $A0F7
    .byte   $09,$09,$09,$09,$09,$09,$09,$09 ; $A0FF
    .byte   $09,$09,$00,$00,$09,$09,$00,$00 ; $A107
    .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; $A10F
SPAWN_X_TABLE:                      ; $A117  X = table[x] (respawn/spawn X)
    .byte   $00,$00,$96,$04,$8C,$10,$8E,$0C ; $A117
    .byte   $7C,$20,$86,$14,$6C,$30 ; $A11F

; ============================================================
; SCORE TABLE
; Per-hit points by object type (BCD), read as SCORE_TABLE,y where y = the
; last-hit type ($057D). The lookup (@score_update_add, $92A9: ldy $057D;
; lda SCORE_TABLE,y; sed; adc $75) can index $00-$0F, so it is FUNCTIONALLY
; 16 bytes ($A125-$A134). The last 5 bytes ($A130-$A134) are the FIRST 5 rows
; of charset char $26 (the GRAPHICS DATA section begins at $A130) -- a data
; overlap, not a separate block.
;   type $00-$06 ->  0  (empty / placeholder; never a scored hit)
;   type $07     -> 10
;   type $08/$09 ->  6  (one enemy, two animation frames via eor #$01)
;   type $0A/$0B -> 15  ("promoted" rarer variant of the $08 enemy, 2 frames;
;                        $0A written at @object_logic_46, $9623, from a base $08)
;   type $0C     ->  6
;   type $0D     ->  3
;   type $0E     ->  FUEL (diverts to the refuel path; byte $50 never scored)
;   type $0F     ->  8
; NOTE: Only 11 bytes are emitted here ($A125-$A12F); the remaining 5
;       ($A130-$A134) are the head of the charset below and are read by the
;       score lookup as the $0B-$0F entries.
; ============================================================
SCORE_TABLE:                        ; $A125
    .byte   $00,$00,$00,$00,$00,$00,$00,$10 ; $A125
    .byte   $06,$06,$15             ; $A12D
