; ============================================================
; AUDIO_DISPATCH — Per-frame SID sound dispatcher
; Drives the three SID voices from the audio-state counter ($D4:
; 0=silence, 1=engine, 2=boom, 3=fuel) and the ROR-swept frequency
; ($89 hi / $8A lo). Each frame it advances the active sound and writes
; the voice registers:
;   - Silence (state 0): if the engine is still running ($33 < 2) run the
;     engine sweep, otherwise mute V1 ($D404=0).
;   - Engine sweep (@audio_engine_sweep): the continuous engine tone — the
;     $89/$8A frequency is ROR-rotated each frame; when $8A decrements to 0
;     it clears $89 and continues to the voice chain; a subsequent call
;     with $89 == 0 enters the explosion.
;   - Explosion (@audio_explosion): a descending burst built from the level
;     timer ($86), extra lives ($6B) and $6C; selects the V1 frequency and
;     waveform via the IRQ_STUB tables.
;   - Fuel/boom (state 2): trigger the fuel-pickup sound (V1 freq), then
;     continue down the voice-write chain.
; The voice-write tail configures V1/V2/V3 (frequency, control,
; envelope) using the $8B-$8E sweep counters, the $18 direction bits
; 0-1 as a tick phase, and the CIA1 Timer-A bit ($DC04) for timing,
; then falls through to AUDIO_V3_TAIL ($9DF3), which sets the V3
; waveform / sus-rel and RTS-returns.
;
; Called once per frame from the main audio path (and its state-2 copy,
; AUDIO2_DISPATCH $BC8F).
;
; ZP vars: $D4 audio state, $89/$8A audio freq (ROR), $8B/$8C/$8D/$8E/
;   $8F sweep counters, $33 frame phase (0/1 -> engine sweep, >=2 -> mute),
;   $6B extra lives, $6C life/fuel threshold, $86 level timer, $61 bullet
;   state, $69 rocket X, $18 direction byte (bits 0-1 as tick phase),
;   $E1/$E2/$E3 voice latches, $B4 explosion temp.
; Side effects: SID $D401/$D404/$D406 (V1), $D408/$D40B/$D40D (V2),
;   $D40F/$D412/$D414 (V3); reads CIA1 Timer A lo ($DC04).
; ============================================================
AUDIO_DISPATCH:                     ; entry: dispatch by audio state ($D4)
    lda ZP_AUDIO_STATE              ; Audio state (0=silence,1=eng,2=boom,3=fuel)
    beq @audio_dispatch_4
    cmp #$02
    bne @audio_dispatch
    ldx #$AF
    ldy #$20
    dec ZP_AUDIO_STATE              ; Audio state (0=silence,1=eng,2=boom,3=fuel)
    jmp AUDIO_FUEL_PICKUP_4

@audio_dispatch:               ; engine/fuel state: decrement; if it reaches 0, fall into @audio_dispatch_5
    dec ZP_AUDIO_STATE              ; Audio state (0=silence,1=eng,2=boom,3=fuel)
    ldx #$00
    beq @audio_dispatch_5
@audio_dispatch_4:             ; silence path: engine sweep if running, else mute V1
    lda ZP_FRAME_PHASE
    cmp #$02
    bcc @audio_engine_sweep
    ldx #$00
    stx SID_V1_CTRL                 ; SID: V1 control
@audio_dispatch_5:             ; V2 ctrl = 0 ($D40B); hand off to AUDIO_V3_TAIL
    stx SID_V2_CTRL                 ; SID: V2 control
    jmp AUDIO_V3_TAIL

@audio_engine_sweep:           ; engine ROR sweep: rotate $89/$8A frequency
    ldy #$03
    lda ZP_AUDIO_FREQ_LO            ; Audio freq lo (ROR)
    ldx ZP_AUDIO_FREQ_HI
    beq @audio_explosion
    dex
    beq @audio_engine_sweep_2
    ldy #$3F
    cpx #$02
    bcs @audio_engine_sweep_3
    ldy #$03
@audio_engine_sweep_2:         ; sweep: ROR-rotate the frequency
    sec
    ror a
    tax
    bne @audio_engine_sweep_5
@audio_engine_sweep_3:         ; sweep: phase select
    beq @audio_engine_sweep_4
    ldy #$20
@audio_engine_sweep_4:         ; sweep: add the $A0 offset
    clc
    adc #$A0
    tax
@audio_engine_sweep_5:         ; sweep: dec $8A, wrap $89 to 0 when done
    dec ZP_AUDIO_FREQ_LO            ; Audio freq lo (ROR)
    bne AUDIO_FUEL_PICKUP_4
    lda #$00
    sta ZP_AUDIO_FREQ_HI
    beq AUDIO_FUEL_PICKUP_4
@audio_explosion:              ; explosion: descending burst (level timer / lives / $6C)
    lda ZP_LEVEL_TIMER              ; Level timer
    bne AUDIO_FUEL_PICKUP_5
    lda ZP_EXTRA_LIVES
    cmp #$40
    bcs @audio_fuel_pickup_2
    ldy ZP_AUDIO_FREQ_LO            ; Audio freq lo (ROR)
    bne @audio_explosion_2
    ldy #$3F
@audio_explosion_2:            ; explosion: step the frequency down
    dey
    sty ZP_AUDIO_FREQ_LO            ; Audio freq lo (ROR)
    ldx ZP_GO_CHECK_VALUE
    stx ZP_GEN_PTR_LO
    cmp #$04
    bcs @audio_explosion_3
    rol ZP_GEN_PTR_LO
    rol a
    rol ZP_GEN_PTR_LO
    rol a
    adc #$08
    asl a
    bne @audio_fuel_pickup
@audio_explosion_3:            ; explosion: high-frequency branch (ROL build)
    cpy #$1C
    bcc @audio_fuel_pickup_2
    tya
    eor #$FF
    sbc #$A8
@audio_fuel_pickup:            ; fuel/boom: V1 frequency (from explosion Y)
    tay
    ldx #$AF
    bne AUDIO_FUEL_PICKUP_4
@audio_fuel_pickup_2:          ; fuel/boom: V1 frequency (rocket-X derived)
    lda ZP_PLAYER_SPEED
    lsr a
    lsr a
    lsr a
    lsr a
    sec
    adc #$0D
    tay
    lda ZP_AUDIO_COUNTER
    cmp #$15
    bcs @audio_fuel_pickup_3
    inc ZP_AUDIO_COUNTER
    tay
@audio_fuel_pickup_3:          ; fuel/boom: V1 frequency (tick-phase table)
    lda ZP_JOY_DIR
    and #$03
    tax
    lda IRQ_STUB,x
    tax
AUDIO_FUEL_PICKUP_4:                ; write V1 frequency hi ($D401)
    sty SID_V1_FREQ_HI              ; SID: V1 freq hi
AUDIO_FUEL_PICKUP_5:                ; select V1 control from the frequency nibble
    txa
    and #$0F
    asl a
    asl a
    asl a
    asl a
    cmp ZP_V1_WAVEFORM
    beq @audio_fuel_pickup_6
    bcc @audio_fuel_pickup_6
    ldy #$00
    sty SID_V1_CTRL                 ; SID: V1 control
@audio_fuel_pickup_6:          ; latch V1 waveform ($E1), write $D406, pick V1 control
    sta ZP_V1_WAVEFORM
    sta SID_V1_SR                   ; SID: V1 sus/rel
    ldy #$81
    txa
    and #$F0
    cmp #$80
    beq @audio_fuel_pickup_7
    ldy #$11
    cmp #$A0
    beq @audio_fuel_pickup_7
    ldy #$00
@audio_fuel_pickup_7:          ; write V1 control ($D404); step $8C sweep counter
    sty SID_V1_CTRL                 ; SID: V1 control
    ldx ZP_AUDIO_SWEEP_2
    beq @audio_fuel_pickup_8
    dec ZP_AUDIO_SWEEP_2
    txa
    ldx #$AA
@audio_fuel_pickup_8:          ; step $8B sweep counter; add CIA1 Timer A lo bit 0 (+1/+2) to the V2 freq value
    ldy ZP_AUDIO_SWEEP_1
    beq @audio_fuel_pickup_9
    dec ZP_AUDIO_SWEEP_1
    tya
    lsr a
    and #$0F
    clc
    adc #$80
    tax
    lda CIA1_TA_LO                  ; CIA1: Timer A lo
    and #$01
    clc
    adc #$01
@audio_fuel_pickup_9:          ; step $8D sweep counter; V2 waveform from X ($8D low nibble + $A0), V2 freq hi from IRQ_STUB_2,y
    ldy ZP_AUDIO_SWEEP_3
    beq @audio_fuel_pickup_10
    dey
    sty ZP_AUDIO_SWEEP_3
    tya
    and #$0F
    clc
    adc #$A0
    tax
    tya
    lsr a
    lsr a
    lsr a
    lsr a
    tay
    lda IRQ_STUB_2,y
@audio_fuel_pickup_10:         ; write V2 freq hi ($D408); waveform edge check ($E2), pulse V2 ctrl ($D40B)
    sta SID_V2_FREQ_HI
    txa
    and #$0F
    asl a
    asl a
    asl a
    asl a
    cmp ZP_V2_WAVEFORM
    beq @audio_fuel_pickup_11
    bcc @audio_fuel_pickup_11
    ldy #$00
    sty SID_V2_CTRL                 ; SID: V2 control
@audio_fuel_pickup_11:         ; latch waveform ($E2), write V2 sus/rel ($D40D)
    sta ZP_V2_WAVEFORM
    sta SID_V2_SR
    ldy #$81
    txa
    and #$F0
    cmp #$80
    beq @audio_fuel_pickup_12
    ldy #$11
    cmp #$A0
    beq @audio_fuel_pickup_12
    ldy #$00
@audio_fuel_pickup_12:         ; write $D40B; step $8E sweep counter (game-active gate)
    sty SID_V2_CTRL                 ; SID: V2 control
    ldx ZP_AUDIO_SWEEP_4
    beq @audio_fuel_pickup_13
    dec ZP_AUDIO_SWEEP_4
    bit ZP_GAME_ACTIVE_FLAG         ; Game active flag
    bmi AUDIO_V3_TAIL
    txa
    clc
    adc #$86
    tax
    and #$0F
@audio_fuel_pickup_13:         ; game-active gate; bullet state ($61) -> pickup sound
    bit ZP_GAME_ACTIVE_FLAG         ; Game active flag
    bmi AUDIO_V3_TAIL
    ldy ZP_BULLET_STATE
    bmi @audio_voice3_write
    beq @audio_voice3_write
    cpy #$11
    bcs @audio_fuel_pickup_14
    lda IRQ_STUB_3,y
    ldx #$AC
    bne @audio_voice3_write
@audio_fuel_pickup_14:         ; CIA1 Timer A lo phase select ($DC04 & $07)
    ldx #$8C
    lda CIA1_TA_LO                  ; CIA1: Timer A lo
    and #$07
@audio_voice3_write:           ; write $D40F; fall through into AUDIO_V3_TAIL
    sta SID_V3_FREQ_HI              ; SID: V3 freq hi

; ============================================================
; CODE: AUDIO_V3_TAIL
; Tail of the state-1 audio routine; the state-2 copy at
; $BDF3-$BE1E (@audio2_v3_tail) is byte-identical. Entered via
; JMP ($9CB4 state-1 / $BCB4 state-2) and BIT $37 / BMI
; ($9DCB / $9DD6). Latches the low nibble of X into $E3 (muting V3
; when it steps up, and writing the V3 sus/rel register), then sets
; the V3 waveform from the high nibble of X ($80->$81, $A0->$11,
; else 0) and RTS-returns to the caller.
; ============================================================
AUDIO_V3_TAIL:
    txa
    and #$0F
    asl a
    asl a
    asl a
    asl a
    cmp ZP_V3_WAVEFORM
    beq @audio_v3_tail_2
    bcc @audio_v3_tail_2
    ldy #$00
    sty SID_V3_CTRL                 ; SID: V3 control
@audio_v3_tail_2:
    sta ZP_V3_WAVEFORM
    sta SID_V3_SR                   ; SID: V3 sus/rel
    ldy #$81
    txa
    and #$F0
    cmp #$80
    beq @audio_v3_tail_3
    ldy #$11
    cmp #$A0
    beq @audio_v3_tail_3
    ldy #$00
@audio_v3_tail_3:
    sty SID_V3_CTRL                 ; SID: V3 control
    rts
