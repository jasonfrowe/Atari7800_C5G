# The MiSTer 7800 core (rtl/core) in Verilator, running a cartridge image.
#   make                       build
#   make run ROM=x.a78 N=200   run N frames, pictures in out/
#   make test                  mathtest must end on its green screen
#   make flow ROM=x N=100      menu loads x from a card image; the game = ideal memory, every frame
#   make hold                  fire held through the launch: the game waits for the release
.PHONY: build run test flow hold clean
C = ../../rtl/console
# Test images come from the AstroCart V4 repository (GPL, not copied here)
ASTROCART ?= $(HOME)/Software/FPGA/Atari7800_AstroCart_V4
ROM ?= $(ASTROCART)/tests/mathtest/build/mathtest.a78
N   ?= 200
VFLAGS = --cc --exe --build -O3 --x-assign fast --x-initial fast --timescale 1ns/1ps \
         -Wno-fatal -Wno-lint -Wno-style -Wno-TIMESCALEMOD -Wno-MULTIDRIVEN \
         -DNO_ARM_MAPPER -DEXTERNAL_CARTRAM -CFLAGS "-O2 -std=c++14" --top-module core_wrap

build: obj_dir/Vcore_wrap obj_console/Vconsole

obj_dir/Vcore_wrap: $(C)/core_wrap.sv tb_core.cpp core.f
	verilator $(VFLAGS) -f core.f $(C)/core_wrap.sv tb_core.cpp
# the core's own hard stereo (STEREO_MIX=0), to compare the blend with (make blend)
obj_hard/Vcore_wrap: $(C)/core_wrap.sv tb_core.cpp core.f
	verilator $(VFLAGS) --Mdir obj_hard -GSTEREO_MIX=0 -f core.f $(C)/core_wrap.sv tb_core.cpp

# The whole console: menu (menu/menu.bin), SD card model, SRAM model
CONSOLE_RTL = $(C)/vcart_sram.sv $(C)/menu_cart.sv $(C)/core_wrap.sv $(C)/console.sv ../../rtl/sd/sd_spi.v
out/menu.hex: ../../menu/menu.bin
	mkdir -p out
	python3 -c "import sys; d=open(sys.argv[1],'rb').read(); open(sys.argv[2],'w').write(''.join('%02X\\n'%b for b in d))" $< $@
obj_console/Vconsole: tb_console.cpp sd_model.h core.f $(CONSOLE_RTL) out/menu.hex
	verilator $(subst --top-module core_wrap,--top-module console,$(VFLAGS)) --Mdir obj_console \
	    -GMENU_HEX='"out/menu.hex"' -f core.f $(CONSOLE_RTL) tb_console.cpp
# the same with the saves held back 4 s (the reset-button flush test, saves-reset)
obj_console_idle/Vconsole: tb_console.cpp sd_model.h core.f $(CONSOLE_RTL) out/menu.hex
	verilator $(subst --top-module core_wrap,--top-module console,$(VFLAGS)) --Mdir obj_console_idle \
	    -GMENU_HEX='"out/menu.hex"' -GSAVE_IDLE=57000000 -f core.f $(CONSOLE_RTL) tb_console.cpp

run: build
	mkdir -p out
	./obj_dir/Vcore_wrap $(ROM) $(N) out

# mathtest turns the screen green when every check passes
test: build
	mkdir -p out
	./obj_dir/Vcore_wrap $(ASTROCART)/tests/mathtest/build/mathtest.a78 60 out | tee out/mathtest.log
	grep -q "colours by share: 5BB341" out/mathtest.log

# menu -> SD card -> SRAM -> launch: the SRAM must hold the file's ROM and
# the cart settings must match its header (tb_console); the frames are
# compared with the ideal run for information
flow: build
	mkdir -p out/ideal out/console
	python3 ../../tools/mkfat32.py out/card.img --root $(ROM) > /dev/null
	./obj_dir/Vcore_wrap $(ROM) $(N) out/ideal > out/ideal.log
	./obj_console/Vconsole out/card.img $(N) out/console $(ROM) > out/console.log || true
	grep '^frame' out/ideal.log | tail -n +2 > out/ideal.frames
	grep '^frame' out/console.log | tail -n +2 > out/console.frames
	grep -E 'launch|SRAM|ROM|FAIL|PASS' out/console.log
	@paste -d' ' out/ideal.frames out/console.frames | awk '$$4!=$$10 || $$6!=$$12 {n++} END {print n+0, "of", NR, "game frames differ from the ideal run (information)"}'
	grep -q '^PASS' out/console.log

# fire held from the menu through the launch: the core must stay in reset
# until it is released
hold: build
	mkdir -p out/hold
	python3 ../../tools/mkfat32.py out/card_m.img --root ../../roms/mathtest.a78 > /dev/null
	HOLDFIRE=1 ./obj_console/Vconsole out/card_m.img 60 out/hold ../../roms/mathtest.a78 | grep -vE '^frame' | tee out/hold.log
	grep -q '^PASS' out/hold.log

clean:
	rm -rf obj_dir obj_console obj_hdmi out

# High Score Cart / SaveKey saves: ROM is a game whose header asks for one;
# the card has /ASTROCART/HSC.SAV (2K of 0) and SAVEKEY.SAV (32K of $FF),
# their clusters interleaved (--fragment). After N game frames the blocks of
# the two files that the cart wrote back are listed. RESETAT=n presses the
# reset button after game frame n (the menu must wait for the saves).
# S = the output directory.
S ?= out/saves
BIN ?= obj_console/Vconsole
saves: build
	mkdir -p $(S)
	python3 -c "open('$(S)/HSC.SAV','wb').write(bytes(2048)); open('$(S)/SAVEKEY.SAV','wb').write(b'\xff'*32768)"
	python3 ../../tools/mkfat32.py $(S)/card.img --spc 1 --fragment --root $(ROM) \
	    --extra ASTROCART:$(S)/HSC.SAV,$(S)/SAVEKEY.SAV > /dev/null
	MENUDOWN=1 GAMEFIRE=1 ./$(BIN) $(S)/card.img $(N) $(S) $(ROM) | grep -v '^frame' | tee $(S)/log
	for f in HSC SAVEKEY; do python3 ../../tools/fatcat.py $(S)/card.img /ASTROCART/$$f.SAV > $(S)/$$f.after; \
	    python3 -c "import sys; a=open(sys.argv[1],'rb').read(); b=open(sys.argv[2],'rb').read(); \
	    print(sys.argv[3], 'blocks changed:', [i for i in range(len(a)//512) if a[i*512:i*512+512]!=b[i*512:i*512+512]])" \
	    $(S)/$$f.SAV $(S)/$$f.after $$f; done
	grep -q '^PASS' $(S)/log

# the reset button 30 frames after the game's SaveKey save (7800basic's
# high score sample, ROM=), with the saves held back 4 s: the menu's core must
# wait until the save is on the card
saves-reset: obj_console_idle/Vconsole
	$(MAKE) saves S=out/saves_reset N=700 RESETAT=$(RESETAT) BIN=obj_console_idle/Vconsole

# dual-POKEY stereo: ROM= a two-POKEY game; the same frames with the core's
# hard panning and with the blend, left/right correlation of each
blend: obj_dir/Vcore_wrap obj_hard/Vcore_wrap
	mkdir -p out/blend
	WAV=out/blend/hard.raw ./obj_hard/Vcore_wrap $(ROM) $(N) out/blend > /dev/null
	WAV=out/blend/mix.raw ./obj_dir/Vcore_wrap $(ROM) $(N) out/blend > /dev/null
	python3 -c "import array,sys; \
	exec('def st(f):\n a=array.array(\'h\',open(f,\'rb\').read()); l=a[0::2]; r=a[1::2]; n=len(l); ml=sum(l)/n; mr=sum(r)/n\n sl=sum((x-ml)**2 for x in l); sr=sum((y-mr)**2 for y in r); slr=sum((x-ml)*(y-mr) for x,y in zip(l,r))\n return slr/((sl*sr)**0.5 or 1), sum(abs(x-y) for x,y in zip(l,r))/n'); \
	[print(f, 'L/R correlation %.3f, mean |L-R| %.0f' % st('out/blend/'+f+'.raw')) for f in ('hard','mix')]"
