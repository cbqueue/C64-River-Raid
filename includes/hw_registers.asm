; ============================================================================
; C64 I/O register map  (operand names for the $D000-$DFFF references below;
; full chip maps - MOS 6566 VIC-II, two MOS 6526 CIAs, MOS 6581 SID - per
; the C64 Programmer's Reference Guide in manuals/)
; ============================================================================

; --- VIC-II ($D000-$D02E; registers alias at +$100: $D100, $D200, $D300) ---
VIC_BASE             = $D000        ; alias: VIC reg block loops ($D000-$D1FF)
VIC_SPR0_X           = $D000        ; MOB 0 X position
VIC_SPR0_Y           = $D001        ; MOB 0 Y position
VIC_SPR1_X           = $D002        ; MOB 1 X position
VIC_SPR1_Y           = $D003        ; MOB 1 Y position
VIC_SPR2_X           = $D004        ; MOB 2 X position
VIC_SPR2_Y           = $D005        ; MOB 2 Y position
VIC_SPR3_X           = $D006        ; MOB 3 X position
VIC_SPR3_Y           = $D007        ; MOB 3 Y position
VIC_SPR4_X           = $D008        ; MOB 4 X position
VIC_SPR4_Y           = $D009        ; MOB 4 Y position
VIC_SPR5_X           = $D00A        ; MOB 5 X position
VIC_SPR5_Y           = $D00B        ; MOB 5 Y position
VIC_SPR6_X           = $D00C        ; MOB 6 X position
VIC_SPR6_Y           = $D00D        ; MOB 6 Y position
VIC_SPR7_X           = $D00E        ; MOB 7 X position
VIC_SPR7_Y           = $D00F        ; MOB 7 Y position
VIC_SPRX_MSB         = $D010        ; sprites 0-7 X bit 8
VIC_CTRL1            = $D011        ; RST8/ECM/BMM/DEN/RSEL + Y fine scroll
VIC_RASTER           = $D012        ; raster position / compare value
VIC_LPEN_X           = $D013        ; light pen X (latched)
VIC_LPEN_Y           = $D014        ; light pen Y (latched)
VIC_SPREN            = $D015        ; sprite enable (bit n = sprite n)
VIC_CTRL2            = $D016        ; RES/MCM/CSEL + X fine scroll
VIC_SPRY_EXP         = $D017        ; sprite Y expand (2x)
VIC_SCRBASE          = $D018        ; screen/charset base
VIC_IRQ_STAT         = $D019        ; VIC interrupt status (write 1 to clear)
VIC_IRQ_EN           = $D01A        ; VIC interrupt enable mask
VIC_SPR_PRI          = $D01B        ; sprite-to-background priority
VIC_SPR_MC           = $D01C        ; sprite multicolor enable
VIC_SPRX_EXP         = $D01D        ; sprite X expand (2x)
VIC_SPSP_COLL        = $D01E        ; sprite-sprite collision (read-clears)
VIC_SPBG_COLL        = $D01F        ; sprite-background collision (read-clears)
VIC_BORDER_COL       = $D020        ; border (exterior) color
VIC_BG_COL0          = $D021        ; background color 0
VIC_BG_COL1          = $D022        ; background color 1
VIC_BG_COL2          = $D023        ; background color 2
VIC_BG_COL3          = $D024        ; background color 3
VIC_MC_SPR0          = $D025        ; multicolor sprite color 0
VIC_MC_SPR1          = $D026        ; multicolor sprite color 1
VIC_SPR_COL0         = $D027        ; sprite 0 color
VIC_SPR_COL1         = $D028        ; sprite 1 color
VIC_SPR_COL2         = $D029        ; sprite 2 color
VIC_SPR_COL3         = $D02A        ; sprite 3 color
VIC_SPR_COL4         = $D02B        ; sprite 4 color
VIC_SPR_COL5         = $D02C        ; sprite 5 color
VIC_SPR_COL6         = $D02D        ; sprite 6 color
VIC_SPR_COL7         = $D02E        ; sprite 7 color

; --- Color RAM ($D800-$DBFF, 4 bits per cell) ---
COLRAM_BASE          = $D800        ; pages at +$0100 / +$0200 / +$0300

; --- CIA1 ($DC00-$DC0F, MOS 6526) ---
CIA1_PRA             = $DC00        ; port A data
CIA1_PRB             = $DC01        ; port B data (C64 PRG: 56321 "Game Port 1" joystick read)
CIA1_DDRA            = $DC02        ; port A data direction
CIA1_DDRB            = $DC03        ; port B data direction
CIA1_TA_LO           = $DC04        ; Timer A low byte
CIA1_TA_HI           = $DC05        ; Timer A high byte
CIA1_TB_LO           = $DC06        ; Timer B low byte
CIA1_TB_HI           = $DC07        ; Timer B high byte
CIA1_TOD_10TH        = $DC08        ; TOD 1/10 sec (BCD)
CIA1_TOD_SEC         = $DC09        ; TOD seconds (BCD)
CIA1_TOD_MIN         = $DC0A        ; TOD minutes (BCD)
CIA1_TOD_HR          = $DC0B        ; TOD hours (BCD)
CIA1_SDR             = $DC0C        ; serial data (shift) register
CIA1_ICR             = $DC0D        ; interrupt control (read clears flags)
CIA1_CRA             = $DC0E        ; control register A (Timer A)
CIA1_CRB             = $DC0F        ; control register B (Timer B)

; --- CIA2 ($DD00-$DD0F, MOS 6526) ---
CIA2_PRA             = $DD00        ; port A data (bits 1-0 -> VIC-II bank: 11->0, 10->1, 01->2, 00->3)
CIA2_PRB             = $DD01        ; port B data (user port / IEC)
CIA2_DDRA            = $DD02        ; port A data direction (VIC bank bits 0-1 need outputs)
CIA2_DDRB            = $DD03        ; port B data direction
CIA2_TA_LO           = $DD04        ; Timer A low byte
CIA2_TA_HI           = $DD05        ; Timer A high byte
CIA2_TB_LO           = $DD06        ; Timer B low byte
CIA2_TB_HI           = $DD07        ; Timer B high byte
CIA2_TOD_10TH        = $DD08        ; TOD 1/10 sec (BCD)
CIA2_TOD_SEC         = $DD09        ; TOD seconds (BCD)
CIA2_TOD_MIN         = $DD0A        ; TOD minutes (BCD)
CIA2_TOD_HR          = $DD0B        ; TOD hours (BCD)
CIA2_SDR             = $DD0C        ; serial data (shift) register
CIA2_ICR             = $DD0D        ; interrupt control (read clears flags)
CIA2_CRA             = $DD0E        ; control register A (Timer A)
CIA2_CRB             = $DD0F        ; control register B (Timer B)

; --- SID ($D400-$D418, MOS 6581; voice blocks stride $07) ---
SID_V1_FREQ_LO       = $D400        ; voice 1 oscillator frequency, low byte
SID_V1_FREQ_HI       = $D401        ; voice 1 oscillator frequency, high byte
SID_V1_PW_LO         = $D402        ; voice 1 pulse width, low byte
SID_V1_PW_HI         = $D403        ; voice 1 pulse width, high nibble
SID_V1_CTRL          = $D404        ; voice 1 control (waveform/gate)
SID_V1_ADC           = $D405        ; voice 1 attack/decay
SID_V1_SR            = $D406        ; voice 1 sustain/release
SID_V2_FREQ_LO       = $D407        ; voice 2 oscillator frequency, low byte
SID_V2_FREQ_HI       = $D408        ; voice 2 oscillator frequency, high byte
SID_V2_PW_LO         = $D409        ; voice 2 pulse width, low byte
SID_V2_PW_HI         = $D40A        ; voice 2 pulse width, high nibble
SID_V2_CTRL          = $D40B        ; voice 2 control (waveform/gate)
SID_V2_ADC           = $D40C        ; voice 2 attack/decay
SID_V2_SR            = $D40D        ; voice 2 sustain/release
SID_V3_FREQ_LO       = $D40E        ; voice 3 oscillator frequency, low byte
SID_V3_FREQ_HI       = $D40F        ; voice 3 oscillator frequency, high byte
SID_V3_PW_LO         = $D410        ; voice 3 pulse width, low byte
SID_V3_PW_HI         = $D411        ; voice 3 pulse width, high nibble
SID_V3_CTRL          = $D412        ; voice 3 control (waveform/gate)
SID_V3_ADC           = $D413        ; voice 3 attack/decay
SID_V3_SR            = $D414        ; voice 3 sustain/release
SID_FC_LO            = $D415        ; filter cutoff frequency, low byte
SID_FC_HI            = $D416        ; filter cutoff frequency, high byte
SID_RES              = $D417        ; filter resonance / mode
SID_MASTER           = $D418        ; master volume / voice disconnect
