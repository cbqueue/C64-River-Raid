# C64 River Raid — reassembly of the annotated source

ORIG_ROM := original/river_raid.rom

# Base pass: assembles river_raid_base.asm once and emits
# river_raid_code.bin ($8000-$9FFF) and river_raid_data.bin ($A000-$BFFF)
# via the base cfg's rom_lo/rom_hi file= attributes. The final build
# embeds both, plus a $9400-$9E1E slice of the code bin at $B400 (CODE2).
BASE_ASM  := river_raid_base.asm
BASE_ASM_ALL := $(BASE_ASM) $(wildcard includes/*.asm code/*.asm data/*.asm)
BASE_CFG := river_raid_base.cfg
BASE_OBJ := river_raid_base.o
CODE_BIN := river_raid_code.bin
DATA_BIN := river_raid_data.bin

CRT_ASM  := river_raid.asm
CRT_CFG  := river_raid.cfg
CRT_OBJ  := river_raid.o
CRT_BIN  := river_raid.bin
CRT_OUT  := river_raid.crt

PRG_ASM := river_raid_prg.asm
PRG_CFG := river_raid_prg.cfg
PRG_OBJ := river_raid_prg.o
PRG_OUT := river_raid.prg

D64_OUT := river_raid.d64

.PHONY: help all compare clean crt prg d64

help:
	@echo "Usage: make [target]"
	@echo ""
	@echo "  help         print this usage (default target)"
	@echo "  all          build the $(CRT_OUT), $(PRG_OUT) and $(D64_OUT) artifacts"
	@echo "  compare      byte-compare $(CRT_BIN) against $(ORIG_ROM)"
	@echo "  clean        remove build artifacts"
	@echo "  crt          convert $(CRT_BIN) to $(CRT_OUT) via cartconv"
	@echo "  prg          build the disk-loadable PRG $(PRG_OUT)"
	@echo "  d64          package the $(PRG_OUT) in the $(D64_OUT) disk image file"

all: crt prg d64

crt: $(CRT_OUT)

prg: $(PRG_OUT)

d64: $(D64_OUT)

$(BASE_OBJ): $(BASE_ASM_ALL)
	ca65 -t c64 -o $(BASE_OBJ) $(BASE_ASM)

$(CODE_BIN) $(DATA_BIN) &: $(BASE_OBJ) $(BASE_CFG)
	ld65 -C $(BASE_CFG) $(BASE_OBJ)

$(CRT_OBJ): $(CRT_ASM) $(CODE_BIN) $(DATA_BIN)
	ca65 -t c64 -o $(CRT_OBJ) $(CRT_ASM)

$(CRT_BIN): $(CRT_OBJ) $(CRT_CFG)
	ld65 -C $(CRT_CFG) -o $(CRT_BIN) $(CRT_OBJ)

compare: $(CRT_BIN) $(ORIG_ROM)
	@echo "--- ROM: $^"
	@sha256sum $^
	@cmp $^ && echo "IDENTICAL: $(CRT_BIN) matches $(ORIG_ROM)"

$(CRT_OUT): $(CRT_BIN)
	cartconv -t normal -i $(CRT_BIN) -o $(CRT_OUT) -n "River Raid"

$(PRG_OBJ): $(PRG_ASM) $(CRT_BIN)
	ca65 -t c64 -o $(PRG_OBJ) $(PRG_ASM)

$(PRG_OUT): $(PRG_OBJ) $(PRG_CFG)
	ld65 -C $(PRG_CFG) -o $(PRG_OUT) $(PRG_OBJ)

$(D64_OUT): $(PRG_OUT)
	c1541 -format "river raid,01" d64 $(D64_OUT) -attach $(D64_OUT) -write $(PRG_OUT) "river raid"

clean:
	rm -f $(CRT_OBJ) $(CRT_BIN) $(CRT_OUT) $(BASE_OBJ) $(CODE_BIN) $(DATA_BIN) $(PRG_OBJ) $(PRG_OUT) $(D64_OUT)
