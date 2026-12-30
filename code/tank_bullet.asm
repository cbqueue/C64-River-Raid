; ============================================================
; TANK_BULLET ($8F32-$8FCC) — fire + move the TANK's shell (sprite 4).
; Mislabeled PLAYER_MOVE_* elsewhere. Bullet state: $49 = P ($BA shell /
; $BB muzzle flash / $40 empty), $4B/$4A = 16-bit shell X (low/high),
; $4E = Y, $61 = bullet flight state/counter, $4D/$4C = X velocity
; (low/high).
;
; ENTRY: if the tank is empty ($46 == $40) or the bullet counter $61 has
; bit7 set, skip straight to the sprite write (_10). If $61 == 0 (no shell
; in flight) and Tank Y >= $3C, FIRE: new shell at (Tank X +- $07, Tank Y -
; $04), X offset sign from the tank facing ($46 vs PLAYER_X_REFUEL). If
; $61 != 0 (shell in flight), advance it: Y += SHELL_Y_STEP[$61], X += (or -=)
; $4D/$4C by facing; _7 flips it to a muzzle flash once $61 >= $11.
;
; _8/_9: tick the $61 counter; when it reaches $39 the shell is cleared
; ($49 = $40), or $61 = $FF (force skip) if the level timer $86 is running.
;
; _10/_11: sprite-4 write — $49 to the four $4xxC screen slots, Y ($4E ->
; $D009), X ($4A*2 -> $D008, $D010 bit4 set when X >= 128), rts.
; ============================================================
TANK_BULLET_ENTRY:                  ; fire-or-move gate: empty/active -> _10; $61==0 -> new shell; else _4
    ldy #$40
    cpy $46
    beq @tank_bullet_10
    lda ZP_BULLET_STATE
    bmi @tank_bullet_10
    bne @tank_bullet_4
    lda ZP_TANK_Y                         ; Tank Y
    cmp #$3C
    bcc @tank_bullet_10
    sec
    sbc #$04
    sta ZP_SHELL_Y
    lda #$00
    sta ZP_SHELL_X
    lda ZP_TANK_X                   ; Tank X
    ldx ZP_TANK_SHAPE_FRAME         ; Tank P
    cpx #PLAYER_X_REFUEL
    bcs @tank_bullet_2
    adc #$07
    bcc @tank_bullet_3
@tank_bullet_2:                ; new shell X = Tank X - $07 (facing left)
    sbc #$07
@tank_bullet_3:                ; jmp _6 (store new shell X)
    jmp @tank_bullet_6

@tank_bullet_4:                ; shell in flight: Y += SHELL_Y_STEP[$61]; X by facing; _7 at $61>=$11
    tax
    sec
    sbc #$11
    bcs @tank_bullet_7
    lda ZP_SHELL_Y
    adc SHELL_Y_STEP,x
    sta ZP_SHELL_Y
    lda ZP_SHELL_X
    ldx ZP_TANK_SHAPE_FRAME         ; Tank P
    cpx #PLAYER_X_REFUEL
    bcs @tank_bullet_5
    adc ZP_Y_VELOCITY
    sta ZP_SHELL_X
    lda ZP_SHELL_Y_ACC
    adc ZP_X_VELOCITY
    jmp @tank_bullet_6

@tank_bullet_5:                ; facing left: X -= velocity ($4D/$4C)
    sbc ZP_Y_VELOCITY
    sta ZP_SHELL_X
    lda ZP_SHELL_Y_ACC
    sbc ZP_X_VELOCITY
@tank_bullet_6:                ; store X; Y=$BA shell; -> _8 (tick counter)
    sta ZP_SHELL_Y_ACC
    ldy #$BA
    bne @tank_bullet_8
@tank_bullet_7:                ; shell expired: Y = $BB + (A>>3) (muzzle flash frame)
    lsr a
    lsr a
    lsr a
    clc
    adc #$BB
    tay
@tank_bullet_8:                ; tick $61; at >= $39 clear ($40) or $FF if level timer running
    ldx ZP_BULLET_STATE
    inx
    cpx #$39
    bcc @tank_bullet_9
    ldy #$40
    ldx #$00
    lda ZP_LEVEL_TIMER              ; Level timer
    beq @tank_bullet_9
    ldx #$FF
@tank_bullet_9:                ; store $61 (counter)
    stx ZP_BULLET_STATE
@tank_bullet_10:               ; sprite-4 write: $49 -> 4x $4xxC, then Y, then X
    sty ZP_SHELL_SHAPE_PTR
    sty $43FC
    sty $47FC
    sty $4BFC
    sty $4FFC
    lda ZP_SHELL_Y
    sta VIC_SPR4_Y                  ; VIC-II: Sprite 4 Y
    lda ZP_SHELL_Y_ACC
    clc
    asl a
    sta VIC_SPR4_X                  ; VIC-II: Sprite 4 X
    lda VIC_SPRX_MSB                ; VIC-II: Sprite X MSB (bit8)
    and #$EF
    bcc @tank_bullet_11
    ora #$10
@tank_bullet_11:               ; store $D010 (sprite 4 X MSB); rts
    sta VIC_SPRX_MSB                ; VIC-II: Sprite X MSB (bit8)
    rts

; SCATTER_COPY_OBJECTS..15 (kept under the original name): a generic 8-byte block
; COPY — source ($CA), dest ($B6), length $CC. Not tank code.
SCATTER_COPY_OBJECTS:               ; scatter copy: $CC bytes from ($CA) -> 8-byte-strided ($B6)
    ldy ZP_SPAWN_Y_OFF
    dey
    stx ZP_X_SAVE                   ; X save
    ldx #$00
@loop_player_move_13:               ; copy one byte; dest ($B6) += 8
    lda ($CA),y
    sta ($B6,x)
    lda #$08
    clc
    adc ZP_SCATTER_DEST_LO
    sta ZP_SCATTER_DEST_LO
    bcc @player_move_14
    inc ZP_SCATTER_DEST_HI
@player_move_14:               ; loop; then source ($CA) += $CC
    dey
    bpl @loop_player_move_13
    lda ZP_SCATTER_SRC_LO
    clc
    adc $CC
    sta ZP_SCATTER_SRC_LO
    bcc @player_move_15
    inc ZP_SCATTER_SRC_HI
@player_move_15:               ; $C3 += $CC; restore X; rts
    lda ZP_SPAWN_Y_OFF
    clc
    adc ZP_ENEMY_Y_OFFSET
    sta ZP_ENEMY_Y_OFFSET
    ldx ZP_X_SAVE                   ; X restore
    rts

; SPAWN_UTIL_DISPATCH (kept under the original name): a SPAWN helper — branches to
; SPAWN_UTIL_ENTRY. Not tank code.
SPAWN_UTIL_DISPATCH:                ; $60==0 -> SPAWN_UTIL_ENTRY; else A += $10, fall through
    ldy ZP_FUEL_ZONE_CTR
    beq SPAWN_UTIL_ENTRY
    clc
    adc #$10
