; ============================================================
; BANK SHAPE TABLE
; Sprite pattern index + color pair per bank variant
; Range: $AA3B–$AA7A (64 bytes)
; NOTE: Referenced by code via the SPR_COLOR_BY_VARIANT label (4 refs); the
;       BANK_SHAPE_TABLE label is a documentation alias for the same bytes.
; ============================================================
BANK_SHAPE_TABLE:                   ; $AA3B
SPR_COLOR_BY_VARIANT:               ; $AA3B  sprite 6/7 color ($D02D/$D02E) by variant $9C
    .byte   $00,$00,$00,$00,$00,$00,$00,$01 ; $AA3B
    .byte   $01,$01,$01,$01,$06,$00,$0F,$01 ; $AA43
SPR_MC0_BY_VARIANT:                 ; $AA4B  sprite MM0 ($D025) by variant $9C
    .byte   $00,$00,$00,$00,$00,$00,$00,$02 ; $AA4B
    .byte   $02,$02,$02,$02,$07,$02,$0C,$00 ; $AA53
SPR_MC1_BY_VARIANT:                 ; $AA5B  sprite MM1 ($D026) by variant $9C
    .byte   $00,$00,$00,$00,$00,$00,$00,$06 ; $AA5B
    .byte   $06,$06,$06,$06,$04,$06,$0B,$0A ; $AA63
SPR_XEXPAND_BY_VARIANT:             ; $AA6B  X-expand bit ($D01D) by variant; also fuel/tank edge offset (OBJECT_LOGIC_53)
    .byte   $00,$00,$00,$00,$00,$00,$00,$00 ; $AA6B
    .byte   $00,$00,$00,$00,$00,$01,$01,$00 ; $AA73

