.segment "LOADADDR"
    .word $0801             ; 2-byte PRG load address header

.segment "BASIC"            ; BASIC program: "10 SYS 2061"
    .word @next_line        ; pointer to next BASIC line ($080B)
    .word 10                ; line number 10
    .byte $9E               ; SYS token
    .asciiz "2061"          ; address of 'start' ($080D in decimal)
@next_line:
    .word 0                 ; end of BASIC program

.segment "CODE"             ; starts right at $080D (2061)
start:
    sei                     ; disable interrupts during memory setup

    lda #<rom_data          ; rom source low byte
    sta $fb
    lda #>rom_data          ; rom source high byte
    sta $fc

    lda #$00                ; destination low byte
    sta $fd
    lda #$80                ; destination high byte
    sta $fe

    ldx #$40                ; 16K outer counter (64 x 256 = 16384 bytes)

@copy_loop:                 ; copy the game rom to memory starting at $8000
    ldy #$00
@copy_inner:
    lda ($fb),y
    sta ($fd),y
    iny
    bne @copy_inner
    inc $fc
    inc $fe
    dex
    bne @copy_loop

    lda #$36
    sta $01                 ; $36 = RAM at $A000-$BFFF, I/O at $D000, Kernal at $E000

    ; Zero the "CBM80" autostart signature at $8004-$8008 (C3 C2 CD 38 30).
    ; The KERNAL scans for it on cold boot (RESET -> $FCE2) and in the NMI
    ; handler ($FE56): A0INT (JSR $FD02) checks $8004-$8008 for the "CBM80"
    ; signature and, on a match, does JMP ($8000)/JMP ($8002) -- jumping
    ; straight into $8009 and bypassing the no-cartridge banking patches
    ; below, which is what turned soft resets into loops.
    lda #$00
    sta $8004
    sta $8005
    sta $8006
    sta $8007
    sta $8008

    ; No-cartridge banking patches: the game assumes an Activision cartridge
    ; masks $8000-$BFFF, so its own $01 writes keep LORAM = 1 (BASIC ROM at
    ; $A000-$BFFF) -- harmless on real hardware, fatal here (the BASIC ROM
    ; would shadow the image's top half). Rewrite the three immediates:
    lda #$36
    sta $803D               ; main entry:     LDA #$37 -> LDA #$36
    sta $80ED               ; bank restore:   LDA #$37 -> LDA #$36

    lda #$32
    sta $80D8               ; charset copy:   LDA #$33 -> LDA #$32

    ; Self-write neutralization: the intro (title -> game handoff) runs
    ;   LDA #$4C / STA $8864
    ; i.e. it writes over the FIRST byte (CLD) of the live post-roll IRQ
    ; handler MAIN_FRAME_POST_ROLL. On the Activision ROM cart that store is
    ; dropped (read-only ROM), so the handler keeps its bytes. In RAM the
    ; store sticks and turns the handler into "JMP $00A9", so the next VIC IRQ
    ; flies into KERNAL and the game falls out to BASIC READY. Rewrite the
    ; store as a load (A is reloaded by the very next lda CIA2_DDRA, so this
    ; is a safe no-op that reproduces the ROM-cart behaviour):
    lda #$AD
    sta $8292               ; intro:          STA $8864 -> LDA $8864

    jmp $8009               ; jump to the cartridge main entry point

rom_data:
    .incbin "river_raid.bin"
