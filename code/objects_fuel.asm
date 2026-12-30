; ============================================================
; FUEL_TICK — Round-end fuel tick + player-rocket update
; Two combined jobs. (1) Fuel: read the joystick, then drive the fuel
; countdown gated on $18's horizontal bits (bits 2-3 from
; JOYSTICK_READ): no left/right input ($18&$0C == $0C) -> the $39
; sub-counter and $68 display reset to 0 (gauge X home
; FUEL_GAUGE_X=$9D); horizontal input -> $39 += $10 (BCD), the gauge
; X ($6E) advances, and the right bit ($18&$08) selects the tick: right
; pressed (bit 3 = 0) increments (refuel), left pressed decrements
; (fuel out, $67), storing the new BCD display ($68). (2) Player rocket
; (sprite 1): handle firing ($19) and the rocket's upward travel — set
; its color (white when armed), Y, and shape pointer in all four screen
; buffers.
;
; Called from the round-end / life-check dispatch (@gameover_anim,
; $862D -- entered when the round timer $86 == 0) on the "fuel
; survived" branch (@gameover_to_frame, $8670: $6C <- $6C -
; threshold; also the extra-life respawn path); it falls through
; into @main_frame ($8675).
;
; Control flow:
;   1. jsr JOYSTICK_READ (active player's game port: direction + fire).
;   2. Fuel: if $18's bits 2-3 are $0C (neither left nor right
;      pressed), reset the $39 sub-counter and $68 display and jump
;      to the rocket logic. Otherwise increment the $39 sub-counter
;      (BCD +$10), recompute the gauge X ($6E), and -- depending on
;      the right bit ($18&$08) -- increment (right, refuel) or
;      decrement (left, fuel out) fuel remaining ($67), storing the
;      new BCD display ($68).
;   3. Compute the rocket X ($69) from the joystick direction ($18).
;   4. Rocket (sprite 1): if $66 != 0, position it; else if fire is
;      held ($19), hide it; else arm the color ($D028 white) and
;      position it — Y $D003 (stepped up as it travels), shape
;      pointer $43F9 ($D5 rocket / $40 hidden) written to all four
;      screen buffers.
;
; ZP vars: $18 direction byte (bits 2-3 gate the fuel countdown), $39 fuel sub-counter, $67 fuel
;   remaining, $68 fuel display (BCD), $6E fuel-gauge X, $69 rocket X,
;   $66 rocket state, $19 fire flag, $8C temp, $C9 BCD/bit-test byte.
; Side effects: VIC-II $D028 (sprite 1 color), $D003 (sprite 1 Y);
;   screen-buffer sprite-1 pointer slots $43F9/$47F9/$4BF9/$4FF9.
; ============================================================
FUEL_TICK:                          ; entry: read joystick, run fuel countdown, then update the rocket
    jsr JOYSTICK_READ
    ldx #FUEL_GAUGE_X
    lda ZP_JOY_DIR
    tay
    and #$0C
    eor #$0C
    bne @fuel_tick_3
    sta ZP_FUEL_SUBCOUNTER          ; Fuel sub-counter (BCD)
    sta ZP_FUEL_GAUGE_VALUE         ; Fuel display
    beq @fuel_tick_10
@fuel_tick_3:                  ; fuel sub-counter: $39 += $10 (BCD), wrapping
    lda ZP_FUEL_SUBCOUNTER          ; Fuel sub-counter (BCD)
    clc
    adc #$10
    bcs @fuel_tick_4
    sta ZP_FUEL_SUBCOUNTER          ; Fuel sub-counter (BCD)
@fuel_tick_4:                  ; advance gauge X; tick-phase gate for dec/inc of fuel
    inx
    tya
    and #$08
    beq @fuel_tick_6
    inx
    bcs @fuel_tick_5
    lda ZP_FUEL_GAUGE_VALUE         ; Fuel display
    sec
    sbc ZP_FUEL_SUBCOUNTER          ; Fuel sub-counter (BCD)
    bcs @fuel_tick_9
@fuel_tick_5:                  ; dec fuel remaining ($67)
    dec ZP_FUEL_REMAINING           ; Fuel remaining
    bne @fuel_tick_9
@fuel_tick_6:                  ; refuel / BCD-add path (carry-dependent)
    bcs @fuel_tick_8
    lda ZP_FUEL_GAUGE_VALUE         ; Fuel display
    bit ZP_FUEL_BIT_TEST
    bpl @fuel_tick_7
    lda #$FF
@fuel_tick_7:                  ; BCD-add the sub-counter into the display
    adc ZP_FUEL_SUBCOUNTER          ; Fuel sub-counter (BCD)
    bcc @fuel_tick_9
@fuel_tick_8:                  ; inc fuel remaining ($67)
    inc ZP_FUEL_REMAINING           ; Fuel remaining
@fuel_tick_9:                  ; store fuel display ($68)
    sta ZP_FUEL_GAUGE_VALUE         ; Fuel display
@fuel_tick_10:                 ; store fuel-gauge X ($6E); start rocket X ($69) compute
    stx ZP_FUEL_GAUGE_BASE_X
    ldx ZP_PLAYER_SPEED
    tya
    lsr a
    bcs @fuel_tick_12
@fuel_tick_11:                       ; rocket X adjust (+$02)
    txa
    adc #$02
    bcc @fuel_tick_14
    bcs @fuel_tick_15
@fuel_tick_12:                       ; rocket X bit ops (phase from $18)
    lsr a
    bcc @fuel_tick_13
    txa
    asl a
    bcc @fuel_tick_11
    beq @fuel_tick_15
@fuel_tick_13:                 ; if $69 >= $41, subtract $02 and store
    txa
    cmp #$41
    bcc @fuel_tick_15
    sbc #$02
@fuel_tick_14:                       ; store rocket X ($69)
    sta ZP_PLAYER_SPEED
@fuel_tick_15:                       ; rocket fire/move dispatch (active $66 / fire $19)
    lda ZP_ROCKET_STATE
    bne @fuel_tick_16
    lda ZP_JOY_FIRE_LATCH
    bne @fuel_tick_17
    lda #$01
    sta VIC_SPR_COL1
    lda #$20
    sta ZP_AUDIO_SWEEP_2
    lda #$C4
@fuel_tick_16:                 ; rocket Y ($D003, stepped up) + shape select ($D5 in-flight)
    sec
    sbc #$04
    sta VIC_SPR1_Y                  ; VIC-II: Sprite 1 Y
    ldy #$D5
    cmp #$31
    bcs @fuel_tick_18
@fuel_tick_17:                 ; hide rocket: state $00, pointer $40 (empty)
    lda #$00
    ldy #$40
@fuel_tick_18:                 ; store rocket state ($66) + shape pointer to all 4 screens
    sta ZP_ROCKET_STATE
    sty $43F9
    sty $47F9
    sty $4BF9
    sty $4FF9
    rts

; ============================================================
; OBJECT_UPDATE — Main per-frame object update (game logic core)
; The heart of the game. Each frame it advances all 12 objects and
; resolves the gameplay events they trigger: movement, fuel pickup and
; refuel, player (tank/jet) collision, scoring, and extra lives. Ends with
; an RTS back to @main_frame; FUEL_DISPLAY ($9BC5) is a separate per-frame JSR, not a fall-through.
;
; Called from @main_frame ($8675) as one of the per-frame JSRs.
;
; Control flow (multi-phase):
;   1. Entry (X=$05): scan the upper object flags ($EA..$EF, bit 1); if
;      the rocket-clear condition is met, hide the player rocket
;      (sprite 1: $66=0, Y=$D003=0, pointer $40) and jump to the
;      fuel-gauge routing (_NEXT_6).
;   2. Object loop: for each object, derive its motion from the flag
;      bits (direction/speed -> $E0) and dispatch by type ($90,y):
;        - FUEL (OBJ_TYPE_FUEL): refuel — BCD-increment the fuel gauge
;          ($71/$72 += 1, SED), then the software refuel-precision check
;          (tank P/X $46/$47 vs the refuel-pad X $DE, near/far windows
;          REFUEL_Y_NEAR/_FAR) gates the bonus.
;        - BONUS (OBJ_TYPE_BONUS): award extra lives ($6B += 2), latch the
;          life audio ($89/$8A).
;        - enemy/crosser/tank: latch the last-hit type ($057D) for the
;          score lookup, store the motion ($E0) into the type slot
;          ($90,y), reset the per-object counter ($0596,y = $06), and
;          init the sweep audio ($8B).
;   3. Fuel-gauge routing: compare the gauge X ($6E) against
;      FUEL_GAUGE_X to pick the bullet / extra-life branch.
;   4. Bullet & collision flags: scan objects for the fire ($08) / hit
;      ($04) / tank ($10) flags; latch $05A5 on a qualifying hit.
;   5. Exit: OBJECT_UPDATE_EXIT (rts; returns to @main_frame, not a fall-through).
;
; ZP vars: $E4,y/$F0,y object flags/Y, $90,y object type (motion
;   slot), $0A,y object Y, $71/$72 fuel BCD, $6B extra lives, $6C
;   life/fuel threshold, $057D last-hit enemy type, $05A5 hit latch,
;   $46/$47 tank P/X, $DE refuel-pad X, $61 refuel counter, $6E
;   fuel-gauge X, $89/$8A/$8B audio, $0596,y object counter, $E0
;   motion temp.
; Side effects: VIC-II $D003 (sprite 1 Y) + sprite-1 pointer slots
;   ($43F9/$47F9/$4BF9/$4FF9); SID audio ($89/$8A/$8B); fuel/score BCD.
; ============================================================
OBJECT_UPDATE:                      ; entry: X=$05; scan upper flags, clear rocket if set
    ldx #$05
OBJECT_UPDATE_ENTRY:                ; scan upper object flags ($EA..$EF, bit 1)
    lda ZP_OBJECT_STATE+6,x
    and #$02
    beq OBJECT_UPDATE_LOOP_2
OBJECT_UPDATE_LOOP:                 ; rocket-clear met: hide player rocket (sprite 1)
    lda #$00
    sta ZP_ROCKET_STATE
    sta VIC_SPR1_Y                  ; VIC-II: Sprite 1 Y
    lda #$40
    sta $43F9
    sta $47F9
    sta $4BF9
    sta $4FF9
    jmp OBJECT_UPDATE_NEXT_6

OBJECT_UPDATE_LOOP_2:               ; continue the flag scan (X down to 0)
    dex
    bpl OBJECT_UPDATE_ENTRY
    ldx #$05
OBJECT_UPDATE_TYPE_CHECK:           ; per-object: derive motion, dispatch by type
    lda ZP_OBJECT_STATE,x
    and #$02
    beq @object_update_fuel_check
    lda ZP_OBJECT_STATE,x
    asl a
    bcc @object_update_move
    ldy ZP_OBJECT_LIVE_FLAG,x       ; Object flag (Y for $90 type)
    lda #$02
    bne @object_update_move_2
@object_update_move:           ; motion: speed/direction -> $E0 (Y from $F6,x)
    asl a
    bcc @object_update_fuel_check_2
    ldy ZP_OBJ_YVEL,x
    lda #$04
@object_update_move_2:         ; store motion ($E0); fetch object type ($90,y)
    sta ZP_MOTION_TEMP              ; Motion temp
    cpy #NUM_OBJECTS
    bcs OBJECT_UPDATE_NEXT_5
    lda ZP_OBJECT_TYPE_A,y
@object_update_fuel_check:     ; type gate: crosser or above?
    cmp #OBJ_TYPE_CROSSER
@object_update_fuel_check_2:   ; fuel-type check -> refuel, else next object
    bcc OBJECT_UPDATE_NEXT_5
    cmp #OBJ_TYPE_FUEL
    bne OBJECT_UPDATE_NEXT_2
OBJECT_UPDATE_FUEL_BCD:             ; refuel: BCD-increment the fuel gauge ($71/$72)
    lda #$17
    sta ZP_REFUEL_CTR
    sed
    clc
    lda ZP_FUEL_BCD_LO              ; Fuel BCD lo
    adc #$01
    sta ZP_FUEL_BCD_LO              ; Fuel BCD lo
    lda ZP_FUEL_BCD_HI              ; Fuel BCD hi
    adc #$00
    sta ZP_FUEL_BCD_HI              ; Fuel BCD hi
    cld
    inc ZP_RIVER_ROTATE
    lda ZP_OBJECT_STATE,x
    and #$20
    beq @object_update_refuel_sw
    lda ZP_OBJECT_STATE,x
    and #$C0
    beq @object_update_refuel_sw
    lda #$D8
    sta ZP_TANK_SHAPE_FRAME         ; Tank P
    lda #$10
    ldx LAST_HIT_LATCH
    beq OBJECT_UPDATE_NEXT_3
    lda #$00
    beq OBJECT_UPDATE_NEXT_3
@object_update_refuel_sw:      ; refuel precision: fuel not yet out?
    lda ZP_FUEL_BCD_HI              ; Fuel BCD hi
    bne @object_update_refuel_sw_2
    lda ZP_FUEL_BCD_LO              ; Fuel BCD lo
    cmp #FUEL_OUT_MIN
    bcc OBJECT_UPDATE_NEXT_2
@object_update_refuel_sw_2:    ; refuel precision: tank X in window?
    lda ZP_TANK_SHAPE_FRAME         ; Tank P
    cmp #PLAYER_X_REFUEL
    bcs @object_update_end_obj
    lda ZP_REFUEL_X
    sec
    sbc ZP_TANK_X                   ; Tank X
    cmp #REFUEL_Y_NEAR
    jmp OBJECT_UPDATE_NEXT

@object_update_end_obj:        ; refuel precision (far window): |tankX - pickupY|
    lda ZP_TANK_X                   ; Tank X
    sbc ZP_REFUEL_X
    cmp #REFUEL_Y_FAR
OBJECT_UPDATE_NEXT:                 ; within refuel window? -> count the pickup ($61)
    bcs OBJECT_UPDATE_NEXT_2
    inc ZP_BULLET_STATE
OBJECT_UPDATE_NEXT_2:               ; last-hit type: from $05A5 or the object
    lda LAST_HIT_LATCH
    bne OBJECT_UPDATE_NEXT_4
    lda ZP_OBJECT_TYPE_A,y
OBJECT_UPDATE_NEXT_3:               ; store last-hit enemy type ($057D)
    sta LAST_HIT_TYPE               ; Last hit enemy type
OBJECT_UPDATE_NEXT_4:               ; write object type/speed + sweep-audio init
    lda ZP_MOTION_TEMP              ; Motion temp
    sta ZP_OBJECT_TYPE_A,y
    lda #$06
    sta OBJECT_LIFETIME,y
    lda #AUDIO_SWEEP_INIT
    sta ZP_AUDIO_SWEEP_1
    jmp OBJECT_UPDATE_LOOP

OBJECT_UPDATE_NEXT_5:               ; object loop: next object, else exit to gauge
    dex
    bmi OBJECT_UPDATE_NEXT_6
    jmp OBJECT_UPDATE_TYPE_CHECK

OBJECT_UPDATE_NEXT_6:               ; fuel-gauge X routing (near gauge? bullet : tank)
    lda ZP_FUEL_GAUGE_BASE_X
    sec
    sbc #FUEL_GAUGE_X
    cmp #$03
    bcc @object_update_next_7
    jmp OBJECT_UPDATE_NEXT_20

@object_update_next_7:         ; bullet/extra-life scan: start at object 1
    ldx #$01
@loop_object_update_next_8:         ; per-object: fire flag ($08) / active ($01) check
    lda ZP_OBJECT_STATE,x
    and #$08
    bne @object_update_next_17
    lda ZP_OBJECT_STATE,x
    and #$01
    beq @object_update_next_16
    lda ZP_OBJECT_STATE,x
    asl a
    bcc @object_update_next_10
    ldy ZP_OBJECT_LIVE_FLAG,x       ; Object flag (Y for $90 type)
    lda #$02
    bne @object_update_next_11
@object_update_next_10:        ; bullet motion: speed/direction -> $E0
    asl a
    bcc @object_update_next_16
    lda #$04
    ldy ZP_OBJ_YVEL,x
@object_update_next_11:        ; store motion; dispatch by type (bonus/enemy)
    sta ZP_MOTION_TEMP              ; Motion temp
    cpy #NUM_OBJECTS
    bcs @object_update_next_16
    lda ZP_OBJECT_TYPE_A,y
    cmp #OBJ_TYPE_BONUS
    bcc @object_update_next_14
    bne @object_update_next_17
    lda ZP_EXTRA_LIVES
    adc #$02
    ldx #$04
    bcc @object_update_next_12
    lda #$FF
    sta ZP_GO_CHECK_VALUE
    ldx #$03
@object_update_next_12:        ; bonus: store extra lives ($6B), latch life audio
    sta ZP_EXTRA_LIVES
    cpx $89
    beq @object_update_next_13
    stx ZP_AUDIO_FREQ_HI
    lda #$08
    sta ZP_AUDIO_FREQ_LO            ; Audio freq lo (ROR)
@object_update_next_13:        ; bonus done -> exit OBJECT_UPDATE
    jmp OBJECT_UPDATE_EXIT

@object_update_next_14:        ; fuel type ($0E): latch, route to refuel BCD
    cmp #$0E
    bcc @object_update_next_15
    sta LAST_HIT_LATCH
    jmp OBJECT_UPDATE_FUEL_BCD

@object_update_next_15:        ; enemy hit ($07-$0D): type/speed/audio, latch $05A5
    cmp #$07
    bcc @object_update_next_17
    lda ZP_MOTION_TEMP              ; Motion temp
    sta ZP_OBJECT_TYPE_A,y
    lda #$06
    sta OBJECT_LIFETIME,y
    lda #AUDIO_SWEEP_INIT
    sta ZP_AUDIO_SWEEP_1
    sta LAST_HIT_LATCH
    jmp OBJECT_UPDATE_EXIT

@object_update_next_16:        ; bullet scan: next object
    dex
    bpl @loop_object_update_next_8
@object_update_next_17:        ; hit-flag scan: start at object 1
    ldx #$01
@loop_object_update_next_18:        ; per-object: hit flag ($04) -> latch $05A5
    lda ZP_OBJECT_STATE+6,x
    and #$04
    beq @object_update_next_19
    sta LAST_HIT_LATCH
    jmp OBJECT_UPDATE_EXIT

@object_update_next_19:        ; hit scan: next object
    dex
    bpl @loop_object_update_next_18
OBJECT_UPDATE_NEXT_20:              ; tank branch: refuel count gate, then tank scan
    lda ZP_BULLET_STATE
    bmi OBJECT_UPDATE_EXIT
    cmp #$11
    bcc OBJECT_UPDATE_EXIT
    ldx #$05
@object_update_next_21:              ; per-object: tank flag ($10) check
    lda ZP_OBJECT_STATE,x
    and #$10
    beq @object_update_next_24
    lda ZP_OBJECT_STATE,x
    lsr a
    bcc @object_update_next_22
    lda #$FF
    sta LAST_HIT_LATCH
    bne OBJECT_UPDATE_EXIT
@object_update_next_22:        ; tank motion: speed/direction -> $E0
    asl a
    asl a
    bcc @object_update_next_23
    ldy ZP_OBJECT_LIVE_FLAG,x       ; Object flag (Y for $90 type)
    lda #$02
    bne @object_update_next_25
@object_update_next_23:        ; tank motion (alt speed) -> $E0
    asl a
    bcc @object_update_next_24
    ldy ZP_OBJ_YVEL,x
    lda #$04
    bne @object_update_next_25
@object_update_next_24:              ; tank scan: next object, else exit
    dex
    bpl @object_update_next_21
    bmi OBJECT_UPDATE_EXIT
@object_update_next_25:              ; store tank motion; crosser-or-above? update type
    sta ZP_MOTION_TEMP              ; Motion temp
    cpy #NUM_OBJECTS
    bcs OBJECT_UPDATE_EXIT
    lda ZP_OBJECT_TYPE_A,y
    cmp #OBJ_TYPE_CROSSER
    bcc @object_update_next_24
    lda ZP_MOTION_TEMP              ; Motion temp
    sta ZP_OBJECT_TYPE_A,y
    lda #$06
    sta OBJECT_LIFETIME,y
OBJECT_UPDATE_EXIT:                 ; exit: rts (returns to @main_frame; FUEL_DISPLAY $9BC5 is a separate JSR)
    rts

; ============================================================
; FUEL_DISPLAY — helicopter bullet display (sprite 3)
;Fires while object slot $62 holds the firing enemy (type $0A/$0B)
;on screen ($D0 >= $3B), and the game is active ($37.7 set) or the
;round timer $86 == 0. In-game the firing
;enemy renders as a HELICOPTER on both enemy slots (sprite 6
;P=$F6/$F7, sprite 7 P=$DD/$DE). $8E is an 8-frame fire cooldown
;(decremented once per frame by the audio dispatch); while $CF
;(bullet X) is nonzero it advances +$02/-$02 per frame (side picked
;from bit $08 of the object's $51,x). Sprite 3: X = 2*$CF, Y =
;object Y ($D0), pointer $F8 (ENEMY_BULLET, 3-px horizontal dash)
;or $40 when hidden. Any object 6-11 with flag $08 clears the
;bullet. Tail: while the bullet is active, object flags $E4/$E5 are
;tested and $05A5 latched when (flag AND $09) == $09.
; NOTE: there are TWO distinct enemy-bullet assets. This routine
;drives the HELICOPTER bullet on sprite 3 (P=$F8, 3-px dash). The
;TANK is a separate object on its own dedicated slot — sprite 5,
;pointer from ZP $46 (TANK P=$B6/$B7 right / $B8/$B9 left,
;written at $8EF3 @loop_tank_sprite_20) — and fires its OWN bullet on
;sprite 4 (P=$BA 2x2 block / $BB 5x5 muzzle blob, written at
;$8FA6 @tank_bullet_10). The tank never passes through the
;SPR7_SHAPE_PTR/AA9B enemy pointer tables; it has a dedicated slot,
;which is why it is absent from those tables. The tank's driving
;code is labeled TANK_SPRITE_*/TANK_BULLET_* (formerly PLAYER_*).
; ============================================================
FUEL_DISPLAY:
    ldx ZP_SPAWN_COUNT
    cpx #NUM_OBJECTS
    bcs @fuel_display_2
    lda ZP_OBJECT_TYPE_A,x
    and #$0E
    cmp #$0A
    bne @fuel_display_2
    lda ZP_SPR3_Y
    cmp #$3B
    bcs @fuel_display_3
@fuel_display_2:
    lda #$00
    jmp FUEL_DISPLAY_9

@fuel_display_3:
    bit ZP_GAME_ACTIVE_FLAG         ; Game active flag
    bmi @fuel_display_4
    lda ZP_LEVEL_TIMER              ; Level timer
    bne @fuel_display_2
@fuel_display_4:
    lda ZP_OBJECT_STATE+11
    ora ZP_OBJECT_STATE+10
    ora ZP_OBJECT_STATE+9
    ora ZP_OBJECT_STATE+8
    ora ZP_OBJECT_STATE+7
    ora ZP_OBJECT_STATE+6
    and #$08
    beq @fuel_display_5
    lda #$00
    sta ZP_EXPLODE_STATE
    beq FUEL_DISPLAY_9
@fuel_display_5:
    lda ZP_EXPLODE_STATE
    bne @fuel_display_7
    lda ZP_AUDIO_SWEEP_4
    bne FUEL_DISPLAY_END
    ldy #$08
    sty ZP_AUDIO_SWEEP_4
    lda ZP_OBJECT_MOVE_BIT,x
    and #$08
    beq @fuel_display_6
    ldy #$F8
@fuel_display_6:
    tya
    clc
    adc ZP_OBJECT_X,x
    sta ZP_EXPLODE_STATE
    jmp FUEL_DISPLAY_9

@fuel_display_7:
    ldy #$02
    lda ZP_OBJECT_MOVE_BIT,x
    and #$08
    beq @fuel_display_8
    ldy #$FE
@fuel_display_8:
    tya
    clc
    adc ZP_EXPLODE_STATE
    sta ZP_EXPLODE_STATE
FUEL_DISPLAY_9:
    asl a
    sta VIC_SPR3_X                  ; VIC-II: Sprite 3 X
    lda VIC_SPRX_MSB                ; VIC-II: Sprite X MSB (bit8)
    and #$F7
    bcc @fuel_display_10
    ora #$08
@fuel_display_10:
    sta VIC_SPRX_MSB                ; VIC-II: Sprite X MSB (bit8)
    lda ZP_SPR3_Y
    cmp #$D3
    bcc @fuel_display_12
    lda #$00
    sta ZP_EXPLODE_STATE
    sta ZP_SPR3_Y
@fuel_display_12:
    sta VIC_SPR3_Y                  ; VIC-II: Sprite 3 Y
    ldy #$F8
    lda ZP_EXPLODE_STATE
    bne @fuel_display_13
    ldy #$40
@fuel_display_13:
    sty $43FB
    sty $47FB
    sty $4BFB
    sty $4FFB
    lda ZP_EXPLODE_STATE
    beq FUEL_DISPLAY_END
    ldy #$01
    ldy #$01
@loop_fuel_display_14:
    lda ZP_OBJECT_STATE,y
    and #$09
    cmp #$09
    bne @fuel_display_15
    sta LAST_HIT_LATCH
    beq FUEL_DISPLAY_END
@fuel_display_15:
    dey
    bpl @loop_fuel_display_14
FUEL_DISPLAY_END:
    rts

; DATA: three audio lookup tables read via `lda IRQ_STUB,x` /
; `lda IRQ_STUB_2,y` / `lda IRQ_STUB_3,y` by the audio dispatch in
; code/audio.asm.
IRQ_STUB:
    .byte   $00,$81,$84,$82
IRQ_STUB_2:
    .byte   $40,$30,$26,$20
IRQ_STUB_3:
    .byte   $DE,$B9,$9A,$80,$6B,$59,$4A,$3E
    .byte   $34,$2B,$24,$1E,$19,$15,$11,$0E
    .byte   $0C
