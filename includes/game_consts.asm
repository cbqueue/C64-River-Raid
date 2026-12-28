; ============================================================
; Game constants - static characteristics
; ============================================================

; --- Structure ---
NUM_GAME_MODES       = $08          ; F3 cycles 8 modes (mod 8 at $86B0)
MODE_DISPLAY_BASE    = $C1          ; option-screen digit base (screen code = base + mode)
NUM_OBJECTS          = $0C          ; 12 object slots (index 0..11)

; --- Object types ($90,y) ---
OBJ_TYPE_EMPTY_MAX    = $02         ; types 0-1: empty/placeholder
OBJ_TYPE_TEMP_MAX     = $06         ; types 2-5: temporary objects (lifetime $0596,y)
OBJ_TYPE_CROSSER      = $07         ; one-way flyer: wraps, never bounces
OBJ_TYPE_PATROL_A     = $08         ; bounded patrol, 2-frame pair $08<=>$09
OBJ_TYPE_PATROL_B     = $0A         ; bounded patrol, 2-frame pair $0A<=>$0B (promoted $08)
OBJ_TYPE_PATROL_C     = $0D         ; bounded patrol
OBJ_TYPE_PATROL_SLOW  = $0C         ; bounded patrol, gated every other frame
OBJ_TYPE_FUEL         = $0E         ; refuel pickup (no X motion)
OBJ_TYPE_BONUS        = $0F         ; stationary; +2 extra lives

; --- River scroll / screen roll ---
RIVER_POS_STEP       = $20          ; $04 advance per frame (32 scanlines)
RIVER_POS_ROLLSEQ    = $CC          ; full roll sequence when $04 >= this
RIVER_POS_ROLL       = $D3          ; roll threshold; also $04 reset value
RIVER_POS_BASE       = $37          ; post-roll base: $04 = base + $3D (zone)

; --- Raster sync targets ---
RASTER_VBI_BLANK     = $EE          ; wait raster >= 238 (VBI blank)
RASTER_TITLE_END     = $FF          ; title waits raster 255
RASTER_PRE_ROLL      = $A8          ; pre-roll wait raster >= 168
RASTER_ROLL_SYNC     = $D4          ; roll wait raster >= 212
RASTER_FORCE_ROLL    = $DC          ; forced stall raster 220 after roll

; --- Frame clock: CIA1 Timer A period (~60 Hz) ---
TIMER_A_PERIOD_SLOW_LO = $25        ; period 0x4025 (VBI status low)
TIMER_A_PERIOD_SLOW_HI = $40
TIMER_A_PERIOD_FAST_LO = $95        ; period 0x4295 (VBI status high)
TIMER_A_PERIOD_FAST_HI = $42

; --- CIA1 Timer A control (init) ---
CIA1_TIMA_CTRL_IRQ    = $81         ; $DC0D (ICR): set-mask, enable Timer A IRQ
CIA1_ICR_DISABLE_ALL  = $7F         ; $DC0D (ICR): clear-mask, disable all IRQ sources
CIA1_CRA_LOAD_START   = $11         ; $DC0E (CRA): load latch + start, continuous mode

; --- Player speed ($69) ---
SPEED_INITIAL        = $40          ; 64 (start of round)
SPEED_MID            = $80          ; 128 (game inactive)
SPEED_FAST           = $FE          ; 254 (game active)

; --- Fuel / refuel ---
FUEL_OUT_MIN         = $05          ; fuel out when $72 (BCD lo) < 5
PLAYER_X_REFUEL      = $B8          ; player X right threshold (X > $B7)
REFUEL_Y_NEAR        = $29          ; refuel window: |fuelY - playerY| <= 41
REFUEL_Y_FAR         = $41          ; no refuel beyond 65
FUEL_GAUGE_X         = $9D          ; fuel gauge home X ($6E base; sprite X offset)

; --- Score ---
SCORE_CAP            = $99          ; 9,999,999 BCD cap
SCREEN_CODE_0        = $C0          ; first score/fuel digit screen code (custom charset)

; --- VIC-II ---
SPR_0_5_MASK         = $3F          ; sprites 0-5: enable / multicolor / Y-expand
VIC_CTRL_40COL       = $08          ; $D016: 40-column mode
VIC_CHR_BASE_INIT    = $32          ; $D018 char base at init
VIC_CTRL_INIT        = $8B          ; $D011 cold init: VBI + 3-line fine scroll
VIC_CTRL_ROLL        = $1B          ; $D011 title / roll sequence

; --- CIA / SID init ---
CIA2_DDRA_COLD       = $3F          ; $DD02 (DDRA): port A dir at cold start (VIC bank bits 0-1 = outputs)
SID_MASTER_CTRL      = $0F          ; $D418: master volume 15 (max), no voice disconnect
SID_VOICE_COUNT      = $17          ; $D400-$D417 zeroed at init (24 bytes)
SPR_REG_COUNT        = $2E          ; $D000-$D02E zeroed at init (47 regs)
JOY_MASK             = $1F          ; game port: 4 directions + fire (bits 0-4, active low)
JOY_DIR_MASK         = $0F          ; direction bits only
JOY_FIRE             = $10          ; fire button bit

; --- Player ---
PLAYER1_COLOR        = $06          ; active plane color, Port A
PLAYER2_COLOR        = $07          ; active plane color, Port B
PLAYER_Y_FIXED       = $BF          ; plane Y (pinned near bottom)
X_LEFT_EDGE          = $02          ; player X wrap: left edge (X-1 < $02 -> $AC)
X_RIGHT_EDGE         = $AC          ; player X wrap: right edge (X+1 >= $AC -> $02)

; --- Spawn / phase / round ---
SPAWN_X_CENTER       = $57          ; spawn X >= 87: river center (alt patrol bounds)
SPAWN_Y              = $21          ; object spawn Y / player Y baseline (object coords)
SPAWN_Y_ZONE0        = $2B          ; spawn Y when zone counter == 0
PHASE_PERIOD         = $50          ; $70 phase counter wrap (80 frames)
ROUND_TIMER_SPAWN    = $FE          ; $86 level timer init at spawn

; --- Audio (death / explosion) ---
AUDIO_SWEEP_INIT     = $1F          ; $8B sweep counter init on death
AUDIO_FREQ_DEATH_LO  = $18          ; $8A audio freq lo on death

; --- Title screen colors (C64 palette) ---
C64_COLOR_ORANGE     = $08          ; title sprite 0 (jet)
C64_COLOR_YELLOW     = $07          ; title MM0
C64_COLOR_BLUE       = $06          ; title MM1
C64_COLOR_GREEN      = $05          ; title sprite 1

; Char ROM - a different occupant of $D000-$DFFF when CHAREN=0 ($01 bit2=0);
; the VIC-II registers below only live there when CHAREN=1.
CHAR_ROM_BASE        = $D000        ; char ROM base (CHAREN off); code N at +N*8
