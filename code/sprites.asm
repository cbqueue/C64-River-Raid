; ============================================================
; SPAWN_TRANSFER — Spawn buffer -> live object arrays, then dispatch
; Per-frame spawn commit + entry into sprite positioning. Called once
; per frame as the first jsr in JUMP_INPUT_POLL_JOY ($84B4), ahead of
; AUDIO_DISPATCH and the joystick read.
;
; 12-slot copy loop (Y = $0B..$00): for each object slot, commit the
;   pending spawn from the buffer into the live arrays and clear the
;   buffer — flag $26,y -> $F0,y, Y $1A,y -> $E4,y, then reset the
;   buffer slot (flag <- $FF, Y <- $00).
;
; After the loop: latch the pool head ($5E) into $D7 (the index
;   OBJECT_SPRITE_POS walks), clear the VIC-II sprite-sprite and
;   sprite-background collision latches (read $D01E/$D01F), and set
;   X = $06 (scroll step).
;
; Dispatch on zone counter $3D (0-31): $3D >= $10 -> OBJECT_SPRITE_POS_2
;   (bcs); otherwise -> OBJECT_SPRITE_POS_5 (jmp).
;
; ZP vars: $1A,y buffer Y, $26,y buffer flag, $E4,y live Y, $F0,y live
;   flag, $5E pool head, $D7 sprite-index latch, $06 scroll step,
;   $3D zone counter (0-31).
; HW side effects: reads $D01E/$D01F (clears VIC-II collision latches).
; ============================================================
SPAWN_TRANSFER:                     ; entry: Y=$0B; commit 12 buffer slots, latch $5E->$D7, clear collision latches, zone dispatch
    ldy #$0B
@loop_spawn_transfer_2:             ; loop (Y=$0B..$00): slot Y — copy flag/Y buffer->live, then clear the buffer slot
    lda ZP_OBJECT_LIVE2,y
    sta ZP_OBJECT_LIVE_FLAG,y       ; Live object flag
    lda ZP_OBJECT_STATE_BASE,y
    sta ZP_OBJECT_STATE,y
    lda #$FF
    sta ZP_OBJECT_LIVE2,y
    lda #$00
    sta ZP_OBJECT_STATE_BASE,y
    dey
    bpl @loop_spawn_transfer_2
    ldy ZP_OBJECT_POOL_HEAD
    sty ZP_SPRITE_OBJ_IDX
    lda VIC_SPSP_COLL               ; VIC-II: Collision spr-spr (clears)
    lda VIC_SPBG_COLL               ; VIC-II: Collision spr-bg (clears)
    ldx ZP_SCROLL_STEP
    lda ZP_ZONE_COUNTER             ; Zone counter (0-31)
    cmp #$10
    bcs OBJECT_SPRITE_POS_2
    jmp OBJECT_SPRITE_POS_5


; ============================================================
; OBJECT_SPRITE_POS — Position VIC-II sprites 6 & 7 from object data
; Per-frame positioning of the two "bonus" sprites. For each on-screen
; object it sets Y, X (and X bit-8), shape pointer, color, the shared
; multicolor pair, and X-expand, skipping objects that have scrolled
; past the river position ($04).
;
; Called from the main frame's river-scroll routine (MAIN_FRAME_
; RIVER_SCROLL, $87xx) — once on the normal scanline path (after the
; $D012 raster stall) and once at the roll point (MAIN_FRAME_ROLL_
; CHECK). The mid-routine labels _2 / _5 are also direct entry points:
; SPAWN_TRANSFER jumps to _2 (zone $3D >= $10) or _5 (zone < $10) to
; resume positioning partway through.
;
; Control flow (one call lays down at most two objects):
;   1. entry: X = $06; read the VIC-II collision latches ($D01E
;      spr-spr, $D01F spr-bg — a read clears them) into $1B,X / $21,X.
;   2. _2: object $D7, if on-screen (its Y < $04), position SPRITE 7 —
;      Y <- $0A,y to $D00F, X <- $A8,y*2 to $D00E, X bit-8 in $D010
;      (bit 7), shape pointer (SPR7_SHAPE_PTR, indexed by (type&$08)<<1 +
;      $90,y) stored to the four screen-buffer slots $43FF/$47FF/
;      $4BFF/$4FFF, color to $D02E, MM0/MM1 to $D025/$D026, X-expand
;      in $D01D (bit 7); then inc $D7.
;   3. _5/_6: the next object ($D7), if on-screen, position SPRITE 6
;      the same way — $D00D/$D00C, X bit-8 $D010 (bit 6), shape
;      pointer (SPR6_SHAPE_PTR) to $43FE/$47FE/$4BFE/$4FFE, color $D02D,
;      MM0/MM1, X-expand (bit 6); then inc $D7.
;   4. _9: rts.
;
; ZP vars: $06 scroll step (X), $D7 running object index, $0A,y
;   object Y, $04 river position, $A8,y object X, $51,y object
;   flag/type byte (bit 3 joins $90,y in the shape index), $90,y
;   object type, $9C,y variant, $1B,x/$21,x collision latches,
;   $26,x/$2C,x object index.
; HW side effects: reads $D01E/$D01F (clears VIC-II collision); writes
;   $D00C-$D00F (spr 6/7 X/Y), $D010 (X bit-8), $D01D (X-expand),
;   $D025/$D026 (MM0/MM1), $D02D/$D02E (spr 6/7 color); stores shape
;   pointers in the sprite 6/7 slots $43FE/$43FF, $47FE/$47FF,
;   $4BFE/$4BFF, $4FFE/$4FFF.
; ============================================================
OBJECT_SPRITE_POS:                  ; entry: X=$06 (scroll step); latch collision -> $1B,X/$21,X, then position sprites 7 and 6
    ldx ZP_SCROLL_STEP
    lda VIC_SPSP_COLL               ; VIC-II: Collision spr-spr (clears)
    sta ZP_SPRSP_COLL_LATCH,x
    lda VIC_SPBG_COLL               ; VIC-II: Collision spr-bg (clears)
    sta ZP_SPRBG_COLL_LATCH,x
OBJECT_SPRITE_POS_2:                ; sprite 7 block: object $D7, if on-screen (Y < $04)
    ldy ZP_SPRITE_OBJ_IDX
    cpy #NUM_OBJECTS
    bcs OBJECT_SPRITE_POS_6
    lda ZP_OBJECT_Y_BASE,y
    cmp ZP_RIVER_POS                ; River pos (scanline zone)
    bcs OBJECT_SPRITE_POS_6
    sty ZP_OBJECT_LIVE2,x
    sta VIC_SPR7_Y
    lda ZP_OBJECT_X,y
    clc
    asl a
    sta VIC_SPR7_X
    lda VIC_SPRX_MSB                ; VIC-II: Sprite X MSB (bit8)
    and #$7F
    bcc @object_sprite_pos_3
    ora #$80
@object_sprite_pos_3:          ; sprite 7: X bit-8, shape pointer, color/MM0/MM1
    sta VIC_SPRX_MSB                ; VIC-II: Sprite X MSB (bit8)
    lda ZP_OBJECT_MOVE_BIT,y
    and #$08
    asl a
    clc
    adc ZP_OBJECT_TYPE_A,y
    tax
    lda SPR7_SHAPE_PTR,x
    sta SPR7_PTR_4000
    sta SPR7_PTR_4400
    sta SPR7_PTR_4800
    sta SPR7_PTR_4C00
    ldx ZP_OBJECT_TYPE_B,y
    lda SPR_COLOR_BY_VARIANT,x
    sta VIC_SPR_COL7                ; VIC-II: Sprite 7 color
    lda SPR_MC0_BY_VARIANT,x
    sta VIC_MC_SPR0                 ; VIC-II: Sprite multicolor 0 (MM0)
    lda SPR_MC1_BY_VARIANT,x
    sta VIC_MC_SPR1                 ; VIC-II: Sprite multicolor 1 (MM1)
    lda VIC_SPRX_EXP                ; VIC-II: Sprite X-expand (read-modify)
    and #$7F
    ldy SPR_XEXPAND_BY_VARIANT,x
    beq @object_sprite_pos_4
    ora #$80
@object_sprite_pos_4:          ; sprite 7: X-expand (bit 7), then advance $D7
    sta VIC_SPRX_EXP                ; VIC-II: Sprite X-expand (spr7 bit7)
    nop
    nop
    inc ZP_SPRITE_OBJ_IDX
OBJECT_SPRITE_POS_5:                ; sprite 6 block: next object ($D7)
    ldy ZP_SPRITE_OBJ_IDX
    cpy #NUM_OBJECTS
    bcs OBJECT_SPRITE_POS_6
    ldx ZP_SCROLL_STEP
    lda ZP_OBJECT_Y_BASE,y
    cmp ZP_RIVER_POS                ; River pos (scanline zone)
OBJECT_SPRITE_POS_6:                ; shared on-screen check; off-screen -> _9 (done)
    bcs @object_sprite_pos_9
    sty ZP_SPR6_OBJ_LATCH,x
    sta VIC_SPR6_Y
    lda ZP_OBJECT_X,y
    clc
    asl a
    sta VIC_SPR6_X
    lda VIC_SPRX_MSB                ; VIC-II: Sprite X MSB (bit8)
    and #$BF
    bcc @object_sprite_pos_7
    ora #$40
@object_sprite_pos_7:          ; sprite 6: X bit-8, color/MM0/MM1
    sta VIC_SPRX_MSB                ; VIC-II: Sprite X MSB (bit8)
    ldx ZP_OBJECT_TYPE_B,y
    lda SPR_COLOR_BY_VARIANT,x
    sta VIC_SPR_COL6                ; VIC-II: Sprite 6 color
    lda SPR_MC0_BY_VARIANT,x
    sta VIC_MC_SPR0                 ; VIC-II: Sprite multicolor 0 (MM0)
    lda SPR_MC1_BY_VARIANT,x
    sta VIC_MC_SPR1                 ; VIC-II: Sprite multicolor 1 (MM1)
    lda VIC_SPRX_EXP                ; VIC-II: Sprite X-expand (read-modify)
    and #$BF
    ldy SPR_XEXPAND_BY_VARIANT,x
    beq @object_sprite_pos_8
    ora #$40
@object_sprite_pos_8:          ; sprite 6: X-expand (bit 6), shape pointer, advance $D7
    sta VIC_SPRX_EXP                ; VIC-II: Sprite X-expand (spr6 bit6)
    ldy ZP_SPRITE_OBJ_IDX
    lda ZP_OBJECT_MOVE_BIT,y
    and #$08
    asl a
    clc
    adc ZP_OBJECT_TYPE_A,y
    tax
    lda SPR6_SHAPE_PTR,x
    sta SPR6_PTR_4000
    sta SPR6_PTR_4400
    sta SPR6_PTR_4800
    sta SPR6_PTR_4C00
    inc ZP_SPRITE_OBJ_IDX
@object_sprite_pos_9:          ; done: rts
    rts

; ============================================================
; SCREEN_ROW_FILL — Blank the newly-exposed charset bank
; Per-frame procedural-terrain step. As the river scrolls vertically
; a new charset bank is exposed; this routine writes $00 (blank) to
; 40 character definitions, 8 bytes apart, preparing the bank for the
; glyph writes ENEMY_MOVE_ENTRY makes. The $08 stride is the tell:
; this is charset RAM, not a screen row.
;
; Called from RIVER_SCROLL_STEP ($921B) — the per-frame vertical
; scroll — after the 120-byte pre-computed river pattern has been
; blitted to the screen and the adjacent row zeroed. One call per
; scroll step.
;
; Control flow:
;   1. Compute the 16-bit bank address ($B6 low / $B7 high). The high
;      byte comes from the base-pointer table MAIN_FRAME_SCROLL_
;      REBASE_2 (selected by $03, nudged +1 by the zone when $3D >= $1D,
;      $06 clamped to $01). The low byte picks one of four 1 KB
;      sub-regions — offset $00/$40/$80/$C0 plus a 0-3 high-byte
;      increment — from which 8-zone band of the 32-zone cycle the
;      zone counter ($3D+3) falls in, then selects the row within
;      that band via ((zone+3) & $07) ^ $07.
;   2. Loop 40 times (X = $28): write $00 to ($B6)+Y, stepping Y by
;      $08 with the high byte ($B7) carrying on overflow.
;
; ZP vars: $03 phase/index, $3D zone counter (0-31), $B6/$B7 bank
;   pointer (low/high byte).
; Side effects: writes $00 to 40 character definitions (8 bytes apart)
;   in the $58xx–$7Bxx charset banks.
; ============================================================
SCREEN_ROW_FILL:                    ; entry: compute the exposed-row address ($B6/$B7), then fill it
    ldx ZP_ENEMY_X_PHASE
    lda ZP_ZONE_COUNTER             ; Zone counter (0-31)
    cmp #$1D
    bcc @screen_row_fill_2
    inx
    cpx #$06
    bcc @screen_row_fill_2
    ldx #$01
@screen_row_fill_2:            ; load base high byte from table (indexed by $03)
    lda MAIN_FRAME_SCROLL_REBASE_2,x
    sta ZP_SCATTER_DEST_HI
    lda ZP_ZONE_COUNTER             ; Zone counter (0-31)
    clc
    adc #$03
    cmp #$20
    bcc @screen_row_fill_3
    and #$03
@screen_row_fill_3:            ; push (zone+3); select 8-zone band of the 32-zone cycle
    pha
    cmp #$18
    bcc @screen_row_fill_4
    ldx #$00
    ldy #$00
    beq @screen_row_fill_7
@screen_row_fill_4:            ; band [16,23]: offset $40, high +1
    cmp #$10
    bcc @screen_row_fill_5
    ldx #$40
    ldy #$01
    bne @screen_row_fill_7
@screen_row_fill_5:            ; band [8,15]: offset $80, high +2
    cmp #$08
    bcc @screen_row_fill_6
    ldx #$80
    ldy #$02
    bne @screen_row_fill_7
@screen_row_fill_6:            ; band [0,7]: offset $C0, high +3
    ldx #$C0
    ldy #$03
@screen_row_fill_7:            ; assemble $B6/$B7: row-within-band via ((zone+3)&$07)^$07
    stx ZP_SCATTER_DEST_LO
    tya
    clc
    adc ZP_SCATTER_DEST_HI
    sta ZP_SCATTER_DEST_HI
    pla
    and #$07
    eor #$07
    clc
    adc ZP_SCATTER_DEST_LO
    sta ZP_SCATTER_DEST_LO
    ldx #$28
    ldy #$00
@loop_screen_row_fill_8:            ; fill loop: write $00 (blank) to the row cell
    lda #$00
    sta ($B6),y
    dex
    bne @screen_row_fill_9
    rts

@screen_row_fill_9:            ; advance cell index by $08, carry into $B7
    tya
    clc
    adc #$08
    tay
    bcc @loop_screen_row_fill_8
    inc ZP_SCATTER_DEST_HI
    bne @loop_screen_row_fill_8
