; ============================================================
; SPRITE SHAPE-POINTER TABLES
; Sprite 6/7 shape-pointer tables (idx $90; value = block P)
; Range: $AA7B-$AABA (64 bytes)
; ============================================================
SPR7_SHAPE_PTR:                     ; $AA7B  sprite 7 shape-pointer table (idx $90; value = block P)
    .byte   $40,$40,$D6,$D7,$D8,$D9,$40,$7F ; $AA7B
    .byte   $79,$7A,$DD,$DE,$7D,$7C,$75,$76 ; $AA83
    .byte   $40,$40,$D6,$D7,$D8,$D9,$40,$7E ; $AA8B
    .byte   $77,$78,$DB,$DC,$7D,$7B,$75,$76 ; $AA93

SPR6_SHAPE_PTR:                     ; $AA9B  sprite 6 shape-pointer table (idx $90; value = block P)
    .byte   $40,$40,$D6,$D7,$D8,$D9,$40,$9C ; $AA9B
    .byte   $97,$98,$F6,$F7,$7D,$9A,$75,$76 ; $AAA3
    .byte   $40,$40,$D6,$D7,$D8,$D9,$40,$9B ; $AAAB
    .byte   $95,$96,$DF,$F5,$7D,$99,$75,$76 ; $AAB3
