; ============================================================
; INPUT_UTIL_4 — 2-player handoff (P1 <-> P2)
; In 2-player modes only ($09 odd = even on-screen numbers 2/4/6/8),
; flip the active player ($87: Port A <-> B, score column, plane
; color) and swap the $70,x <-> $7B,x arrays. No-op in 1-player modes.
; It has two call sites in the game-over / round-transition machine:
;   $85B8 (@state_mach_explosion_2) -- guarded by "lda $85; beq";
;         $85 is 0 on every reachable path (the mode reset at $86CA
;         writes 0, and the only running INPUT_UTIL_4 -- the $85DC
;         handoff -- swaps $7A<->$85 and runs only on the $7A == 0
;         path), so the beq always skips that jsr.
;   $85DC (@state_mach_transition)  -- the live handoff, reached when
;         $7A == 0 AND the mode is 2P ($09 odd) AND $87 != 0.
; Net: the player flips exactly once, at the round boundary. Player 1
; (Port A) always starts a mode (reset at @main_frame_raster_vbi_2, $86B0).
; ============================================================
INPUT_UTIL_4:                       ; 2P only ($09 odd): flip $87, then swap $70,x <-> $7B,x
    lda ZP_GAME_MODE
    and #$01
    beq @input_util_6
    eor ZP_ACTIVE_PLAYER            ; Active player (0=Port A, 1=Port B)
    sta ZP_ACTIVE_PLAYER            ; Active player (0=Port A, 1=Port B)
    ldx #$0A
@loop_input_util_5:                 ; swap 11 bytes of the $70/x and $7B/x arrays
    lda ZP_PHASE_COUNTER,x
    pha
    lda ZP_LEVEL_PHASE_ALT,x
    sta ZP_PHASE_COUNTER,x
    pla
    sta ZP_LEVEL_PHASE_ALT,x
    dex
    bpl @loop_input_util_5
@input_util_6:                 ; rts
    rts

; ============================================================
; JOYSTICK_READ ($919B-$91BB) — read the active player's joystick from
; CIA1. Port selection follows the active player $87: player 0 sets
; DDRB=0 and reads PRB ($DC01, game port 1), falling through to the
; PRA read if PRB == $00; player 1 sets DDRA=0 and reads PRA
; ($DC00, game port 2). The direction (bits 0-3, JOY_DIR_MASK)
; is stored to $18 and the fire button (bit 4, JOY_FIRE) to $19.
; ============================================================
JOYSTICK_READ:                      ; player 0: set DDRB=0, read game port 1 (PRB)
    lda ZP_ACTIVE_PLAYER            ; Active player (0=Port A, 1=Port B)
    bne @joystick_read_2
    lda #$00
    sta CIA1_DDRB                   ; CIA1: PortB dir
    lda CIA1_PRB                    ; CIA1: PRB (game port 1 data, joy)
    bne @joystick_read_3
@joystick_read_2:              ; player 1: set DDRA=0, read CIA1_PRA
    lda #$00
    sta CIA1_DDRA                   ; CIA1: DDRA (port A direction)
    lda CIA1_PRA                    ; CIA1: PRA (port A data)
@joystick_read_3:              ; dir -> $18 (bits 0-3), fire -> $19 (bit 4); rts
    pha
    and #JOY_DIR_MASK
    sta ZP_JOY_DIR
    pla
    and #JOY_FIRE
    sta ZP_JOY_FIRE_LATCH
    rts

; ============================================================
; WAIT_START ($91BC-$921A) — title-screen / restart input handler.
; If MAIN_STATE is non-zero, it latches the port and sets
; MAIN_STATE to $02/$00 (a one-shot). If MAIN_STATE is 0, @input_util_7
; returns unless PRB is $FF and then non-$FF on re-read (a press edge
; after release), then scans PRB bits 3-6 (& $78):
;   - any of bits 3-6 clear (pressed) -> SUB_STATE = (PRB & $78) << 3,
;     MAIN_STATE = $04 (option select)
;   - PRB & $78 == $78 (none pressed) -> @input_util_9: mode select --
;     PRA=$7F puts bit 7 (1350 status) to input; PRB bit 7 set ->
;     MAIN_STATE = $00, clear -> $08.
; This is the "PRESS F1 FOR OPTION SCREEN / THEN PRESS F3 TO SELECT
; OPTION" title flow.
; ============================================================
WAIT_START:                         ; MAIN_STATE!=0: latch port, set MAIN_STATE=$02/$00; else -> @input_util_7
    lda MAIN_STATE
    beq @input_util_7
    ldx #$FF
    stx CIA1_DDRA                   ; CIA1: DDRA (port A direction)
    inx
    stx CIA1_PRA                    ; CIA1: PRA (port A data)
    ldx CIA1_PRB                    ; CIA1: PRB (game port 1 data, joy)
    ldy #$02
    inx
    bne @wait_start_2
    ldy #$00
@wait_start_2:                 ; store the latched state to MAIN_STATE
    sty MAIN_STATE
@wait_start_3:                       ; rts
    rts

@input_util_7:                       ; return unless PRB $FF -> non-$FF (press edge after release); then read held direction
    sta CIA1_DDRA                   ; CIA1: DDRA (port A direction)
    ldx CIA1_PRB                    ; CIA1: PRB (game port 1 data, joy)
    inx
    bne @wait_start_3
    dex
    stx CIA1_DDRA                   ; CIA1: DDRA (port A direction)
    inx
    stx CIA1_PRA                    ; CIA1: PRA (port A data)
    ldx CIA1_PRB                    ; CIA1: PRB (game port 1 data, joy)
    inx
    beq @wait_start_3
    lda #$FE
    sta CIA1_PRA                    ; CIA1: PRA (port A data)
    lda CIA1_PRB                    ; CIA1: PRB (game port 1 data, joy)
    and #$78
    cmp #$78
    beq @input_util_9
    asl a
    asl a
    asl a
    sta SUB_STATE
    ldx #$04
@input_util_8:                       ; store the selected state to MAIN_STATE; rts
    stx MAIN_STATE
    rts

@input_util_9:                       ; mode select: PRB bit 7 (1350) set -> MAIN_STATE = $00, clear -> $08
    ldx #$00
    lda #$7F
    sta CIA1_PRA                    ; CIA1: PRA (port A data)
    lda CIA1_PRB                    ; CIA1: PRB (game port 1 data, joy)
    and #$80
    bne @input_util_8
    ldx #$08
    bne @input_util_8

; ============================================================
; RIVER_SCROLL_STEP ($921B-$924F) — vertical screen-row scroll. Copies the
; 120-byte pre-computed river pattern from $0500 into the screen RAM and
; (on the $7F70 path) zeroes the exposed $7F48 row, then calls
; SCREEN_ROW_FILL. Target-row routing by frame counter $0700 and phase
; $08 (ZP_SCROLL_PHASE): ($0700==0 && $08<4) or ($0700!=0 && $08==0)
; -> copy to $7F70
; (and zero the $7F48 row); otherwise -> copy to $7F48. This is the
; two-position vertical bounce ($7F70 vs $7F48 are one 40-col row apart)
; that keeps the river scrolling.
; ============================================================
RIVER_SCROLL_STEP:                  ; load $08 phase + $700 frame; route _3 (copy $7F70) or _5 (copy $7F48)
    ldy #$77
    lda ZP_SCROLL_PHASE             ; VIC ctrl latch ($D011, Y-scroll phase)
    ldx FRAME_COUNTER               ; Frame counter
    bne @river_scroll_step_2
    cmp #$04
    bcs @loop_river_scroll_step_5
    bcc @loop_river_scroll_step_3
@river_scroll_step_2:          ; frame!=0: $08>=1 -> _5
    cmp #$01
    bcs @loop_river_scroll_step_5
@loop_river_scroll_step_3:          ; copy $0500 -> $7F70 (120B); then zero $7F48 (40B)
    lda RIVER_PATTERN_BASE,y
    sta RIVER_PATTERN_ROW_B,y
    dey
    bpl @loop_river_scroll_step_3
    ldy #$27
    lda #$00
@loop_river_scroll_step_4:          ; zero the $7F48 row (40B); -> _6
    sta RIVER_PATTERN_ROW_A,y
    dey
    bpl @loop_river_scroll_step_4
    bmi @river_scroll_step_6
@loop_river_scroll_step_5:          ; copy $0500 -> $7F48 (120B); -> _6
    lda RIVER_PATTERN_BASE,y
    sta RIVER_PATTERN_ROW_A,y
    dey
    bpl @loop_river_scroll_step_5
@river_scroll_step_6:          ; jsr SCREEN_ROW_FILL; rts
    jsr SCREEN_ROW_FILL
    rts

; ============================================================
; SPAWN_SETUP ($9250-$92A3) — new-object / level-phase setup, reached from
; the spawn path. Stores the incoming audio frequency ($89/$8A), sets
; $6E, then decides the level-config rotation from $6D/$3C/$32:
;   - ($6D >= $0B or $6D == 1) with $3C != 0 and $32.7 set ->
;     OBJECT_ROTATE (advance the config); ($6D >= $0B or $6D == 1) with
;     $3C == 0 and $32.7 clear -> de-rotate (restore $76-$79 from the
;     $BC-$BF stash, $70 wrapping $4F -> PHASE_PERIOD).
; Then @spawn_init_obj resets the level timer ($86 = ROUND_TIMER_SPAWN = $FE),
; clears $38/$66 and parks sprite 1 (Y=0).
; RESET_OBJECT ($929D) sets $17 = $FF (entering with A=X=$FF), so at
; SPAWN_INIT_OBJ_2 it lands $86 = $38 = $FF (vs SPAWN_SETUP's $86 = $FE,
; $38 = 0).
; ============================================================
SPAWN_SETUP:                        ; store audio freq ($89/$8A), $6E=$D6; route level-rotate by $6D/$3C/$32
    sty ZP_AUDIO_FREQ_LO            ; Audio freq lo (ROR)
    sta ZP_AUDIO_FREQ_HI
    lda #$D6
    sta ZP_FUEL_GAUGE_BASE_X
    ldx ZP_WIDTH_PHASE
    cpx #$0B
    bcs @spawn_setup_2
    dex
    bne @spawn_init_obj
@spawn_setup_2:                ; $3C==0 -> _3; $3C!=0 & $32.7 -> LEVEL_CONFIG_ROTATE; $3C!=0 & $32.7 clear -> @spawn_init_obj
    lda ZP_RIVER_ROTATE
    beq @spawn_setup_3
    bit ZP_ROTATE_STATE_FLAG
    bpl @spawn_init_obj
    jsr LEVEL_CONFIG_ROTATE
    bne @spawn_init_obj
@spawn_setup_3:                ; $32.7 clear: de-rotate — restore $76-$79 from $BC-$BF, $70-- (wrap $4F)
    bit ZP_ROTATE_STATE_FLAG
    bmi @spawn_init_obj
    ldx ZP_PHASE_COUNTER
    dex
    cpx #$4E
    bne @spawn_setup_4
    ldx #PHASE_PERIOD
@spawn_setup_4:                ; store $70 + restored $76-$79
    stx ZP_PHASE_COUNTER
    lda ZP_OLD_RIVER_WIDTH
    sta ZP_LIVE_RIVER_WIDTH
    lda ZP_OLD_RIVER_X
    sta ZP_LIVE_RIVER_X
    lda ZP_OLD_BANK_CLASS
    sta ZP_LIVE_BANK_CLASS
    lda ZP_OLD_FUEL_RAW
    sta ZP_LIVE_FUEL_RAW
@spawn_init_obj:               ; level timer $86 = $FE; $38 = 0
    lda #ROUND_TIMER_SPAWN
    ldx #$00
SPAWN_INIT_OBJ_2:                   ; $66 = 0, sprite 1 Y = 0; rts
    sta ZP_LEVEL_TIMER              ; Level timer
    stx ZP_GO_COUNTDOWN
    ldx #$00
    stx ZP_ROCKET_STATE
    stx VIC_SPR1_Y                  ; VIC-II: Sprite 1 Y
    rts

RESET_OBJECT:                       ; $17 = $FF; -> SPAWN_INIT_OBJ_2
    lda #$FF
    sta ZP_FRAME_FLAG
    tax
    bne SPAWN_INIT_OBJ_2
