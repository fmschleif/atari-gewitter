# ======================================================================
# GEWITTER - Atari XL/XE demo, atasm 6502
# ======================================================================
#   make            assemble and check the memory layout
#   make run        start it in atari800
#   make test       layout, then the logic in a 6502 interpreter
#   make water      film it on PAL and NTSC: is any of the sky's colour in the lake?
#   make tables     check the wave tables against their generator
#   make art        redraw clouds, hills, moon and Fuji (needs numpy)
#   make music      the scores, from tools/gen_music.py
#   make shot       build tools/shot.c, the windowless capture tool
#   make sheet      a picture of the whole show, build/sheet.png
#   make clean
#
# atasm resolves .INCLUDE against the directory it is started from, hence
# -Isrc and the bare names in the source.
# ======================================================================
ASM     := atasm
PY      := python3
BUILD   := build
P       := $(BUILD)/gewitter
SOURCES := $(wildcard src/*.asm src/*.inc src/tables/*.asm src/art/*.asm)
# an unpacked atari800 5.x, configured with --target=libatari800 and made
LIBATARI800 ?= ../../atari800-libatari800

.PHONY: all layout run test water tables art music shot sheet clean
all: $(P).xex layout

# atasm exits 0 on warnings, and "over-written" is the only notice it gives
# that code was assembled on top of code.
define assemble
	@out=$$($(ASM) -Isrc -o$(1) -l$(2) $(3) 2>&1); \
	if echo "$$out" | grep -iE '\berror|over-written' | head -20 | grep .; then \
	    echo "BUILD FAILED: $(3)"; rm -f $(1); exit 1; fi
endef

$(P).xex: $(BUILD)/main.xex $(BUILD)/nobasic.xex tools/pack.py
	@$(PY) tools/pack.py $(BUILD)/nobasic.xex $(BUILD)/main.xex $@
	@echo "built $@ ($$(stat -c%s $@) bytes)"
$(BUILD)/main.xex: $(SOURCES) | $(BUILD)
	$(call assemble,$@,$(P).lbl,src/gewitter.asm)
# Loaded and RUN before the rest arrives: BASIC out, so that what is meant for
# $A000-$BFFF lands in RAM even if OPTION was not held down.  Bytes by hand,
# because atasm writes segments in address order and the INIT vector at $02E2
# would then come before the code at $0600 it points to.
#   lda PORTB : ora #$02 : sta PORTB : rts
$(BUILD)/nobasic.xex: Makefile | $(BUILD)
	@printf '\377\377\000\006\010\006\255\001\323\011\002\215\001\323\140\342\002\343\002\000\006' > $@
$(BUILD):
	@mkdir -p $@

layout: $(P).xex
	@$(PY) tools/check_layout.py $(P)
# A cartridge covers the RAM the demo lives in, and no program can switch one
# off.  So: your own atari800 settings, minus any cartridge, in a copy.
run: $(P).xex
	@sed -E 's/^(CARTRIDGE_(PIGGYBACK_)?FILENAME)=.*/\1=/; s/^(CARTRIDGE_(PIGGYBACK_)?TYPE)=.*/\1=0/' \
	    $(HOME)/.atari800.cfg > $(BUILD)/atari800.cfg 2>/dev/null || true
	atari800 -config $(BUILD)/atari800.cfg -no-autosave-config -xl -pal -nobasic -run $<
test: all
	@$(PY) tools/test_demo.py $(P)
water: all $(BUILD)/xray
	@$(PY) tools/check_water.py $(P).xex $(BUILD)/water
tables:
	@$(PY) tools/gen_tables_all.py --check
art:
	@mkdir -p src/art && $(PY) tools/gen_art.py src/art
music:
	@$(PY) tools/gen_music.py

shot: $(BUILD)/shot
$(BUILD)/shot: tools/shot.c | $(BUILD)
	gcc -O2 -o $@ $< -I$(LIBATARI800)/src/libatari800 $(LIBATARI800)/src/libatari800.a -lm -lpng -lz
$(BUILD)/xray: tools/xray.c | $(BUILD)
	gcc -O2 -o $@ $< -I$(LIBATARI800)/src/libatari800 $(LIBATARI800)/src/libatari800.a -lm -lpng -lz \
	    -Wl,--wrap=GTIA_NewPmScanline,--wrap=GTIA_PutByte,--wrap=ANTIC_PutByte,--wrap=time
sheet: $(P).xex $(BUILD)/shot
	@mkdir -p $(BUILD)/frames && rm -f $(BUILD)/frames/*.ppm
	@$(BUILD)/shot $(P).xex 15300 -o $(BUILD)/frames -e 300
	@$(PY) tools/sheet.py $(BUILD)/sheet.png 4 1 $(BUILD)/frames/*.ppm && echo $(BUILD)/sheet.png
clean:
	rm -rf $(BUILD)
