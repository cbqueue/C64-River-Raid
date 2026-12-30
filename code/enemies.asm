; ============================================================
; ENEMY_MOVE ($8C80-$8DD9) — per-zone object/sprite X-Y computation.
; ENEMY_MOVE_ENTRY is called from @main_frame_zone_calc right after
; ZONE_ADVANCE_ENTRY: it derives this zone's object X/Y from the zone
; counter and river width, stages them in the ZP position vars, and —
; for spawn-eligible zones — calls the FILL_PATTERN_AAFF / SCATTER_COPY_OBJECTS/16
; helpers to place the enemy objects. Despite the legacy "per-enemy
; movement" label, this is position derivation + conditional spawn, not
; frame-to-frame AI.
;
; ENTRY (4-phase selector on $3D, zone 0-0x1F):
;   zone [00,08) X-base $C0, Y $03   zone [08,16) X-base $80, Y $02
;   zone [16,24) X-base $40, Y $01   zone [24,32) X-base $00, Y $00
;   $B7 <- MAIN_FRAME_SCROLL_REBASE_2[$03] + Y; then
;   $B6 <- X-base + (($3D ^ $07) & $07); $C3 <- 0;
;   $D9 <- $F0 (or $DC/$DD/$D9 <- 0 when the zone is a multiple of 0x10).
;
; Body: object X = $63 - $10 (+ $65 width when $3B.7 clear); Y = X >> 2 - 1.
; Sub-paths _7/_8/_9/_10/_11/_14/_15 recompute X/Y offsets from $65 (width),
; $3B (bank side) and $44 (spawn kind) through the SPAWN_UTIL_* helpers; the
; _7/_11/_14 gates fire FILL_PATTERN_AAFF + SCATTER_COPY_OBJECTS only when the
; zone is within $CE and $44 passes its gate ($44 < 0 for _7, $44 != 0 for
; _11, $3B.7 clear and 0 < $44 < $80 for _14). Tail _15: dec the $60 counter
; if non-zero; _16: rts.
;
; ENEMY_TIMER_GATE ($8DDA) is a SEPARATE per-frame routine (called from
; @main_frame): a raster-line gate using $17 and CIA1 Timer A lo that, when
; its per-scanline $058A/$057E table-delta check lands in [$04, $E0), sets
; bit 6 ($40) in the $51,x table byte; falls through to @tank_sprite_entry.
; ============================================================
ENEMY_MOVE_ENTRY:                   ; 4-phase X-base/Y from zone; $B7=tbl[$03]+Y; $C3=0; $D9=$F0/0
    lda #>DATA_LEVELS
    sta ZP_GEN_PTR_HI
    lda #<DATA_LEVELS
    sta ZP_GEN_PTR_LO
    ldx ZP_ENEMY_X_PHASE
    lda MAIN_FRAME_SCROLL_REBASE_2,x
    sta ZP_SCATTER_DEST_HI
    lda ZP_ZONE_COUNTER             ; Zone counter (0-31)
    cmp #$18
    bcc @enemy_move_2
    ldx #$00
    ldy #$00
    beq @enemy_move_5
@enemy_move_2:                 ; zone [10,18): X-base $40, Y $01
    cmp #$10
    bcc @enemy_move_3
    ldx #$40
    ldy #$01
    bne @enemy_move_5
@enemy_move_3:                 ; zone [08,10): X-base $80, Y $02
    cmp #$08
    bcc @enemy_move_4
    ldx #$80
    ldy #$02
    bne @enemy_move_5
@enemy_move_4:                 ; zone [00,08): X-base $C0, Y $03
    ldx #$C0
    ldy #$03
@enemy_move_5:                 ; $B6=X-base+((z^07)&07); $B7+=Y; $C3=0; $D9=$F0 unless z%16==0
    stx ZP_SCATTER_DEST_LO
    tya
    clc
    adc ZP_SCATTER_DEST_HI
    sta ZP_SCATTER_DEST_HI
    lda ZP_ZONE_COUNTER             ; Zone counter (0-31)
    eor #$07
    and #$07
    clc
    adc ZP_SCATTER_DEST_LO
    sta ZP_SCATTER_DEST_LO
    ldx #$00
    stx ZP_ENEMY_Y_OFFSET
    ldx #$F0
    lda ZP_ZONE_COUNTER             ; Zone counter (0-31)
    and #$0F
    bne @enemy_move_6
    ldx #$00
    stx ZP_EDGE_RIGHT_A
    stx ZP_EDGE_RIGHT_B
@enemy_move_6:                 ; $D9 store; object X = $63-$10 (+$65 if $3B.7 clear)
    stx ZP_SLOT_X_WRITE_IDX
    lda ZP_STAGE_FUEL_RAW
    sec
    sbc #$10
    bit ZP_RIVER_EDGE_STATE
    bmi @enemy_move_7
    clc
    adc $65
@enemy_move_7:                 ; Y=X>>2-1; spawn gate (z<$CE, $44<0) -> FILL_PATTERN_AAFF+SCATTER_COPY_OBJECTS
    tax
    lsr a
    lsr a
    tay
    dey
    bit ZP_RIVER_EDGE_STATE
    bmi @enemy_move_8
    lda ZP_SCROLL_VARIANT
    bpl @enemy_move_8
    lda ZP_ZONE_COUNTER             ; Zone counter (0-31)
    cmp ZP_SPAWN_ZONE_LIMIT
    bcs @enemy_move_8
    tya
    pha
    ldy ZP_SPAWN_KIND
    jsr FILL_PATTERN_AAFF
    jsr SCATTER_COPY_OBJECTS
    pla
    sec
    sbc ZP_SPAWN_Y_OFF
    sbc ZP_SPAWN_KIND
    tay
@enemy_move_8:                 ; FILL_PATTERN_AAFF/SPAWN_UTIL_DISPATCH/WRITE_SLOT_X_TABLE; width-doubling gate
    jsr FILL_PATTERN_AAFF
    jsr SPAWN_UTIL_DISPATCH
    jsr WRITE_SLOT_X_TABLE
    lda ZP_RIVER_LEFT_EDGE
    bit ZP_RIVER_EDGE_STATE
    bpl @enemy_move_14
    ldy ZP_RIVER_HALF_WIDTH
    cpy #$06
    bcs @enemy_move_9
    adc $65
    adc $65
    jmp @enemy_move_14

@enemy_move_9:                 ; $65>=6: X/Y recompute via FILL_PATTERN_55/ENTRY
    stx ZP_SCROLL_X_LIMIT
    lsr a
    clc
    adc ZP_SCROLL_X_LIMIT
    tax
    lsr a
    lsr a
    sec
    sbc ZP_ENEMY_Y_OFFSET
    tay
    jsr FILL_PATTERN_55
    adc #$02
    ldy ZP_RIVER_HALF_WIDTH
    cpy #$08
    bcs @enemy_move_10
    adc #$10
@enemy_move_10:                ; offset tail: +$02 (+$10 if $65<8); SPAWN_UTIL_ENTRY/12
    jsr SPAWN_UTIL_ENTRY
    jsr WRITE_SLOT_X_TABLE
    stx ZP_SCROLL_X_LIMIT
    lda ZP_RIVER_HALF_WIDTH
    asl a
    adc ZP_SCROLL_X_LIMIT
    tax
    lsr a
    lsr a
    sec
    sbc ZP_ENEMY_Y_OFFSET
    tay
    dey
    lda ZP_RIVER_HALF_WIDTH
    cmp #$08
    bcs @enemy_move_11
    jsr FILL_PATTERN_FF
    clc
    adc #$10
    bne @enemy_move_13
@enemy_move_11:                ; 2nd spawn gate: $44!=0 & z<$CE -> FILL_PATTERN_AAFF+SCATTER_COPY_OBJECTS
    lda ZP_SCROLL_VARIANT
    beq @enemy_move_12
    lda ZP_ZONE_COUNTER             ; Zone counter (0-31)
    cmp ZP_SPAWN_ZONE_LIMIT
    bcs @enemy_move_12
    lda ZP_SPAWN_KIND
    sec
    sbc ZP_ENEMY_Y_OFFSET
    sta ZP_SCROLL_X_LIMIT
    tya
    sec
    sbc ZP_SCROLL_X_LIMIT
    sbc ZP_SPAWN_Y_OFF
    pha
    ldy ZP_SCROLL_X_LIMIT
    jsr FILL_PATTERN_AAFF
    jsr SCATTER_COPY_OBJECTS
    pla
    tay
@enemy_move_12:                ; FILL_PATTERN_AAFF
    jsr FILL_PATTERN_AAFF
@enemy_move_13:                ; SPAWN_UTIL_ENTRY/12; $64>>1 base
    jsr SPAWN_UTIL_ENTRY
    jsr WRITE_SLOT_X_TABLE
    lda ZP_RIVER_LEFT_EDGE
    lsr a
@enemy_move_14:                ; X/Y finalize: $C6+=X; Y=(>>2)-$C3; FILL_PATTERN_55; +$02; spawn gate
    stx ZP_SCROLL_X_LIMIT
    clc
    adc ZP_SCROLL_X_LIMIT
    tax
    lsr a
    lsr a
    sec
    sbc ZP_ENEMY_Y_OFFSET
    tay
    jsr FILL_PATTERN_55
    adc #$02
    jsr SPAWN_UTIL_DISPATCH
    jsr WRITE_SLOT_X_TABLE
    lda #$28
    sec
    sbc ZP_ENEMY_Y_OFFSET
    tay
    bit ZP_RIVER_EDGE_STATE
    bmi @enemy_move_15
    lda ZP_SCROLL_VARIANT
    beq @enemy_move_15
    bmi @enemy_move_15
    lda ZP_ZONE_COUNTER             ; Zone counter (0-31)
    cmp ZP_SPAWN_ZONE_LIMIT
    bcs @enemy_move_15
    tya
    sec
    sbc ZP_SPAWN_KIND
    sbc ZP_SPAWN_Y_OFF
    tay
    iny
    jsr FILL_PATTERN_AAFF
    jsr SCATTER_COPY_OBJECTS
    lda ZP_SPAWN_KIND
    tay
    dey
@enemy_move_15:                ; FILL_PATTERN_AAFF; dec $60 if non-zero
    jsr FILL_PATTERN_AAFF
    lda ZP_FUEL_ZONE_CTR
    beq @enemy_move_16
    dec ZP_FUEL_ZONE_CTR
@enemy_move_16:                ; rts
    rts

ENEMY_TIMER_GATE:                   ; per-frame raster gate: $C0=$17^$41; CIA1 Timer A + table check -> $40 in $51,x
    lda ZP_FRAME_FLAG
    eor ZP_SHIFT_PARITY
    sta ZP_RIVER_WIDTH
    lda ZP_FRAME_FLAG
    and #$0F
    bne @tank_sprite_entry
    lda CIA1_TA_LO                  ; CIA1: Timer A lo
    and #$0F
    cmp #$0C
    bcc @enemy_move_18
    sbc #$04
@enemy_move_18:                ; delta window [$04,$E0): ora #$40 into $51,x, else fall to @tank_sprite_entry
    tax
    cpx $5F
    beq @tank_sprite_entry
    lda OBJECT_X_EDGE,x
    sec
    sbc OBJECT_EDGE_A,x
    cmp #$E0
    bcs @tank_sprite_entry
    cmp #$04
    bcc @tank_sprite_entry
    lda ZP_OBJECT_MOVE_BIT,x
    ora #$40
    sta ZP_OBJECT_MOVE_BIT,x
; ============================================================
; TANK_SPRITE ($8E0B-$8F31) — TANK X/Y animation + per-OBJECT movement
; loop + TANK sprite-5 register write. Reached via fall-through from the
; ENEMY_TIMER_GATE/18 raster gate. The original "PLAYER_SPRITE" name was a
; misnomer; the object loop has been renamed @object_move_6..19. The block
; mixes the TANK's X/Y logic (@tank_sprite_entry..5 + X_CALC), a per-OBJECT
; movement loop (@object_move_6..19), and the TANK sprite-5 register
; write (@loop_tank_sprite_20..23).
;
; TANK X/Y (ENTRY..5, X_CALC): a raster-line-gated (and $17) check on the
; Tank P ($46) decides whether to nudge Tank X ($47) one pixel right
; (@tank_sprite_4: inc) or left (@tank_sprite_x_calc: dec), then toggles the
; tread frame ($46 ^= 1). Skipped entirely when Tank P == $40 (empty).
;
; OBJECT loop (@object_move_6..19): iterates the 12 object slots
; ($90,x type, $51,x flags, $A8,x X). Empty slots (type < OBJ_TYPE_EMPTY_MAX)
; are skipped. In-play objects (game-active $37.7 set, or $86 == 0) move one
; pixel per frame, direction from $51,x bit3, bouncing between
; X_LEFT_EDGE and X_RIGHT_EDGE; some types also animate their shape
; (type ^= 1) on gated raster lines.
;
; TANK sprite write (@loop_tank_sprite_20..23): writes Tank P to the four
; $4?FD screen slots, then sprite-5 Y ($48 -> $D00B) and X ($47*2 ->
; $D00A, with $D010 bit8 set when X >= 128). If Tank Y >= $CE (scrolled
; off the bottom) the sprite is parked at Y=0 and Tank P cleared to $40.
; ============================================================
@tank_sprite_entry:            ; raster-gated tank X/Y + object loop + sprite 5 write
    lda #$0F
    ldx ZP_TANK_SHAPE_FRAME         ; Tank P (sprite-5 shape pointer)
    cpx #$40

    beq @tank_sprite_5
    cpx #$B6
    bcc @tank_sprite_2
    cpx #$BA
    bcs @tank_sprite_2
    lda #$03
@tank_sprite_2:                ; A & $17 raster gate; then $61/$37/$86 movement-enable checks
    and ZP_FRAME_FLAG
    bne @tank_sprite_5
    bit ZP_BULLET_STATE
    bpl @tank_sprite_x_calc_2
    bit ZP_GAME_ACTIVE_FLAG         ; Game active flag
    bmi @tank_sprite_3
    lda ZP_LEVEL_TIMER              ; Level timer
    bne @tank_sprite_x_calc_2
@tank_sprite_3:                ; $4F.7 path: nudge gate on Tank Y >= $3B, inc $61
    bit ZP_TANK_NUDGE_FLAG
    bpl @tank_sprite_4
    lda ZP_TANK_Y                         ; Tank Y
    cmp #$3B
    bcc @tank_sprite_x_calc_2
    inc ZP_BULLET_STATE
    bpl @tank_sprite_x_calc_2
@tank_sprite_4:                ; move-right: $3C==0 & $46<PLAYER_X_REFUEL -> inc $47 (Tank X)
    lda ZP_RIVER_ROTATE
    bne @tank_sprite_x_calc_2
    lda ZP_TANK_SHAPE_FRAME         ; Tank P
    cmp #PLAYER_X_REFUEL
    bcs @tank_sprite_x_calc
    inc ZP_TANK_X                   ; Tank X
    bcc @tank_sprite_x_calc_2
@tank_sprite_x_calc:           ; dec $47 (Tank X --)
    dec ZP_TANK_X                   ; Tank X
@tank_sprite_x_calc_2:         ; toggle tread frame: $46 ^= 1
    lda ZP_TANK_SHAPE_FRAME         ; Tank P
    eor #$01
    sta ZP_TANK_SHAPE_FRAME         ; Tank P (toggle tread-anim frame)
@tank_sprite_5:                ; ldx $5E; -> @object_move_19 (object loop)
    ldx ZP_OBJECT_POOL_HEAD
    jmp @object_move_19

; @object_move_6..19 (renamed from PLAYER_SPRITE_6..19) is the per-OBJECT
; movement loop — it iterates the object slots ($90,x type, $51,x flags,
; $A8,x X) and is NOT tank code. It exits to @loop_tank_sprite_20 below.
@object_move_6:                      ; per-object loop: empty type (< OBJ_TYPE_EMPTY_MAX) -> _12 (skip)
    ldy ZP_OBJECT_TYPE_A,x
    cpy #OBJ_TYPE_EMPTY_MAX
    bcs @object_move_7
    sec
    bcs @object_move_12
@object_move_7:                ; non-empty: compute move-mask A from type; fuel -> _12
    cpy #OBJ_TYPE_FUEL
    bcs @object_move_12
    cpy #OBJ_TYPE_PATROL_SLOW
    bcs @object_move_9
    lda #$01
    cpy #OBJ_TYPE_CROSSER
    beq @object_move_9
    bcs @object_move_8
    lda #$07
@object_move_8:                ; raster-gated shape anim (type ^= 1) + per-object $0596,x countdown
    and ZP_FRAME_FLAG
    bne @object_move_9
    tya
    eor #$01
    sta ZP_OBJECT_TYPE_A,x
    cmp #OBJ_TYPE_TEMP_MAX
    bcs @object_move_9
    dec OBJECT_LIFETIME,x
    bne @object_move_9
    ldy #$00
    sty ZP_OBJECT_TYPE_A,x
@object_move_9:                ; move gate: $37.7 set or $86==0, else -> _18
    bit ZP_GAME_ACTIVE_FLAG         ; Game active flag
    bmi @object_move_10
    lda ZP_LEVEL_TIMER              ; Level timer
    bne @object_move_18
@object_move_10:               ; $70!=0; CROSSER -> _15; patrol gated on $17&$02
    lda ZP_PHASE_COUNTER
    lsr a
    beq @object_move_18
    cpy #OBJ_TYPE_CROSSER
    beq @object_move_15
    bcc @object_move_18
    cpy #OBJ_TYPE_PATROL_SLOW
    bne @object_move_11
    lda ZP_FRAME_FLAG
    and #$02
    bne @object_move_18
@object_move_11:               ; direction: X ^ $C0, ror (carry feeds the _12 gate)
    txa
    eor ZP_RIVER_WIDTH
    ror a
@object_move_12:               ; carry/flag gate; $51,x bit3 sets move direction
    bcs @object_move_18
    lda ZP_OBJECT_MOVE_BIT,x
    rol a
    bpl @object_move_18
    lda ZP_OBJECT_MOVE_BIT,x
    and #$08
    beq @object_move_13
    lda ZP_OBJECT_X,x
    cmp OBJECT_EDGE_A,x
    bcs @object_move_15
    bcc @object_move_14
@object_move_13:               ; flag bit3 clear: move if X < $058A,x
    lda ZP_OBJECT_X,x
    cmp OBJECT_X_EDGE,x
    bcc @object_move_15
@object_move_14:               ; toggle $51,x bit3 (reverse direction)
    lda ZP_OBJECT_MOVE_BIT,x
    eor #$08
    sta ZP_OBJECT_MOVE_BIT,x
@object_move_15:               ; move: bit3 set -> X--, else X++ (edge-wrap)
    lda ZP_OBJECT_MOVE_BIT,x
    and #$08
    bne @object_move_16
    lda ZP_OBJECT_X,x
    clc
    adc #$01
    cmp #X_RIGHT_EDGE
    bcc @object_move_17
    lda #X_LEFT_EDGE
    bne @object_move_17
@object_move_16:               ; move left: X-- (wrap to X_RIGHT_EDGE at left)
    lda ZP_OBJECT_X,x
    sec
    sbc #$01
    cmp #X_LEFT_EDGE
    bcs @object_move_17
    lda #X_RIGHT_EDGE
@object_move_17:               ; store $A8,x (object X)
    sta ZP_OBJECT_X,x
@object_move_18:               ; inx (next slot)
    inx
@object_move_19:                     ; cpx NUM_OBJECTS; loop to _6 or -> @loop_tank_sprite_20
    cpx #NUM_OBJECTS
    bcs @loop_tank_sprite_20
    jmp @object_move_6

; --- TANK sprite register write (sprite 5) — runs after the object loop ---
@loop_tank_sprite_20:               ; write $46 to 4x $4?FD; clear sprite if Tank Y >= $CE
    lda ZP_TANK_SHAPE_FRAME         ; Tank P
    sta $43FD
    sta $47FD
    sta $4BFD
    sta $4FFD
    cmp #$40
    beq @tank_sprite_23
    lda ZP_TANK_Y                         ; Tank Y
    cmp #$CE
    bcc @tank_sprite_21
    lda #$00
    sta VIC_SPR5_Y                  ; VIC-II: Sprite 5 Y
    lda #$FF
    sta ZP_BULLET_STATE
    lda #$40
    sta ZP_TANK_SHAPE_FRAME         ; Tank P (clear)
    sta ZP_SHELL_SHAPE_PTR
    bne @loop_tank_sprite_20
@tank_sprite_21:               ; sprite 5: Y=$48->D00B, X=$47*2->D00A, MSB if X>=128
    sta VIC_SPR5_Y                  ; VIC-II: Sprite 5 Y
    lda ZP_TANK_X                   ; Tank X
    asl a
    sta VIC_SPR5_X                  ; VIC-II: Sprite 5 X
    lda VIC_SPRX_MSB                ; VIC-II: Sprite X MSB (bit8)
    and #$DF
    bcc @tank_sprite_22
    ora #$20
@tank_sprite_22:               ; store $D010 (sprite X MSB)
    sta VIC_SPRX_MSB                ; VIC-II: Sprite X MSB (bit8)
@tank_sprite_23:               ; rts
    rts
