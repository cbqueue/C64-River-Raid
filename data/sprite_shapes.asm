; Enemy Bridge, dest=$5D40, 63 bytes
    .byte   $40,$5D,$3F                 ; $A42E  hdr [dest_lo,dest_hi,len]
    .byte   $0F,$FF,$F0                 ; "  33333333  "
    .byte   $3F,$FF,$FC                 ; " 3333333333 "
    .byte   $FF,$FF,$FF                 ; "333333333333"
    .byte   $FF,$FF,$FF                 ; "333333333333"
    .byte   $55,$55,$55                 ; "111111111111"
    .byte   $55,$55,$55                 ; "111111111111"
    .byte   $55,$55,$55                 ; "111111111111"
    .byte   $55,$55,$55                 ; "111111111111"
    .byte   $55,$55,$55                 ; "111111111111"
    .byte   $99,$99,$99                 ; "212121212121"
    .byte   $55,$55,$55                 ; "111111111111"
    .byte   $99,$99,$99                 ; "212121212121"
    .byte   $55,$55,$55                 ; "111111111111"
    .byte   $55,$55,$55                 ; "111111111111"
    .byte   $55,$55,$55                 ; "111111111111"
    .byte   $55,$55,$55                 ; "111111111111"
    .byte   $55,$55,$55                 ; "111111111111"
    .byte   $FF,$FF,$FF                 ; "333333333333"
    .byte   $FF,$FF,$FF                 ; "333333333333"
    .byte   $3F,$FF,$FC                 ; " 3333333333 "
    .byte   $0F,$FF,$F0                 ; "  33333333  "

; Fuel Depot, dest=$5D80, 63 bytes
    .byte   $80,$5D,$3F                 ; $A470  hdr [dest_lo,dest_hi,len]
    .byte   $03,$FF,$C0                 ; "   333333   "
    .byte   $0F,$55,$F0                 ; "  33111133  "
    .byte   $0F,$7F,$F0                 ; "  33133333  "
    .byte   $0F,$57,$F0                 ; "  33111333  "
    .byte   $0F,$7F,$F0                 ; "  33133333  "
    .byte   $0F,$7F,$F0                 ; "  33133333  "
    .byte   $0A,$AA,$A0                 ; "  22222222  "
    .byte   $0A,$69,$A0                 ; "  22122122  "
    .byte   $0A,$69,$A0                 ; "  22122122  "
    .byte   $0A,$55,$A0                 ; "  22111122  "
    .byte   $0F,$FF,$F0                 ; "  33333333  "
    .byte   $0F,$55,$F0                 ; "  33111133  "
    .byte   $0F,$7F,$F0                 ; "  33133333  "
    .byte   $0F,$57,$F0                 ; "  33111333  "
    .byte   $0F,$7F,$F0                 ; "  33133333  "
    .byte   $0F,$55,$F0                 ; "  33111133  "
    .byte   $0A,$AA,$A0                 ; "  22222222  "
    .byte   $0A,$6A,$A0                 ; "  22122222  "
    .byte   $0A,$6A,$A0                 ; "  22122222  "
    .byte   $0A,$55,$A0                 ; "  22111122  "
    .byte   $0A,$AA,$A0                 ; "  22222222  "

; Helicopter Left1, dest=$5DC0, 29 bytes
    .byte   $C0,$5D,$1D                 ; $A4B2  hdr [dest_lo,dest_hi,len]
    .byte   $AA,$00,$00                 ; "2222        "
    .byte   $02,$A8,$00                 ; "   2222     "
    .byte   $02,$00,$00                 ; "   2        "
    .byte   $3F,$C0,$00                 ; " 3333       "
    .byte   $FF,$F0,$F0                 ; "333333  33  "
    .byte   $FF,$FF,$F0                 ; "3333333333  "
    .byte   $FF,$FF,$F0                 ; "3333333333  "
    .byte   $3F,$C0,$F0                 ; " 3333   33  "
    .byte   $0F,$00,$00                 ; "  33        "
    .byte   $3F,$C0                     ; " 3333   "

; Helicopter Left2, dest=$5E00, 29 bytes
    .byte   $00,$5E,$1D                 ; $A4D2  hdr [dest_lo,dest_hi,len]
    .byte   $02,$A8,$00                 ; "   2222     "
    .byte   $AA,$00,$00                 ; "2222        "
    .byte   $02,$00,$00                 ; "   2        "
    .byte   $3F,$C0,$00                 ; " 3333       "
    .byte   $FF,$F0,$F0                 ; "333333  33  "
    .byte   $FF,$FF,$F0                 ; "3333333333  "
    .byte   $FF,$FF,$F0                 ; "3333333333  "
    .byte   $3F,$C0,$F0                 ; " 3333   33  "
    .byte   $0F,$00,$00                 ; "  33        "
    .byte   $3F,$C0                     ; " 3333   "

; Helicopter Right1, dest=$5E40, 30 bytes
    .byte   $40,$5E,$1E                 ; $A4F2  hdr [dest_lo,dest_hi,len]
    .byte   $00,$00,$AA                 ; "        2222"
    .byte   $00,$2A,$80                 ; "     2222   "
    .byte   $00,$00,$80                 ; "        2   "
    .byte   $00,$03,$FC                 ; "       3333 "
    .byte   $0F,$0F,$FF                 ; "  33  333333"
    .byte   $0F,$FF,$FF                 ; "  3333333333"
    .byte   $0F,$FF,$FF                 ; "  3333333333"
    .byte   $0F,$03,$FC                 ; "  33   3333 "
    .byte   $00,$00,$F0                 ; "        33  "
    .byte   $00,$03,$FC                 ; "       3333 "

; Helicopter Right2, dest=$5E80, 30 bytes
    .byte   $80,$5E,$1E                 ; $A513  hdr [dest_lo,dest_hi,len]
    .byte   $00,$2A,$80                 ; "     2222   "
    .byte   $00,$00,$AA                 ; "        2222"
    .byte   $00,$00,$80                 ; "        2   "
    .byte   $00,$03,$FC                 ; "       3333 "
    .byte   $0F,$0F,$FF                 ; "  33  333333"
    .byte   $0F,$FF,$FF                 ; "  3333333333"
    .byte   $0F,$FF,$FF                 ; "  3333333333"
    .byte   $0F,$03,$FC                 ; "  33   3333 "
    .byte   $00,$00,$F0                 ; "        33  "
    .byte   $00,$03,$FC                 ; "       3333 "

; Enemy Tanker Left, dest=$5EC0, 23 bytes
    .byte   $C0,$5E,$17                 ; $A534  hdr [dest_lo,dest_hi,len]
    .byte   $00,$20,$00                 ; "     2      "
    .byte   $00,$20,$00                 ; "     2      "
    .byte   $00,$28,$00                 ; "     22     "
    .byte   $00,$AA,$00                 ; "    2222    "
    .byte   $15,$55,$40                 ; " 11111111   "
    .byte   $05,$55,$40                 ; "  1111111   "
    .byte   $03,$FF,$C0                 ; "   333333   "
    .byte   $03,$FF                     ; "   33333"

; Enemy Tanker Right, dest=$5F00, 24 bytes
    .byte   $00,$5F,$18                 ; $A54E  hdr [dest_lo,dest_hi,len]
    .byte   $00,$08,$00                 ; "      2     "
    .byte   $00,$08,$00                 ; "      2     "
    .byte   $00,$28,$00                 ; "     22     "
    .byte   $00,$AA,$00                 ; "    2222    "
    .byte   $01,$55,$54                 ; "   11111111 "
    .byte   $01,$55,$50                 ; "   1111111  "
    .byte   $03,$FF,$C0                 ; "   333333   "
    .byte   $00,$FF,$C0                 ; "    33333   "

; Enemy Baloon, dest=$5F40, 62 bytes
    .byte   $40,$5F,$3E                 ; $A569  hdr [dest_lo,dest_hi,len]
    .byte   $0F,$FF,$00                 ; "  333333    "
    .byte   $2A,$AA,$80                 ; " 22222222   "
    .byte   $2A,$AA,$80                 ; " 22222222   "
    .byte   $55,$55,$50                 ; "1111111111  "
    .byte   $55,$55,$50                 ; "1111111111  "
    .byte   $55,$55,$50                 ; "1111111111  "
    .byte   $FF,$FF,$F0                 ; "3333333333  "
    .byte   $FF,$FF,$F0                 ; "3333333333  "
    .byte   $FF,$FF,$F0                 ; "3333333333  "
    .byte   $2A,$AA,$80                 ; " 22222222   "
    .byte   $2A,$AA,$80                 ; " 22222222   "
    .byte   $05,$55,$00                 ; "  111111    "
    .byte   $09,$56,$00                 ; "  211112    "
    .byte   $08,$02,$00                 ; "  2    2    "
    .byte   $08,$02,$00                 ; "  2    2    "
    .byte   $08,$02,$00                 ; "  2    2    "
    .byte   $08,$02,$00                 ; "  2    2    "
    .byte   $08,$02,$00                 ; "  2    2    "
    .byte   $02,$A8,$00                 ; "   2222     "
    .byte   $02,$A8,$00                 ; "   2222     "
    .byte   $02,$A8                     ; "   2222 "

; Enemy Plane Left, dest=$5F80, 24 bytes
    .byte   $80,$5F,$18                 ; $A5AA  hdr [dest_lo,dest_hi,len]
    .byte   $00,$00,$00                 ; "            "
    .byte   $00,$00,$08                 ; "          2 "
    .byte   $0A,$00,$28                 ; "  22     22 "
    .byte   $2A,$AA,$A8                 ; " 2222222222 "
    .byte   $2A,$82,$A0                 ; " 2222  222  "
    .byte   $00,$A8,$00                 ; "    222     "
    .byte   $00,$2A,$00                 ; "     222    "
    .byte   $00,$00,$00                 ; "            "

; Enemy Plane Right, dest=$5FC0, 24 bytes
    .byte   $C0,$5F,$18                 ; $A5C5  hdr [dest_lo,dest_hi,len]
    .byte   $00,$00,$00                 ; "            "
    .byte   $20,$00,$00                 ; " 2          "
    .byte   $28,$00,$A0                 ; " 22     22  "
    .byte   $2A,$AA,$A8                 ; " 2222222222 "
    .byte   $0A,$82,$A8                 ; "  222  2222 "
    .byte   $00,$2A,$00                 ; "     222    "
    .byte   $00,$A8,$00                 ; "    222     "
    .byte   $00,$00,$00                 ; "            "

; Helicopter2 Left1, dest=$6561, 29 bytes
    .byte   $61,$65,$1D                 ; $A5E0  hdr [dest_lo,dest_hi,len]
    .byte   $AA,$00,$00                 ; "2222        "
    .byte   $02,$A8,$00                 ; "   2222     "
    .byte   $02,$00,$00                 ; "   2        "
    .byte   $3F,$C0,$00                 ; " 3333       "
    .byte   $FF,$F0,$F0                 ; "333333  33  "
    .byte   $FF,$FF,$F0                 ; "3333333333  "
    .byte   $FF,$FF,$F0                 ; "3333333333  "
    .byte   $3F,$C0,$F0                 ; " 3333   33  "
    .byte   $0F,$00,$00                 ; "  33        "
    .byte   $3F,$C0                     ; " 3333   "

; Helicopter2 Left2, dest=$65A1, 29 bytes
    .byte   $A1,$65,$1D                 ; $A600  hdr [dest_lo,dest_hi,len]
    .byte   $02,$A8,$00                 ; "   2222     "
    .byte   $AA,$00,$00                 ; "2222        "
    .byte   $02,$00,$00                 ; "   2        "
    .byte   $3F,$C0,$00                 ; " 3333       "
    .byte   $FF,$F0,$F0                 ; "333333  33  "
    .byte   $FF,$FF,$F0                 ; "3333333333  "
    .byte   $FF,$FF,$F0                 ; "3333333333  "
    .byte   $3F,$C0,$F0                 ; " 3333   33  "
    .byte   $0F,$00,$00                 ; "  33        "
    .byte   $3F,$C0                     ; " 3333   "

; Helicopter2 Right1, dest=$65E1, 30 bytes
    .byte   $E1,$65,$1E                 ; $A620  hdr [dest_lo,dest_hi,len]
    .byte   $00,$00,$AA                 ; "        2222"
    .byte   $00,$2A,$80                 ; "     2222   "
    .byte   $00,$00,$80                 ; "        2   "
    .byte   $00,$03,$FC                 ; "       3333 "
    .byte   $0F,$0F,$FF                 ; "  33  333333"
    .byte   $0F,$FF,$FF                 ; "  3333333333"
    .byte   $0F,$FF,$FF                 ; "  3333333333"
    .byte   $0F,$03,$FC                 ; "  33   3333 "
    .byte   $00,$00,$F0                 ; "        33  "
    .byte   $00,$03,$FC                 ; "       3333 "

; Helicopter2 Right2, dest=$6621, 30 bytes
    .byte   $21,$66,$1E                 ; $A641  hdr [dest_lo,dest_hi,len]
    .byte   $00,$2A,$80                 ; "     2222   "
    .byte   $00,$00,$AA                 ; "        2222"
    .byte   $00,$00,$80                 ; "        2   "
    .byte   $00,$03,$FC                 ; "       3333 "
    .byte   $0F,$0F,$FF                 ; "  33  333333"
    .byte   $0F,$FF,$FF                 ; "  3333333333"
    .byte   $0F,$FF,$FF                 ; "  3333333333"
    .byte   $0F,$03,$FC                 ; "  33   3333 "
    .byte   $00,$00,$F0                 ; "        33  "
    .byte   $00,$03,$FC                 ; "       3333 "

; Enemy Tanker2 Left, dest=$6667, 23 bytes
    .byte   $67,$66,$17                 ; $A662  hdr [dest_lo,dest_hi,len]
    .byte   $00,$20,$00                 ; "     2      "
    .byte   $00,$20,$00                 ; "     2      "
    .byte   $00,$28,$00                 ; "     22     "
    .byte   $00,$AA,$00                 ; "    2222    "
    .byte   $15,$55,$40                 ; " 11111111   "
    .byte   $05,$55,$40                 ; "  1111111   "
    .byte   $03,$FF,$C0                 ; "   333333   "
    .byte   $03,$FF                     ; "   33333"

; Enemy Tanker2 Right, dest=$66A7, 24 bytes
    .byte   $A7,$66,$18                 ; $A67C  hdr [dest_lo,dest_hi,len]
    .byte   $00,$08,$00                 ; "      2     "
    .byte   $00,$08,$00                 ; "      2     "
    .byte   $00,$28,$00                 ; "     22     "
    .byte   $00,$AA,$00                 ; "    2222    "
    .byte   $01,$55,$54                 ; "   11111111 "
    .byte   $01,$55,$50                 ; "   1111111  "
    .byte   $03,$FF,$C0                 ; "   333333   "
    .byte   $00,$FF,$C0                 ; "    33333   "

; Enemy Plane2 Left, dest=$66E7, 24 bytes
    .byte   $E7,$66,$18                 ; $A697  hdr [dest_lo,dest_hi,len]
    .byte   $00,$00,$00                 ; "            "
    .byte   $00,$00,$08                 ; "          2 "
    .byte   $0A,$00,$28                 ; "  22     22 "
    .byte   $2A,$AA,$A8                 ; " 2222222222 "
    .byte   $2A,$82,$A0                 ; " 2222  222  "
    .byte   $00,$A8,$00                 ; "    222     "
    .byte   $00,$2A,$00                 ; "     222    "
    .byte   $00,$00,$00                 ; "            "

; Enemy Plane2 Right, dest=$6727, 24 bytes
    .byte   $27,$67,$18                 ; $A6B2  hdr [dest_lo,dest_hi,len]
    .byte   $00,$00,$00                 ; "            "
    .byte   $20,$00,$00                 ; " 2          "
    .byte   $28,$00,$A0                 ; " 22     22  "
    .byte   $2A,$AA,$A8                 ; " 2222222222 "
    .byte   $0A,$82,$A8                 ; "  222  2222 "
    .byte   $00,$2A,$00                 ; "     222    "
    .byte   $00,$A8,$00                 ; "    222     "
    .byte   $00,$00,$00                 ; "            "

; Player Jet, dest=$6753, 32 bytes
    .byte   $53,$67,$20                 ; $A6CD  hdr [dest_lo,dest_hi,len]
    .byte       $08,$00                 ;     "  2     "
    .byte   $00,$08,$00                 ; "      2     "
    .byte   $00,$22,$00                 ; "     2 2    "
    .byte   $00,$A2,$80                 ; "    22 22   "
    .byte   $02,$A2,$A0                 ; "   222 222  "
    .byte   $02,$A2,$A0                 ; "   222 222  "
    .byte   $02,$80,$A0                 ; "   22   22  "
    .byte   $02,$00,$20                 ; "   2     2  "
    .byte   $00,$22,$00                 ; "     2 2    "
    .byte   $00,$AA,$80                 ; "    22222   "
    .byte   $00,$88,$80                 ; "    2 2 2   "

; Player Jet Bank Left, dest=$6793, 35 bytes
    .byte   $93,$67,$23                 ; $A6F0  hdr [dest_lo,dest_hi,len]
    .byte       $08,$00                 ;     "  2     "
    .byte   $00,$08,$00                 ; "      2     "
    .byte   $00,$20,$00                 ; "     2      "
    .byte   $00,$A2,$00                 ; "    22 2    "
    .byte   $00,$A2,$80                 ; "    22 22   "
    .byte   $00,$82,$80                 ; "    2  22   "
    .byte   $00,$00,$80                 ; "        2   "
    .byte   $00,$00,$00                 ; "            "
    .byte   $00,$20,$00                 ; "     2      "
    .byte   $00,$AA,$00                 ; "    2222    "
    .byte   $00,$8A,$80                 ; "    2 222   "
    .byte   $00,$00,$80                 ; "        2   "

; Player Jet Bank Right, dest=$67D3, 34 bytes
    .byte   $D3,$67,$22                 ; $A716  hdr [dest_lo,dest_hi,len]
    .byte       $08,$00                 ;     "  2     "
    .byte   $00,$08,$00                 ; "      2     "
    .byte   $00,$02,$00                 ; "       2    "
    .byte   $00,$22,$80                 ; "     2 22   "
    .byte   $00,$A2,$80                 ; "    22 22   "
    .byte   $00,$A0,$80                 ; "    22  2   "
    .byte   $00,$80,$00                 ; "    2       "
    .byte   $00,$00,$00                 ; "            "
    .byte   $00,$02,$00                 ; "       2    "
    .byte   $00,$2A,$80                 ; "     2222   "
    .byte   $00,$A8,$80                 ; "    222 2   "
    .byte   $00,$80                     ; "    2   "

; Player Jet Center, dest=$6D50, 34 bytes
    .byte   $50,$6D,$22                 ; $A73B  hdr [dest_lo,dest_hi,len]
    .byte       $00,$00                 ;     "        "
    .byte   $00,$00,$00                 ; "            "
    .byte   $00,$00,$00                 ; "            "
    .byte   $00,$08,$00                 ; "      2     "
    .byte   $00,$08,$00                 ; "      2     "
    .byte   $00,$08,$00                 ; "      2     "
    .byte   $00,$08,$00                 ; "      2     "
    .byte   $00,$08,$00                 ; "      2     "
    .byte   $00,$08,$00                 ; "      2     "
    .byte   $00,$08,$00                 ; "      2     "
    .byte   $00,$00,$00                 ; "            "
    .byte   $00,$00                     ; "        "

; Enemy Tank Right1, dest=$6D92, 27 bytes
    .byte   $92,$6D,$1B                 ; $A760  hdr [dest_lo,dest_hi,len]
    .byte   $00,$A8,$00                 ; "    222     "
    .byte   $00,$AA,$AA                 ; "    22222222"
    .byte   $00,$AA,$00                 ; "    2222    "
    .byte   $0A,$AA,$A0                 ; "  22222222  "
    .byte   $2A,$AA,$A8                 ; " 2222222222 "
    .byte   $2A,$AA,$A8                 ; " 2222222222 "
    .byte   $02,$22,$20                 ; "   2 2 2 2  "
    .byte   $20,$00,$00                 ; " 2          "
    .byte   $02,$22,$20                 ; "   2 2 2 2  "

; Enemy Tank Right2, dest=$6DD2, 27 bytes
    .byte   $D2,$6D,$1B                 ; $A77E  hdr [dest_lo,dest_hi,len]
    .byte   $00,$A8,$00                 ; "    222     "
    .byte   $00,$AA,$AA                 ; "    22222222"
    .byte   $00,$AA,$00                 ; "    2222    "
    .byte   $0A,$AA,$A0                 ; "  22222222  "
    .byte   $2A,$AA,$A8                 ; " 2222222222 "
    .byte   $2A,$AA,$A8                 ; " 2222222222 "
    .byte   $08,$88,$80                 ; "  2 2 2 2   "
    .byte   $00,$00,$08                 ; "          2 "
    .byte   $08,$88,$80                 ; "  2 2 2 2   "

; Enemy Tank Left1, dest=$6E12, 27 bytes
    .byte   $12,$6E,$1B                 ; $A79C  hdr [dest_lo,dest_hi,len]
    .byte   $00,$28,$00                 ; "     22     "
    .byte   $AA,$AA,$00                 ; "22222222    "
    .byte   $00,$AA,$00                 ; "    2222    "
    .byte   $0A,$AA,$A0                 ; "  22222222  "
    .byte   $2A,$AA,$A8                 ; " 2222222222 "
    .byte   $2A,$AA,$A8                 ; " 2222222222 "
    .byte   $02,$22,$20                 ; "   2 2 2 2  "
    .byte   $20,$00,$00                 ; " 2          "
    .byte   $02,$22,$20                 ; "   2 2 2 2  "

; Enemy Tank Left2, dest=$6E52, 27 bytes
    .byte   $52,$6E,$1B                 ; $A7BA  hdr [dest_lo,dest_hi,len]
    .byte   $00,$28,$00                 ; "     22     "
    .byte   $AA,$AA,$00                 ; "22222222    "
    .byte   $00,$AA,$00                 ; "    2222    "
    .byte   $0A,$AA,$A0                 ; "  22222222  "
    .byte   $2A,$AA,$A8                 ; " 2222222222 "
    .byte   $2A,$AA,$A8                 ; " 2222222222 "
    .byte   $08,$88,$80                 ; "  2 2 2 2   "
    .byte   $00,$00,$08                 ; "          2 "
    .byte   $08,$88,$80                 ; "  2 2 2 2   "

; Explosion 1 of 6, dest=$6E9F, 4 bytes
    .byte   $9F,$6E,$04                 ; $A7D8  hdr [dest_lo,dest_hi,len]
    .byte       $28,$00                 ;     " 22     "
    .byte   $00,$28                     ; "     22 "

; Explosion 2 of 6, dest=$6ED9, 13 bytes
    .byte   $D9,$6E,$0D                 ; $A7DF  hdr [dest_lo,dest_hi,len]
    .byte       $28,$00                 ;     " 22     "
    .byte   $00,$AA,$00                 ; "    2222    "
    .byte   $00,$AA,$00                 ; "    2222    "
    .byte   $00,$AA,$00                 ; "    2222    "
    .byte   $00,$28                     ; "     22 "

; Explosion 3 of 6, dest=$6F16, 19 bytes
    .byte   $16,$6F,$13                 ; $A7EF  hdr [dest_lo,dest_hi,len]
    .byte       $28,$00                 ;     " 22     "
    .byte   $00,$AA,$00                 ; "    2222    "
    .byte   $02,$AA,$80                 ; "   222222   "
    .byte   $02,$AA,$80                 ; "   222222   "
    .byte   $02,$AA,$80                 ; "   222222   "
    .byte   $00,$AA,$00                 ; "    2222    "
    .byte   $00,$28                     ; "     22 "

; Explosion 4 of 6, dest=$6F50, 28 bytes
    .byte   $50,$6F,$1C                 ; $A805  hdr [dest_lo,dest_hi,len]
    .byte       $AA,$00                 ;     "2222    "
    .byte   $02,$AA,$80                 ; "   222222   "
    .byte   $02,$AA,$80                 ; "   222222   "
    .byte   $0A,$AA,$A0                 ; "  22222222  "
    .byte   $0A,$AA,$A0                 ; "  22222222  "
    .byte   $0A,$AA,$A0                 ; "  22222222  "
    .byte   $0A,$AA,$A0                 ; "  22222222  "
    .byte   $02,$AA,$80                 ; "   222222   "
    .byte   $02,$AA,$80                 ; "   222222   "
    .byte   $00,$AA                     ; "    2222"

; Explosion 5 of 6, dest=$6F8A, 40 bytes
    .byte   $8A,$6F,$28                 ; $A824  hdr [dest_lo,dest_hi,len]
    .byte       $AA,$00                 ;     "2222    "
    .byte   $02,$AA,$80                 ; "   222222   "
    .byte   $02,$AA,$80                 ; "   222222   "
    .byte   $0A,$AA,$A0                 ; "  22222222  "
    .byte   $0A,$AA,$A0                 ; "  22222222  "
    .byte   $2A,$AA,$A8                 ; " 2222222222 "
    .byte   $2A,$AA,$A8                 ; " 2222222222 "
    .byte   $2A,$AA,$A8                 ; " 2222222222 "
    .byte   $2A,$AA,$A8                 ; " 2222222222 "
    .byte   $0A,$AA,$A0                 ; "  22222222  "
    .byte   $0A,$AA,$A0                 ; "  22222222  "
    .byte   $02,$AA,$80                 ; "   222222   "
    .byte   $02,$AA,$80                 ; "   222222   "
    .byte   $00,$AA                     ; "    2222"

; Explosion 6 of 6, dest=$6FC4, 52 bytes
    .byte   $C4,$6F,$34                 ; $A84F  hdr [dest_lo,dest_hi,len]
    .byte       $AA,$00                 ;     "2222    "
    .byte   $02,$AA,$80                 ; "   222222   "
    .byte   $0A,$AA,$A0                 ; "  22222222  "
    .byte   $0A,$AA,$A0                 ; "  22222222  "
    .byte   $2A,$AA,$A8                 ; " 2222222222 "
    .byte   $2A,$AA,$A8                 ; " 2222222222 "
    .byte   $AA,$AA,$AA                 ; "222222222222"
    .byte   $AA,$AA,$AA                 ; "222222222222"
    .byte   $AA,$AA,$AA                 ; "222222222222"
    .byte   $AA,$AA,$AA                 ; "222222222222"
    .byte   $AA,$AA,$AA                 ; "222222222222"
    .byte   $AA,$AA,$AA                 ; "222222222222"
    .byte   $AA,$AA,$A8                 ; "22222222222 "
    .byte   $2A,$AA,$A8                 ; " 2222222222 "
    .byte   $2A,$AA,$A0                 ; " 222222222  "
    .byte   $0A,$AA,$A0                 ; "  22222222  "
    .byte   $02,$AA,$80                 ; "   222222   "
    .byte   $00,$AA                     ; "    2222"

; Player Rocket, dest=$7541, 16 bytes
    .byte   $41,$75,$10                 ; $A886  hdr [dest_lo,dest_hi,len]
    .byte       $08,$00                 ;     "  2     "
    .byte   $00,$08,$00                 ; "      2     "
    .byte   $00,$08,$00                 ; "      2     "
    .byte   $00,$08,$00                 ; "      2     "
    .byte   $00,$08,$00                 ; "      2     "
    .byte   $00,$00                     ; "        "

; Debris Scatter 1, dest=$7581, 25 bytes  (MC debris burst, frame A; #1==#3)
    .byte   $81,$75,$19                 ; $A899  hdr [dest_lo,dest_hi,len]
    .byte       $0C,$00                 ;     "  3     "
    .byte   $0C,$C3,$00                 ; "  3 3  3    "
    .byte   $01,$08,$00                 ; "   1  2     "
    .byte   $00,$10,$30                 ; "     1   3  "
    .byte   $03,$03,$00                 ; "   3   3    "
    .byte   $00,$C0,$80                 ; "    3   2   "
    .byte   $08,$08,$00                 ; "  2   2     "
    .byte   $00,$40,$C0                 ; "    1   3   "
    .byte   $03,$04                     ; "   3  1 "

; Debris Scatter 2, dest=$75C0, 26 bytes  (MC debris burst, frame B; #2==#4)
    .byte   $C0,$75,$1A                 ; $A8B5  hdr [dest_lo,dest_hi,len]
    .byte   $03,$10,$00                 ; "   3 1      "
    .byte   $20,$CC,$C0                 ; " 2  3 3 3   "
    .byte   $33,$01,$00                 ; " 3 3   1    "
    .byte   $08,$CC,$C0                 ; "  2 3 3 3   "
    .byte   $30,$02,$00                 ; " 3     2    "
    .byte   $08,$90,$30                 ; "  2 21   3  "
    .byte   $03,$0C,$C0                 ; "   3  3 3   "
    .byte   $04,$20,$00                 ; "  1  2      "
    .byte   $00,$C1                     ; "    3  1"

; Debris Scatter 3, dest=$7625, 25 bytes  (MC debris burst, frame A; #3==#1)
    .byte   $25,$76,$19                 ; $A8D2  hdr [dest_lo,dest_hi,len]
    .byte       $0C,$00                 ;     "  3     "
    .byte   $0C,$C3,$00                 ; "  3 3  3    "
    .byte   $01,$08,$00                 ; "   1  2     "
    .byte   $00,$10,$30                 ; "     1   3  "
    .byte   $03,$03,$00                 ; "   3   3    "
    .byte   $00,$C0,$80                 ; "    3   2   "
    .byte   $08,$08,$00                 ; "  2   2     "
    .byte   $00,$40,$C0                 ; "    1   3   "
    .byte   $03,$04                     ; "   3  1 "

; Debris Scatter 4, dest=$7664, 26 bytes  (MC debris burst, frame B; #4==#2)
    .byte   $64,$76,$1A                 ; $A8EE  hdr [dest_lo,dest_hi,len]
    .byte   $03,$10,$00                 ; "   3 1      "
    .byte   $20,$CC,$C0                 ; " 2  3 3 3   "
    .byte   $33,$01,$00                 ; " 3 3   1    "
    .byte   $08,$CC,$C0                 ; "  2 3 3 3   "
    .byte   $30,$02,$00                 ; " 3     2    "
    .byte   $08,$90,$30                 ; "  2 21   3  "
    .byte   $03,$0C,$C0                 ; "   3  3 3   "
    .byte   $04,$20,$00                 ; "  1  2      "
    .byte   $00,$C1                     ; "    3  1"

; Fuel Gauge Level, dest=$7680, 34 bytes  (yellow 2x13 gauge marker; slides right(F)->left(E) as fuel drains)
    .byte   $80,$76,$22                 ; $A90B  hdr [dest_lo,dest_hi,len]
    .byte       $A0,$00                 ;     "22      "
    .byte   $00,$A0,$00                 ; "    22      "
    .byte   $00,$A0,$00                 ; "    22      "
    .byte   $00,$A0,$00                 ; "    22      "
    .byte   $00,$A0,$00                 ; "    22      "
    .byte   $00,$A0,$00                 ; "    22      "
    .byte   $00,$A0,$00                 ; "    22      "
    .byte   $00,$A0,$00                 ; "    22      "
    .byte   $00,$A0,$00                 ; "    22      "
    .byte   $00,$A0,$00                 ; "    22      "
    .byte   $00,$A0,$00                 ; "    22      "
    .byte   $00,$A0                     ; "    22  "

; Helicopter3 Left1, dest=$76C0, 29 bytes
    .byte   $C0,$76,$1D                 ; $A930  hdr [dest_lo,dest_hi,len]
    .byte   $AA,$00,$00                 ; "2222        "
    .byte   $02,$A8,$00                 ; "   2222     "
    .byte   $02,$00,$00                 ; "   2        "
    .byte   $15,$40,$00                 ; " 1111       "
    .byte   $55,$50,$50                 ; "111111  11  "
    .byte   $AA,$AA,$A0                 ; "2222222222  "
    .byte   $55,$55,$50                 ; "1111111111  "
    .byte   $15,$40,$50                 ; " 1111   11  "
    .byte   $05,$00,$00                 ; "  11        "
    .byte   $15,$40                     ; " 1111   "

; Helicopter3 Left2, dest=$7700, 29 bytes
    .byte   $00,$77,$1D                 ; $A950  hdr [dest_lo,dest_hi,len]
    .byte   $02,$A8,$00                 ; "   2222     "
    .byte   $AA,$00,$00                 ; "2222        "
    .byte   $02,$00,$00                 ; "   2        "
    .byte   $15,$40,$00                 ; " 1111       "
    .byte   $55,$50,$50                 ; "111111  11  "
    .byte   $AA,$AA,$A0                 ; "2222222222  "
    .byte   $55,$55,$50                 ; "1111111111  "
    .byte   $15,$40,$50                 ; " 1111   11  "
    .byte   $05,$00,$00                 ; "  11        "
    .byte   $15,$40                     ; " 1111   "

; Helicopter3 Right1, dest=$7740, 30 bytes
    .byte   $40,$77,$1E                 ; $A970  hdr [dest_lo,dest_hi,len]
    .byte   $00,$00,$AA                 ; "        2222"
    .byte   $00,$2A,$80                 ; "     2222   "
    .byte   $00,$00,$80                 ; "        2   "
    .byte   $00,$01,$54                 ; "       1111 "
    .byte   $05,$05,$55                 ; "  11  111111"
    .byte   $0A,$AA,$AA                 ; "  2222222222"
    .byte   $05,$55,$55                 ; "  1111111111"
    .byte   $05,$01,$54                 ; "  11   1111 "
    .byte   $00,$00,$50                 ; "        11  "
    .byte   $00,$01,$54                 ; "       1111 "

; Helicopter3 Right2, dest=$7780, 30 bytes
    .byte   $80,$77,$1E                 ; $A991  hdr [dest_lo,dest_hi,len]
    .byte   $00,$2A,$80                 ; "     2222   "
    .byte   $00,$00,$AA                 ; "        2222"
    .byte   $00,$00,$80                 ; "        2   "
    .byte   $00,$01,$54                 ; "       1111 "
    .byte   $05,$05,$55                 ; "  11  111111"
    .byte   $0A,$AA,$AA                 ; "  2222222222"
    .byte   $05,$55,$55                 ; "  1111111111"
    .byte   $05,$01,$54                 ; "  11   1111 "
    .byte   $00,$00,$50                 ; "        11  "
    .byte   $00,$01,$54                 ; "       1111 "

; Helicopter4 Left1, dest=$77E1, 29 bytes
    .byte   $E1,$77,$1D                 ; $A9B2  hdr [dest_lo,dest_hi,len]
    .byte   $AA,$00,$00                 ; "2222        "
    .byte   $02,$A8,$00                 ; "   2222     "
    .byte   $02,$00,$00                 ; "   2        "
    .byte   $15,$40,$00                 ; " 1111       "
    .byte   $55,$50,$50                 ; "111111  11  "
    .byte   $AA,$AA,$A0                 ; "2222222222  "
    .byte   $55,$55,$50                 ; "1111111111  "
    .byte   $15,$40,$50                 ; " 1111   11  "
    .byte   $05,$00,$00                 ; "  11        "
    .byte   $15,$40                     ; " 1111   "

; Helicopter4 Left2, dest=$7D61, 29 bytes
    .byte   $61,$7D,$1D                 ; $A9D2  hdr [dest_lo,dest_hi,len]
    .byte   $02,$A8,$00                 ; "   2222     "
    .byte   $AA,$00,$00                 ; "2222        "
    .byte   $02,$00,$00                 ; "   2        "
    .byte   $15,$40,$00                 ; " 1111       "
    .byte   $55,$50,$50                 ; "111111  11  "
    .byte   $AA,$AA,$A0                 ; "2222222222  "
    .byte   $55,$55,$50                 ; "1111111111  "
    .byte   $15,$40,$50                 ; " 1111   11  "
    .byte   $05,$00,$00                 ; "  11        "
    .byte   $15,$40                     ; " 1111   "

; Helicopter4 Right1, dest=$7DA1, 30 bytes
    .byte   $A1,$7D,$1E                 ; $A9F2  hdr [dest_lo,dest_hi,len]
    .byte   $00,$00,$AA                 ; "        2222"
    .byte   $00,$2A,$80                 ; "     2222   "
    .byte   $00,$00,$80                 ; "        2   "
    .byte   $00,$01,$54                 ; "       1111 "
    .byte   $05,$05,$55                 ; "  11  111111"
    .byte   $0A,$AA,$AA                 ; "  2222222222"
    .byte   $05,$55,$55                 ; "  1111111111"
    .byte   $05,$01,$54                 ; "  11   1111 "
    .byte   $00,$00,$50                 ; "        11  "
    .byte   $00,$01,$54                 ; "       1111 "

; Helicopter4 Right2, dest=$7DE1, 30 bytes
    .byte   $E1,$7D,$1E                 ; $AA13  hdr [dest_lo,dest_hi,len]
    .byte   $00,$2A,$80                 ; "     2222   "
    .byte   $00,$00,$AA                 ; "        2222"
    .byte   $00,$00,$80                 ; "        2   "
    .byte   $00,$01,$54                 ; "       1111 "
    .byte   $05,$05,$55                 ; "  11  111111"
    .byte   $0A,$AA,$AA                 ; "  2222222222"
    .byte   $05,$55,$55                 ; "  1111111111"
    .byte   $05,$01,$54                 ; "  11   1111 "
    .byte   $00,$00,$50                 ; "        11  "
    .byte   $00,$01,$54                 ; "       1111 "

; Enemy Bullet, dest=$7E1C, 1 byte  (3-px dash in blank $7E00 block; P=$F8)
    .byte   $1C,$7E,$01                 ; $AA34  hdr [dest_lo,dest_hi,len]
    .byte   $A8                         ; "222 "

    .byte   $FF,$FF,$FF                 ; $AA38  end-of-table marker [dest_lo=$FF,dest_hi,len]
