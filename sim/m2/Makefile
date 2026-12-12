# Milestone 2 benches that do not need the whole core (that one is sim/core).
.PHONY: test clean
# PROCASSINIT: power-up values on registers are intended (FPGA)
VFLAGS = --cc --exe --build -Wall -Wno-DECLFILENAME -Wno-PROCASSINIT -O2 -CFLAGS -std=c++14
R = ../../rtl

test: obj_fb/Vframebuffer obj_audio/Vaudio_bridge
	./obj_fb/Vframebuffer
	./obj_fb/Vframebuffer tia
	./obj_fb/Vframebuffer 43
	./obj_audio/Vaudio_bridge

obj_fb/Vframebuffer: $(R)/video/framebuffer.sv $(R)/video/hdmi_timing.v tb_fb.cpp
	verilator $(VFLAGS) --Mdir obj_fb --top-module framebuffer $^

obj_audio/Vaudio_bridge: $(R)/audio/audio_bridge.sv tb_audio.cpp
	verilator $(VFLAGS) --Mdir obj_audio --top-module audio_bridge $^

clean:
	rm -rf obj_fb obj_audio
