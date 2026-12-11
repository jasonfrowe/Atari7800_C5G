# Milestone 2 benches that do not need the whole core (that one is sim/core).
.PHONY: test clean
VFLAGS = --cc --exe --build -Wall -Wno-DECLFILENAME -O2 -CFLAGS -std=c++14
R = ../../rtl

test: obj_fb/Vframebuffer
	./obj_fb/Vframebuffer

obj_fb/Vframebuffer: $(R)/video/framebuffer.sv $(R)/video/hdmi_timing.v tb_fb.cpp
	verilator $(VFLAGS) --Mdir obj_fb --top-module framebuffer $^

clean:
	rm -rf obj_fb
