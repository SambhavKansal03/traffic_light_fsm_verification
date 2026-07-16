// =============================================================
// Module      : traffic_light_fsm
// Description : Moore FSM controlling traffic lights for a
//                2-way intersection (North-South vs East-West).
//                Cycles: NS_GREEN -> NS_YELLOW -> EW_GREEN ->
//                        EW_YELLOW -> back to NS_GREEN
// =============================================================

module traffic_light_fsm #(
    parameter int GREEN_TIME  = 8,  // clock cycles a green light stays on
    parameter int YELLOW_TIME = 3   // clock cycles a yellow light stays on
) (
    input  logic clk,
    input  logic rst_n,

    output logic ns_red,
    output logic ns_yellow,
    output logic ns_green,

    output logic ew_red,
    output logic ew_yellow,
    output logic ew_green
);

    typedef enum logic [1:0] {
        S_NS_GREEN,
        S_NS_YELLOW,
        S_EW_GREEN,
        S_EW_YELLOW
    } state_e;

    state_e state;
    int unsigned timer;

    // ---------------------------------------------------------
    // State register: advances to the next phase once the
    // current phase's timer expires
    // ---------------------------------------------------------
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= S_NS_GREEN;
            timer <= '0;
        end else begin
            case (state)
                S_NS_GREEN: begin
                    if (timer == GREEN_TIME - 1) begin
                        state <= S_NS_YELLOW;
                        timer <= '0;
                    end else begin
                        timer <= timer + 1;
                    end
                end

                S_NS_YELLOW: begin
                    if (timer == YELLOW_TIME - 1) begin
                        state <= S_EW_GREEN;
                        timer <= '0;
                    end else begin
                        timer <= timer + 1;
                    end
                end

                S_EW_GREEN: begin
                    if (timer == GREEN_TIME - 1) begin
                        state <= S_EW_YELLOW;
                        timer <= '0;
                    end else begin
                        timer <= timer + 1;
                    end
                end

                S_EW_YELLOW: begin
                    if (timer == YELLOW_TIME - 1) begin
                        state <= S_NS_GREEN;
                        timer <= '0;
                    end else begin
                        timer <= timer + 1;
                    end
                end

                default: begin
                    state <= S_NS_GREEN;
                    timer <= '0;
                end
            endcase
        end
    end

    // ---------------------------------------------------------
    // Output logic: exactly one light per direction is on,
    // and the two directions are never both green
    // ---------------------------------------------------------
    always_comb begin
        ns_red = 1'b0; ns_yellow = 1'b0; ns_green = 1'b0;
        ew_red = 1'b0; ew_yellow = 1'b0; ew_green = 1'b0;

        case (state)
            S_NS_GREEN: begin
                ns_green = 1'b1;
                ew_red   = 1'b1;
            end
            S_NS_YELLOW: begin
                ns_yellow = 1'b1;
                ew_red    = 1'b1;
            end
            S_EW_GREEN: begin
                ew_green = 1'b1;
                ns_red   = 1'b1;
            end
            S_EW_YELLOW: begin
                ew_yellow = 1'b1;
                ns_red    = 1'b1;
            end
            default: begin
                ns_red = 1'b1;
                ew_red = 1'b1; // safe fallback: everything stopped
            end
        endcase
    end

endmodule
