# The MiSTer 7800 core (rtl/core) in Verilator, running a cartridge image.
#   make                       build
#   make run ROM=x.a78 N=200   run N frames, pictures in out/
#   make test                  mathtest must end on its green screen
#   make compare ROM=x N=100   console (SRAM controller + model) = ideal memory, every frame
.PHONY: build run test compare clean
# Test images come from the AstroCart V4 repository (GPL, not copied here)
ASTROCART ?= $(HOME)/Software/FPGA/Atari7800_AstroCart_V4
ROM ?= $(ASTROCART)/tests/mathtest/build/mathtest.a78
N   ?= 200
VFLAGS = --cc --exe --build -O3 --x-assign fast --x-initial fast --timescale 1ns/1ps \
         -Wno-fatal -Wno-lint -Wno-style -Wno-TIMESCALEMOD -Wno-MULTIDRIVEN \
         -DNO_ARM_MAPPER -DEXTERNAL_CARTRAM -CFLAGS "-O2 -std=c++14" --top-module core_sim

build: obj_dir/Vcore_sim obj_console/Vconsole_sim

obj_dir/Vcore_sim: core_sim.sv tb_core.cpp core.f
	verilator $(VFLAGS) -f core.f core_sim.sv tb_core.cpp

# The same core behind vcart_sram + boot_loader, SRAM modelled at its pins
CONSOLE_RTL = ../../rtl/console/vcart_sram.sv ../../rtl/console/boot_loader.sv
obj_console/Vconsole_sim: console_sim.sv core_sim.sv tb_core.cpp core.f $(CONSOLE_RTL)
	verilator $(subst --top-module core_sim,--top-module console_sim,$(VFLAGS)) --Mdir obj_console \
	    -CFLAGS -DCONSOLE -GROM_BYTES=524288 -f core.f $(CONSOLE_RTL) core_sim.sv console_sim.sv tb_core.cpp

run: build
	mkdir -p out
	./obj_dir/Vcore_sim $(ROM) $(N) out

# mathtest turns the screen green when every check passes
test: build
	mkdir -p out
	./obj_dir/Vcore_sim $(ASTROCART)/tests/mathtest/build/mathtest.a78 60 out | tee out/mathtest.log
	grep -q "colours by share: 5BB341" out/mathtest.log

# Frame-by-frame: the console with its SRAM must match the core with ideal memory
compare: build
	mkdir -p out/ideal out/console
	python3 ../../tools/a78tohex.py $(ROM) out/rom.hex out/rom.vh
	./obj_dir/Vcore_sim $(ROM) $(N) out/ideal > out/ideal.log
	./obj_console/Vconsole_sim $(ROM) $(N) out/console > out/console.log
	# from frame 2: frame 1's audio CRC also counts the clocks between the
	# core's reset release and the first frame, which differ by the loader
	grep '^frame' out/ideal.log | tail -n +2 > out/ideal.frames
	grep '^frame' out/console.log | tail -n +2 > out/console.frames
	tail -3 out/console.log
	cmp out/ideal.frames out/console.frames && echo "SAME: $(N) frames of $(notdir $(ROM))"

clean:
	rm -rf obj_dir obj_console out
