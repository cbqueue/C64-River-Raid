; ============================================================
; Zero-page variables  ($00-$FF; the addresses the 6510
; reads/writes directly each frame -- per-frame scratch +
; persistent game latches). Documentation-only constant
; definitions (emit no bytes); [reused] = register shared
; across more than one routine context.
; ============================================================
ZP_00                  = $00          ; 6510 I/O direction (ROM/RAM switch); cold boot writes $2F
ZP_01                  = $01          ; 6510 I/O port A (ROM/RAM switch: HIRAM/CHAREN/LORAM bits)
ZP_X_SAVE              = $02          ; scratch X save/restore (scatter/copy routines)
ZP_ENEMY_X_PHASE       = $03          ; enemy move X-base phase (1..5, wraps to 1)
ZP_RIVER_POS           = $04          ; river scroll position (scanline zone); += RIVER_POS_STEP/frame
ZP_SCREEN_BASE_LATCH   = $07          ; mirror of $D018 screen/charset base
ZP_SCROLL_PHASE        = $08          ; river-scroll phase (ZP_ZONE_COUNTER & $07)
ZP_GAME_MODE           = $09          ; game mode / active player (0..7; bit0 = 2P, F3 cycles)
ZP_OBJECT_Y_BASE       = $0A          ; object Y positions ($0A,x; 12 slots)
ZP_OBJECT_STATE_BASE   = $1A          ; object state bytes ($1A,x; zeroed at level init) [reused]
ZP_ROTATE_STATE_FLAG   = $32          ; level-rotate state (bit7 = rotated)
ZP_FRAME_PHASE         = $33          ; per-frame vs raster-wait phase machine (0/1/2)
ZP_GAME_ACTIVE_FLAG    = $37          ; game active (bit7 set = active)
ZP_GO_COUNTDOWN        = $38          ; game-over / round countdown timer
ZP_FUEL_SUBCOUNTER     = $39          ; fuel BCD sub-counter
ZP_RIVER_EDGE_STATE    = $3B          ; river edge/width state machine
ZP_RIVER_ROTATE        = $3C          ; width/rotate state; routes level-rotate
ZP_ZONE_COUNTER        = $3D          ; zone counter (0-31)
ZP_SCROLL_DELTA        = $43          ; river scroll delta ($65 += $43)
ZP_SCROLL_VARIANT      = $44          ; scroll variant / spawn offset
ZP_TANK_SHAPE_FRAME    = $46          ; tank tread-anim frame (sprite-5 shape pointer)
ZP_TANK_X              = $47          ; tank sprite X position
ZP_SHELL_X             = $4B          ; player bullet X position
ZP_X_VELOCITY          = $4C          ; object/bullet X velocity (RESPAWN_XVEL)
ZP_Y_VELOCITY          = $4D          ; object/bullet Y velocity (RESPAWN_YVEL)
ZP_SHELL_Y             = $4E          ; player bullet Y position [reused: level phase wrap]
ZP_TANK_NUDGE_FLAG     = $4F          ; bit7 = tank Y nudge gate [reused: level phase wrap]
ZP_OBJECT_MOVE_BIT     = $51          ; object move/direction bits ($51,x bit3 = direction)
ZP_FUEL_ZONE_CTR       = $60          ; fuel-zone counter (by zone)
ZP_BULLET_STATE        = $61          ; player bullet flight state (0=ready, 1..$10=flight)
ZP_STAGE_FUEL_RAW      = $63          ; level fuel raw (staging; LEVEL_FUEL_RAW -> $79/$63)
ZP_ROCKET_STATE        = $66          ; player rocket/missile state
ZP_FUEL_REMAINING      = $67          ; fuel remaining (dec/inc)
ZP_FUEL_GAUGE_VALUE    = $68          ; fuel gauge display value
ZP_PLAYER_SPEED        = $69          ; player speed [reused as rocket X scratch]
ZP_EXTRA_LIVES         = $6B          ; extra lives (bonus)
ZP_GO_CHECK_VALUE      = $6C          ; game-over fuel/life check value [reused]
ZP_FUEL_GAUGE_BASE_X   = $6E          ; fuel gauge home X base [reused: explosion-anim toggle]
ZP_PHASE_COUNTER       = $70          ; level phase counter (wraps at PHASE_PERIOD=$50)
ZP_FUEL_BCD_HI         = $71          ; fuel BCD high digit
ZP_FUEL_BCD_LO         = $72          ; fuel BCD low digit
ZP_SCORE_BCD_H100000   = $73          ; score BCD 100000s digit
ZP_SCORE_BCD_H1000     = $74          ; score BCD 1000s digit
ZP_SCORE_BCD_H1        = $75          ; score BCD 1s digit
ZP_LIVE_RIVER_WIDTH    = $76          ; live river width (LEVEL_RIVER_WIDTH -> $76/$B9)
ZP_LIVE_RIVER_X        = $77          ; live river X position (LEVEL_RIVER_X -> $77/$BA)
ZP_LIVE_BANK_CLASS     = $78          ; live bank class/edge bits (LEVEL_BANK_CLASS -> $78/$BB)
ZP_LIVE_FUEL_RAW       = $79          ; live fuel raw (LEVEL_FUEL_RAW -> $79/$63)
ZP_SCORE_DIGIT_IDX     = $7A          ; score digit index
ZP_LEVEL_PHASE_ALT     = $7B          ; 2P level-phase swap target ($7B,x)
ZP_LEVEL_TIMER         = $86          ; level/round timer
ZP_ACTIVE_PLAYER       = $87          ; active player (0=Port A, 1=Port B)
ZP_GAMEOVER_COUNTER    = $88          ; game-over counter
ZP_AUDIO_FREQ_HI       = $89          ; audio frequency high (ROR sweep)
ZP_AUDIO_FREQ_LO       = $8A          ; audio frequency low (ROR sweep)
ZP_AUDIO_SWEEP_1       = $8B          ; audio sweep counter 1 (death init AUDIO_SWEEP_INIT)
ZP_AUDIO_SWEEP_2       = $8C          ; audio sweep counter 2 (V1 control)
ZP_AUDIO_SWEEP_3       = $8D          ; audio sweep counter 3
ZP_AUDIO_SWEEP_4       = $8E          ; audio sweep counter 4 (V2, game-active gate)
ZP_AUDIO_COUNTER       = $8F          ; audio engine counter [reused]
ZP_OBJECT_TYPE_A       = $90          ; object type A ($90,x)
ZP_OBJECT_TYPE_B       = $9C          ; object type/variant B ($9C,x)
ZP_OBJECT_X            = $A8          ; object X position ($A8,x)
ZP_GEN_PTR_LO          = $B4          ; general-purpose 16-bit pointer low (with $B5)
ZP_GEN_PTR_HI          = $B5          ; general-purpose 16-bit pointer high (with $B4)
ZP_SCATTER_DEST_LO     = $B6          ; scatter-copy destination pointer low [reused: enemy X-base]
ZP_SCATTER_DEST_HI     = $B7          ; scatter-copy destination pointer high [reused: enemy base]
ZP_STAGE_RIVER_WIDTH   = $B9          ; staging river width (LEVEL_RIVER_WIDTH -> $76/$B9)
ZP_STAGE_RIVER_X       = $BA          ; staging river X (LEVEL_RIVER_X -> $77/$BA)
ZP_STAGE_BANK_CLASS    = $BB          ; staging bank class (LEVEL_BANK_CLASS -> $78/$BB)
ZP_OLD_RIVER_WIDTH     = $BC          ; old river width (saved pre-rotate; $76 -> $BC)
ZP_OLD_BANK_CLASS      = $BE          ; old bank class (saved pre-rotate; $78 -> $BE)
ZP_RIVER_WIDTH         = $C0          ; computed river width (edge state -> $C0)
ZP_OBJECT_X_MIN        = $C2          ; object X minimum bound (X >= $C2)
ZP_ENEMY_Y_OFFSET      = $C3          ; enemy Y offset (Y=(>>2)-$C3)
ZP_PATROL_PHASE        = $C4          ; patrol phase counter ($C4 += 2)
ZP_SCROLL_X_LIMIT      = $C6          ; river scroll X limit
ZP_PATROL_C_COUNTER    = $C8          ; patrol-C counter (set 5 / 0)
ZP_SCATTER_SRC_LO      = $CA          ; scatter-copy source pointer low ($CA/$CB)
ZP_EXPLODE_STATE       = $CF          ; audio explosion state [reused]
ZP_BANK_SIDE_FLAG      = $D1          ; bank side flag (toggle on object X > limit)
ZP_AUDIO_STATE         = $D4          ; audio state (0=silence,1=eng,2=boom,3=fuel)
ZP_SPRITE_OBJ_IDX      = $D7          ; object index for sprite 6/7 placement
ZP_SLOT_X_WRITE_IDX    = $D9          ; per-slot X-table write index ($D9++)
ZP_REFUEL_X            = $DE          ; refuel X position
ZP_MOTION_TEMP         = $E0          ; motion / X&3 scratch
ZP_V1_WAVEFORM         = $E1          ; SID voice-1 waveform latch
ZP_V2_WAVEFORM         = $E2          ; SID voice-2 waveform latch
ZP_V3_WAVEFORM         = $E3          ; SID voice-3 waveform latch
ZP_OBJECT_STATE        = $E4          ; object state bytes ($E4,x; zeroed at level init)
ZP_OBJECT_LIVE_FLAG    = $F0          ; live-object flag ($F0,x; 12 objects)

; --- Frame / scroll sequencing ---
ZP_FRAME_INIT_LATCH    = $36          ; one-shot: 0 on first frame after setup, latched non-zero after; gates zone init
ZP_SCROLL_TABLE_IDX    = $05          ; 5..0 per-IRQ countdown; indexes MAIN_FRAME_SCROLL_TABLE ($D018 OR-bits)
ZP_SCROLL_STEP         = $06          ; scroll step in screen (5..0, one per 32-scanline IRQ); 5 = frame gate for SCROLL_OBJECTS_DOWN, 0 = roll point
ZP_FRAME_FLAG          = $17          ; raster/frame flag ($FF at frame setup); ENEMY_TIMER_GATE gates on & $0F; $C0 = $17 ^ $41
ZP_PREROLL_TIMER       = $B8          ; 2-frame pre-roll timer (init 2, @main_frame_pre_roll_sync)
ZP_SHIFT_PARITY        = $41          ; XOR 1 on each 12-object slot shift; feeds $C0 = $17 ^ $41

; --- Player / input ---
ZP_JOY_DIR             = $18          ; joystick direction bits 0-3 (JOYSTICK_READ)
ZP_JOY_FIRE_LATCH      = $19          ; fire-button bit 4 (JOYSTICK_READ)
ZP_PLAYER_X_ACC        = $3E          ; player X accumulator: += $69 (speed) per tick; carry -> scroll tick
ZP_TANK_Y              = $48          ; tank Y (sprite 5); scrolls with river

; --- Shell (sprite 4) / other sprites ---
ZP_SHELL_SHAPE_PTR     = $49          ; shell shape-pointer value (init $40 -> $2400); written to the $4xxC slots
ZP_SHELL_SHAPE_INIT    = $50          ; init $40 with $46/$49/$6E (INPUT_UTIL); no other refs found [unconfirmed]
ZP_SHELL_Y_ACC         = $4A          ; shell Y accumulator (TANK_BULLET: += $4C velocity)
ZP_SPR3_Y              = $D0          ; sprite 3 Y (scrolls with river; init $28/$29 at patrol-B spawn)

; --- Collision latches (per scroll step x = $06) ---
ZP_SPRSP_COLL_LATCH    = $1B          ; spr-spr collision latch ($1B,x); bare $1B also latched at MAIN_FRAME_ROLL_SEQ
ZP_SPRBG_REBASE_LATCH  = $20          ; spr-bg latch at screen rebase; overlaps $1B+5
ZP_SPRBG_COLL_LATCH    = $21          ; spr-bg collision latch ($21,x)

; --- Object pool / per-object arrays ---
ZP_OBJECT_LIVE2        = $26          ; per-object flag companion to $F0 ($26,x, 12 slots); also latches the spr-7 object idx (x = $06)
ZP_SPR6_OBJ_LATCH      = $2C          ; spr-6 object index latch ($2C,x; x = $06)
ZP_OBJECT_POOL_HEAD    = $5E          ; pool head / next-empty object index
ZP_OBJECT_COUNT        = $5F          ; live object count (capped at NUM_OBJECTS)
ZP_SPAWN_COUNT         = $62          ; cumulative spawn count (capped at NUM_OBJECTS)
ZP_TEMPLATE_TAIL       = $16          ; $FF stored after the OBJ_STATE_TEMPLATE copy; no other refs [unconfirmed]
ZP_OBJ_YVEL            = $F6          ; per-object Y motion value ($F6,x; OBJECT_UPDATE)

; --- River width / spawn generation ---
ZP_SPAWN_GATE          = $40          ; spawn-gate countdown (init $13 at round init); underflow forces $5F = NUM_OBJECTS
ZP_WIDTH_TARGET_X4     = $42          ; target width x 4 (RIVER_SCROLL)
ZP_RIVER_LEFT_EDGE     = $64          ; left bank edge (right edge = $64 + 2*$65; shifts -2 per delta apply)
ZP_RIVER_HALF_WIDTH    = $65          ; river half-width
ZP_LEVEL_TICK          = $6A          ; width-cycle countdown; 0 -> LEVEL_CONFIG_ROTATE
ZP_WIDTH_PHASE         = $6D          ; width-phase counter (reset $10 on rotation)
ZP_RIVER_WIDTH_ZONE    = $6F          ; current-zone river width
ZP_WIDTH_MIN_BOUND     = $3A          ; width copy for min bound (=$6F; spawn X clamp)
ZP_SPAWN_WIDTH_STAGE   = $45          ; spawn width stage (bank N-bit test, bit 6)
ZP_SPAWN_X_STAGE       = $C7          ; X-4 staging (OBJECT_LOGIC_44); no reads found [unconfirmed]
ZP_SPAWN_X_LEFT        = $D2          ; left-bank spawn X limit
ZP_SPAWN_X_RIGHT       = $D3          ; right-bank spawn X limit
ZP_BANK_WIDTH          = $D5          ; bank width = ($40-$D6)<<1
ZP_BANK_EDGE           = $D6          ; bank edge = max($65, $42)
ZP_SPAWN_Y_OFF         = $CC          ; spawn Y offset (SPAWN_Y_OFFSET,x)
ZP_SPAWN_KIND          = $CD          ; spawn kind (SPAWN_KIND,x)
ZP_SPAWN_ZONE_LIMIT    = $CE          ; spawn zone limit (SPAWN_ZONE_MAX,x): zones < this may spawn
ZP_EDGE_LEFT_A         = $DA          ; left-bank edge value; slot-X table base (WRITE_SLOT_X_TABLE: $DA,x)
ZP_EDGE_LEFT_B         = $DB          ; left-bank edge companion
ZP_EDGE_RIGHT_A        = $DC          ; right-bank edge value (zeroed every 16 zones)
ZP_EDGE_RIGHT_B        = $DD          ; right-bank edge companion (zeroed every 16 zones)

; --- HUD / score / fuel ---
ZP_REFUEL_CTR          = $3F          ; refuel countdown (init $17 per refuel); bit 5 gates collision processing in @main_frame
ZP_FUEL_BCD_HI_MIRROR  = $7C          ; fuel BCD hi mirror (0; copy of $71)
ZP_FUEL_BCD_LO_MIRROR  = $7D          ; fuel BCD lo mirror (copy of $72)
ZP_SCORE_MIRROR_BASE   = $7E          ; score BCD mirror ($7E/$7F; cleared at level init; OBJECT_LOGIC_ENTRY source)
ZP_FUEL_BIT_TEST       = $C9          ; bit-tested in the refuel BCD path; never written [unconfirmed]

; --- Level config mirrors ---
ZP_LIVE_CFG_COPY       = $81          ; live-config mirror: $81-$84 = copies of $76-$79 (LEVEL_INIT)
ZP_OLD_RIVER_X         = $BD          ; previous live river X ($77 -> $BD on rotate)
ZP_OLD_FUEL_RAW        = $BF          ; previous live fuel raw ($79 -> $BF on rotate)
ZP_STATE_MACH_GUARD    = $85          ; guard byte; 0 on all reachable paths

; --- Intro / round init ---
ZP_INTRO_FILL_LO       = $B0          ; 16-bit fill pointer lo (intro: $4000-$7FFF <- $40)
ZP_INTRO_FILL_HI       = $B1          ; 16-bit fill pointer hi
ZP_INTRO_SPRITE_CTR    = $C1          ; intro sprite animation counter (init $15)
ZP_ROUNDS_INIT_SCRATCH = $DF          ; zeroed at round init; no reads found [unconfirmed]

; --- Scatter copy / fill ---
ZP_SCATTER_SRC_HI      = $CB          ; scatter source pointer hi ($CA lo / $CB hi)
ZP_FILL_SLOT_COUNT     = $C5          ; fill slot count (SPAWN_UTIL_8)
