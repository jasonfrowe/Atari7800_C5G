# The MiSTer 7800 core (rtl/core) in Verilator, running a cartridge image.
#   make                       build
#   make run ROM=x.a78 N=200   run N frames, pictures in out/
#   make test                  mathtest must end on its green screen
.PHONY: build run test clean
# Test images come from the AstroCart V4 repository (GPL, not copied here)
ASTROCART ?= $(HOME)/Software/FPGA/Atari7800_AstroCart_V4
ROM ?= $(ASTROCART)/tests/mathtest/build/mathtest.a78
N   ?= 200
VFLAGS = --cc --exe --build -O3 --x-assign fast --x-initial fast --timescale 1ns/1ps \
         -Wno-fatal -Wno-lint -Wno-style -Wno-TIMESCALEMOD -Wno-MULTIDRIVEN \
         -DNO_ARM_MAPPER -DEXTERNAL_CARTRAM -CFLAGS "-O2 -std=c++14" --top-module core_sim

build: obj_dir/Vcore_sim

obj_dir/Vcore_sim: core_sim.sv tb_core.cpp core.f
	verilator $(VFLAGS) -f core.f core_sim.sv tb_core.cpp

run: build
	mkdir -p out
	./obj_dir/Vcore_sim $(ROM) $(N) out

# mathtest turns the screen green when every check passes
test: build
	mkdir -p out
	./obj_dir/Vcore_sim $(ASTROCART)/tests/mathtest/build/mathtest.a78 60 out | tee out/mathtest.log
	grep -q "colours by share: 5BB341" out/mathtest.log

clean:
	rm -rf obj_dir out
