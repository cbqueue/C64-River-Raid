; ============================================================
; SPAWN_UTIL ($9002-$909B) — object-spawn helpers shared by the river
; generator and ENEMY_MOVE. These operate on the object
; arrays via the ($B4)/($B6) indirect pointers and the $C3/$C5 slot
; counters; each object slot is 8 bytes in the live object table.
;
;   SPAWN_UTIL_ENTRY ($9002)  write 2 bytes (from $B4, seeded with A) to
;                             two 8-byte-apart slots; $C3 += 2.
;   SCRAMBLE_LEVEL_CFG   ($9031)    bit-permute the $B9/$BA/$BB level-config
;                             bytes (used by OBJECT_ROTATE + river width).
;   FILL_PATTERN_FF/6/7 ($9042/46/4A) load a fill pattern: $FF / $55 /
;                             ($AA if $60==0 else $FF).
;   SPAWN_UTIL_8   ($9050)    fill $C5 slots (8 bytes apart) with that
;                             pattern; $C3 += count; _11 tail returns
;                             (X & 3) << 2.
;   WRITE_SLOT_X_TABLE  ($907A)    write one byte to the $DA,$D9 per-slot X
;                             table (X + $0A + (X&3), bit0-adjusted);
;                             $D9++; gated on $D9 bit7.
;
; Preceded by the SCATTER_COPY_OBJECTS..15 generic scatter-COPY ($8FCD) and the
; SPAWN_UTIL_DISPATCH SPAWN branch ($8FFB); see their notes above.
; ============================================================
SPAWN_UTIL_ENTRY:                   ; write A (via $B4) to 2 slots 8 bytes apart; $C3 += 2
    ldy #$00
    stx ZP_X_SAVE                   ; X save
    ldx #$00
    sta ZP_GEN_PTR_LO
    lda ($B4),y
    sta ($B6,x)
    clc
    lda #$08
    adc ZP_SCATTER_DEST_LO
    sta ZP_SCATTER_DEST_LO
    bcc @spawn_util_2
    inc ZP_SCATTER_DEST_HI
@spawn_util_2:                 ; 2nd slot byte ($B4+1); dest += 8
    ldy #$01
    lda ($B4),y
    sta ($B6,x)
    clc
    lda #$08
    adc ZP_SCATTER_DEST_LO
    sta ZP_SCATTER_DEST_LO
    bcc @spawn_util_3
    inc ZP_SCATTER_DEST_HI
@spawn_util_3:                 ; $C3 += 2; restore X; rts
    inc ZP_ENEMY_Y_OFFSET
    inc ZP_ENEMY_Y_OFFSET
    ldx ZP_X_SAVE                   ; X restore
    rts

SCRAMBLE_LEVEL_CFG:                 ; bit-permute $B9/$BA/$BB (level-config scramble)
    lda ZP_STAGE_RIVER_X
    asl a
    asl a
    asl a
    asl a
    asl a
    eor ZP_STAGE_RIVER_X
    asl a
    rol ZP_STAGE_RIVER_WIDTH
    rol ZP_STAGE_BANK_CLASS
    rol ZP_STAGE_RIVER_X
    rts

FILL_PATTERN_FF:                    ; fill pattern = $FF
    lda #$FF
    bne SPAWN_UTIL_8
FILL_PATTERN_55:                    ; fill pattern = $55
    lda #$55
    bne SPAWN_UTIL_8
FILL_PATTERN_AAFF:                  ; fill pattern = $AA if $60==0 else $FF
    lda ZP_FUEL_ZONE_CTR
    bne FILL_PATTERN_FF
    lda #$AA
SPAWN_UTIL_8:                       ; fill $C5 slots (8B apart) with A; $C3 += count
    sty ZP_FILL_SLOT_COUNT
    dey
    bmi @spawn_util_11
    stx ZP_X_SAVE                   ; X save
    ldx #$00
    clc
@loop_spawn_util_9:                 ; fill one slot; dest += 8
    sta ($B6,x)
    pha
    lda #$08
    adc ZP_SCATTER_DEST_LO
    sta ZP_SCATTER_DEST_LO
    pla
    bcc @spawn_util_10
    clc
    inc ZP_SCATTER_DEST_HI
@spawn_util_10:                ; loop; then $C3 += count
    dey
    bpl @loop_spawn_util_9
    lda ZP_FILL_SLOT_COUNT
    adc ZP_ENEMY_Y_OFFSET
    sta ZP_ENEMY_Y_OFFSET
    ldx ZP_X_SAVE                   ; X restore
@spawn_util_11:                ; tail: return (X & 3) << 2
    txa
    and #$03
    asl a
    asl a
    rts

WRITE_SLOT_X_TABLE:                 ; write byte to $DA,$D9 per-slot X table; $D9++ (gated on $D9.7)
    bit ZP_SLOT_X_WRITE_IDX
    bmi @spawn_util_14
    txa
    pha
    and #$03
    sta ZP_MOTION_TEMP              ; X&3 scratch
    txa
    clc
    adc #$0A
    adc ZP_MOTION_TEMP              ; X&3 scratch
    pha
    lda ZP_SLOT_X_WRITE_IDX
    lsr a
    pla
    bcc @spawn_util_13
    sbc #$0C
@spawn_util_13:
    ldx ZP_SLOT_X_WRITE_IDX
    sta ZP_EDGE_LEFT_A,x
    pla
    tax
    inc ZP_SLOT_X_WRITE_IDX
@spawn_util_14:
    rts

LEVEL_CONFIG_ROTATE:                ; level tick: $B9/$BA/$BB/$63 -> $76-$79 (old -> $BC-$BF); $70++ (wrap $4E)
    ldx ZP_PHASE_COUNTER
    cpx #PHASE_PERIOD
    bcc @object_rotate_2
    ldx #$4E
@object_rotate_2:              ; perform the config rotate + $70++
    lda ZP_LIVE_RIVER_WIDTH
    sta ZP_OLD_RIVER_WIDTH
    lda ZP_LIVE_RIVER_X
    sta ZP_OLD_RIVER_X
    lda ZP_LIVE_BANK_CLASS
    sta ZP_OLD_BANK_CLASS
    lda ZP_LIVE_FUEL_RAW
    sta ZP_OLD_FUEL_RAW
    lda ZP_STAGE_RIVER_WIDTH
    sta ZP_LIVE_RIVER_WIDTH
    lda ZP_STAGE_RIVER_X
    sta ZP_LIVE_RIVER_X
    lda ZP_STAGE_BANK_CLASS
    sta ZP_LIVE_BANK_CLASS
    lda ZP_STAGE_FUEL_RAW
    sta ZP_LIVE_FUEL_RAW
    inx
    stx ZP_PHASE_COUNTER
    rts

; ============================================================
; LEVEL_INIT ($90C8-$9128) — per-round level setup. Loads the level
; configuration (enemy/width/fuel parameters) from the LEVEL_RIVER_WIDTH.. tables
; (indexed by $09>>1, the mode-derived level) into the live config vars,
; zeroes the two 24-byte object-state blocks ($1A-$31 and $E4-$FB), and
; sets the fuel BCD ($71/$72, mirrored to $7C/$7D).
;
;   ENTRY: 1-player modes ($09 even) re-run LEVEL_SELECT to advance the
;          level by score (copy source $CE/$CD). 2-player modes ($09 odd)
;          keep the current level for fair turn-taking and only refresh
;          the score screen when $37.7 is clear (game inactive).
;          The chosen source is parked at $053F/$0540 (the SCATTER_COPY_OBJECTS
;          scatter-copy source).
;   _4:     load config — $76-$79 (copy $81-$84) from LEVEL_RIVER_WIDTH..A0D1 and
;           phase $70 (copy $7B) from LEVEL_PHASE; then zero $1A-$31 &
;           $E4-$FB; fuel BCD lo = LEVEL_FUEL_BCD (hi = 0).
;
; OBJECT_ROTATE ($909C-$90C7) just above rotates the live config on the
; ZONE_ADVANCE level tick.
; ============================================================
LEVEL_INIT_ENTRY:                   ; 1P ($09 even) -> LEVEL_SELECT (src $CE/$CD); 2P -> refresh score when $37.7 clear
    lda ZP_GAME_MODE
    lsr a
    bcs @level_init_2
    jsr LEVEL_SELECT
    lda #$CD
    ldx #$CE
    bne @level_init_4
@level_init_2:                 ; $37.7 clear (game inactive): refresh score screen
    bit ZP_GAME_ACTIVE_FLAG         ; Game active flag
    bmi @level_init_3
    jsr SCORE_P1_COLUMN_BASE
@level_init_3:                 ; copy source pointer = $CC/$CA
    lda #$CA
    ldx #$CC
@level_init_4:                 ; park source at $053F/$0540; load level config from the LEVEL_* tables
    sta LEVEL_SRC_LO
    stx LEVEL_SRC_HI
    lda ZP_GAME_MODE
    lsr a
    tax
    lda LEVEL_RIVER_WIDTH,x
    sta ZP_LIVE_RIVER_WIDTH
    sta ZP_LIVE_CFG_COPY
    lda LEVEL_RIVER_X,x
    sta ZP_LIVE_RIVER_X
    sta ZP_LIVE_CFG_COPY+1
    lda LEVEL_BANK_CLASS,x
    sta ZP_LIVE_BANK_CLASS
    sta ZP_LIVE_CFG_COPY+2
    lda LEVEL_FUEL_RAW,x
    sta ZP_LIVE_FUEL_RAW
    sta ZP_LIVE_CFG_COPY+3
    lda LEVEL_PHASE,x
    sta ZP_PHASE_COUNTER
    sta ZP_LEVEL_PHASE_ALT
    ldy #$17
    lda #$00
@loop_level_init_5:                 ; zero $1A-$31 & $E4-$FB object-state blocks; then set fuel BCD
    sta ZP_OBJECT_STATE_BASE,y
    sta ZP_OBJECT_STATE,y
    dey
    bpl @loop_level_init_5
    lda LEVEL_FUEL_BCD,x
    sta ZP_FUEL_BCD_LO              ; Fuel BCD lo
    sta ZP_FUEL_BCD_LO_MIRROR
    lda #$00
    sta ZP_FUEL_BCD_HI              ; Fuel BCD hi
    sta ZP_FUEL_BCD_HI_MIRROR
    rts

; ============================================================
; INPUT_UTIL ($9129-$9180) — per-round game-state initializer (the
; "input helpers / debounce" banner is a misnomer). Called from the
; game/title init path with X = the template length - 1: X=$28 at the
; title/frame-setup site ($8436) and X=$11 at the respawn site ($8609).
; It:
;   - copies the OBJ_STATE_TEMPLATE object-type template into $5E (X counts down to 0)
;   - zeroes the $39-$5D and $0578-$05FF working blocks
;   - seeds the ZP state: $40=$13, $5E/$5F=$0B, $03=$05, $32/$5C=$84,
;     $46/$49/$50/$6E=$40 (tank/bullet P cleared)
;   - inits VIC-II sprites 0 & 2 (color $06, Y $BF) and writes the
;     sprite colors $D027/$D029 = $06 (spr 0/2), $D02A = $BF (spr 3),
;     $D02B = 1 (spr 4), $D02C = 0 (spr 5); $DF = 0.
; ============================================================
INPUT_UTIL_ENTRY:                   ; copy OBJ_STATE_TEMPLATE template -> $5E (X down to 0); then zero + ZP/VIC init
    lda OBJ_STATE_TEMPLATE,x
    sta ZP_OBJECT_POOL_HEAD,x
    dex
    bpl INPUT_UTIL_ENTRY
    stx ZP_TEMPLATE_TAIL
    lda #$00
    ldx #$24
@loop_input_util_2:                 ; zero $39-$5D (37 bytes)
    sta ZP_FUEL_SUBCOUNTER,x
    dex
    bpl @loop_input_util_2
    ldx #$78
@loop_input_util_3:                 ; zero $0578-$05FF (136 bytes: MAIN_STATE/SUB_STATE/$05A5/$05A7 state block); then seed ZP + VIC-II
    sta RIVER_PATTERN_BASE,x
    inx
    bne @loop_input_util_3
    lda #$13
    sta ZP_SPAWN_GATE
    lda #$0B
    sta ZP_OBJECT_POOL_HEAD
    sta ZP_OBJECT_COUNT
    lda #$05
    sta ZP_ENEMY_X_PHASE
    lda #$84
    sta ZP_ROTATE_STATE_FLAG
    sta ZP_OBJECT_MOVE_BIT+11
    lda #$40
    sta ZP_TANK_SHAPE_FRAME         ; Tank P
    sta ZP_SHELL_SHAPE_PTR
    sta ZP_SHELL_SHAPE_INIT
    sta ZP_FUEL_GAUGE_BASE_X
    lda #$06
    sta VIC_SPR_COL0                ; VIC-II: Sprite 0 color
    sta VIC_SPR_COL2
    lda #$BF
    sta VIC_SPR0_Y                  ; VIC-II: Sprite 0 Y
    sta VIC_SPR2_Y                  ; VIC-II: Sprite 2 Y
    ldx #$00
    stx ZP_ROUNDS_INIT_SCRATCH
    stx VIC_SPR_COL5
    inx
    stx VIC_SPR_COL4
    sta VIC_SPR_COL3
    rts
