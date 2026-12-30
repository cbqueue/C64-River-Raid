; ============================================================
; ZONE_ADVANCE — Per-zone river state machine
; $89A1-$8A01
;
; Purpose: advances the river one "zone" (1/32 of a screen) per scroll
; tick and maintains the procedural river state. Called from
; @main_frame_zone_calc ($871C).
;
; Entry classifies the width state ($70) into $C4 (0 or 6), increments
; the zone counter $3D, then routes:
;   - $3D wrapped (>= $20)      -> @zone_advance_3 (zone-wrap path)
;   - else $32 bit7 clear (bpl) -> SCRAMBLE_LEVEL_CFG, then falls
;     through to @zone_advance_7 -> @river_scroll_19 (apply width delta)
;   - else $32 bit7 set   (bmi) -> @zone_advance_7 -> @river_scroll_19
;     directly (no scramble this zone)
;
; Zone wrap (@zone_advance_3/4/5/8):
;   - advances the 1..5 phase counter $03
;   - resets $3D, $44, $05A2
;   - $32 = ($32 & $04) | $10 ; $3A = $6F
;   - dec level counter $6A and width-phase counter $6D; when $6A hits 0,
;     @zone_advance_8 decs $6D again and, at 0, calls LEVEL_CONFIG_ROTATE
;     (next level) with $6D = $10; when $6D hits 0 on the other path it
;     instead sets $32 = width-phase flag ($80/$84)
;   - otherwise SCRAMBLE_LEVEL_CFG (bit-permute the $B9/$BA/$BB config)
;
; ZP vars: $3D zone counter (0-31), $03 phase (1-5), $32 state flags,
;   $6A/$6D level / width-phase counters, $6F width, $3A/$3C/$44 river
;   aux, $70 width/generation state, $C4 width class (0/6).
; HW side effects: none direct (pure ZP; the width/edge update happens
;   in RIVER_SCROLL, the config promotion in LEVEL_CONFIG_ROTATE).
; ============================================================
ZONE_ADVANCE_ENTRY:                 ; entry: width class ($70), inc zone, route
    ldy #$00
    lda ZP_PHASE_COUNTER
    cmp #$09
    bcs @zone_advance_2
    ldy #$06
@zone_advance_2:               ; store $C4, inc $3D, branch on wrap / $32 state
    sty ZP_PATROL_PHASE
    inc ZP_ZONE_COUNTER             ; Zone counter (0-31)
    lda ZP_ZONE_COUNTER             ; Zone counter (0-31)
    cmp #$20
    bcs @zone_advance_3
    bit ZP_ROTATE_STATE_FLAG
    bpl @zone_advance_6
    bmi @zone_advance_7
@zone_advance_3:               ; zone wrap: advance phase $03 (1..5, wraps to 1)
    ldx ZP_ENEMY_X_PHASE
    inx
    cpx #$06
    bcc @zone_advance_4
    ldx #$01
@zone_advance_4:               ; reset $3D/$44/$05A2, $32=($32&$04)|$10, $3A=$6F, dec $6A
    stx ZP_ENEMY_X_PHASE
    ldx #$00
    stx ZP_ZONE_COUNTER             ; Zone counter (0-31)
    stx ZP_SCROLL_VARIANT
    stx RIVER_STATE_FLAG
    lda ZP_ROTATE_STATE_FLAG
    and #$04
    ora #$10
    sta ZP_ROTATE_STATE_FLAG
    ldx ZP_RIVER_WIDTH_ZONE
    stx ZP_WIDTH_MIN_BOUND
    dec ZP_LEVEL_TICK
    beq @zone_advance_8
    ldx ZP_WIDTH_PHASE
    dex
    bne @zone_advance_6
    stx ZP_RIVER_ROTATE
    lda ZP_PHASE_COUNTER
    lsr a
    lda #$80
    bcs @zone_advance_5
    lda #$84
@zone_advance_5:               ; store width-phase flag in $32
    sta ZP_ROTATE_STATE_FLAG
@zone_advance_6:               ; jsr SCRAMBLE_LEVEL_CFG (bit-permute $B9/$BA/$BB)
    jsr SCRAMBLE_LEVEL_CFG
@zone_advance_7:               ; -> @river_scroll_19 (apply river width delta)
    jmp @river_scroll_19

@zone_advance_8:               ; level rotation: dec $6D, LEVEL_CONFIG_ROTATE at 0
    dec ZP_WIDTH_PHASE
    bne @river_scroll_entry
    jsr LEVEL_CONFIG_ROTATE
    ldx #$10
    stx ZP_WIDTH_PHASE

; ============================================================
; RIVER_SCROLL — Per-zone river width / edge state machine
; $8A02-$8C02
;
; Purpose: advances the procedural river width one zone and places the
; per-zone object spawn point. Reached from @zone_advance_8 (level
; rotation, $89F7) and, for the width-update tail, from @zone_advance_7
; ($89F4 -> @river_scroll_19).
;
; Control flow:
;   @river_scroll_entry: jsr SCRAMBLE_LEVEL_CFG; then
;     - $6D != 1 -> @river_scroll_3 (per-zone edge/width state machine)
;     - $6D == 1 -> reset edge ($3B=0), $6F=$0D, (dec $05A2 if $70 odd),
;                   $42=$36 -> @river_scroll_16 (width-update tail)
;
;   Edge/width state machine (@river_scroll_3..14): advances the edge
;   state $3B via asl/eor (@river_scroll_7: $C0 only if $3B.6 set, else
;   $00) and computes the new river width from the level config ($B9)
;   with $70/$C4 modifiers, clamped to the max in $C0.
;   Width is stored to $6F and scaled x4 into the target $42.
;
;   Width-update tail (@river_scroll_15..22): computes the per-zone
;   delta $43 = $42 - $65 (clamped to +$01/+$02 at $20 and
;   -$01/-$02 at $E0) and
;   applies it to the edges: $65 (half-width) += $43, $64 (left edge)
;   -= 2*$43+2. The right edge ($64 + 2*$65) therefore moves by -2
;   per apply (each sbc subtracts the borrow as well), not invariant.
;
;   Placement (@river_scroll_23..51): fuel/level zone processing ($D1/
;   $60), player X clamp ($05A2), spawn X/Y select ($D2/$D3) by $70 and
;   the $BB class, then the bank-edge ($D5/$D6) + object-in-bank checks
;   that hand off to PLAYER_PHYSICS_2/3.
;
; ZP vars: $3B edge state, $6F width, $42 target (width x4), $43 delta,
;   $65 half-width, $64 left edge, $3A/$3C/$44 aux, $70 width/generation
;   phase, $C4 width class, $C0 width max, $D1 bank-side flag, $D2/$D3 spawn X/Y,
;   $D5/$D6 bank edges, $63 player X, $60 fuel-zone ctr, $B9-$BB cfg.
; HW side effects: none direct (pure ZP; SCREEN_ROW_FILL / SPAWN_UTIL
;   consume these values).
; ============================================================
@river_scroll_entry:           ; entry: SCRAMBLE_LEVEL_CFG, route on $6D
    jsr SCRAMBLE_LEVEL_CFG
    ldx ZP_WIDTH_PHASE
    dex
    bne @river_scroll_3
    stx ZP_RIVER_EDGE_STATE
    lda #$0D
    sta ZP_RIVER_WIDTH_ZONE
    lda ZP_PHASE_COUNTER
    lsr a
    bcc @river_scroll_2
    dec RIVER_STATE_FLAG
@river_scroll_2:               ; $42 = $36 (reset target), -> width-update tail
    lda #$36
    bne @river_scroll_16
@river_scroll_3:               ; edge/width state machine entry ($3B, $70 parity)
    lda ZP_PHASE_COUNTER
    lsr a
    lda #$07
    bcs @river_scroll_15
    lda ZP_RIVER_EDGE_STATE
    dex
    bne @river_scroll_4
    cmp #$C0
    beq @river_scroll_5
    bne @river_scroll_8
@river_scroll_4:               ; advance edge state (asl/eor), branch on $B9 width
    asl a
    eor ZP_RIVER_EDGE_STATE
    bmi @river_scroll_7
    lda ZP_STAGE_RIVER_WIDTH
    and #$30
    bne @river_scroll_10
@river_scroll_5:               ; set edge bit6 if clear, width 0
    lda ZP_RIVER_EDGE_STATE
    and #$80
    bne @river_scroll_6
    ora #$40
@river_scroll_6:               ; store $3B, width 0 -> tail
    sta ZP_RIVER_EDGE_STATE
    lda #$00
    beq @river_scroll_15
@river_scroll_7:               ; edge state -> $C0 if $3B.6 set, else $00
    lda #$C0
    bit ZP_RIVER_EDGE_STATE
    bvs @river_scroll_9
@river_scroll_8:               ; edge state -> $00 (reset)
    lda #$00
@river_scroll_9:               ; store $3B
    sta ZP_RIVER_EDGE_STATE
@river_scroll_10:              ; compute width from $B9 + modifiers, clamp to $C0
    ldy #$0F
    lda ZP_STAGE_RIVER_WIDTH
    and #$0F
    cmp #$02
    bcs @river_scroll_11
    adc #$02
@river_scroll_11:              ; decrement max on edge state bit7
    bit ZP_RIVER_EDGE_STATE
    bpl @river_scroll_12
    dey
@river_scroll_12:              ; decrement max on $70 < $14
    ldx ZP_PHASE_COUNTER
    cpx #$14
    bcs @river_scroll_13
    dey
@river_scroll_13:              ; max = $08 if width class $C4 set
    ldx ZP_PATROL_PHASE
    beq @river_scroll_14
    ldy #$08
@river_scroll_14:              ; store max $C0, clamp width
    sty ZP_RIVER_WIDTH
    cmp ZP_RIVER_WIDTH
    bcc @river_scroll_15
    lda ZP_RIVER_WIDTH
@river_scroll_15:              ; store width $6F, scale x4
    sta ZP_RIVER_WIDTH_ZONE
    asl a
    asl a
@river_scroll_16:              ; level tick $6A=$02, target $42, delta $43
    ldy #$02
    sty ZP_LEVEL_TICK
    sta ZP_WIDTH_TARGET_X4
    sec
    sbc ZP_RIVER_HALF_WIDTH
    beq @river_scroll_19
    bcc @river_scroll_17
    cmp #$20
    lda #$01
    bne @river_scroll_18
@river_scroll_17:              ; negative delta: -$01 if >= -$20, else -$02
    cmp #$E0
    lda #$FE
@river_scroll_18:              ; store delta $43
    adc #$00
    sta ZP_SCROLL_DELTA
@river_scroll_19:              ; apply delta (route on sign / target)
    lda ZP_SCROLL_DELTA
    beq @river_scroll_23
    bpl @river_scroll_20
    lda ZP_WIDTH_TARGET_X4
    cmp ZP_RIVER_HALF_WIDTH
    bcs @river_scroll_21
    bcc @river_scroll_22
@river_scroll_20:              ; positive delta: apply if $65 < target
    lda ZP_RIVER_HALF_WIDTH
    cmp ZP_WIDTH_TARGET_X4
    bcc @river_scroll_22
@river_scroll_21:              ; no change (delta -> 0)
    lda #$00
    sta ZP_SCROLL_DELTA
    beq @river_scroll_23
@river_scroll_22:              ; $65 += $43, $64 -= 2*$43+2 (right edge moves by -2)
    lda ZP_RIVER_HALF_WIDTH
    clc
    adc ZP_SCROLL_DELTA
    sta ZP_RIVER_HALF_WIDTH
    lda ZP_RIVER_LEFT_EDGE
    sec
    sbc ZP_SCROLL_DELTA
    sec
    sbc ZP_SCROLL_DELTA
    sta ZP_RIVER_LEFT_EDGE
@river_scroll_23:              ; fuel/level zone: $D1=0, $60 table, X = table + $63
    bit ZP_ROTATE_STATE_FLAG
    bpl @river_scroll_25
    lda #$00
    sta ZP_BANK_SIDE_FLAG
    ldx ZP_ZONE_COUNTER             ; Zone counter (0-31)
    lda ZONE_FUEL_CTR,x
    sta ZP_FUEL_ZONE_CTR
    lda ZONE_X_OFFSET,x
    clc
    adc ZP_STAGE_FUEL_RAW
    tax
@river_scroll_24:                    ; -> PLAYER_PHYSICS_2 (store player X)
    jmp PLAYER_PHYSICS_2

@river_scroll_25:                    ; nudge $63 one step toward [$18, $29] when $05A2 set
    lda RIVER_STATE_FLAG
    beq @river_scroll_27
    ldx ZP_STAGE_FUEL_RAW
    cpx #$18
    bcs @river_scroll_26
    inx
    bne @river_scroll_24
@river_scroll_26:              ; clamp high end ($63 >= $29 -> $63--)
    cpx #$29
    bcc @river_scroll_27
    dex
    bne @river_scroll_24
@river_scroll_27:              ; spawn X/Y select by $70 (default $D2=1, $D3=$40)
    ldx #$01
    ldy #$40
    lda ZP_PHASE_COUNTER
    cmp #$03
    bcs @river_scroll_28
    ldx #$1C
    ldy #$24
    bne @river_scroll_33
@river_scroll_28:              ; $70 >= 3: parity / $05A2 / $70 >= $0A variants
    lsr a
    bcc @river_scroll_29
    lda RIVER_STATE_FLAG
    bne @river_scroll_29
    lda ZP_PHASE_COUNTER
    cmp #$0A
    bcs @river_scroll_30
@river_scroll_29:              ; $D3 = $28, $D2 = $19
    ldy #$28
    bne @river_scroll_32
@river_scroll_30:              ; $70 < $14: $D2 = $0D, $D3 = $34
    cmp #$14
    bcs @river_scroll_31
    ldx #$0D
    ldy #$34
@river_scroll_31:              ; $44 variant ($D3 = $28 or $D2 = $19)
    lda ZP_SCROLL_VARIANT
    beq @river_scroll_33
    bmi @river_scroll_32
    ldy #$28
    bne @river_scroll_33
@river_scroll_32:              ; $D2 = $19
    ldx #$19
@river_scroll_33:              ; store $D2/$D3, $BB class -> bank flag $D1
    stx ZP_SPAWN_X_LEFT
    sty ZP_SPAWN_X_RIGHT
    lda ZP_STAGE_BANK_CLASS
    and #$0F
    ldy ZP_BANK_SIDE_FLAG
    bne @river_scroll_35
    cmp #$08
    lda #$01
    bcs @river_scroll_34
    lda #$FF
@river_scroll_34:              ; store $D1, -> bank-edge compute
    sta ZP_BANK_SIDE_FLAG
    jmp @river_scroll_40

@river_scroll_35:              ; $BB class routing (D1 already set)
    cmp #$08
    bcs @river_scroll_37
@river_scroll_36:                    ; -> PLAYER_PHYSICS_3 (no spawn)
    jmp PLAYER_PHYSICS_3

@river_scroll_37:                    ; class $0D: toggle $D1 (bank side)
    cmp #$0D
    bne @river_scroll_38
    lda ZP_BANK_SIDE_FLAG
    eor #$FE
    sta ZP_BANK_SIDE_FLAG
    bne @river_scroll_40
@river_scroll_38:              ; class $0F: width-bound check on $6F/$3A
    cmp #$0F
    bne @river_scroll_40
    ldx #$0E
    bit ZP_RIVER_EDGE_STATE
    bpl @river_scroll_39
    dex
@river_scroll_39:              ; out of bounds -> no spawn
    cpx $6F
    bcc @river_scroll_36
    cpx $3A
    bcc @river_scroll_36
@river_scroll_40:                    ; bank edge $D6 = max($65, $42)
    lda ZP_RIVER_HALF_WIDTH
    cmp ZP_WIDTH_TARGET_X4
    bcs @river_scroll_41
    lda ZP_WIDTH_TARGET_X4
@river_scroll_41:              ; $D5 = ($40 - $D6) << 1 (bank width)
    sta ZP_BANK_EDGE
    lda #$40
    sec
    sbc ZP_BANK_EDGE
    asl a
    sta ZP_BANK_WIDTH
    ldx ZP_OBJECT_COUNT
    lda ZP_BANK_SIDE_FLAG
    bpl @river_scroll_48
    lda ZP_STAGE_FUEL_RAW
    cmp ZP_SPAWN_X_LEFT
    bcs @river_scroll_42
    jmp @river_scroll_51

@river_scroll_42:              ; left-bank object-in-bank check (X = obj index)
    cpx #NUM_OBJECTS
    bcs @river_scroll_47
    lda ZP_OBJECT_TYPE_B,x
    cmp #$08
    bcc @river_scroll_47
    lda ZP_STAGE_FUEL_RAW
    bit ZP_RIVER_EDGE_STATE
    bpl @river_scroll_44
    bit ZP_SPAWN_WIDTH_STAGE
    bpl @river_scroll_43
    adc #$7F
    bne @river_scroll_45
@river_scroll_43:              ; bank-edge variant limit
    lda ZP_BANK_WIDTH
    lsr a
    clc
    adc ZP_STAGE_FUEL_RAW
    bne @river_scroll_45
@river_scroll_44:              ; limit = $63 + $D5 + $D6
    clc
    adc $D5
    clc
    adc $D6
@river_scroll_45:              ; store limit $C6, obj X + offset
    sta ZP_SCROLL_X_LIMIT
    lda ZP_OBJECT_X,x
    clc
    adc #$0D
    clc
    adc ZP_PATROL_PHASE
    ldy SPR_XEXPAND_BY_VARIANT,x
    beq @river_scroll_46
    clc
    adc #$08
@river_scroll_46:              ; obj X >= limit -> toggle $D1
    cmp ZP_SCROLL_X_LIMIT
    bcs @river_scroll_51
@river_scroll_47:              ; no object: $63--, -> PLAYER_PHYSICS_2
    ldx ZP_STAGE_FUEL_RAW
    dex
    jmp PLAYER_PHYSICS_2

@river_scroll_48:              ; right-bank object-in-bank check
    lda ZP_STAGE_FUEL_RAW
    cmp ZP_SPAWN_X_RIGHT
    bcs @river_scroll_51
    cpx #NUM_OBJECTS
    bcs PLAYER_PHYSICS_ENTRY
    lda ZP_OBJECT_TYPE_B,x
    cmp #$08
    bcc PLAYER_PHYSICS_ENTRY
    lda ZP_STAGE_FUEL_RAW
    bit ZP_RIVER_EDGE_STATE
    bpl @river_scroll_49
    bit ZP_SPAWN_WIDTH_STAGE
    bpl @river_scroll_50
    adc #$3F
    adc $D6
    bne @river_scroll_50
@river_scroll_49:              ; limit = $63 + $D6
    clc
    adc $D6
@river_scroll_50:              ; limit += 2, obj X + 4 - $C4
    clc
    adc #$02
    sta ZP_SCROLL_X_LIMIT
    lda ZP_OBJECT_X,x
    clc
    adc #$04
    sec
    sbc ZP_PATROL_PHASE
    cmp ZP_SCROLL_X_LIMIT
    bcs PLAYER_PHYSICS_ENTRY
@river_scroll_51:              ; toggle $D1 (bank side), -> PLAYER_PHYSICS_3
    lda ZP_BANK_SIDE_FLAG
    eor #$FE
    sta ZP_BANK_SIDE_FLAG
    bne PLAYER_PHYSICS_3
