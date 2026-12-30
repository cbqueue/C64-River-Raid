; ============================================================
; PLAYER_PHYSICS ($8C03-$8C7F) — per-zone object spawn-parameter setup,
; the terminal tail of RIVER_SCROLL. The legacy label is a misnomer: this
; is not tank or player movement. It (a) advances/stores the $63 position
; counter used for spawn placement, and (b) — only in zone 0 with $BB bit5
; set and $32 bit7 clear — derives per-object spawn parameters from the
; SPAWN_KIND / SPAWN_Y_OFFSET / SPAWN_ZONE_MAX / SPAWN_X_SELECT tables.
;
; Three entry points, all falling through to the shared rts at _12:
;   PLAYER_PHYSICS_ENTRY ($8C03)  object-present path (@river_scroll_48/50):
;                                 X = $63+1, store $63, then spawn params.
;   PLAYER_PHYSICS_2   ($8C06)    store-player-X path (@river_scroll_24/47):
;                                 store the caller's X to $63, then params.
;   PLAYER_PHYSICS_3   ($8C08)    no-spawn path (@river_scroll_36/51): skip
;                                 the $63 store and run the spawn-param gate.
;
; Spawn-parameter gate (else jump to the _11 tail): $32.7 must be clear,
; $3D (zone) must be 0, and $BB bit5 set. Index X is then chosen by:
;   $70 even                -> X = min($6F width, $3A min-bound)
;   $70 odd                 -> X = $B9&$07; if SPAWN_X_SELECT,X >= 0 use it,
;                              else X = min($6F, $3A)
; Min-path only: clamp X >= 2; if $3B.7 set, require X >= 5 and add $0B (11).
; The odd-$70 table-hit path jumps straight to @player_physics_7,
; bypassing both clamps. The results:
;   $CD/$44 base = SPAWN_X_SELECT,X on the odd-$70 table hit, else
;   SPAWN_KIND,X  (spawn kind)   $CC = SPAWN_Y_OFFSET,X
;   $CE = SPAWN_ZONE_MAX,X
;   $44 = (base [+ eor #$80 when $63 is in the outer window]) + 1
;   $CA = TITLE_WAIT_START,2*SPAWN_Y_OFFSET   $CB = TITLE_WAIT_START+1,2*SPAWN_Y_OFFSET
; Tail (_11): if $44 is a small positive value but $CD == 0, $44 is cleared.
; ============================================================
PLAYER_PHYSICS_ENTRY:              ; object-present: X = $63+1, then store $63
    ldx ZP_STAGE_FUEL_RAW
    inx
PLAYER_PHYSICS_2:                   ; store the caller's X to $63 (no bump), then spawn params
    stx ZP_STAGE_FUEL_RAW
PLAYER_PHYSICS_3:                   ; spawn-param gate: needs $32.7=0, $3D==0, $BB.5=1, else _11
    bit ZP_ROTATE_STATE_FLAG
    bmi @player_physics_11
    lda ZP_ZONE_COUNTER             ; Zone counter (0-31)
    bne @player_physics_11
    lda ZP_STAGE_BANK_CLASS
    and #$20
    beq @player_physics_11
    lda ZP_PHASE_COUNTER
    lsr a
    bcc @player_physics_4
    lda ZP_STAGE_RIVER_WIDTH
    and #$07
    tax
    lda SPAWN_X_SELECT,x
    bpl @player_physics_7
@player_physics_4:             ; X = min($6F width, $3A min-bound)
    ldx ZP_RIVER_WIDTH_ZONE
    cpx $3A
    bcc @player_physics_5
    ldx ZP_WIDTH_MIN_BOUND
@player_physics_5:             ; clamp X >= 2; if $3B.7 set need X >= 5 else X += $0B
    cpx #$02
    bcc @player_physics_11
    bit ZP_RIVER_EDGE_STATE
    bpl @player_physics_6
    cpx #$05
    bcc @player_physics_11
    txa
    adc #$0A
    tax
@player_physics_6:             ; A = SPAWN_KIND,X (spawn kind, also -> $CD)
    lda SPAWN_KIND,x
@player_physics_7:             ; store $CD/$CC/$CE from SPAWN_* tables, then $44 + $CA/$CB
    sta ZP_SPAWN_KIND
    lda SPAWN_Y_OFFSET,x
    sta ZP_SPAWN_Y_OFF
    tax
    lda SPAWN_ZONE_MAX,x
    sta ZP_SPAWN_ZONE_LIMIT
    ldy ZP_STAGE_FUEL_RAW
    lda ZP_STAGE_BANK_CLASS
    and #$80
    bmi @player_physics_8
    cpy #$29
    bcc @player_physics_10
    bcs @player_physics_9
@player_physics_8:             ; $BB.7 path: no high-bit toggle when $63 >= 0x18
    cpy #$18
    bcs @player_physics_10
@player_physics_9:             ; toggle A high bit (eor #$80) for the outer $63 window
    eor #$80
@player_physics_10:            ; $44 = A+1; $CA/$CB = TITLE_WAIT_START(+1),2X
    clc
    adc #$01
    sta ZP_SCROLL_VARIANT
    txa
    asl a
    tax
    lda TITLE_WAIT_START,x
    sta ZP_SCATTER_SRC_LO
    lda TITLE_WAIT_START+1,x
    sta ZP_SCATTER_SRC_HI
@player_physics_11:            ; tail: cancel $44 if small-positive but $CD==0
    lda ZP_SCROLL_VARIANT
    beq @player_physics_12
    bmi @player_physics_12
    lda ZP_SPAWN_KIND
    bne @player_physics_12
    sta ZP_SCROLL_VARIANT
@player_physics_12:            ; rts
    rts
