// =============================================================
// Module      : traffic_light_tb
// Description : Self-checking testbench for the traffic light
//                FSM. Plain procedural SystemVerilog (no classes,
//                no covergroups) so it runs on Icarus Verilog
//                with: iverilog -g2012
// =============================================================

`timescale 1ns/1ps

module traffic_light_tb;

    localparam int GREEN_TIME  = 8;
    localparam int YELLOW_TIME = 3;
    localparam int NUM_CYCLES_TO_RUN = 400; // clock cycles of simulation

    logic clk;
    logic rst_n;

    logic ns_red, ns_yellow, ns_green;
    logic ew_red, ew_yellow, ew_green;

    // ---------------------------------------------------------
    // DUT
    // ---------------------------------------------------------
    traffic_light_fsm #(
        .GREEN_TIME  (GREEN_TIME),
        .YELLOW_TIME (YELLOW_TIME)
    ) dut (
        .clk       (clk),
        .rst_n     (rst_n),
        .ns_red    (ns_red),
        .ns_yellow (ns_yellow),
        .ns_green  (ns_green),
        .ew_red    (ew_red),
        .ew_yellow (ew_yellow),
        .ew_green  (ew_green)
    );

    // ---------------------------------------------------------
    // Clock
    // ---------------------------------------------------------
    initial clk = 0;
    always #5 clk = ~clk; // 100MHz

    // ---------------------------------------------------------
    // Phase encoding, used purely by the testbench to reason
    // about which legal state the DUT's outputs represent.
    //   0 = NS_GREEN   1 = NS_YELLOW
    //   2 = EW_GREEN   3 = EW_YELLOW
    //  -1 = illegal / unrecognized output combination
    // ---------------------------------------------------------
    function automatic int decode_phase(
        input bit r_ns, input bit y_ns, input bit g_ns,
        input bit r_ew, input bit y_ew, input bit g_ew
    );
        if (g_ns && r_ew)      return 0;
        else if (y_ns && r_ew) return 1;
        else if (g_ew && r_ns) return 2;
        else if (y_ew && r_ns) return 3;
        else                   return -1;
    endfunction

    // Legal next phase for each phase (strict round-robin order)
    int next_of[0:3];
    initial begin
        next_of[0] = 1; // NS_GREEN  -> NS_YELLOW
        next_of[1] = 2; // NS_YELLOW -> EW_GREEN
        next_of[2] = 3; // EW_GREEN  -> EW_YELLOW
        next_of[3] = 0; // EW_YELLOW -> NS_GREEN
    end

    // ---------------------------------------------------------
    // Stats / manual coverage
    // ---------------------------------------------------------
    int pass_count, fail_count;
    int cur_phase, last_phase;
    bit state_hit      [0:3];
    bit transition_hit [0:3]; // indexed by the FROM state of the transition

    // ---------------------------------------------------------
    // Reset task
    // ---------------------------------------------------------
    task automatic do_reset();
        rst_n = 0;
        repeat (3) @(posedge clk);
        rst_n = 1;
        @(posedge clk);
        $display("[%0t] RESET complete", $time);
    endtask

    // ---------------------------------------------------------
    // Continuous monitor + checker: runs every clock edge once
    // reset has been released
    // ---------------------------------------------------------
    always @(posedge clk) begin
        if (rst_n) begin
            int sum_ns, sum_ew;

            // --- One-hot checks: exactly one light per direction ---
            sum_ns = ns_red + ns_yellow + ns_green;
            sum_ew = ew_red + ew_yellow + ew_green;

            assert (sum_ns == 1)
                else begin
                    $error("[%0t] ASSERT FAIL: NS lights not one-hot (sum=%0d)", $time, sum_ns);
                    fail_count++;
                end

            assert (sum_ew == 1)
                else begin
                    $error("[%0t] ASSERT FAIL: EW lights not one-hot (sum=%0d)", $time, sum_ew);
                    fail_count++;
                end

            // --- Safety check: never both directions green at once ---
            assert (!(ns_green && ew_green))
                else begin
                    $error("[%0t] ASSERT FAIL: SAFETY VIOLATION - both directions green", $time);
                    fail_count++;
                end

            // --- Decode current phase from outputs ---
            cur_phase = decode_phase(ns_red, ns_yellow, ns_green,
                                      ew_red, ew_yellow, ew_green);

            assert (cur_phase != -1)
                else begin
                    $error("[%0t] ASSERT FAIL: unrecognized light combination", $time);
                    fail_count++;
                end

            if (cur_phase != -1) begin
                state_hit[cur_phase] = 1;

                if (last_phase != -1 && cur_phase != last_phase) begin
                    // A transition just happened - check it's legal
                    if (cur_phase == next_of[last_phase]) begin
                        transition_hit[last_phase] = 1;
                        pass_count++;
                    end else begin
                        $error("[%0t] ASSERT FAIL: illegal transition %0d -> %0d",
                                $time, last_phase, cur_phase);
                        fail_count++;
                    end
                end

                last_phase = cur_phase;
            end
        end
    end

    // ---------------------------------------------------------
    // Main stimulus: just reset and let the FSM run freely.
    // There's no input stimulus to drive here - the FSM is
    // self-running - so the "test" is really the continuous
    // checker above, observing free-running behavior for long
    // enough to exercise every state and every transition.
    // ---------------------------------------------------------
    initial begin
        pass_count = 0;
        fail_count = 0;
        last_phase = -1;

        for (int i = 0; i < 4; i++) begin
            state_hit[i]      = 0;
            transition_hit[i] = 0;
        end

        do_reset();

        $display("[%0t] --- Running FSM freely for %0d cycles ---", $time, NUM_CYCLES_TO_RUN);
        repeat (NUM_CYCLES_TO_RUN) @(posedge clk);

        // ---------------------------------------------------------
        // Final report
        // ---------------------------------------------------------
        $display("=====================================================");
        $display(" TEST SUMMARY");
        $display("   Legal transitions observed : %0d", pass_count);
        $display("   Failures (illegal/unsafe)  : %0d", fail_count);
        $display("-----------------------------------------------------");
        $display(" COVERAGE (manual bins)");
        $display("   NS_GREEN visited   : %0s", state_hit[0] ? "HIT" : "MISS");
        $display("   NS_YELLOW visited  : %0s", state_hit[1] ? "HIT" : "MISS");
        $display("   EW_GREEN visited   : %0s", state_hit[2] ? "HIT" : "MISS");
        $display("   EW_YELLOW visited  : %0s", state_hit[3] ? "HIT" : "MISS");
        $display("   Transition NS_G->NS_Y : %0s", transition_hit[0] ? "HIT" : "MISS");
        $display("   Transition NS_Y->EW_G : %0s", transition_hit[1] ? "HIT" : "MISS");
        $display("   Transition EW_G->EW_Y : %0s", transition_hit[2] ? "HIT" : "MISS");
        $display("   Transition EW_Y->NS_G : %0s", transition_hit[3] ? "HIT" : "MISS");
        $display("=====================================================");

        if (fail_count == 0)
            $display(" RESULT: ALL CHECKS PASSED");
        else
            $display(" RESULT: %0d CHECK(S) FAILED", fail_count);

        $finish;
    end

    // ---------------------------------------------------------
    // Waveform dump
    // ---------------------------------------------------------
    initial begin
        $dumpfile("traffic_light_tb.vcd");
        $dumpvars(0, traffic_light_tb);
    end

    // Safety timeout
    initial begin
        #50000;
        $display("[%0t] TIMEOUT - forcing finish", $time);
        $finish;
    end

endmodule
