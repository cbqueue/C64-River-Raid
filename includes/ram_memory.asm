; ============================================================
; Display / interrupt-vector / game-state RAM ($0300-$07FF)
; The persistent state above the zero page: interrupt vectors,
; the screen-RAM display cells, per-object tables, and the
; frame/period/title-delay counters. Documentation-only.
; ============================================================
CINV_LO                = $0314        ; IRQ vector low (CINV -> current IRQ handler)
CINV_HI                = $0315        ; IRQ vector high (CINV)
NMINV_LO               = $0318        ; NMI vector low (NMINV -> restart handler $898F)
NMINV_HI               = $0319        ; NMI vector high (NMINV)
RIVER_PATTERN_BASE     = $0500        ; initial river screen pattern (64B buffer -> $0500)
SCORE_COLUMN_P0        = $051A        ; P0 score column base (6-digit render)
MODE_DISPLAY_CELL      = $052A        ; option-screen mode digit cell (screen RAM)
FUEL_DIGIT_HI          = $052E        ; fuel high-nibble display cell (screen RAM)
FUEL_DIGIT_LO          = $052F        ; fuel low-nibble display cell (screen RAM)
SCORE_DIGIT_CELL       = $0531        ; score-digit screen cell (init $C1)
LEVEL_SRC_LO           = $053F        ; level-config source pointer low (park at $053F/$0540)
LEVEL_SRC_HI           = $0540        ; level-config source pointer high
SCORE_COLUMN_P1        = $0542        ; P1 score column base (6-digit render)
SCORE_ANIM_CELL        = $054D        ; score-digit animation screen cell
UNCONFIRMED_RAM        = $0555        ; screen-RAM cell; no direct instruction refs, role undetermined
LAST_HIT_TYPE          = $057D        ; last-hit enemy type [reused: score leading-zero flag]
OBJECT_EDGE_A          = $057E        ; per-object edge cache A ($057E,x; from $DA/$DB)
OBJECT_EDGE_A2         = $057F        ; per-object edge companion A ($057F,x) [unconfirmed]
OBJECT_X_EDGE          = $058A        ; per-object X-edge / move limit ($058A,x)
OBJECT_X_EDGE2         = $058B        ; per-object X-edge companion B ($058B,x) [unconfirmed]
OBJECT_LIFETIME        = $0596        ; per-object lifetime countdown ($0596,x)
OBJECT_LIFETIME_HI     = $0597        ; per-object lifetime companion ($0597,x) [unconfirmed]
RIVER_STATE_FLAG       = $05A2        ; river-clamp / spawn-gate flag (bit7)
MAIN_STATE             = $05A3        ; 0 = title, non-zero = active game
SUB_STATE              = $05A4        ; bit 7 = game over
LAST_HIT_LATCH         = $05A5        ; latched last-hit enemy type (for scoring)
EXPLOSION_ANIM_CTR     = $05A6        ; explosion-animation countdown
LEVEL_SELECT_BCD       = $0600        ; level-select / per-mode BCD base ($0600,x)
INTRO_COLUMN_PATTERN   = $0610        ; intro column pattern (16B, $0610,y)
INTRO_CHECKSUM         = $0620        ; intro-column XOR checksum
FRAME_COUNTER          = $0700        ; frame counter ($0F per frame)
TIMER_PERIOD_SELECT    = $0701        ; PAL/NTSC timer-period select (video standard)
TITLE_DELAY_LO         = $0702        ; title-screen wait countdown, low byte
TITLE_DELAY_MID        = $0703        ; title-screen wait countdown, mid byte
TITLE_DELAY_HI         = $0704        ; title-screen wait countdown, high byte (init $14)

; ============================================================
; Display buffers, sprite DMA, and ROM data blocks
; The remaining meaning-bearing locations: the title-screen
; sprite shape-pointer table (last 6 bytes of the $0C00 screen
; RAM), the six title-sprite shape blocks in VIC-bank-0 sprite
; DMA, the two river-scroll bounce rows, and the Enemy Bridge
; ROM data block. Documentation-only.
; ============================================================
TITLE_SPRITE_PTR_0     = $0FF8        ; title sprite shape pointer 0 (= $81 -> shape $2040)
TITLE_SPRITE_PTR_1     = $0FF9        ; title sprite shape pointer 1 (= $82 -> shape $2080)
TITLE_SPRITE_PTR_2     = $0FFA        ; title sprite shape pointer 2 (= $80 -> shape $2000)
TITLE_SPRITE_PTR_3     = $0FFB        ; title sprite shape pointer 3 (= $83 -> shape $20C0)
TITLE_SPRITE_PTR_4     = $0FFC        ; title sprite shape pointer 4 (= $84 -> shape $2100)
TITLE_SPRITE_PTR_5     = $0FFD        ; title sprite shape pointer 5 (= $85 -> shape $2140)
TITLE_SPRITE_SHAPE_0   = $2000        ; title sprite shape 0 (P=$80, 64B, VIC-bank-0 sprite DMA)
TITLE_SPRITE_SHAPE_1   = $2040        ; title sprite shape 1 (P=$81, 64B)
TITLE_SPRITE_SHAPE_2   = $2080        ; title sprite shape 2 (P=$82, 64B)
TITLE_SPRITE_SHAPE_3   = $20C0        ; title sprite shape 3 (P=$83, 64B)
TITLE_SPRITE_SHAPE_4   = $2100        ; title sprite shape 4 (P=$84, 64B)
TITLE_SPRITE_SHAPE_5   = $2140        ; title sprite shape 5 (P=$85, 64B)

; Sprite 6/7 pointer slots in the four 1 KiB screen buffers ($4000/$4400/
; $4800/$4C00): the last 8 bytes of each buffer are its sprite pointer
; table (slots 0-7), so sprite 6 is at offset 6 and sprite 7 at offset 7.
; Written in all four buffers so the pointer is valid whichever base the
; VIC-II is using.
SPR6_PTR_4000          = $43FE        ; sprite 6 pointer slot, $4000 screen buffer
SPR6_PTR_4400          = $47FE        ; sprite 6 pointer slot, $4400 screen buffer
SPR6_PTR_4800          = $4BFE        ; sprite 6 pointer slot, $4800 screen buffer
SPR6_PTR_4C00          = $4FFE        ; sprite 6 pointer slot, $4C00 screen buffer
SPR7_PTR_4000          = $43FF        ; sprite 7 pointer slot, $4000 screen buffer
SPR7_PTR_4400          = $47FF        ; sprite 7 pointer slot, $4400 screen buffer
SPR7_PTR_4800          = $4BFF        ; sprite 7 pointer slot, $4800 screen buffer
SPR7_PTR_4C00          = $4FFF        ; sprite 7 pointer slot, $4C00 screen buffer

RIVER_PATTERN_ROW_A    = $7F48        ; river-scroll bounce row A (40-col row; zeroed / copy target)
RIVER_PATTERN_ROW_B    = $7F70        ; river-scroll bounce row B (one 40-col row above A)
ENEMY_BRIDGE_DATA      = $A42E        ; Enemy Bridge terrain block; hdr [dest=$5D40, len=$3F]
