; ============================================================
; TITLE_SCREEN (LOOP_TITLE_SPRITES_INIT, $8199-$8270)
; Runs after INIT_GAME (which loaded the title charset + screen).
; Shows the title screen and waits for the player to start:
;
;   1. Color a color-RAM band red ($02): 256 B at $D878-$D977
;      (LOOP_TITLE_SPRITES_INIT loop), then a 183 B extension
;      $D978-$D8CE (@loop_title_wait).
;   2. Position the 6 title sprites (0-5): X = $E4/$E4/$E4/$F0/
;      $08/$20 (sprites 4/5 have X bit 8 set, $D010=$30), Y = $AE.
;      Sprite colors: COL0 = orange $08 (jet), COL1 = green $05,
;      COL2 = red $02, COL3-5 = white $01; multicolor
;      MS0 = yellow $07, MS1 = blue $06. Enable + multicolor
;      + Y-expand sprites 0-5 ($D015/$D01C/$D017 = $3F).
;   3. $D011 = roll control; set up the CIA1 joystick port.
;   4. Wait-for-start state machine (@loop_title_sprite_0..5): polls
;      WAIT_START; branches to the option screen when MAIN_STATE & $04
;      (F3 mode select) with SUB_STATE bit 7 clear; otherwise runs a
;      $0702/$0703/$0704 countdown.
;   5. Disable the title sprites (multicolor/enable/Y-expand off),
;      sync to raster $FF, set $D011, then jump to @intro_begin.
;
; NOTE: $826B-$8270 is state-1 code (the `sta $D011` + `jmp @intro_begin`
;       title->intro handoff), the state-2 physics table is at
;       $8271-$8280 (see the note at TITLE_WAIT_START).
; ============================================================
LOOP_TITLE_SPRITES_INIT:
    sta COLRAM_BASE+$0078,y
    iny
    bne LOOP_TITLE_SPRITES_INIT
    ldy #$B7
@loop_title_wait:
    sta COLRAM_BASE+$0177,y
    dey
    bne @loop_title_wait
    lda #$E4
    sta VIC_SPR0_X                  ; VIC-II: Sprite 0 X
    sta VIC_SPR1_X                  ; VIC-II: Sprite 1 X
    sta VIC_SPR2_X                  ; VIC-II: Sprite 2 X
    lda #$F0
    sta VIC_SPR3_X                  ; VIC-II: Sprite 3 X
    lda #$08
    sta VIC_SPR4_X                  ; VIC-II: Sprite 4 X
    lda #$20
    sta VIC_SPR5_X                  ; VIC-II: Sprite 5 X
    lda #$AE
    sta VIC_SPR0_Y                  ; VIC-II: Sprite 0 Y
    sta VIC_SPR1_Y                  ; VIC-II: Sprite 1 Y
    sta VIC_SPR2_Y                  ; VIC-II: Sprite 2 Y
    sta VIC_SPR3_Y                  ; VIC-II: Sprite 3 Y
    sta VIC_SPR4_Y                  ; VIC-II: Sprite 4 Y
    sta VIC_SPR5_Y                  ; VIC-II: Sprite 5 Y
    lda #$30
    sta VIC_SPRX_MSB                ; VIC-II: Sprite X MSB (bit8)
    lda #$01
    sta VIC_SPR_COL3
    sta VIC_SPR_COL4
    sta VIC_SPR_COL5
    lda #C64_COLOR_ORANGE
    sta VIC_SPR_COL0                ; VIC-II: Sprite 0 color
    lda #C64_COLOR_YELLOW
    sta VIC_MC_SPR0                 ; VIC-II: Sprite multicolor 0 (MM0)
    lda #C64_COLOR_BLUE
    sta VIC_MC_SPR1                 ; VIC-II: Sprite multicolor 1 (MM1)
    lda #C64_COLOR_GREEN
    sta VIC_SPR_COL1
    lda #$02
    sta VIC_SPR_COL2
    lda #SPR_0_5_MASK
    sta VIC_SPREN                   ; VIC-II: Sprite enable
    sta VIC_SPR_MC                  ; VIC-II: Sprite multicolor (spr0-5 on)
    sta VIC_SPRY_EXP                ; VIC-II: Sprite Y-expand (spr0-5 on)
    lda #VIC_CTRL_ROLL
    sta VIC_CTRL1                   ; VIC-II: Y-scroll/display mode
    ldx #$FF
    stx CIA1_DDRA                   ; CIA1: DDRA (port A direction)
    inx
    stx CIA1_DDRB                   ; CIA1: PortB dir
    stx CIA1_PRA                    ; CIA1: PRA (port A data)
    lda #$00
    sta MAIN_STATE
@loop_title_sprite_0:
    jsr WAIT_START
    lda MAIN_STATE
    bne @loop_title_sprite_0
@loop_title_sprite_1:
    jsr WAIT_START
    lda MAIN_STATE
    and #$04
    beq @loop_title_sprite_2
    bit SUB_STATE
    bpl @loop_title_sprite_3
@loop_title_sprite_2:
    dec TITLE_DELAY_LO
    bne @loop_title_sprite_2
    dec TITLE_DELAY_MID
    bne @loop_title_sprite_1
    dec TITLE_DELAY_HI
    bne @loop_title_sprite_1
@loop_title_sprite_3:
    jsr WAIT_START
    lda MAIN_STATE
    beq @title_sprite_5
@loop_title_sprite_4:
    dex
    bne @loop_title_sprite_4
    beq @loop_title_sprite_3
@title_sprite_5:
    lda #$7F
    sta CIA1_ICR                    ; CIA1: ICR (interrupt control)
    lda #$00
    sta VIC_SPR_MC                  ; VIC-II: Sprite multicolor (off)
    sta VIC_SPREN                   ; VIC-II: Sprite enable (off)
    sta VIC_SPRY_EXP                ; VIC-II: Sprite Y-expand (off)
@loop_title_raster_sync:
    lda VIC_RASTER                  ; VIC-II: Raster (poll/stall)
    cmp #RASTER_TITLE_END
    bne @loop_title_raster_sync
    lda #$0B

; STATE-1 CODE (no overlap): $826B-$8270 is the title->intro handoff
; ($D011 = $0B: DEN + 3-line Y-scroll, RST8 clear, then `jmp @intro_begin`). The state-2
; player-physics table lives at $8271-$8280 (see @player_physics_10: `lda $826B,x`
; / `lda $826C,x`); the index is x = 2*SPAWN_Y_OFFSET[spawn] >= 6 (every
; SPAWN_Y_OFFSET byte is >= $03), so the table reads start at $8271/$8272 and
; never touch $826B-$8270 — code and table sit at disjoint addresses.
; TITLE_WAIT_START is the read base ($826B); the second base ($826C, the sta
; operand) is referenced as TITLE_WAIT_START+1 — no separate label needed.
TITLE_WAIT_START:
    sta VIC_CTRL1                   ; VIC-II: Y-scroll/display mode
    jmp @intro_begin           ; state-1 code: skip the physics table below

; $8271-$8280: not executed in the state-1 title flow (skipped by the jmp
; above); the state-2 player-physics table (velocity/position pairs read via
; lda $826B,x / lda $826C,x). DATA, not code.
    .byte   $46,$A1,$6A,$A1,$9A,$A1,$FE,$A1
    .byte   $FE,$A1,$52,$A2,$52,$A2,$02,$A3

; ============================================================
; INTRO — Intro animation & first-frame setup  ($8281-$84B3)
; Runs after the title wait. Transitions from the title screen
; to live gameplay:
;   1. cli; clear the VIC colors + control registers; point
;      MAIN_FRAME_POST_ROLL; switch VIC to bank 1 ($DD00 low
;      bits = 10) and 40-column multicolor char mode ($D016=$18).
;   2. Fill the game color RAM ($D800-$DBFF: light green $0B,
;      with $DB48-$DBFF orange $08).
;   3. Fill the level buffer with $40 ($B0/$B1 pointer): $4000-$7FFF
;      (16 KB: the 4 river-screen buffers at $4000/$4400/$4800/
;      $4C00 + the $5000-$7FFF sprite-DMA area), then load the
;      first level's sprite-animation params ($B7/$C0/$C1/$C2)
;      and run the intro sprite animation (@loop_intro_sprite_anim)
;      until $B7 reaches $50.
;   4. @intro_wait: walk the level object list ($B4/$B5 pointer)
;      building the live object set.
;   5. @intro_transition: load the transition graphics (ROM
;      $AABB/$ABBB/$ACBB -> $5500/$5600/$5700; $AC7B -> $0500).
;   6. @loop_intro_to_game: point the IRQ vector (CINV $0314/$0315 ->
;      $8864 post-roll) and NMI vector (NMINV $0318/$0319 ->
;      $898F restart handler); set the raster compare; enable the
;      VIC IRQ; seed the 8 sprite shape-pointer slots in each of
;      the 4 river screens ($43F8/$47F8/$4BF8/$4FF8) with $40.
;   7. FRAME_STATE_DISPATCH_2 / @loop_frame_setup: init the frame
;      counter ($0700=$0F), zone counter ($3D), score digit
;      position; run the first RIVER_SCROLL_STEP; zero the 8
;      sprite X/Y registers; call INPUT_UTIL + LEVEL_INIT; set
;      the player speed ($69) and river position ($04) for the
;      first frame.
; Falls through to INPUT_POLL ($84B4), the first live frame.
; ============================================================
@intro_begin:
    cli
    lda #$00
    sta VIC_BORDER_COL              ; VIC-II: Border color
    sta VIC_BG_COL0                 ; VIC-II: Background color 0
    sta VIC_CTRL1                   ; VIC-II: Y-scroll/display mode
    sta VIC_IRQ_EN                  ; VIC-II: IRQ mask
    lda #$4C
    sta MAIN_FRAME_POST_ROLL
    lda CIA2_DDRA                   ; CIA2: DDRA (port A direction)
    ora #$03
    sta CIA2_DDRA                   ; CIA2: DDRA (port A direction)
    lda CIA2_PRA                    ; CIA2: PRA (port A data)
    and #$FC
    ora #$02
    sta CIA2_PRA                    ; CIA2: PRA (port A data)
    lda #$18
    sta VIC_CTRL2                   ; VIC-II: Horiz scroll+MC
    lda #$0B
    ldy #$00
@loop_intro_sprite_setup:
    sta COLRAM_BASE,y
    sta COLRAM_BASE+$0100,y
    sta COLRAM_BASE+$0200,y
    cpy #$48
    bcc @intro_level_setup
    lda #$08
@intro_level_setup:
    sta COLRAM_BASE+$0300,y
    lda #$0B
    dey
    bne @loop_intro_sprite_setup
    lda #$40
    sta ZP_INTRO_FILL_HI
    lda #$00
    sta ZP_INTRO_FILL_LO
    tay
@loop_intro_countdown:
    sta ($B0),y
    iny
    bne @loop_intro_countdown
    inc ZP_INTRO_FILL_HI
    ldx ZP_INTRO_FILL_HI
    cpx #$80
    bcc @loop_intro_countdown
    ldy #$07
    lda #$40
@loop_intro_countdown_2:
    sta $7FF8,y                     ; $7FF9-$7FFF shape-pointer slots = $40, $7FF8 = $DA (see SPRITE SHAPE POINTERS note at @loop_intro_alt_6)
    dey
    bne @loop_intro_countdown_2
    lda #$DA
    sta $7FF8
    lda #$00
    sta ZP_GEN_PTR_LO
    lda #$40
    sta ZP_SCATTER_DEST_HI
    lda #$78
    sta ZP_OBJECT_X_MIN
@loop_intro_sprite_anim:
    lda #$15
    sta ZP_INTRO_SPRITE_CTR
    lda ZP_OBJECT_X_MIN
    sta ZP_RIVER_WIDTH
    lda ZP_SCATTER_DEST_HI
    sta ZP_GEN_PTR_HI
    ldy #$00
@loop_intro_sprite_anim_2:
    ldx #$28
    lda ZP_RIVER_WIDTH
    clc
@loop_intro_sprite_anim_3:
    sta ($B4),y
    adc #$01
    iny
    bne @intro_level_data
    inc ZP_GEN_PTR_HI
@intro_level_data:
    dex
    bne @loop_intro_sprite_anim_3
    lda ZP_RIVER_WIDTH
    adc #$28
    cmp #$79
    bcc @intro_level_data_2
    lda #$00
@intro_level_data_2:
    sta ZP_RIVER_WIDTH
    dec ZP_INTRO_SPRITE_CTR
    bne @loop_intro_sprite_anim_2
    lda ZP_SCATTER_DEST_HI
    clc
    adc #$04
    cmp #$50
    beq @intro_wait
    sta ZP_SCATTER_DEST_HI
    lda ZP_OBJECT_X_MIN
    sec
    sbc #$28
    sta ZP_OBJECT_X_MIN
    jmp @loop_intro_sprite_anim

@intro_wait:
    lda #<ENEMY_BRIDGE_DATA
    sta ZP_GEN_PTR_LO
    lda #>ENEMY_BRIDGE_DATA
    sta ZP_GEN_PTR_HI
@loop_intro_wait_2:
    ldy #$00
    lda ($B4),y
    cmp #$FF
    beq @intro_transition
    sta ZP_SCATTER_DEST_LO
    iny
    lda ($B4),y
    sta ZP_SCATTER_DEST_HI
    iny
    lda ($B4),y
    tax
    lda ZP_GEN_PTR_LO
    clc
    adc #$03
    sta ZP_GEN_PTR_LO
    bcc @intro_end_check
    inc ZP_GEN_PTR_HI
@intro_end_check:
    ldy #$00
@loop_intro_end_check_2:
    lda ($B4),y
    sta ($B6),y
    iny
    dex
    bne @loop_intro_end_check_2
    tya
    clc
    adc ZP_GEN_PTR_LO
    sta ZP_GEN_PTR_LO
    bcc @loop_intro_wait_2
    inc ZP_GEN_PTR_HI
    bne @loop_intro_wait_2
@intro_transition:
    ldy #$00
@loop_intro_transition_2:
    lda GAME_TILES_00,y
    sta $5500,y
    lda GAME_TILES_20,y
    sta $5600,y
    lda GAME_TILES_40,y
    sta $5700,y
    iny
    bne @loop_intro_transition_2
    ldy #$77
@loop_intro_to_game:
    lda RIVER_PATTERN_INIT,y
    sta RIVER_PATTERN_BASE,y
    dey
    bpl @loop_intro_to_game
    lda #<NMI_RESTART_ENTRY
    sta NMINV_LO                    ; NMINV lo: NMI -> $898F restart handler
    lda #>NMI_RESTART_ENTRY
    sta NMINV_HI                    ; NMINV hi
    lda #$FC
    sta VIC_RASTER                  ; VIC-II: Raster (poll/stall)
    lda #<MAIN_FRAME_POST_ROLL
    sta CINV_LO                     ; CINV lo: IRQ -> $8864 (MAIN_FRAME_POST_ROLL)
    lda #>MAIN_FRAME_POST_ROLL      ; = $88, CINV hi byte
    sta CINV_HI
    lda #$01
    sta VIC_IRQ_EN                  ; VIC-II: IRQ mask
    ldy #$0F
@loop_intro_alt:
    sty INTRO_CHECKSUM
    jsr INTRO_COL_CHECKSUM
    cmp INTRO_COLUMN_PATTERN,y
    beq @intro_alt_2
    bne @intro_alt_3
@intro_alt_2:
    dey
    bpl @loop_intro_alt
    bmi @intro_alt_5
@intro_alt_3:
    ldy #$20
    lda #$00
@loop_intro_alt_4:
    sta LEVEL_SELECT_BCD,y
    dey
    bpl @loop_intro_alt_4
@intro_alt_5:
    lda #$FF
    sta VIC_SPR_MC                  ; VIC-II: Sprite multicolor (ALL 8 on, gameplay)
    sta VIC_SPREN                   ; VIC-II: Sprite enable (ALL 8 on)
    lda #$0C
    sta ZP_SPAWN_COUNT
    lda #$40
    ldy #$07
; SPRITE SHAPE POINTERS = last 8 bytes of each screen buffer (NOT $D100-$D10F).
; 4 one-KB river screens at $4000/$4400/$4800/$4C00; all 8 slots of each are
; set here, then re-pointed per frame: slot 0 by @main_frame_sprite_y ($88F2),
; object slots 6/7 by OBJECT_SPRITE_POS ($9849). Pointer P is a 64-byte block
; number: VIC-II fetches the shape from (video_bank_base + P*64). $40 = empty.
@loop_intro_alt_6:
    sta $43F8,y
    sta $47F8,y
    sta $4BF8,y
    sta $4FF8,y
    dey
    bpl @loop_intro_alt_6
    ldx #$C0
    stx SCORE_ANIM_CELL
    inx
    stx SCORE_DIGIT_CELL
    ldy #$02
FRAME_STATE_DISPATCH_2:
    lda #$0F
    sta FRAME_COUNTER               ; Frame counter
    lda #$01
    sta ZP_ENEMY_X_PHASE
    lda #$00
    sta ZP_SCREEN_BASE_LATCH        ; Screen base latch ($D018)
    sta ZP_SCROLL_PHASE             ; VIC ctrl latch ($D011, Y-scroll phase)
    sta ZP_ZONE_COUNTER             ; Zone counter (0-31)
    tya
    pha
    jsr RIVER_SCROLL_STEP
    pla
    tay
    lda #$00
@loop_frame_setup:
    sta ZP_00,y
    iny
    cpy #$90
    bcc @loop_frame_setup
    jsr RESPAWN_CLR_RAM
    lda #$10
    sta VIC_CTRL1                   ; VIC-II: Y-scroll/display mode
    ldy #$10
    lda #$00
@loop_frame_setup_2:
    sta VIC_BASE,y                  ; VIC-II: reg block zero (base $D000, y-indexed)
    dey
    bpl @loop_frame_setup_2
    ldx #$28
    jsr INPUT_UTIL_ENTRY
    jsr LEVEL_INIT_ENTRY
    ldy ZP_FRAME_INIT_LATCH
    bne @frame_zone_init
    inc ZP_FRAME_INIT_LATCH
    lda #$01
    sta ZP_GO_COUNTDOWN
    ldx #$FF
    stx ZP_LEVEL_TIMER              ; Level timer
    bne @frame_zone_init_2
@frame_zone_init:
    bit ZP_GAME_ACTIVE_FLAG         ; Game active flag
    bmi @frame_zone_init_2
    jsr SCORE_UPDATE
    lda ZP_SCORE_DIGIT_IDX          ; Score digit idx
    clc
    adc #$C0
    sta SCORE_ANIM_CELL
@frame_zone_init_2:
    ldx #$FF
    stx ZP_FRAME_FLAG
    lda ZP_GAME_MODE
    clc
    adc #MODE_DISPLAY_BASE
    sta MODE_DISPLAY_CELL
@loop_frame_raster_mid:
    lda ZP_FRAME_FLAG
    bmi @loop_frame_raster_mid
FRAME_RASTER_MID_2:
    lda FRAME_COUNTER               ; Frame counter
    beq @loop_frame_raster_low
    cmp #$0F
    bne @frame_raster_check
    lda #SPEED_FAST
    sta ZP_PLAYER_SPEED
    bne @frame_raster_check_3
@frame_raster_check:
    cmp #$01
    bne @frame_raster_check_3
    ldx #SPEED_MID
    bit ZP_GAME_ACTIVE_FLAG         ; Game active flag
    bmi @frame_raster_check_2
    ldx #SPEED_FAST
@frame_raster_check_2:
    stx ZP_PLAYER_SPEED
@frame_raster_check_3:
    dec FRAME_COUNTER               ; Frame counter
@loop_frame_raster_low:
    lda VIC_RASTER                  ; VIC-II: Raster (poll/stall)
    bmi @loop_frame_raster_low
    lda ZP_SCROLL_PHASE             ; VIC ctrl latch ($D011, Y-scroll phase)
    ora #$10
    sta VIC_CTRL1                   ; VIC-II: Y-scroll/display mode
    lda #$05
    sta ZP_SCROLL_STEP
    lda #$37
    clc
    adc ZP_ZONE_COUNTER             ; Zone counter (0-31)
    sta VIC_RASTER                  ; VIC-II: Raster (poll/stall)
    sta ZP_RIVER_POS                ; River pos (scanline zone)
    ldx ZP_ENEMY_X_PHASE
    lda ZP_SCREEN_BASE_LATCH        ; Screen base latch ($D018)
    ora MAIN_FRAME_SCROLL_TABLE,x
    sta VIC_SCRBASE                 ; VIC-II: Screen+Char base
    dex
    bne INPUT_POLL_JOY
    ldx #$05
