; ============================================================
; OBJECT_LOGIC — Level-threshold tracker + per-object update
;
; Two unrelated entry points share this block:
;
;  A) OBJECT_LOGIC_ENTRY ($93C4) — called from the round/game-over
;     state machine (STATE_MACH $85C3) with A=$73, then A=$7E.
;     Compares the 3-byte value at source ($B4/$B5 = A/$00) against
;     the mode-selected 3-byte row at $0600 + (($09 & $0E) << 1)
;     ($B6/$B7), MSB-first. If source < row: rts. If source >= row:
;     copy source -> row, then regenerate the 16-byte level-intro
;     pattern buffer $0610–$061F (each byte = INTRO_COL_CHECKSUM with
;     $0620 = the column index; INTRO_COL_CHECKSUM is also used directly
;     by @loop_intro_alt). This tracks the level-up threshold.
;
;  B) SCROLL_OBJECTS_DOWN ($940D) — the per-frame per-object update,
;     called from @main_frame_zone_calc ($871C) every scroll tick.
;     Busy-waits for the frame gate $06 == 5, then:
;       * scrolls every object down 1 (inc $48/$4E/$D0 and the 12
;         object Y slots $0A–$15);
;       * if the lowest object reached Y >= $D4 it has exited: shift
;         the 12-object parallel arrays down a slot to free the head
;         and bump the $26/$F0 per-object flags;
;       * bumps the spawn counters ($5E/$5F/$62, capped at
;         NUM_OBJECTS);
;       * decides whether/what to spawn this tick from the zone
;         counter ($3D), level params ($6D/$65/$70), river width and
;         the $B9/$BA/$BB river-pattern bits — a dense decision tree
;         that picks the enemy type (OBJ_TYPE_*), X position, and
;         direction, then writes the object into the arrays ($51
;         move bits, $A8 X, $90/$9C type, $057E/$058A edge cache, $0A Y);
;       * when the plane is down, the tail re-seeds the tank sprite
;         ($46/$47/$48, $61/$4F = $FF) and clamps X to the banks /
;         the refuel point.
;     ZP: $32 rotate-state flag, $3D zone, $40 spawn-interval, $44
;     scroll variant, $5E/$5F/$62 object counters, $63 staged fuel raw, $6D enemy
;     speed, $65 river half-width, $70 gen state, $B9/$BA/$BB river
;     pattern, $C0–$C8 scratch.  No direct HW writes (the $057E/
;     $058A edge cache is read by OBJECT_SPRITE_POS).
; ============================================================
OBJECT_LOGIC_ENTRY:                 ; src ptr $B4/$B5 = A/$00; row ptr $B6/$B7 = $0600+(($09&$0E)<<1)
    sta ZP_GEN_PTR_LO
    lda #$00
    sta ZP_GEN_PTR_HI
    lda #>LEVEL_SELECT_BCD
    sta ZP_SCATTER_DEST_HI
    lda ZP_GAME_MODE
    and #$0E
    asl a
    adc #$00
    sta ZP_SCATTER_DEST_LO
    ldy #$00
@loop_object_logic_2:               ; MSB-first 24-bit compare: source byte y vs row byte y
    lda ($B4),y
    cmp ($B6),y
    bcc @object_logic_6
    bne @object_logic_3
    iny
    cpy #$03
    bcc @loop_object_logic_2
@object_logic_3:               ; source >= row: copy 3 bytes source -> row
    ldy #$02
@loop_object_logic_4:               ; copy byte y (y = 2,1,0)
    lda ($B4),y
    sta ($B6),y
    dey
    bpl @loop_object_logic_4
    ldy #$0F
@loop_object_logic_5:               ; regen intro pattern: $0610,y = INTRO_COL_CHECKSUM (y = $0F..$00)
    sty INTRO_CHECKSUM
    jsr INTRO_COL_CHECKSUM
    sta INTRO_COLUMN_PATTERN,y
    dey
    bpl @loop_object_logic_5
@object_logic_6:               ; rts
    rts

INTRO_COL_CHECKSUM:                 ; scrambled running sum of $0600–$060E XOR $0620 (intro column)
    lda #$00
    ldx #$0E
    clc
@loop_object_logic_8:               ; accumulate byte x (x = $0E..$00)
    adc LEVEL_SELECT_BCD,x
    eor INTRO_CHECKSUM
    dex
    bpl @loop_object_logic_8
    rts

SCROLL_OBJECTS_DOWN:                ; per-frame entry: spin until frame gate $06==5; scroll all objects down 1
    lda ZP_SCROLL_STEP
    cmp #$05
    bne SCROLL_OBJECTS_DOWN
    inc ZP_TANK_Y                         ; Tank Y
    inc ZP_SHELL_Y
    inc ZP_SPR3_Y
    inc ZP_OBJECT_Y_BASE
    inc ZP_OBJECT_Y_BASE+1
    inc ZP_OBJECT_Y_BASE+2
    inc ZP_OBJECT_Y_BASE+3
    inc ZP_OBJECT_Y_BASE+4
    inc ZP_OBJECT_Y_BASE+5
    inc ZP_OBJECT_Y_BASE+6
    inc ZP_OBJECT_Y_BASE+7
    inc ZP_OBJECT_Y_BASE+8
    inc ZP_OBJECT_Y_BASE+9
    inc ZP_OBJECT_Y_BASE+10
    inc ZP_OBJECT_Y_BASE+11
    lda ZP_OBJECT_Y_BASE+11
    cmp #$D4
    bcc @object_logic_14
    ldx ZP_OBJECT_POOL_HEAD
    cpx #NUM_OBJECTS
    bcs @object_logic_14
    ldx #$0A
@loop_object_logic_10:              ; bottom object exited (Y>=$D4): shift arrays down a slot (x from $0A down to ZP_OBJECT_POOL_HEAD)
    lda ZP_OBJECT_Y_BASE,x
    sta ZP_OBJECT_Y_BASE+1,x
    lda ZP_OBJECT_X,x
    sta ZP_OBJECT_X+1,x
    lda ZP_OBJECT_MOVE_BIT,x
    sta ZP_OBJECT_MOVE_BIT+1,x
    lda ZP_OBJECT_TYPE_A,x
    sta ZP_OBJECT_TYPE_A+1,x
    lda ZP_OBJECT_TYPE_B,x
    sta ZP_OBJECT_TYPE_B+1,x
    lda OBJECT_EDGE_A,x
    sta OBJECT_EDGE_A2,x
    lda OBJECT_X_EDGE,x
    sta OBJECT_X_EDGE2,x
    lda OBJECT_LIFETIME,x
    sta OBJECT_LIFETIME_HI,x
    dex
    bmi @object_logic_11
    cpx $5E
    bcs @loop_object_logic_10
@object_logic_11:              ; post-shift: $41 ^= 1; $5E++
    ldx #$0B
@loop_object_logic_12:              ; bump $26/$F0 per-object flags (12 objects, x=$0B..$00)
    inc ZP_OBJECT_LIVE2,x
    inc ZP_OBJECT_LIVE_FLAG,x
    dex
    bpl @loop_object_logic_12
    lda ZP_SHIFT_PARITY
    eor #$01
    sta ZP_SHIFT_PARITY
    inc ZP_OBJECT_POOL_HEAD
    ldx ZP_SPAWN_COUNT
    cpx #NUM_OBJECTS
    bcs @object_logic_13
    inc ZP_SPAWN_COUNT
@object_logic_13:              ; $5F++ if < NUM_OBJECTS
    ldx ZP_OBJECT_COUNT
    cpx #NUM_OBJECTS
    bcs @object_logic_14
    inc ZP_OBJECT_COUNT
@object_logic_14:              ; $5F < NUM_OBJECTS: $40--; on underflow force $5F = NUM_OBJECTS
    ldx ZP_OBJECT_COUNT
    cpx #NUM_OBJECTS
    bcs @object_logic_15
    ldy ZP_SPAWN_GATE
    dey
    bpl @object_logic_16
    ldy #NUM_OBJECTS
    sty ZP_OBJECT_COUNT
@object_logic_15:              ; spawn gate: ($3D&$0F)==0 and $5E!=0 -> spawn (_17), else no spawn
    lda ZP_ZONE_COUNTER             ; Zone counter (0-31)
    and #$0F
    bne @object_logic_16
    ldx ZP_OBJECT_POOL_HEAD
    bne @object_logic_17
@object_logic_16:              ; no spawn this tick -> _56 (plane-down / exit path)
    jmp OBJECT_LOGIC_56

@object_logic_17:              ; spawn: head slot $5E-- (=$5F); type $51,x = $32; $C8 = 0
    dex
    stx ZP_OBJECT_POOL_HEAD
    stx ZP_OBJECT_COUNT
    lda #$00
    sta ZP_PATROL_C_COUNTER
    lda ZP_ROTATE_STATE_FLAG
    sta ZP_OBJECT_MOVE_BIT,x
    bpl @object_logic_18
    ldy #$01
    lda ZP_ZONE_COUNTER             ; Zone counter (0-31)
    bne @object_logic_19
    lda #OBJ_TYPE_CROSSER
    sta ZP_PATROL_C_COUNTER
    ldy #OBJ_TYPE_FUEL
    lda ZP_RIVER_HALF_WIDTH
    sec
    sbc #$03
    bne @object_logic_19
@object_logic_18:              ; zone 0 -> _20; else $70/$BA width test -> type-select (_22) or no spawn (_19)
    ldy #$01
    lda ZP_ZONE_COUNTER             ; Zone counter (0-31)
    beq @object_logic_20
    lda ZP_PHASE_COUNTER
    sec
    sbc #$08
    bmi @object_logic_19
    cmp #$20
    bcs @object_logic_22
    asl a
    asl a
    asl a
    cmp ZP_STAGE_RIVER_X
    bcs @object_logic_22
@object_logic_19:                    ; no spawn type: -> X/store path (_44)
    jmp OBJECT_LOGIC_44

@object_logic_20:                    ; zone 0: skip if enemy speed $6D+$6A >= $12; clamp width $70 to $2E
    dey
    lda ZP_WIDTH_PHASE
    clc
    adc $6A
    cmp #$12
    bcs @object_logic_19
    lda ZP_PHASE_COUNTER
    cmp #$2E
    bcc @object_logic_21
    lda #$2E
@object_logic_21:              ; mirrored X = ($40-$70)<<1; X < $BA -> type-select (_22); bank V -> _29
    eor #$FF
    sec
    adc #$3F
    asl a
    cmp ZP_STAGE_RIVER_X
    bcc @object_logic_22
    bit ZP_STAGE_RIVER_WIDTH
    bvs @object_logic_29
    ldy #$0F
    bne @object_logic_26
@object_logic_22:                    ; type = OBJ_TYPE_LOOKUP[$BA&7]; crosser with $70>=5 -> _25, else patrol-C
    lda ZP_STAGE_RIVER_X
    and #$07
    tax
    ldy OBJ_TYPE_LOOKUP,x
    ldx ZP_PHASE_COUNTER
    cpy #OBJ_TYPE_CROSSER
    bne @object_logic_23
    cpx #$05
    bcs @object_logic_25
    ldy #OBJ_TYPE_PATROL_C
@object_logic_23:              ; patrol-slow: zone != 0 or $70<3 -> _24 (patrol-A), else _25
    cpy #OBJ_TYPE_PATROL_SLOW
    bne @object_logic_25
    lda ZP_ZONE_COUNTER             ; Zone counter (0-31)
    bne @object_logic_24
    cpx #$03
    bcs @object_logic_25
@object_logic_24:              ; type = patrol-A
    ldy #OBJ_TYPE_PATROL_A
@object_logic_25:              ; patrol-C: set $C8 = 5; -> _26 (X position)
    cpy #OBJ_TYPE_PATROL_C
    bne @object_logic_26
    lda #$05
    sta ZP_PATROL_C_COUNTER
@object_logic_26:                    ; X position: $6F vs $3A (width min bound); $70 bit0 picks base offset
    lda ZP_RIVER_WIDTH_ZONE
    cmp ZP_WIDTH_MIN_BOUND
    bne @object_logic_30
    sta ZP_OBJECT_X_MIN
    lda ZP_PHASE_COUNTER
    lsr a
    bcc @object_logic_32
    lda #$3F
    ldx ZP_PATROL_C_COUNTER
    beq @object_logic_27
    lda #$37
@object_logic_27:              ; mirrored X: $3F/$37 - $C4; clamp to bank edge ($C0)
    sbc ZP_PATROL_PHASE
    sta ZP_RIVER_WIDTH
    lda ZP_STAGE_RIVER_WIDTH
    and #$3F
    clc
    adc ZP_PATROL_PHASE
    cmp ZP_RIVER_WIDTH
    bcc @object_logic_28
    lda ZP_RIVER_WIDTH
@object_logic_28:              ; X = clamped + $65 (river half-width); bank N-bit -> _43
    clc
    adc $65
    bit ZP_STAGE_RIVER_WIDTH
    bmi @object_logic_43
@object_logic_29:                    ; bank V-bit set: no spawn -> _44
    jmp OBJECT_LOGIC_44

@object_logic_30:                    ; X = max($6F, $3A) (carry from cmp $3A)
    bcs @object_logic_31
    lda ZP_WIDTH_MIN_BOUND
@object_logic_31:              ; store X -> $C2
    sta ZP_OBJECT_X_MIN
@object_logic_32:                    ; X offset $0E (or $0D on the $3B bank side)
    ldx #$0E
    bit ZP_RIVER_EDGE_STATE
    bpl @object_logic_33
    dex
@object_logic_33:              ; range check: X >= $C2 (or type 7) -> _34, else blank (_44)
    cpx $C2
    bcs @object_logic_34
    cpy #$07
    beq @object_logic_34
    ldy #$01
    bne OBJECT_LOGIC_44
@object_logic_34:              ; $6D==1: patrol phase $C4 += 2
    ldx ZP_WIDTH_PHASE
    dex
    bne @object_logic_35
    inc ZP_PATROL_PHASE
    inc ZP_PATROL_PHASE
    bne @object_logic_37
@object_logic_35:              ; patrol type by bank side: patrol-C / patrol-B
    ldx #OBJ_TYPE_PATROL_C
    bit ZP_RIVER_EDGE_STATE
    bpl @object_logic_36
    ldx #OBJ_TYPE_PATROL_B
@object_logic_36:              ; patrol-B: X >= $C2 -> _38
    cpx $C2
    bcs @object_logic_38
@object_logic_37:              ; patrol-C: $C8 = 0, type = patrol-A; else _38
    cpy #OBJ_TYPE_PATROL_C
    bne @object_logic_38
    lda #$00
    sta ZP_PATROL_C_COUNTER
    ldy #OBJ_TYPE_PATROL_A
@object_logic_38:              ; X = $C2 << 2 (mirrored on the $3B bank side); +$C4 phase
    lda ZP_OBJECT_X_MIN
    asl a
    asl a
    beq @object_logic_39
    bit ZP_RIVER_EDGE_STATE
    bpl @object_logic_39
    eor #$FF
    adc #$41
    ldx ZP_STAGE_RIVER_WIDTH
    stx ZP_SPAWN_WIDTH_STAGE
    bpl @object_logic_42
    eor #$FF
    adc #$80
    bne @object_logic_40
@object_logic_39:              ; bank N-bit: mirror X
    bit ZP_STAGE_RIVER_WIDTH
    bmi @object_logic_41
@object_logic_40:              ; X += $C4 phase
    sec
    adc ZP_PATROL_PHASE
    bne OBJECT_LOGIC_44
@object_logic_41:              ; mirror: ~X + $81
    eor #$FF
    adc #$81
@object_logic_42:              ; bonus adjust; $C8==0 -> _43
    cpy #OBJ_TYPE_BONUS
    sbc #$08
    sbc ZP_PATROL_PHASE
    ldx ZP_PATROL_C_COUNTER
    beq @object_logic_43
    sbc #$08
@object_logic_43:                    ; bonus type -> skip; else set type bit 3 ($51,x |= $08)
    cpy #OBJ_TYPE_BONUS
    beq OBJECT_LOGIC_44
    pha
    ldx ZP_OBJECT_COUNT
    lda ZP_OBJECT_MOVE_BIT,x
    ora #$08
    sta ZP_OBJECT_MOVE_BIT,x
    pla
OBJECT_LOGIC_44:                    ; final X = $63 (clamped [$18,$28] by $05A2.7) + (X-4); store $A8,x
    ldx ZP_OBJECT_COUNT
    sec
    sbc #$04
    sta ZP_SPAWN_X_STAGE
    lda ZP_STAGE_FUEL_RAW
    bit RIVER_STATE_FLAG
    bpl @object_logic_46
    cmp #$18
    bcs @object_logic_45
    lda #$18
@object_logic_45:              ; clamp $63 high to $28
    cmp #$28
    bcc @object_logic_46
    lda #$28
@object_logic_46:              ; X = $63 + $C7 -> $A8,x; type -> $90/$9C; patrol-A -> patrol-B speed init
    clc
    adc $C7
    sta ZP_OBJECT_X,x
    tya
    sta ZP_OBJECT_TYPE_A,x
    sta ZP_OBJECT_TYPE_B,x
    cmp #OBJ_TYPE_PATROL_A
    bne @object_logic_48
    lda ZP_WIDTH_PHASE
    cmp #OBJ_TYPE_FUEL
    bcs @object_logic_48
    lda ZP_SPAWN_COUNT
    cmp #OBJ_TYPE_PATROL_SLOW
    bcc @object_logic_48
    lda ZP_STAGE_BANK_CLASS
    and #$70
    bne @object_logic_48
    lda ZP_PHASE_COUNTER
    cmp #OBJ_TYPE_PATROL_C
    bcc @object_logic_48
    lda #OBJ_TYPE_PATROL_B
    sta ZP_OBJECT_TYPE_A,x
    sta ZP_OBJECT_TYPE_B,x
    lda #$00
    sta ZP_EXPLODE_STATE
    stx ZP_SPAWN_COUNT
    sty ZP_RIVER_WIDTH
    lda #$29
    ldy ZP_ZONE_COUNTER             ; Zone counter (0-31)
    beq @object_logic_47
    lda #$28
@object_logic_47:              ; patrol-B: $D0 = $29 (zone 0) / $28
    sta ZP_SPR3_Y
    ldy ZP_RIVER_WIDTH
@object_logic_48:              ; type dispatch: type >= patrol-A -> edge cache (_49/_50), else _54
    lda ZP_OBJECT_TYPE_A,x
    tay
    cmp #OBJ_TYPE_PATROL_A
    bcc OBJECT_LOGIC_54
    bit ZP_RIVER_EDGE_STATE
    bmi @object_logic_50
@object_logic_49:                    ; store edge cache from $DA/$DB -> $057E/$058A; -> _53
    lda ZP_EDGE_LEFT_A
    sta OBJECT_EDGE_A,x
    lda ZP_EDGE_LEFT_B
    sta OBJECT_X_EDGE,x
    jmp OBJECT_LOGIC_53

@object_logic_50:                    ; $DC==0: blank object (type 0/1 by zone) -> _51, else _52
    lda ZP_EDGE_RIGHT_A
    bne @object_logic_52
    ldy #$00
    lda ZP_ZONE_COUNTER             ; Zone counter (0-31)
    beq @object_logic_51
    iny
@object_logic_51:              ; store blanked X/Y/type (0/1); -> _54
    tya
    sta ZP_OBJECT_X,x
    sta ZP_OBJECT_TYPE_B,x
    sta ZP_OBJECT_TYPE_A,x
    jmp OBJECT_LOGIC_54

@object_logic_52:              ; X < center: edge $DA/$DB (_49), else edge $DC/$DD -> _53
    lda ZP_OBJECT_X,x
    cmp #SPAWN_X_CENTER
    bcc @object_logic_49
    lda ZP_EDGE_RIGHT_A
    sta OBJECT_EDGE_A,x
    lda ZP_EDGE_RIGHT_B
    sta OBJECT_X_EDGE,x
OBJECT_LOGIC_53:                    ; SPR_XEXPAND_BY_VARIANT[type]: $058A -= 8 (fuel/tank edge offset); -> _54
    lda SPR_XEXPAND_BY_VARIANT,y
    beq OBJECT_LOGIC_54
    lda OBJECT_X_EDGE,x
    sec
    sbc #$08
    sta OBJECT_X_EDGE,x
OBJECT_LOGIC_54:                    ; $40 = SPAWN_INTERVAL[type] + 4 (next spawn interval); Y = SPAWN_Y when zone == 0, else SPAWN_Y_ZONE0
    lda SPAWN_INTERVAL,y
    clc
    adc #$04
    sta ZP_SPAWN_GATE
    lda #SPAWN_Y
    ldy ZP_ZONE_COUNTER             ; Zone counter (0-31)
    beq @object_logic_55
    lda #SPAWN_Y_ZONE0
@object_logic_55:              ; store Y -> $0A,x; patrol-B with edge delta >= 4: $51,x |= $40
    sta ZP_OBJECT_Y_BASE,x
    lda ZP_OBJECT_TYPE_A,x
    cmp #OBJ_TYPE_PATROL_B
    bne OBJECT_LOGIC_56
    lda OBJECT_X_EDGE,x
    sec
    sbc OBJECT_EDGE_A,x
    cmp #$04
    bcc OBJECT_LOGIC_56
    lda ZP_OBJECT_MOVE_BIT,x
    ora #$40
    sta ZP_OBJECT_MOVE_BIT,x
OBJECT_LOGIC_56:                    ; respawn gate: ($3D|$46)==$40 (plane down at zone 0) -> _58, else _85
    lda ZP_ZONE_COUNTER             ; Zone counter (0-31)
    ora ZP_TANK_SHAPE_FRAME         ; Tank P
    cmp #$40
    beq @object_logic_58
@object_logic_57:                    ; no respawn -> exit (dec $40, rts)
    jmp OBJECT_LOGIC_85

@object_logic_58:                    ; plane-down respawn: $32.7 set -> reset tank (Y=SPAWN_Y, X near bank, sprite $B6); else _60
    bit ZP_ROTATE_STATE_FLAG
    bpl @object_logic_60
    lda #SPAWN_Y
    sta ZP_TANK_Y                         ; Tank Y
    ldx #$B6
    lda #$00
    sta ZP_TANK_NUDGE_FLAG
    sta ZP_Y_VELOCITY
    lda #$02
    sta ZP_X_VELOCITY
    lda #$FF
    sta ZP_BULLET_STATE
    lda ZP_STAGE_RIVER_WIDTH
    and #$7F
    cmp #$40
    bcc @object_logic_59
    inx
    inx
@object_logic_59:              ; respawn: $46 = sprite P, $47 = X + $1C (bank offset); -> INTRO_COL_CHECKSUM8
    stx ZP_TANK_SHAPE_FRAME         ; Tank P
    clc
    adc #$1C
    sta ZP_TANK_X                   ; Tank X
    ldy ZP_TANK_SHAPE_FRAME         ; Tank P
    jmp INTRO_COL_CHECKSUM8

@object_logic_60:              ; respawn gate: $3B.7 set, or type < patrol-A, or $70/$6D/$BB out of range -> exit (_57)
    bit ZP_RIVER_EDGE_STATE
    bmi @object_logic_57
    ldx ZP_OBJECT_COUNT
    lda ZP_OBJECT_TYPE_A,x
    cmp #OBJ_TYPE_PATROL_A
    bcc @object_logic_57
    lda ZP_PHASE_COUNTER
    cmp #$07
    bcc @object_logic_57
    lda ZP_WIDTH_PHASE
    cmp #$05
    bcc @object_logic_57
    cmp #$0E
    bcs @object_logic_57
    lda ZP_STAGE_BANK_CLASS
    and #$C0
    bne @object_logic_57
    ldx ZP_RIVER_WIDTH_ZONE
    cpx $3A
    bcc @object_logic_61
    ldx ZP_WIDTH_MIN_BOUND
@object_logic_61:              ; x = min($6F,$3A); range [5,$0E); A = $BB>>3, XOR $07 if $70==$0A
    cpx #$05
    bcc @object_logic_57
    cpx #$0E
    bcs @object_logic_57
    lda ZP_STAGE_BANK_CLASS
    lsr a
    lsr a
    lsr a
    ldy ZP_PHASE_COUNTER
    cpy #$0A
    bne @object_logic_62
    eor #$07
@object_logic_62:              ; (A&$06) or $3B.7 set or x>=8 -> _63; else A = 8
    and #$06
    bne @object_logic_63
    bit ZP_RIVER_EDGE_STATE
    bmi @object_logic_63
    cpx #$08
    bcs @object_logic_63
    lda #$08
@object_logic_63:              ; y = A; $4C/$4D = RESPAWN_XVEL/A0DE[y]; sprite $B6 (or $B8 mirrored)
    tay
    lda RESPAWN_XVEL,y
    sta ZP_X_VELOCITY
    lda RESPAWN_YVEL,y
    sta ZP_Y_VELOCITY
    ldy #$B6
    bit ZP_RIVER_EDGE_STATE
    bpl @object_logic_66
    lda ZP_SCROLL_VARIANT
    bne @object_logic_65
    cpx #$0B
    bcs @object_logic_65
    cpx #$04
    bcc @object_logic_65
    lda ZP_STAGE_BANK_CLASS
    lsr a
    bcc @object_logic_64
    iny
    iny
@object_logic_64:              ; A = $58 (refuel X); -> _75
    lda #$58
    bne @object_logic_75
@object_logic_65:              ; invalid respawn -> exit (_85)
    jmp OBJECT_LOGIC_85

@object_logic_66:              ; X = SPAWN_X_TABLE[x] (or + center by $BB); $44 selects the offset path
    lda ZP_PHASE_COUNTER
    lsr a
    lda SPAWN_X_TABLE,x
    bcc @object_logic_71
    lda ZP_STAGE_BANK_CLASS
    and #$1F
    cmp #$10
    bcc @object_logic_68
    adc #SPAWN_X_CENTER
    ldx ZP_SCROLL_VARIANT
    beq @object_logic_67
    bpl @object_logic_69
@object_logic_67:              ; $44==0: sprite y += 2; -> _70
    iny
    iny
    bne @object_logic_70
@object_logic_68:              ; $BB&$1F < $10: $44>=0 -> _70, else sprite y += 2 then _69
    ldx ZP_SCROLL_VARIANT
    bpl @object_logic_70
    iny
    iny
@object_logic_69:              ; mirror: A = $78 - A
    eor #$FF
    sec
    adc #$78
@object_logic_70:              ; A += $63 - 4; -> INTRO_COL_CHECKSUM6
    clc
    adc ZP_STAGE_FUEL_RAW
    sec
    sbc #$04
    jmp INTRO_COL_CHECKSUM6

@object_logic_71:              ; A >= $50: $44 select (_72/_74); else _73
    cmp #$50
    bcc @object_logic_73
    ldx ZP_SCROLL_VARIANT
    beq @object_logic_72
    bpl @object_logic_74
@object_logic_72:              ; $44<=0: sprite y += 2; -> _75
    iny
    iny
    bne @object_logic_75
@object_logic_73:              ; A < $50: $44>=0 -> _75, else sprite y += 2 then _74
    ldx ZP_SCROLL_VARIANT
    bpl @object_logic_75
    iny
    iny
@object_logic_74:              ; mirror: A = $98 - A
    eor #$FF
    sec
    adc #$98
@object_logic_75:              ; A += $0C; -> INTRO_COL_CHECKSUM6
    clc
    adc #$0C
INTRO_COL_CHECKSUM6:                ; store X -> $47, sprite P -> $46; $61/$4F = $FF; Y = SPAWN_Y; refuel-X clamp
    sta ZP_TANK_X                   ; Tank X
    sty ZP_TANK_SHAPE_FRAME         ; Tank P
    lda #$FF
    sta ZP_BULLET_STATE
    sta ZP_TANK_NUDGE_FLAG
    lda #SPAWN_Y
    sta ZP_TANK_Y                         ; Tank Y
    ldy ZP_TANK_SHAPE_FRAME         ; Tank P
    lda ZP_RIVER_EDGE_STATE
    bpl INTRO_COL_CHECKSUM8
    cpy #PLAYER_X_REFUEL
    bcc @object_logic_77
    lda ZP_EDGE_LEFT_B
    adc #$0D
    bne OBJECT_LOGIC_82
@object_logic_77:              ; refuel X = $DC - $0D (right bank); -> _80
    lda ZP_EDGE_RIGHT_A
    sbc #$0D
    bne OBJECT_LOGIC_80
INTRO_COL_CHECKSUM8:                ; refuel-X: sprite P >= PLAYER_X_REFUEL -> $DB+$0D (_82), else _79
    cpy #PLAYER_X_REFUEL
    bcc @object_logic_79
    lda ZP_EDGE_LEFT_B
    adc #$0D
    bne OBJECT_LOGIC_82
@object_logic_79:              ; refuel X = $DA - $0D; -> _80
    lda ZP_EDGE_LEFT_A
    sbc #$0D
OBJECT_LOGIC_80:                    ; $DE = refuel X; if $47 < $DE -> _83 (no clamp)
    sta ZP_REFUEL_X
    lda ZP_TANK_X                   ; Tank X
    cmp ZP_REFUEL_X
    bcc OBJECT_LOGIC_83
OBJECT_LOGIC_81:                    ; clamp $47 = $DE (refuel X); -> _83
    lda ZP_REFUEL_X
    sta ZP_TANK_X                   ; Tank X
    bne OBJECT_LOGIC_83
OBJECT_LOGIC_82:                    ; $DE = refuel X; if $DE >= $47: clamp $47 = $DE (_81)
    sta ZP_REFUEL_X
    cmp ZP_TANK_X                   ; Tank X
    bcs OBJECT_LOGIC_81
OBJECT_LOGIC_83:                    ; $70==$34 and $6D>=4: $47 += $14 (refuel nudge)
    lda ZP_PHASE_COUNTER
    cmp #$34
    bne @object_logic_84
    lda ZP_WIDTH_PHASE
    cmp #$04
    bcc @object_logic_84
    clc
    lda #$14
    adc ZP_TANK_X                   ; Tank X
    sta ZP_TANK_X                   ; Tank X
@object_logic_84:              ; X out of range ($47-$10 >= $A0): blank the tank ($46=$40; $47=$48=$47-$10)
    lda ZP_TANK_X                   ; Tank X
    sec
    sbc #$10
    cmp #$A0
    bcc OBJECT_LOGIC_85
    ldx #$40
    stx ZP_TANK_SHAPE_FRAME         ; Tank P
    ldx #$00
    sta ZP_TANK_X                   ; Tank X
    sta ZP_TANK_Y                         ; Tank Y
OBJECT_LOGIC_85:                    ; exit: $40-- (spawn interval), rts
    dec ZP_SPAWN_GATE
    rts
