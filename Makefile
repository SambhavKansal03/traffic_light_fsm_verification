# =============================================================
# Makefile for Traffic Light FSM Testbench (Icarus Verilog)
# =============================================================

RTL     = rtl/traffic_light_fsm.sv
TB      = tb/traffic_light_tb.sv
TOP     = traffic_light_tb
OUT     = traffic_light_sim

run: $(OUT)
	vvp $(OUT)

$(OUT): $(RTL) $(TB)
	iverilog -g2012 -o $(OUT) $(RTL) $(TB)

wave: run
	gtkwave traffic_light_tb.vcd &

clean:
	rm -f $(OUT) traffic_light_tb.vcd

.PHONY: run wave clean
