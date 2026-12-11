# Milestone 1 benches: video timing, the test pattern, I2C set-up of the ADV7513 and SSM2603,
# the I2S tone. `make` builds and runs all three; each exits non-zero on a
# failure.
.PHONY: test lint clean
VFLAGS = --cc --exe --build -Wall -Wno-DECLFILENAME -O2 -CFLAGS -std=c++14
R = ../../rtl

test: lint obj_timing/Vhdmi_timing obj_pattern/Vpattern_m1 obj_av/Vav_init obj_i2s/Vi2s_m1
	./obj_timing/Vhdmi_timing
	./obj_pattern/Vpattern_m1
	./obj_av/Vav_init
	./obj_i2s/Vi2s_m1

# Files without a bench of their own (Verilog-2001 keywords included)
lint:
	verilator --lint-only -Wall -Wno-DECLFILENAME --default-language 1364-2001 $(R)/video/test_pattern.v
	verilator --lint-only -Wall -Wno-DECLFILENAME --default-language 1364-2001 --top-module hdmi_timing $(R)/video/hdmi_timing.v
	verilator --lint-only -Wall -Wno-DECLFILENAME --default-language 1364-2001 --top-module av_init $(R)/i2c/av_init.v $(R)/i2c/i2c_master.v
	verilator --lint-only -Wall -Wno-DECLFILENAME --default-language 1364-2001 --top-module i2s_m1 i2s_m1.v $(R)/audio/i2s_tx.v $(R)/audio/tone.v

obj_timing/Vhdmi_timing: $(R)/video/hdmi_timing.v tb_timing.cpp
	verilator $(VFLAGS) --Mdir obj_timing --top-module hdmi_timing $^

obj_pattern/Vpattern_m1: pattern_m1.v $(R)/video/hdmi_timing.v $(R)/video/test_pattern.v tb_pattern.cpp
	verilator $(VFLAGS) --Mdir obj_pattern --top-module pattern_m1 $^

obj_av/Vav_init: $(R)/i2c/av_init.v $(R)/i2c/i2c_master.v tb_av.cpp
	verilator $(VFLAGS) --Mdir obj_av --top-module av_init \
	    -GCLK_HZ=4000000 -GI2C_HZ=100000 -GMS=400 $^

obj_i2s/Vi2s_m1: i2s_m1.v $(R)/audio/i2s_tx.v $(R)/audio/tone.v tb_i2s.cpp
	verilator $(VFLAGS) --Mdir obj_i2s --top-module i2s_m1 $^

clean:
	rm -rf obj_timing obj_pattern obj_av obj_i2s
