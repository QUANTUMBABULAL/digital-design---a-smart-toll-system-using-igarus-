// atc_system.v
// Automatic Toll Collection System with FSM + On-chip Balance DB + Vehicle Types
// Ready for simulation (iverilog). Synchronous single-clock design.

`timescale 1ns/1ps

module atc_system (
    input  wire        clk,
    input  wire        reset,                // async high
    input  wire        vehicle_detected,     // sensor = 1 when vehicle at gate
    input  wire        rfid_read_valid,      // 1 for one cycle when RFID read ok
    input  wire [7:0]  rfid_id,              // tag id
    input  wire [1:0]  vehicle_type,         // 00=bike,01=car,10=bus,11=truck

    output reg         barrier_open,         // gate control
    output reg         toll_deducted,        // 1-cycle pulse on successful charge
    output reg  [7:0]  account_balance_out,  // visible balance (updated)
    output reg  [1:0]  display_status        // 00=WAIT,01=PROC,10=PASS,11=STOP
);

    // ===== Parameters =====
    // Vehicle-type tolls (can be tuned)
    parameter [7:0] TOLL_BIKE  = 8'd20;
    parameter [7:0] TOLL_CAR   = 8'd50;
    parameter [7:0] TOLL_BUS   = 8'd80;
    parameter [7:0] TOLL_TRUCK = 8'd120;

    // FSM states
    localparam [2:0]
        IDLE          = 3'b000,
        DETECT        = 3'b001,
        CHECK_BALANCE = 3'b010,
        PASS          = 3'b011,
        STOP          = 3'b100,
        EXIT          = 3'b101;

    // ===== On-chip "database" (RFID -> balance) =====
    // 256 entries, index by rfid_id (8-bit)
    reg [7:0] balance_db [0:255];

    integer i;
    initial begin
        // Default all to 0
        for (i = 0; i < 256; i = i + 1) balance_db[i] = 8'd0;
        // Demo accounts
        balance_db[8'd10] = 8'd120;  // Car can pass once (50) and still have 70
        balance_db[8'd21] = 8'd60;   // Car can pass (10 left)
        balance_db[8'd45] = 8'd20;   // Likely STOP (for most vehicle types)
        balance_db[8'd77] = 8'd200;  // Rich truck 🤝
    end

    // ===== Internals =====
    reg [2:0] current_state, next_state;

    // Latching the "transaction context" at read time
    reg [7:0]  rfid_id_reg;
    reg [1:0]  vehicle_type_reg;

    // Snapshot of balance and toll for the active transaction
    reg [7:0]  current_balance;
    reg [7:0]  current_toll;

    // Final balance after deduction (registered to hold across EXIT)
    reg [7:0]  final_balance_reg;

    // ===== Combinational toll selection =====
    always @(*) begin
        case (vehicle_type_reg)
            2'b00: current_toll = TOLL_BIKE;
            2'b01: current_toll = TOLL_CAR;
            2'b10: current_toll = TOLL_BUS;
            2'b11: current_toll = TOLL_TRUCK;
            default: current_toll = TOLL_CAR;
        endcase
    end

    // ===== State register + key sequential actions =====
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            current_state     <= IDLE;
            rfid_id_reg       <= 8'd0;
            vehicle_type_reg  <= 2'b00;
            final_balance_reg <= 8'd0;
        end else begin
            current_state <= next_state;

            // Capture RFID and vehicle type exactly when DETECT→CHECK_BALANCE
            if (current_state == DETECT && rfid_read_valid) begin
                rfid_id_reg      <= rfid_id;
                vehicle_type_reg <= vehicle_type;
            end

            // Read the balance for this RFID on the transition into CHECK_BALANCE
            if (current_state == DETECT && next_state == CHECK_BALANCE) begin
                current_balance <= balance_db[rfid_id];
            end

            // On PASS decision, write back deducted balance to DB and latch final
            if (current_state == CHECK_BALANCE && next_state == PASS) begin
                final_balance_reg                   <= current_balance - current_toll;
                balance_db[rfid_id_reg]            <= current_balance - current_toll; // commit
            end
            // If STOP, keep final_balance_reg as current_balance (no change)
            else if (current_state == CHECK_BALANCE && next_state == STOP) begin
                final_balance_reg <= current_balance;
            end
            // Refresh visible balance when idle/detect (shows latest DB value)
            else if (current_state == IDLE || current_state == DETECT) begin
                final_balance_reg <= balance_db[rfid_id]; // passive mirror
            end
        end
    end

    // ===== Next-state logic =====
    always @(*) begin
        next_state = current_state;
        case (current_state)
            IDLE: begin
                if (vehicle_detected) next_state = DETECT;
            end

            DETECT: begin
                if (rfid_read_valid)       next_state = CHECK_BALANCE;
                else if (!vehicle_detected) next_state = IDLE; // left early
            end

            CHECK_BALANCE: begin
                // Compare using the current (combinational) toll & registered balance
                if (current_balance >= current_toll) next_state = PASS;
                else                                  next_state = STOP;
            end

            PASS: begin
                // Keep barrier open while vehicle present; close when it leaves
                if (!vehicle_detected) next_state = EXIT;
            end

            STOP: begin
                // Wait until vehicle backs out
                if (!vehicle_detected) next_state = IDLE;
            end

            EXIT: begin
                next_state = IDLE;
            end

            default: next_state = IDLE;
        endcase
    end

    // ===== Output logic =====
    always @(*) begin
        // defaults
        barrier_open        = 1'b0;
        toll_deducted       = 1'b0;
        display_status      = 2'b00;      // WAIT
        account_balance_out = final_balance_reg;

        case (current_state)
            IDLE: begin
                display_status      = 2'b00;            // WAIT
                account_balance_out = final_balance_reg;
            end

            DETECT: begin
                display_status      = 2'b01;            // PROC
                account_balance_out = final_balance_reg;
            end

            CHECK_BALANCE: begin
                display_status      = 2'b01;            // PROC
                // show pre-decision balance
                account_balance_out = current_balance;
            end

            PASS: begin
                barrier_open        = 1'b1;
                toll_deducted       = 1'b1;             // 1-cycle pulse in PASS
                display_status      = 2'b10;            // PASS
                account_balance_out = current_balance - current_toll;
            end

            STOP: begin
                display_status      = 2'b11;            // STOP
                account_balance_out = current_balance;  // unchanged
            end

            EXIT: begin
                display_status      = 2'b00;            // back to WAIT
                account_balance_out = final_balance_reg;
            end

            default: begin
                display_status      = 2'b11;            // treat as error
            end
        endcase
    end

endmodule
