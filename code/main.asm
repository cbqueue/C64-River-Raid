; ============================================================
; COLD BOOT / HARDWARE INIT / MAIN ENTRY POINT
; Prepares the machine for the title screen and starts the frame clock:
;
;   1. Silence the VIC-II (control + IRQ mask) and both CIAs.
;   2. Configure the CIA ports and the 6510 ROM/RAM switch so the
;      cartridge ROM ($8000-$BFFF) and RAM are visible.
;   3. Zero the VIC-II register block $D001-$D02E.
;   4. Load the raster compare, wait for a raster wrap, then run a
;      calibrated ~0.3 sec spin delay (nested X/Y loops).
;   5. PAL/NTSC detect: sample a VIC-II status bit; the result picks
;      one of two CIA1 Timer A periods (0x4025 or 0x4295) so the frame
;      tick is 60 Hz on either standard, and stores the choice in
;      $0701 (0 = PAL / 0x4025, 1 = NTSC / 0x4295).
;   6. Enable the SID voices and start CIA1 Timer A as the ~60 Hz
;      frame clock that drives the IRQ game loop.
;
; The period is latched once here (Timer A auto-reloads);
; $0701 is read later for PAL/NTSC-dependent timing.
; Falls through to INIT_GAME ($80A0).
; ============================================================
MAIN_ENTRY_POINT:                   ; $8009: main entry point
    lda #$00
    sta VIC_CTRL2                   ; VIC-II: control (bit4 MC char mode, bits2-0 X-scroll)
    sta VIC_IRQ_EN                  ; VIC-II: IRQ enable mask
    lda #$7F
    sta CIA1_ICR                    ; CIA1: ICR (interrupt control)
    sta CIA2_ICR                    ; CIA2: ICR (interrupt control)
    sta CIA1_PRA                    ; CIA1: PRA (port A data)
    lda #$08
    sta CIA1_CRA                    ; CIA1: CRA (Timer A control)
    sta CIA2_CRA
    sta CIA1_CRB
    sta CIA2_CRB
    ldx #$00
    stx CIA1_DDRB                   ; CIA1: PortB dir
    stx CIA2_DDRB
    lda #$07
    sta CIA2_PRA                    ; CIA2: PRA (port A data)
    lda #CIA2_DDRA_COLD
    sta CIA2_DDRA                   ; CIA2: DDRA (port A dir; $3F sets VIC bank bits 0-1 to outputs)
    lda #$37
    sta ZP_01
    lda #$2F
    sta ZP_00
    ldy #SPR_REG_COUNT
    lda #$00
@loop_zero_sprites:
    sta VIC_BASE,y                  ; VIC-II: reg block zero (base $D000, y-indexed)
    dey
    bne @loop_zero_sprites
    lda #VIC_CTRL_INIT
    sta VIC_CTRL1                   ; VIC-II: Y-scroll/display mode
    lda #$36
    sta VIC_RASTER                  ; VIC-II: Raster (poll/stall)
    lda #$00
    sta TIMER_PERIOD_SELECT         ; Timer period sel
@loop_wait_raster_wrap:
    lda VIC_RASTER                  ; VIC-II: Raster (poll/stall)
    bne @loop_wait_raster_wrap
    ldy #$00
@loop_spin_delay:
    dex
    bne @loop_spin_delay
    dey
    bne @loop_spin_delay
    lda VIC_IRQ_STAT                ; VIC-II: IRQ latch (write-1-to-clear)
    sta VIC_IRQ_STAT                ; VIC-II: IRQ latch (write-1-to-clear)
    and #$01
    beq @init_timer_period
    ldx #TIMER_A_PERIOD_SLOW_LO
    ldy #TIMER_A_PERIOD_SLOW_HI
    bne @init_cia1_timer_a
@init_timer_period:
    ldx #TIMER_A_PERIOD_FAST_LO
    ldy #TIMER_A_PERIOD_FAST_HI
    inc TIMER_PERIOD_SELECT         ; Timer period sel
@init_cia1_timer_a:
    stx CIA1_TA_LO                  ; CIA1: Timer A lo
    sty CIA1_TA_HI                  ; CIA1: Timer A hi
    lda #SID_MASTER_CTRL
    sta SID_MASTER                  ; SID: master volume
    lda #CIA1_TIMA_CTRL_IRQ
    sta CIA1_ICR                    ; CIA1: ICR (interrupt control)
    lda CIA1_CRA                    ; CIA1: CRA (Timer A control)
    and #$80
    ora #CIA1_CRA_LOAD_START
    sta CIA1_CRA                    ; CIA1: CRA (Timer A control)
    lda #CIA1_ICR_DISABLE_ALL
    sta CIA1_ICR                    ; CIA1: ICR (interrupt control)

; ============================================================
; INIT_GAME — Full re-init / title setup  ($80A0-$8198)
; Runs at cold boot (falls through from COLD BOOT) and on
; restart (jmp from @restart_handler_check $8997). Builds the
; title display from scratch:
;   1. Silence the VIC-II (IRQ mask, control, sprite enable) and
;      zero ZP flags $0702/$0703.
;   2. Clear the SID voices ($D400-$D417).
;   3. Video: 40-column mode ($D016), screen base $0C00 + charset
;      base $0800 ($D018=$32), VIC bank 0 ($DD00 low bits = 11).
;   4. Save the VIC-II register block ($D000-$D0FF -> $0A00-$0AFF
;      and $D100-$D1FF -> $0B00-$0BFF, 256 bytes each); at cold
;      boot these read mostly zero (a few init values at $16/$18).
;   5. Load the TITLE CHARSET (ROM $ACF4-$AEFB, 520 B) -> $0800-
;      $0A07 (char codes 0-64, the magenta "RIVER RAID" logo).
;   6. BG color = black; fill color RAM $D800-$DBFF with white.
;   7. Load the title screen data (ROM $AEFC- -> screen RAM
;      $0C00-$0FFF): 4 quarters of 256 reads; the 4th quarter is
;      only 235 B in ROM ($B1FC-$B2E6), so the final 21 B of that
;      read spill into TITLE_SPRITE_0 (see the SCREEN TILES note).
;   8. Zero $0FF8-$0FFF, then write the title sprite P table
;      ($0FF8=$81 $0FF9=$82 $0FFA=$80 $0FFB=$83 $0FFC=$84
;       $0FFD=$85; $0FFE/$0FFF stay 0).
;   9. Zero the sprite DMA RAM $2000-$21FF, then load the six
;      21-byte TITLE_SPRITE blocks (ROM $B2E7-$B364) -> $2000-$215F.
; NOTE: @loop_load_sprites is a misnomer — it loads the title
; CHARSET, not sprites. The six TITLE_SPRITE blocks loaded in step 9
; ARE the title-screen sprite shapes: the VIC sits in bank 0
; (video base $0000, step 3) and fetches sprite n's 21-byte shape
; from (video_base + P_n*64), where P_n is read from the last 8
; bytes of the $0C00 screen buffer ($0FF8-$0FFF, step 8). P_n =
; $80-$85 -> $2000-$2140, exactly these six blocks. The CPU never
; reads them; they are VIC-only sprite DMA. See the TITLE_SPRITE note.
; Ends with ldy #$00 / lda #$02 and falls through to LOOP_TITLE_SPRITES_INIT.
; ============================================================
INIT_GAME:
    lda #$00
    sta VIC_IRQ_EN                  ; VIC-II: IRQ mask
    sta VIC_CTRL1                   ; VIC-II: Y-scroll/display mode
    sta VIC_SPREN                   ; VIC-II: Sprite enable
    sta TITLE_DELAY_LO
    sta TITLE_DELAY_MID
    ldy #SID_VOICE_COUNT
@loop_sid_clear:
    sta SID_V1_FREQ_LO,y            ; SID: V1 freq lo
    dey
    bpl @loop_sid_clear
    lda #VIC_CTRL_40COL
    sta VIC_CTRL2                   ; VIC-II: Horiz scroll+MC
    lda #VIC_CHR_BASE_INIT
    sta VIC_SCRBASE                 ; VIC-II: Screen+Char base
    lda #$14
    sta TITLE_DELAY_HI
    lda #$03
    sta CIA2_DDRA                   ; CIA2: DDRA (port A direction)
    lda CIA2_PRA                    ; CIA2: PRA (port A data)
    and #$FC
    ora #$03
    sta CIA2_PRA                    ; CIA2: PRA (port A data)
    lda #$33
    sta ZP_01                       ; CHAREN off: $D000-$DFFF = char ROM, not VIC I/O
    ldy #$00
@loop_copy_std_charset:             ; copy char ROM $D000-$D1FF -> $0A00-$0BFF
    lda CHAR_ROM_BASE,y             ; char ROM $D000-$D0FF (codes 0-255)
    sta $0A00,y                     ; -> $0A00-$0AFF
    lda CHAR_ROM_BASE+$0100,y       ; char ROM $D100-$D1FF (codes 256-511)
    sta $0B00,y                     ; -> $0B00-$0BFF
    iny
    bne @loop_copy_std_charset
    lda #$37
    sta ZP_01                       ; CHAREN on again: VIC I/O back at $D000-$DFFF
@loop_load_sprites:                 ; (misnomer: loads the TITLE CHARSET)
    lda TITLE_CHARSET_00,y          ; ROM $ACF4,y -> $0800,y  (codes 0-31)
    sta $0800,y
    lda TITLE_CHARSET_32,y          ; ROM $ADF4,y -> $0900,y  (codes 32-63)
    sta $0900,y
    cpy #$08                        ; first 8 bytes only: ROM $AEF4,y -> $0A00,y
    bcs @load_sprites_2        ; (code 64, the last charset cell)
    lda TITLE_CHARSET_64,y
    sta $0A00,y
@load_sprites_2:
    iny
    bne @loop_load_sprites          ; 256 iters: 520 B total -> $0800-$0A07
    lda #$00
    sta VIC_BORDER_COL              ; VIC-II: Border color
    sta VIC_BG_COL0                 ; VIC-II: Background color 0
    lda #$01
@loop_init_color_ram:
    sta COLRAM_BASE,y
    sta COLRAM_BASE+$0100,y
    sta COLRAM_BASE+$0200,y
    sta COLRAM_BASE+$0300,y
    iny
    bne @loop_init_color_ram
@loop_init_load_screen:
    lda TITLE_SCREEN_0C00,y
    sta $0C00,y
    lda TITLE_SCREEN_0D00,y
    sta $0D00,y
    lda TITLE_SCREEN_0E00,y
    sta $0E00,y
    lda TITLE_SCREEN_0F00,y
    sta $0F00,y
    iny
    bne @loop_init_load_screen
    ldy #$07
    lda #$00
@loop_zero_sprite_ram:
    sta TITLE_SPRITE_PTR_0,y
    dey
    bpl @loop_zero_sprite_ram
    ldx #$80
    stx TITLE_SPRITE_PTR_2          ; title sprite shape-pointer table = the last 8 bytes of the
    inx                             ; $0C00 screen buffer; the VIC-II reads these as the 8 sprite
    stx TITLE_SPRITE_PTR_0          ; shape pointers. $0FF8=$81 $0FF9=$82 $0FFA=$80 $0FFB=$83
    inx                             ; $0FFC=$84 $0FFD=$85 ($0FFE/$0FFF=0 -> empty shape). In bank 0
    stx TITLE_SPRITE_PTR_1          ; P=$80-$85 fetches shapes at $2000-$2140 = the six TITLE_SPRITE blocks.
    inx
    stx TITLE_SPRITE_PTR_3
    inx
    stx TITLE_SPRITE_PTR_4
    inx
    stx TITLE_SPRITE_PTR_5
    ldy #$00
    tya
@loop_zero_sprite_dma_ram:
    sta TITLE_SPRITE_SHAPE_0,y      ; sprite DMA RAM $2000-$20FF (sprites 0-7)
    sta TITLE_SPRITE_SHAPE_4,y      ; sprite DMA RAM $2100-$21FF (sprites 8-15)
    iny
    bne @loop_zero_sprite_dma_ram
    ldy #$14
@loop_init_load_screen2:
    lda TITLE_SPRITE_0,y
    sta TITLE_SPRITE_SHAPE_0,y
    lda TITLE_SPRITE_1,y
    sta TITLE_SPRITE_SHAPE_1,y
    lda TITLE_SPRITE_2,y
    sta TITLE_SPRITE_SHAPE_2,y
    lda TITLE_SPRITE_3,y
    sta TITLE_SPRITE_SHAPE_3,y
    lda TITLE_SPRITE_4,y
    sta TITLE_SPRITE_SHAPE_4,y
    lda TITLE_SPRITE_5,y
    sta TITLE_SPRITE_SHAPE_5,y
    dey
    bpl @loop_init_load_screen2
    ldy #$00
    lda #$02
