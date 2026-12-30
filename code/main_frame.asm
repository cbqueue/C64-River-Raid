; ============================================================
; INPUT_POLL — Frame entry: joystick read & state dispatch
; $84B4-$85E8
;
; Purpose / when called: bridges the intro into the main loop.
; Entered from the frame-setup tail ($845B-$84B3, the "first live
; frame" after the intro / after a restart): the setup code finishes
; the VIC rebase ($D018 char base, $04 river pos) and does
; `ldx $03; ...; dex; bne JUMP_INPUT_POLL_JOY` — X on entry is $03-1 (or
; $05 if $03 was 1). It runs the per-frame updates, reads the
; joystick, then drives a state machine that hands off to @main_frame
; ($8675), @main_frame_dispatch ($869E), or the game-over/transition
; path (@gameover_anim / @loop_gameover_raster_sync / RESET_OBJECT).
;
; Control flow:
;  1. stx $05 — save the incoming X into the scroll-table index ($05).
;  2. jsr SPAWN_TRANSFER — spawn buffer -> live object arrays.
;  3. jsr AUDIO_DISPATCH — SID update (engine/explosion/fuel).
;  4. Read the game ports (active-low): DDRA=0 ($DC02, Port A to
;     inputs), read PRB ($DC01, game port 1), AND PRA ($DC00, game
;     port 2), mask JOY_MASK ($1F = 4 dir + fire). All bits high =
;     no button pressed.
;  5. Any button held -> clear $33 (frame phase) & $88 (game-over
;     counter). No button -> jsr WAIT_START (spin until fire
;     released), then clear $33/$88 too if MAIN_STATE&$04 is SET
;     (the beq skips the clear when it is clear).
;  6. If MAIN_STATE&$08 is set, clear $88.
;  7. @input_state_check — the $33 state machine:
;     - $33 == 0 -> @state_check_gameover (per-frame processing).
;     - $33 != 0 -> @frame_raster_top_2 countdown: $33>2 waits at the
;       raster top; $33==2 steps to 1 and waits; $33==1 ->
;       @state_check_gameover. The wait is @frame_raster_top (poll $D012
;       until bit 7 sets, raster >= $80), then FRAME_RASTER_MID_2 (frame-speed /
;       $0700 countdown).
;  8. @state_check_gameover: $88<0 (game-over anim) -> raster wait;
;     else jsr ENEMY_TIMER_GATE (per-frame enemy/sprite + collision),
;     then the $38 countdown (@loop_main_frame_level_init loads $25 at round
;     start): while $38>1 and ($17&$07)==0 it decrements $38; at
;     $38==1 it either sets game-active ($37|=$80) and jumps to
;     @main_frame_dispatch, or wraps $38 to $FF and reads the joystick.
;  9. @input_read_joy_2/3: re-read the active player's game port:
;     DDRA=0 (Port A to inputs), P0 reads PRB ($DC01, control port 1),
;     P1 reads PRA ($DC00, control port 2). Masked value == JOY_MASK
;     (no button) -> @state_mach_dispatch. Any button held -> if
;     $86==$31, zero $86/$05A5/$05A6, set $69=SPEED_INITIAL, dispatch.
; 10. @state_mach_dispatch — the $86 round-timer state machine:
;     - $86==0 -> @gameover_anim.
;     - $86 in $01-$31 -> @main_frame (timer held).
;     - $86==$32 -> reset sprite Ys / fuel-gauge X / score digit,
;       dec $86, @main_frame.
;     - $86>$32 -> dec $86, @main_frame.
;     - $86<0 -> explosion/transition: $FF exits without a dec;
;       $81-$FF dec and go straight to @main_frame. Only $86 == $80
;       decrements to $7F and reaches the $85 guard (always 0, so
;       the beq skips INPUT_UTIL_4 at $85B8); when $7A==0 it runs
;       OBJECT_LOGIC_ENTRY for $73 and $7E and, in 2P modes
;       ($09 odd), the live handoff (@state_mach_transition ->
;       INPUT_UTIL_4) before RESET_OBJECT starts the next round.
;
; ZP vars: $05 scroll-table idx, $33 frame phase, $38 round-start countdown
;   (init $25), $86 round timer, $88 game-over anim ctr, $17
;   raster/frame flag ($FF at frame setup), $37 game-active (bit7),
;   $69 speed, $7A score-digit idx, MAIN_STATE/SUB_STATE,
;   $05A5/$05A6 game-over anim state.
; HW side effects: CIA1 Port A read ($DC00-$DC02), VIC-II raster poll
;   ($D012), SID via AUDIO_DISPATCH.
;
; Note: `lda #$03 / sta $33 / jsr RIVER_SCROLL_STEP` ($84EF-$84F5) is
;   unreachable — the BNE/BEQ pair around the TAX above always diverts
;   (if $33==0 the BEQ is taken; if $33!=0 the BNE was taken).
; ============================================================
INPUT_POLL_JOY:                    ; frame entry: save X, spawn+audio, read joy, route
    stx ZP_SCROLL_TABLE_IDX
    jsr SPAWN_TRANSFER
    jsr AUDIO_DISPATCH
    lda #$00
    sta CIA1_DDRA                   ; CIA1: DDRA (port A direction)
    lda CIA1_PRB                    ; CIA1: PRB (game port 1 data, joy)
    and CIA1_PRA                    ; CIA1: PRA (port A data)
    and #JOY_MASK
    cmp #JOY_MASK
    bne @input_poll_joy_2
    jsr WAIT_START
    lda MAIN_STATE
    and #$04
    beq @input_poll_fire
@input_poll_joy_2:             ; clear $33 (frame phase) & $88 (game-over ctr)
    ldy #$00
    sty ZP_FRAME_PHASE
    sty ZP_GAMEOVER_COUNTER
@input_poll_fire:              ; if MAIN_STATE&$08 set, clear $88
    lda MAIN_STATE
    and #$08
    beq @input_state_check
    ldx #$00
    stx ZP_GAMEOVER_COUNTER
@input_state_check:            ; $33 machine: 0 -> per-frame, else raster wait
    ldx ZP_FRAME_PHASE
    bne @frame_raster_top_2
    tax
    beq @state_check_gameover
    lda #$03                        ; unreachable: BNE/BEQ above always divert
    sta ZP_FRAME_PHASE
    jsr RIVER_SCROLL_STEP
@frame_raster_top:                   ; wait at raster top ($D012 bit7), then FRAME_RASTER_MID_2
    lda VIC_RASTER                  ; VIC-II: Raster (poll/stall)
    bpl @frame_raster_top
    jmp FRAME_RASTER_MID_2

@frame_raster_top_2:                 ; $33>2 wait; ==2 ->1+wait; ==1 -> per-frame
    cpx #$02
    bcc @state_check_play
    beq @state_check_countdown
    tax
    bne @frame_raster_top
    dec ZP_FRAME_PHASE
    bne @frame_raster_top
@state_check_countdown:        ; $33==2: step to 1, raster wait
    tax
    beq @frame_raster_top
    dec ZP_FRAME_PHASE
    bne @frame_raster_top
@state_check_play:             ; $33==1: -> per-frame processing
    tax
    bne @state_check_gameover
    dec ZP_FRAME_PHASE
@state_check_gameover:               ; per-frame: enemy move, $38 countdown, joy
    lda ZP_GAMEOVER_COUNTER
    bmi @frame_raster_top
    jsr ENEMY_TIMER_GATE
    ldx ZP_GO_COUNTDOWN
    beq @input_read_joy_2
    lda ZP_FRAME_FLAG
    and #$07
    bne @input_read_joy_2
    dex                             ; $38 countdown: dec while >1 ...
    bne @input_read_joy
    dex                             ; ... at 1: activate ($37|$80) or wrap to $FF
    lda ZP_GAME_ACTIVE_FLAG         ; Game active flag
    bmi @input_read_joy
    ora #$80
    sta ZP_GAME_ACTIVE_FLAG         ; Game active flag
    stx ZP_GO_COUNTDOWN
    jmp @main_frame_dispatch

@input_read_joy:               ; store $38, then joy read
    stx ZP_GO_COUNTDOWN
@input_read_joy_2:             ; read game port (P1: PRB, P2: PRA), route on button/$86
    lda #$00
    sta CIA1_DDRA                   ; CIA1: DDRA (port A direction)
    lda CIA1_PRB                    ; CIA1: PRB (game port 1 data, joy)
    ldx ZP_ACTIVE_PLAYER            ; Active player (0=Port A, 1=Port B)
    beq @input_read_joy_3
    lda CIA1_PRA                    ; P2: PRA (Port A data) read instead
@input_read_joy_3:             ; mask+cmp joy; any button held & $86==$31 -> round end
    and #JOY_MASK
    cmp #JOY_MASK
    beq @state_mach_dispatch
    lda ZP_LEVEL_TIMER              ; Level timer
    sec
    sbc #$31                        ; = cmp $86 with $31
    bne @state_mach_dispatch
    sta ZP_LEVEL_TIMER              ; Level timer
    lda #$00
    sta LAST_HIT_LATCH
    sta EXPLOSION_ANIM_CTR
    ldx #SPEED_INITIAL
    stx ZP_PLAYER_SPEED
@state_mach_dispatch:          ; $86 round-timer dispatch
    ldx ZP_LEVEL_TIMER              ; Level timer
    bmi @state_mach_play_2
    bne @state_mach_dispatch_2
    jmp @gameover_anim

@state_mach_dispatch_2:        ; $86>0: <$32 play, ==$32 reset, >$32 dec
    cpx #$32
    bcc @state_mach_transition_3
    bne @state_mach_play
    lda #FUEL_GAUGE_X
    sta ZP_FUEL_GAUGE_BASE_X
    ldy #$00
    sty ZP_AUDIO_COUNTER
    sty ZP_TANK_Y                         ; Tank Y
    sty VIC_SPR5_Y                  ; VIC-II: Sprite 5 Y
    sty ZP_SHELL_Y
    sty VIC_SPR4_Y                  ; VIC-II: Sprite 4 Y
    sty ZP_ROCKET_STATE
    sty VIC_SPR1_Y                  ; VIC-II: Sprite 1 Y
    sty ZP_SPR3_Y
    sty VIC_SPR3_Y                  ; VIC-II: Sprite 3 Y
    ldy ZP_SCORE_DIGIT_IDX          ; Score digit idx
    dey
    sty ZP_SCORE_DIGIT_IDX          ; Score digit idx
    tya
    clc
    adc #SCREEN_CODE_0
    sta SCORE_ANIM_CELL
@state_mach_play:              ; dec $86, -> @main_frame
    dec ZP_LEVEL_TIMER              ; Level timer
    bne @state_mach_transition_3
@state_mach_play_2:            ; $86<0: explosion anim (toggle $6E, dec $05A6)
    inx
    beq @state_mach_transition_3
    txa
    and #$07
    bne @state_mach_explosion_2
    lda #$40
    ldy EXPLOSION_ANIM_CTR
    beq @state_mach_explosion
    dec EXPLOSION_ANIM_CTR
    lda ZP_FUEL_GAUGE_BASE_X
    eor #$01
@state_mach_explosion:         ; store toggled $6E
    sta ZP_FUEL_GAUGE_BASE_X
@state_mach_explosion_2:       ; dec $86; $85 guard (beq skips INPUT_UTIL_4)
    dec ZP_LEVEL_TIMER              ; Level timer
    bmi @state_mach_transition_3
    lda ZP_STATE_MACH_GUARD                         ; 0 on reachable paths (reset $86CA; INPUT_UTIL_4's $7A->$85 swap runs only with $7A==0)
    beq @state_mach_gameover
    jsr INPUT_UTIL_4                ; $85 is 0 on reachable paths, so the beq above always skips this
@state_mach_gameover:          ; $7A==0: OBJECT_LOGIC $73/$7E, 2P handoff
    lda ZP_SCORE_DIGIT_IDX          ; Score digit idx
    bne @loop_gameover_raster_sync
    lda #$73
    jsr OBJECT_LOGIC_ENTRY
    lda #$7E
    jsr OBJECT_LOGIC_ENTRY
    lda ZP_GAME_MODE
    lsr a
    bcs @state_mach_transition
    jsr LEVEL_SELECT
    jmp @state_mach_transition_2

@state_mach_transition:        ; 2P handoff (INPUT_UTIL_4) if $87
    lda ZP_ACTIVE_PLAYER            ; Active player (0=Port A, 1=Port B)
    beq @state_mach_transition_2
    jsr INPUT_UTIL_4
@state_mach_transition_2:      ; RESET_OBJECT (start next round)
    jsr RESET_OBJECT
@state_mach_transition_3:      ; -> @main_frame
    jmp @main_frame


; ============================================================
; GAME_OVER_SEQ — Death / game-over / respawn
; $85E9-$8674
;
; Purpose: the death & game-over flow — the respawn (round-start)
; setup and the game-over animation with the extra-lives check.
; Two entry points:
;
;  * @loop_gameover_raster_sync ($85E9) — respawn / round-start setup.
;    Entered from @state_mach_gameover when $7A != 0. Runs at VBI:
;    waits for the raster to reach RASTER_VBI_BLANK ($EE), then
;    resets the frame counter ($0700=$0F), $03=1, $07=0, $08=0,
;    and the zone counter ($3D=0); advances the river
;    (RIVER_SCROLL_STEP), clears respawn RAM (RESPAWN_CLR_RAM),
;    runs the input utility (INPUT_UTIL_ENTRY, X=$11). Loads the
;    level config ($76-$78 -> $B9-$BB), sets FUEL_RAW ($63=$79),
;    computes fuel remaining ($67 = $79-1+$65). If the game-active
;    bit ($37 bit7) is clear -> @main_frame; if set -> RESET_OBJECT,
;    then @main_frame.
;
;  * @gameover_anim ($862D) — death / game-over dispatch. Entered
;    from @state_mach_dispatch when the round timer ($86) == 0.
;    - $05A5 != 0 (refuel / mid-flight sub-state): clear $05A5,
;      $05A6=$04, normalize Tank P ($46: high nibble -> $40 unless
;      already $B), arm the death audio (Y=AUDIO_FREQ_DEATH_LO, A=1),
;      SPAWN_SETUP, @main_frame.
;    - $05A5 == 0: a PAL/NTSC-dependent check of $6C (FUEL_LEVEL)
;      vs a threshold (PAL $20 / NTSC $27):
;        + pass -> $6C stored back, FUEL_TICK (continue flight).
;        + fail & extra lives ($6B) > 0 -> dec $6B, continue
;          (respawn the SAME player; a death with extra lives does
;          not end the run).
;        + fail & $6B == 0 -> the player is truly out: A=$02,
;          Y=AUDIO_FREQ_DEATH_LO, SPAWN_SETUP, @main_frame. (Any 2P
;          handoff runs later on the game-over screen, in the
;          INPUT_POLL section at @state_mach_transition.)
;
; ZP vars: $0700 frame ctr, $03 enemy X phase, $07 screen base latch,
;   $08 scroll phase (ZP_SCROLL_PHASE), $3D zone ctr,
;   $63 FUEL_RAW, $65 FUEL_CALC, $67 fuel remaining, $6C FUEL_LEVEL,
;   $6B extra lives, $46 Tank P, $B9-$BB level cfg, $76-$79 level
;   data, $05A5/$05A6 game-over anim state, $37 game-active (bit7),
;   $7A score-digit idx.
; HW side effects: VIC-II raster poll ($D012), SID death audio,
;   SPAWN_SETUP (sprite/object re-seed).
; ============================================================
@loop_gameover_raster_sync:         ; respawn / round-start setup at VBI
    lda VIC_RASTER                  ; VIC-II: Raster (poll/stall)
    cmp #RASTER_VBI_BLANK
    bcc @loop_gameover_raster_sync
    lda #$0F
    sta FRAME_COUNTER               ; Frame counter
    lda #$01
    sta ZP_ENEMY_X_PHASE
    lda #$00
    sta ZP_SCREEN_BASE_LATCH        ; Screen base latch ($D018)
    sta ZP_SCROLL_PHASE             ; VIC ctrl latch ($D011, Y-scroll phase)
    sta ZP_ZONE_COUNTER             ; Zone counter (0-31)
    jsr RIVER_SCROLL_STEP
    jsr RESPAWN_CLR_RAM
    ldx #$11
    jsr INPUT_UTIL_ENTRY
    lda ZP_LIVE_RIVER_WIDTH
    sta ZP_STAGE_RIVER_WIDTH
    lda ZP_LIVE_RIVER_X
    sta ZP_STAGE_RIVER_X
    lda ZP_LIVE_BANK_CLASS
    sta ZP_STAGE_BANK_CLASS
    lda ZP_LIVE_FUEL_RAW
    sta ZP_STAGE_FUEL_RAW
    sec
    sbc #$01
    adc $65
    sta ZP_FUEL_REMAINING           ; Fuel remaining
    bit ZP_GAME_ACTIVE_FLAG         ; Game active flag
    bpl @main_frame
    jsr RESET_OBJECT
    jmp @main_frame

@gameover_anim:                ; death dispatch: refuel sub-state vs life check
    lda LAST_HIT_LATCH
    beq @gameover_anim_4
    lda #$00
    sta LAST_HIT_LATCH
    lda #$04
    sta EXPLOSION_ANIM_CTR
    lda ZP_TANK_SHAPE_FRAME         ; Tank P
    and #$F0
    cmp #$B0
    beq @gameover_anim_2
    lda #$40
    sta ZP_TANK_SHAPE_FRAME         ; Tank P
@gameover_anim_2:              ; set death audio (A=$01 state, Y=freq)
    ldy #AUDIO_FREQ_DEATH_LO
    lda #$01
@gameover_anim_3:                    ; -> SPAWN_SETUP + @main_frame
    jsr SPAWN_SETUP
    jmp @main_frame

@gameover_anim_4:                    ; fuel-gauge check: PAL/NTSC threshold on $6C
    lda TIMER_PERIOD_SELECT         ; Timer period sel (bit 0: set -> NTSC $27, clear -> PAL $20)
    lsr a
    lda ZP_GO_CHECK_VALUE
    bcs @gameover_life_check
    sec
    sbc #$20                        ; PAL threshold
    jmp @gameover_life_check_2

@gameover_life_check:          ; NTSC threshold
    sbc #$27                        ; NTSC threshold
@gameover_life_check_2:        ; $6C < threshold: life check
    bcs @gameover_to_frame
    ldy ZP_EXTRA_LIVES
    bne @gameover_to_restart
    lda #$02                        ; game-over audio state
    ldy #AUDIO_FREQ_DEATH_LO
    bne @gameover_anim_3
@gameover_to_restart:          ; extra life: dec, respawn same player
    dec ZP_EXTRA_LIVES
@gameover_to_frame:            ; fuel survived: restore gauge, tick
    sta ZP_GO_CHECK_VALUE
    jsr FUEL_TICK

; ============================================================
; @main_frame — main-loop entry (not an IRQ handler; entered by JMP)
; *** THE MAIN GAME LOOP ***
; Called from the INPUT_POLL/game-over paths; dispatches 5 subroutines
; and a state gate. No register save/RTI here (the IRQ phases are
; $8788/$87E2/$8817/$8864/$8976, ending in MAIN_FRAME_RTI_PATH).
;
; IRQ dispatch runs through CINV ($0314/$0315), NOT $FFFE/$FFFF:
; the KERNAL is never banked out (6510 port stays $37/$33, I/O + ROM
; visible), so the hardware IRQ vector always points into KERNAL code,
; which jumps through CINV. The game re-points CINV at 6 sites, handing
; each frame to the next phase handler (one frame = one phase):
;
;   $83AB title->game   NMINV <- $898F (restart handler), CINV <- $8864
;   $87C6 roll prepare  CINV <- $87E2 (screen rebase)
;   $8807 row fill      CINV <- $8817 (roll complete)
;   $882E roll complete CINV <- $8864 (post-roll)
;   $8873 post-roll     CINV <- $8788 (4-phase rebase + river scroll)
;   $895D frame end     CINV <- $8976 (frame entry) if $0700 != 0
;
; $8976 (NEXT_FRAME_ENTRY) is the frame-entry phase (audio): set char base $04,
; $D011=$10, MAIN_STATE=2, $3C=1, JSR AUDIO_DISPATCH, then JMP $87C4, which
; unconditionally sets CINV <- $87E2 (rebase) and $D012 = RIVER_POS_ROLL. The
; post-roll phase ($8864) picks the next frame-entry: CINV <- $8788 (river
; scroll, steady state) or <- $8976 (frame entry, when $0700 != 0). So the
; phases rotate:
;   $8976 -> $87C4 -> $87E2 -> $8817 -> $8864 -> ($8976|$8788) -> ...
; ($8788 -> $87C4 normally, or $87D6 -> $87E2 at the roll.)
; ============================================================
@main_frame:                         ; main-loop entry: 5 game subroutines + state gate
    jsr OBJECT_UPDATE
    jsr TANK_BULLET_ENTRY
    jsr FUEL_DISPLAY
    jsr RIVER_SCROLL_STEP
    jsr SCORE_UPDATE
    ldy #$00
    lda MAIN_STATE
    and #$04
    beq @main_frame_level_init_2
    lda ZP_LEVEL_TIMER              ; Level timer
    beq @main_frame_level_init_2
    bit SUB_STATE
    bmi @main_frame_raster_vbi_2
    ldx #$02
    stx ZP_AUDIO_STATE              ; Audio state (0=silence,1=eng,2=boom,3=fuel)
    sty ZP_GAME_ACTIVE_FLAG         ; Game active flag
    sty ZP_GO_COUNTDOWN
@main_frame_dispatch:                ; 2P: active player = $09 & 1
    lda ZP_GAME_MODE
    and #$01
    sta ZP_ACTIVE_PLAYER            ; Active player (0=Port A, 1=Port B)
@loop_main_frame_raster_vbi:        ; wait raster >= $EE (VBI blank)
    lda VIC_RASTER                  ; VIC-II: Raster (poll/stall)
    cmp #RASTER_VBI_BLANK
    bcc @loop_main_frame_raster_vbi
    ldy #$89
    jmp FRAME_STATE_DISPATCH_2

@main_frame_raster_vbi_2:            ; game over: cycle $09 mode (F3), reset
    ldx ZP_GAME_MODE
    inx
    cpx #NUM_GAME_MODES
    bcc @main_frame_level_check
    ldx #$00
@main_frame_level_check:       ; store mode, show digit, clear round state
    stx ZP_GAME_MODE
    txa
    clc
    adc #MODE_DISPLAY_BASE
    sta MODE_DISPLAY_CELL
    lda #$00
    sta ZP_GAMEOVER_COUNTER
    sta ZP_GAME_ACTIVE_FLAG         ; Game active flag
    sta ZP_SCORE_DIGIT_IDX          ; Score digit idx
    sta ZP_STATE_MACH_GUARD
    sta ZP_ACTIVE_PLAYER            ; Active player (0=Port A, 1=Port B)
    ldx #$02
    stx ZP_AUDIO_STATE              ; Audio state (0=silence,1=eng,2=boom,3=fuel)
@loop_main_frame_level_init:        ; clear score BCD, init level, $38=$25
    sta ZP_SCORE_BCD_H100000,x      ; Score BCD 100000s
    sta ZP_SCORE_MIRROR_BASE,x
    dex
    bpl @loop_main_frame_level_init
    stx ZP_BULLET_STATE
    jsr LEVEL_INIT_ENTRY
    jsr RESET_OBJECT
    ldx #$25
    stx ZP_GO_COUNTDOWN
@main_frame_level_init_2:            ; $86 gate: ==$31 -> frame top, else roll
    lda ZP_LEVEL_TIMER              ; Level timer
    bmi @main_frame_level_init_4
    cmp #$31
    bne @main_frame_pre_roll_sync
@main_frame_level_init_3:            ; -> @frame_raster_top
    jmp @frame_raster_top

@main_frame_level_init_4:            ; $86<0: $37 bit7 clear -> frame top; active -> pre-roll
    bit ZP_GAME_ACTIVE_FLAG         ; Game active flag
    bpl @main_frame_level_init_3
    lda #$80
    ldx ZP_GAME_MODE
    cpx #$04
    bcc @main_frame_pre_roll_sync
    lda #$80
@main_frame_pre_roll_sync:           ; wait raster >= $A8 (RASTER_PRE_ROLL), $B8 = 2 (roll timer)
    lda VIC_RASTER                  ; VIC-II: Raster (poll/stall)
    cmp #RASTER_PRE_ROLL
    bcc @main_frame_pre_roll_sync
    lda #$02
    sta ZP_PREROLL_TIMER
@loop_main_frame_pre_roll_sync_2:   ; $B8 frame counter: 2 frames to roll
    dec ZP_PREROLL_TIMER
    bpl @main_frame_pre_roll_sync_3
    jmp FRAME_RASTER_MID_2

@main_frame_pre_roll_sync_3:   ; speed tick: $3E += $69, wrap -> scroll
    lda ZP_PLAYER_SPEED
    cmp #$FE
    bcs @main_frame_zone_calc
    adc $3E
    sta ZP_PLAYER_X_ACC
    bcc @loop_main_frame_pre_roll_sync_2
@main_frame_zone_calc:         ; scroll tick: zone advance, 4-phase sel
    jsr ZONE_ADVANCE_ENTRY
    jsr ENEMY_MOVE_ENTRY
    jsr SCROLL_OBJECTS_DOWN
    lda ZP_ZONE_COUNTER             ; Zone counter (0-31)
    and #$07
    sta ZP_SCROLL_PHASE             ; VIC ctrl latch ($D011, Y-scroll phase)
    bne @main_frame_zone_calc_3
    lda #$00
    ldy ZP_ZONE_COUNTER             ; Zone counter (0-31)
    cpy #$00
    beq @main_frame_zone_calc_2
    lda #$10
    cpy #$08
    beq @main_frame_zone_calc_2
    lda #$20
    cpy #$10
    beq @main_frame_zone_calc_2
    lda #$30
@main_frame_zone_calc_2:       ; store 4-phase value in $07
    sta ZP_SCREEN_BASE_LATCH        ; Screen base latch ($D018)
@main_frame_zone_calc_3:       ; -> back to roll timer ($B8)
    jmp @loop_main_frame_pre_roll_sync_2

RESPAWN_CLR_RAM:                    ; respawn: $6E=$40, zero 25 pages in 5 blocks of 5 via ($B4/$B5) ($5800-$5CFF, $6000-$64FF, $6800-$6CFF, $7000-$74FF, $7800-$7CFF; 3 pages skipped between blocks)
    lda #$40
    sta ZP_FUEL_GAUGE_BASE_X
    lda #$58
    sta ZP_GEN_PTR_HI
    lda #$00
    sta ZP_ROCKET_STATE
    sta ZP_GEN_PTR_LO
    tay
@loop_main_frame_zone_calc_5:       ; 5 outer loops x 5 inner stores
    ldx #$05
@loop_main_frame_zone_calc_6:       ; store $00 via ($B4),Y; Y wraps per block
    sta ($B4),y
    iny
    bne @loop_main_frame_zone_calc_6
    inc ZP_GEN_PTR_HI
    dex
    bne @loop_main_frame_zone_calc_6
    inc ZP_GEN_PTR_HI
    inc ZP_GEN_PTR_HI
    inc ZP_GEN_PTR_HI
    bpl @loop_main_frame_zone_calc_5
    ldy #$0B
@loop_main_frame_scroll_rebase:     ; zero $90,y/$9C,y, set $0A,y=$E0 (y=11..0)
    lda #$00
    sta ZP_OBJECT_TYPE_A,y
    sta ZP_OBJECT_TYPE_B,y
    lda #$E0
    sta ZP_OBJECT_Y_BASE,y
    dey
    bpl @loop_main_frame_scroll_rebase
MAIN_FRAME_SCROLL_TABLE:
    rts

; SCROLL TABLE — one byte run ($877E-$8787) read through two bases:
;   MAIN_FRAME_SCROLL_TABLE ($877D): `ora $877D,x` at $84A9 (frame setup, x=$03)
;     and $878E (IRQ handler, x=$05); both count x down 5..1, so they read
;     $877E-$8782 (table-1[1..5]).
;   MAIN_FRAME_SCROLL_REBASE_2 ($8782): `lda $8782,x` at $8C8A (ENEMY_MOVE_ENTRY,
;     x=$03, 1..5), $9935 (SCREEN_ROW_FILL, x=$03, +1 when $3D >= $1D,
;     $06 clamped to $01) and $B935 (state-2 copy, same clamp); they read
;     $8782-$8787 (table-2[0..5]).
;   ROM opcodes: ORA $877D,X = 1D; LDA $8782,Y = BD. The reader lines spell
;   `lda ...REBASE_2,x` because this ca65 build encodes that form as BD.
; No control flow enters the run: no branch/JSR/JMP targets it (ROM scan), and
; regenerator2000's recursive flow disasm from all four entry points ($8000,
; $876D, $8788, $898F) classifies every byte as data. da65's linear decode of
; the run (asl $08 / asl a / clc / asl $6058 / pla / bvs $8800) is data misread.
    .byte   $06,$08,$0A,$0C         ; table-1[1..4]

MAIN_FRAME_SCROLL_REBASE_2:         ; table-2[0] (data); IRQ handler code at $8788
    .byte   $0E                     ; table-1[5] / table-2[0]
    .byte   $58,$60,$68,$70,$78     ; table-2[1..5] (table-1[6..10])

; ============================================================
; Frame IRQ handler entry — via the IRQ vector
; ($0314 -> $8788, observed live), not by branch
; ============================================================
MAIN_FRAME_IRQ_ENTRY:
    nop
    nop
    ldx ZP_SCROLL_TABLE_IDX
    lda ZP_SCREEN_BASE_LATCH        ; Screen base latch ($D018)
    ora MAIN_FRAME_SCROLL_TABLE,x
    sta VIC_SCRBASE                 ; VIC-II: Screen+Char base
    cld
    dex
    bne @main_frame_river_scroll
    ldx #$05
@main_frame_river_scroll:      ; scroll step: $04 += $20, $D012 = $04
    stx ZP_SCROLL_TABLE_IDX
    lda ZP_RIVER_POS                ; River pos (scanline zone)
    dec ZP_SCROLL_STEP
    beq @main_frame_river_scroll_3
    clc
    adc #RIVER_POS_STEP
    sta ZP_RIVER_POS                ; River pos (scanline zone)
    cmp #RIVER_POS_ROLL
    bcs @main_frame_roll_check
    sta VIC_RASTER                  ; VIC-II: Raster (poll/stall)
    jsr OBJECT_SPRITE_POS
    ldx ZP_SCROLL_STEP
    dex
    bne @main_frame_river_scroll_2
@main_frame_river_scroll_2:    ; -> RTI (no roll this frame)
    jmp MAIN_FRAME_RTI_PATH

@main_frame_river_scroll_3:    ; roll point: $04 >= $CC -> roll, else reset
    cmp #RIVER_POS_ROLLSEQ
    bcs MAIN_FRAME_ROLL_SEQ
    lda #RIVER_POS_ROLL
    sta ZP_RIVER_POS                ; River pos (scanline zone)
@main_frame_roll_check:        ; position sprites at roll point
    jsr OBJECT_SPRITE_POS
MAIN_FRAME_ROLL_CHECK_2:            ; CINV <- $87E2 (rebase), $D012 = roll pos
    lda #<ROLL_REBASE_ENTRY
    sta CINV_LO                     ; CINV lo: next IRQ -> $87E2 (screen rebase)
    lda #>ROLL_REBASE_ENTRY
    sta CINV_HI                     ; CINV hi
    lda #RIVER_POS_ROLL
    sta VIC_RASTER                  ; VIC-II: Raster (poll/stall)
    jmp MAIN_FRAME_RTI_PATH

MAIN_FRAME_ROLL_SEQ:                ; roll: latch spr-spr collision -> $1B
    lda VIC_SPSP_COLL               ; VIC-II: Collision spr-spr (clears)
    sta ZP_SPRSP_COLL_LATCH
@loop_main_frame_roll_sync:         ; wait raster >= roll-sync ($D4)
    lda VIC_RASTER                  ; VIC-II: Raster (poll/stall)
    cmp #RASTER_ROLL_SYNC
    bcc @loop_main_frame_roll_sync
; CINV target $87E2: this frame does the screen rebase (see @main_frame header)
ROLL_REBASE_ENTRY:                  ; CINV target: screen-rebase phase ($D018=$F4, latch collisions, CINV -> $8817)
    cld
    ldx #$02
@loop_main_frame_roll_rebase:       ; rebase: $D018=$F4, latch collisions
    dex
    bne @loop_main_frame_roll_rebase
    lda #$F4
    sta VIC_SCRBASE                 ; VIC-II: Screen+Char base
    lda #$00
    sta VIC_BG_COL0                 ; VIC-II: Background color 0
    lda #VIC_CTRL_ROLL
    sta VIC_CTRL1                   ; VIC-II: Y-scroll/display mode
    lda VIC_SPSP_COLL               ; VIC-II: Collision spr-spr (clears)
    sta ZP_OBJECT_STATE_BASE
    lda VIC_SPBG_COLL               ; VIC-II: Collision spr-bg (clears)
    sta ZP_SPRBG_REBASE_LATCH
    lda #$05
    sta ZP_SCROLL_STEP
    lda #<@roll_complete_entry       ; = $17, CINV lo: next IRQ -> $8817 (roll complete)
    sta CINV_LO
    lda #>@roll_complete_entry       ; = $88, CINV hi
    sta CINV_HI
    lda #RASTER_FORCE_ROLL
    sta VIC_RASTER                  ; VIC-II: Raster (poll/stall)
    jmp MAIN_FRAME_RTI_PATH

@roll_complete_entry:                ; CINV target: roll-complete phase
    cld
    ldx #$02
@loop_main_frame_roll_complete:     ; delay, then BG/$D011 setup, CINV <- $8864
    dex
    bne @loop_main_frame_roll_complete
    lda #$0C
    sta VIC_BG_COL0                 ; VIC-II: Background color 0
    lda #VIC_CTRL_ROLL
    sta VIC_CTRL1                   ; VIC-II: Y-scroll/display mode
    lda #$FB
    sta VIC_RASTER                  ; VIC-II: Raster (poll/stall)
    lda #<MAIN_FRAME_POST_ROLL
    sta CINV_LO                     ; CINV lo: next IRQ -> $8864 (MAIN_FRAME_POST_ROLL)
    lda #>MAIN_FRAME_POST_ROLL      ; = $88, CINV hi
    sta CINV_HI
    lda #$01
    sta VIC_BG_COL1                 ; VIC-II: Background color 1
    sta VIC_BG_COL2                 ; VIC-II: Background color 2
    lda ZP_EXTRA_LIVES
    lsr a
    lsr a
    lsr a
    clc
    adc #$40
    asl a
    sta VIC_SPR0_X                  ; VIC-II: Sprite 0 X
    lda VIC_SPRX_MSB                ; VIC-II: Sprite X MSB (bit8)
    and #$FE
    sta VIC_SPRX_MSB                ; VIC-II: Sprite X MSB (bit8)
    lda #$E6
    sta VIC_SPR0_Y                  ; VIC-II: Sprite 0 Y
    lda #$07
    sta VIC_SPR_COL0                ; VIC-II: Sprite 0 color
    lda #$01
    sta VIC_SPR_PRI                 ; VIC-II: Background-Sprite Priority (1=spr0 behind bg)
    jmp MAIN_FRAME_RTI_PATH

MAIN_FRAME_POST_ROLL:               ; $04 = base + zone, CINV <- $8788, inc $17
    cld
    lda #$00
    sta VIC_BG_COL0                 ; VIC-II: Background color 0
    lda #RIVER_POS_BASE
    clc
    adc ZP_ZONE_COUNTER             ; Zone counter (0-31)
    sta ZP_RIVER_POS                ; River pos (scanline zone)
    lda #<MAIN_FRAME_IRQ_ENTRY      ; = $88, CINV lo: next IRQ -> $8788 (4-phase rebase + scroll)
    sta CINV_LO
    lda #>MAIN_FRAME_IRQ_ENTRY
    sta CINV_HI                     ; CINV hi
    inc ZP_FRAME_FLAG
    bne @main_frame_collision_proc
    inc ZP_GAME_ACTIVE_FLAG         ; Game active flag
    lda ZP_GAME_ACTIVE_FLAG         ; Game active flag
    and #$C7
    sta ZP_GAME_ACTIVE_FLAG         ; Game active flag
    and #$07
    bne @main_frame_collision_proc
    inc ZP_GAMEOVER_COUNTER
    bit ZP_GAMEOVER_COUNTER
    bpl @main_frame_collision_proc
    lda #$00
    sta ZP_GAMEOVER_COUNTER
    sta VIC_CTRL1                   ; VIC-II: Y-scroll/display mode
    sta VIC_SPREN                   ; VIC-II: Sprite enable
    sta VIC_IRQ_EN                  ; VIC-II: IRQ mask
    sta VIC_BORDER_COL              ; VIC-II: Border color
    lda VIC_IRQ_STAT                ; VIC-II: IRQ latch (write-1-to-clear)
    sta VIC_IRQ_STAT                ; VIC-II: IRQ latch (write-1-to-clear)
    ldx #$FF
    stx CIA1_DDRA                   ; CIA1: DDRA (port A direction)
    inx
    stx CIA1_DDRB                   ; CIA1: PortB dir
    stx CIA1_PRA                    ; CIA1: PRA (port A data)
@loop_main_frame_restart_check:     ; key wait (double-read CIA1_PRB), -> INIT_GAME
    ldx CIA1_PRB                    ; CIA1: PRB (game port 1 data, joy)
    cpx CIA1_PRB
    bne @loop_main_frame_restart_check
    inx
    beq @loop_main_frame_restart_check
    ldx #$FF
    txs
    jmp INIT_GAME

@main_frame_collision_proc:    ; clear VIC collisions, gauge blink via $3F
    lda VIC_SPSP_COLL               ; VIC-II: Collision spr-spr (clears)
    lda VIC_SPBG_COLL               ; VIC-II: Collision spr-bg (clears)
    lda #$00
    sta VIC_SPR_PRI                 ; VIC-II: Background-Sprite Priority (0=spr in front of bg)
    ldx #$0E
    lda ZP_FRAME_PHASE
    cmp #$02
    bcs @main_frame_collision_proc_2
    lda ZP_REFUEL_CTR
    beq @main_frame_collision_proc_2
    dec ZP_REFUEL_CTR
    lsr a
    bcc @main_frame_collision_proc_2
    ldx #$02
@main_frame_collision_proc_2:  ; sprite 0/2 colors, pick player color
    stx VIC_BG_COL1                 ; VIC-II: Background color 1
    ldx #$05
    stx VIC_BG_COL2                 ; VIC-II: Background color 2
    ldx #PLAYER1_COLOR
    lda ZP_ACTIVE_PLAYER            ; Active player (0=Port A, 1=Port B)
    beq @main_frame_sprite_y
    ldx #PLAYER2_COLOR
@main_frame_sprite_y:          ; player color, tank Y, re-point tank ptrs
    stx VIC_SPR_COL0                ; VIC-II: Sprite 0 color
    stx VIC_SPR_COL2
    lda #PLAYER_Y_FIXED
    sta VIC_SPR0_Y                  ; VIC-II: Sprite 0 Y
    sta VIC_SPR2_Y                  ; VIC-II: Sprite 2 Y
    lda ZP_FUEL_GAUGE_BASE_X
    sta $43F8
    sta $47F8
    sta $4BF8
    sta $4FF8
    cmp #$40
    beq @main_frame_sprite_x
    cmp #$A0
    bcs @main_frame_sprite_x
    lda #$B5
@main_frame_sprite_x:          ; store tank ptr, gauge X = $67 << 1
    sta $43FA
    sta $47FA
    sta $4BFA
    sta $4FFA
    lda ZP_FUEL_REMAINING           ; Fuel remaining
    asl a
    sta VIC_SPR0_X                  ; VIC-II: Sprite 0 X
    sta VIC_SPR1_X                  ; VIC-II: Sprite 1 X
    sta VIC_SPR2_X                  ; VIC-II: Sprite 2 X
    lda VIC_SPRX_MSB                ; VIC-II: Sprite X MSB (bit8)
    and #$F8
    bcc @main_frame_raster_force
    ora #$07
@main_frame_raster_force:      ; X MSB, clear gauge ptrs, CINV <- $8976
    sta VIC_SPRX_MSB                ; VIC-II: Sprite X MSB (bit8)
    lda #$40
    sta SPR7_PTR_4000
    sta SPR6_PTR_4000
    sta SPR7_PTR_4400
    sta SPR6_PTR_4400
    sta SPR7_PTR_4800
    sta SPR6_PTR_4800
    sta SPR7_PTR_4C00
    sta SPR6_PTR_4C00
    lda FRAME_COUNTER               ; Frame counter
    beq MAIN_FRAME_RTI_PATH
    lda #<NEXT_FRAME_ENTRY
    sta CINV_LO                     ; CINV lo: next IRQ -> $8976 (steady-state frame entry)
    lda #>NEXT_FRAME_ENTRY
    sta CINV_HI                     ; CINV hi
    lda #$20
    sta VIC_RASTER                  ; VIC-II: Raster (poll/stall)
MAIN_FRAME_RTI_PATH:                ; clear VIC IRQ, restore A/X/Y, RTI
    lda VIC_IRQ_STAT                ; VIC-II: IRQ latch (write-1-to-clear)
    sta VIC_IRQ_STAT                ; VIC-II: IRQ latch (write-1-to-clear)
    pla
    tay
    pla
    tax
    pla
    rti

NEXT_FRAME_ENTRY:                   ; frame entry: char base, audio, -> $87C4
    lda #$04
    sta VIC_SCRBASE                 ; VIC-II: Screen+Char base
    lda #$10
    sta VIC_CTRL1                   ; VIC-II: Y-scroll/display mode
    lda #$02
    sta MAIN_STATE
    lda #$01
    sta ZP_RIVER_ROTATE
    jsr AUDIO_DISPATCH
    jmp MAIN_FRAME_ROLL_CHECK_2

NMI_RESTART_ENTRY:                  ; NMINV: if in-game, restart, else RTI
    pha
    lda MAIN_STATE
    bne @restart_handler_check
    pla
    rti

@restart_handler_check:        ; restart: clear VIC ctrl, CLI, INIT_GAME
    lda #$00
    sta VIC_IRQ_EN                  ; VIC-II: IRQ mask
    cld
    cli
    jmp INIT_GAME
