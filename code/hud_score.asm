; ============================================================
; SCORE_UPDATE ($92A4-$9380) — score BCD add + score/fuel screen write.
; Gated on the game-active flag ($37). The score is 6 BCD digits in
; $73/$74/$75 (100000s/1000s/1s). On a kill it BCD-adds
; SCORE_TABLE[$057D] (the last-hit enemy type) with carry through the
; three bytes; if the add overflows it clamps to SCORE_CAP, resets the
; digit index $7A, and latches $05A5 = $FF. When a "thousands" nibble
; rolls it animates a digit at $054D ($8D = $40).
; @score_update_screen then renders the 6-digit score to
; the active player's column ($051A for player 0, $0542 for player 1) and
; the 4-digit fuel ($71/$72) to $052E-$0531, blanking leading zeros.
; (Despite the name, @score_update_overflow is the NORMAL no-carry path; the
; carry path is the inline clamp.)
; ============================================================
SCORE_UPDATE:                       ; gated on $37: add score, else rts
    bit ZP_GAME_ACTIVE_FLAG         ; Game active flag
    bpl @score_update_add
    rts

@score_update_add:             ; BCD-add SCORE_TABLE[type] to $73/$74/$75; clamp to SCORE_CAP on overflow
    clc
    ldy LAST_HIT_TYPE               ; Last hit enemy type
    lda ZP_SCORE_BCD_H1000          ; Score BCD 1000s
    and #$F0
    sta ZP_RIVER_WIDTH
    lda SCORE_TABLE,y
    sed
    adc ZP_SCORE_BCD_H1             ; Score BCD 1s
    sta ZP_SCORE_BCD_H1             ; Score BCD 1s
    lda ZP_SCORE_BCD_H1000          ; Score BCD 1000s
    adc #$00
    sta ZP_SCORE_BCD_H1000          ; Score BCD 1000s
    lda ZP_SCORE_BCD_H100000        ; Score BCD 100000s
    adc #$00
    sta ZP_SCORE_BCD_H100000        ; Score BCD 100000s
    cld
    bcc @score_update_overflow
    lda #SCORE_CAP
    sta ZP_SCORE_BCD_H100000        ; Score BCD 100000s
    sta ZP_SCORE_BCD_H1000          ; Score BCD 1000s
    sta ZP_SCORE_BCD_H1             ; Score BCD 1s
    ldx #$00
    stx ZP_SCORE_DIGIT_IDX          ; Score digit idx
    dex
    stx LAST_HIT_LATCH
    rts

@score_update_overflow:        ; (normal no-carry) if the $74 high nibble rolled and $7A != $09: inc $7A, animate digit at $054D
    lda ZP_SCORE_BCD_H1000          ; Score BCD 1000s
    and #$F0
    cmp ZP_RIVER_WIDTH
    beq @score_update_screen
    ldy ZP_SCORE_DIGIT_IDX          ; Score digit idx
    cpy #$09
    beq @score_update_screen
    iny
    sty ZP_SCORE_DIGIT_IDX          ; Score digit idx
    tya
    clc
    adc #SCREEN_CODE_0
    sta SCORE_ANIM_CELL
    lda #$40
    sta ZP_AUDIO_SWEEP_3
@score_update_screen:          ; score column: $051A (P0) or $0542 (P1); then 6-digit render
    lda #<SCORE_COLUMN_P0
    sta ZP_GEN_PTR_LO
    lda #>SCORE_COLUMN_P0
    sta ZP_GEN_PTR_HI
    lda ZP_ACTIVE_PLAYER            ; Active player (0=Port A, 1=Port B)
    beq SCORE_UPDATE_SCREEN_3
SCORE_P1_COLUMN_BASE:               ; P1: score column -> $0542
    lda #<SCORE_COLUMN_P1
    sta ZP_GEN_PTR_LO
    lda #>SCORE_COLUMN_P1
    sta ZP_GEN_PTR_HI
SCORE_UPDATE_SCREEN_3:              ; init render loop: Y=0 X=0, $057D=0 (leading-zero flag)
    ldy #$00
    ldx #$00
    stx LAST_HIT_TYPE               ; Last hit enemy type
@loop_score_update_screen_4:        ; per BCD byte $73,x: high nibble (blank leading zeros)
    lda ZP_SCORE_BCD_H100000,x      ; Score BCD 100000s
    pha
    lsr a
    lsr a
    lsr a
    lsr a
    bne @score_update_screen_5
    bit LAST_HIT_TYPE               ; Last hit enemy type
    bpl @score_update_screen_6
@score_update_screen_5:        ; high nibble nonzero: +SCREEN_CODE_0
    clc
    adc #SCREEN_CODE_0
@score_update_screen_6:        ; store high nibble, latch flag; then low nibble
    sta ($B4),y
    sta LAST_HIT_TYPE               ; Last hit enemy type
    iny
    pla
    and #$0F
    bne @score_update_screen_7
    bit LAST_HIT_TYPE               ; Last hit enemy type
    bpl @score_update_screen_8
@score_update_screen_7:        ; low nibble nonzero: +SCREEN_CODE_0
    clc
    adc #SCREEN_CODE_0
@score_update_screen_8:        ; store low nibble; next byte (x<3)
    sta ($B4),y
    sta LAST_HIT_TYPE               ; Last hit enemy type
    iny
    inx
    cpx #$03
    bcc @loop_score_update_screen_4
    ldy #$00
    ldx #$00
    stx LAST_HIT_TYPE               ; Last hit enemy type
@loop_score_update_screen_9:        ; fuel per BCD byte $71,x: high nibble -> $052E,y
    lda ZP_FUEL_BCD_HI,x            ; Fuel BCD hi
    pha
    lsr a
    lsr a
    lsr a
    lsr a
    and #$0F
    bne @score_update_screen_10
    bit LAST_HIT_TYPE               ; Last hit enemy type
    bpl @score_update_screen_11
@score_update_screen_10:       ; fuel high nibble nonzero: +SCREEN_CODE_0
    clc
    adc #SCREEN_CODE_0
@score_update_screen_11:       ; store fuel high nibble, latch flag; then low
    sta FUEL_DIGIT_HI,y
    sta LAST_HIT_TYPE               ; Last hit enemy type
    pla
    and #$0F
    bne @score_update_screen_12
    bit LAST_HIT_TYPE               ; Last hit enemy type
    bpl @score_update_screen_13
@score_update_screen_12:       ; fuel low nibble nonzero: +SCREEN_CODE_0
    clc
    adc #SCREEN_CODE_0
@score_update_screen_13:       ; store fuel low nibble -> $052F,y; next byte (x<2)
    sta FUEL_DIGIT_LO,y
    sta LAST_HIT_TYPE               ; Last hit enemy type
    iny
    iny
    inx
    cpx #$02
    bcc @loop_score_update_screen_9
    lda #$00
    sta LAST_HIT_TYPE               ; Last hit enemy type
    rts

; ============================================================
; LEVEL_SELECT — Level indicator (1P)
;
; Renders the current level number to the screen. Called from the
; round/game-over state machine (STATE_MACH, $85C3) after a single-
; player round ends; skipped in 2P (the caller branches away when
; $09 is odd).
;
; Index: X = ($09 & $0E) << 1 selects a 3-byte row from the RAM
; table at $0600 (per game mode; $0600–$0620 is shared with the
; level-intro animation scratch). The 3 BCD bytes (6 nibbles) are
; rendered as 6 screen codes into $0542–$0547 — the Player-2 score
; column, repurposed for the level display in 1P — using the same
; SCREEN_CODE_0 digit mapping and leading-zero blanking as
; SCORE_UPDATE ($057D is the leading-zero latch, zeroed on entry and
; exit).
; ============================================================
LEVEL_SELECT:                       ; X = ($09 & $0E) << 1; Y=0; $057D=0 (leading-zero latch)
    lda ZP_GAME_MODE
    and #$0E
    asl a
    tax
    ldy #$00
    sty LAST_HIT_TYPE               ; Last hit enemy type
@loop_level_select_2:               ; per BCD byte $0600,x: high nibble (blank leading zeros)
    lda LEVEL_SELECT_BCD,x
    pha
    lsr a
    lsr a
    lsr a
    lsr a
    bne @level_select_3
    bit LAST_HIT_TYPE               ; Last hit enemy type
    bpl @level_select_4
@level_select_3:               ; high nibble nonzero: +SCREEN_CODE_0
    clc
    adc #SCREEN_CODE_0
@level_select_4:               ; store high nibble -> $0542,y, latch flag; then low
    sta SCORE_COLUMN_P1,y
    sta LAST_HIT_TYPE               ; Last hit enemy type
    iny
    pla
    and #$0F
    bne @level_select_5
    bit LAST_HIT_TYPE               ; Last hit enemy type
    bpl @level_select_6
@level_select_5:               ; low nibble nonzero: +SCREEN_CODE_0
    clc
    adc #SCREEN_CODE_0
@level_select_6:               ; store low nibble -> $0542,y; next byte (Y<6)
    sta SCORE_COLUMN_P1,y
    sta LAST_HIT_TYPE               ; Last hit enemy type
    inx
    iny
    cpy #$06
    bcc @loop_level_select_2
    lda #$00
    sta LAST_HIT_TYPE               ; Last hit enemy type
    rts
