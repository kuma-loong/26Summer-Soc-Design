`timescale 1ns / 1ps

`include "defines.vh"

// Five-stage (IF/ID/EX/MEM/WB) in-order miniRV core.
// Branches are statically predicted not-taken and resolved in EX.  The EX
// stage forwards results from MEM/WB, while memory and iterative M-extension
// operations stall the younger pipeline until their response is available.
module cpu_core(
    input  wire         cpu_rst,
    input  wire         cpu_clk,

    // Instruction Fetch Interface
    output wire         ifetch_req   /* verilator public */ ,
    output wire [31:0]  ifetch_addr  /* verilator public */ ,
    input  wire         ifetch_ready,
    input  wire         ifetch_valid /* verilator public */ ,
    input  wire [31:0]  ifetch_inst,

    // Data Access Interface
    output reg  [ 3:0]  daccess_ren,
    output reg  [31:0]  daccess_addr,
    input  wire         daccess_ready,
    input  wire         daccess_rvalid,
    input  wire [31:0]  daccess_rdata,
    output reg  [ 3:0]  daccess_wen,
    output reg  [31:0]  daccess_wdata,
    input  wire         daccess_wresp
);

    /***************************** IF *****************************/
    reg         rst_r;
    reg  [31:0] fetch_pc;
    reg  [31:0] request_pc;
    reg         discard_fetch;

    wire first_req = rst_r & !cpu_rst;
    always @(posedge cpu_clk) rst_r <= cpu_rst;

    /***************************** IF/ID **************************/
    reg         id_valid;
    reg  [31:0] id_pc;
    reg  [31:0] id_inst;

    /***************************** ID *****************************/
    wire [ 1:0] id_npc_op;
    wire [ 1:0] id_rf_wsel;
    wire [ 2:0] id_sext_op;
    wire [ 4:0] id_alu_op;
    wire        id_alua_sel;
    wire        id_alub_sel;
    wire [ 2:0] id_ram_rop;
    wire [ 3:0] id_ram_wop;
    wire        id_is_mul;
    wire        id_is_div;
    wire        id_rf_we;
    wire [31:0] id_ext;
    wire [31:0] id_rf_rd1;
    wire [31:0] id_rf_rd2;

    Controller U_CU (
        .opcode     (id_inst[6:0]),
        .funct3     (id_inst[14:12]),
        .funct7     (id_inst[31:25]),
        .npc_op     (id_npc_op),
        .sext_op    (id_sext_op),
        .alu_op     (id_alu_op),
        .alua_sel   (id_alua_sel),
        .alub_sel   (id_alub_sel),
        .is_mul     (id_is_mul),
        .is_div     (id_is_div),
        .ram_r_op   (id_ram_rop),
        .ram_w_op   (id_ram_wop),
        .rf_we      (id_rf_we),
        .rf_wsel    (id_rf_wsel)
    );

    SEXT U_SEXT (
        .op         (id_sext_op),
        .imm        (id_inst[31:7]),
        .ext        (id_ext)
    );

    /***************************** ID/EX **************************/
    reg         ex_valid;
    reg  [31:0] ex_pc;
    reg  [ 4:0] ex_rs1;
    reg  [ 4:0] ex_rs2;
    reg  [ 4:0] ex_rd;
    reg  [31:0] ex_rs1_data;
    reg  [31:0] ex_rs2_data;
    reg  [31:0] ex_ext;
    reg  [ 1:0] ex_npc_op;
    reg  [ 1:0] ex_rf_wsel;
    reg  [ 4:0] ex_alu_op;
    reg         ex_alua_sel;
    reg         ex_alub_sel;
    reg  [ 2:0] ex_ram_rop;
    reg  [ 3:0] ex_ram_wop;
    reg         ex_is_mul;
    reg         ex_is_div;
    reg         ex_rf_we;

    /***************************** EX/MEM *************************/
    reg         mem_valid;
    reg  [31:0] mem_pc;
    reg  [ 4:0] mem_rd;
    reg         mem_rf_we;
    reg  [31:0] mem_result;

    /***************************** MEM/WB *************************/
    reg         wb_valid;
    reg  [31:0] wb_pc;
    reg  [ 4:0] wb_rd;
    reg         wb_rf_we;
    reg  [31:0] wb_result;

    wire wb_write = wb_valid & wb_rf_we & (wb_rd != 5'h0);

    RF U_RF (
        .clk        (cpu_clk),
        .rR1        (id_inst[19:15]),
        .rR2        (id_inst[24:20]),
        .rD1        (id_rf_rd1),
        .rD2        (id_rf_rd2),
        .we         (wb_write),
        .wR         (wb_rd),
        .wD         (wb_result)
    );

    // Register-file write-through closes the WB-to-ID same-edge dependency.
    wire [31:0] id_rs1_data = wb_write && (wb_rd == id_inst[19:15]) ? wb_result : id_rf_rd1;
    wire [31:0] id_rs2_data = wb_write && (wb_rd == id_inst[24:20]) ? wb_result : id_rf_rd2;

    // EX forwarding handles the common back-to-back RAW cases.
    wire [31:0] ex_rs1_fwd = (ex_rs1 != 5'h0) && mem_valid && mem_rf_we && (mem_rd == ex_rs1) ? mem_result :
                             (ex_rs1 != 5'h0) && wb_valid  && wb_rf_we  && (wb_rd  == ex_rs1) ? wb_result  : ex_rs1_data;
    wire [31:0] ex_rs2_fwd = (ex_rs2 != 5'h0) && mem_valid && mem_rf_we && (mem_rd == ex_rs2) ? mem_result :
                             (ex_rs2 != 5'h0) && wb_valid  && wb_rf_we  && (wb_rd  == ex_rs2) ? wb_result  : ex_rs2_data;

    wire [31:0] ex_alu_a = ex_alua_sel ? ex_pc  : ex_rs1_fwd;
    wire [31:0] ex_alu_b = ex_alub_sel ? ex_ext : ex_rs2_fwd;
    wire [31:0] ex_alu_c;
    wire        ex_branch_true;
    wire        ex_mul_div_busy;
    reg         mul_div_started;
    reg         mul_div_finished;
    reg  [31:0] mul_div_result;

    wire ex_mul_div = ex_is_mul | ex_is_div;
    // Only a valid, not-yet-started EX instruction may pulse the iterative
    // unit's start input.  Stale control bits in an invalid EX bubble must not
    // restart the preceding operation.
    wire [4:0] alu_start_op = ex_mul_div ?
                                  (ex_valid && !mul_div_started ? ex_alu_op : `ALU_ADD) :
                                  ex_alu_op;

    ALU U_ALU (
        .rst        (cpu_rst),
        .clk        (cpu_clk),
        .op         (alu_start_op),
        .a          (ex_alu_a),
        .b          (ex_alu_b),
        .br         (ex_branch_true),
        .c          (ex_alu_c),
        .busy       (ex_mul_div_busy)
    );

    wire ex_is_load  = ex_ram_rop != `RAM_EXT_N;
    wire ex_is_store = ex_ram_wop != `RAM_WE_N;
    wire ex_is_memory = ex_is_load | ex_is_store;

    wire [ 3:0] mem_req_ren;
    wire [31:0] mem_req_addr;
    wire [ 3:0] mem_req_wen;
    wire [31:0] mem_req_wdata;
    reg         memory_prepared;
    reg         memory_started;
    reg  [ 3:0] memory_read_enable;
    reg  [31:0] memory_addr;
    reg  [ 3:0] memory_write_enable;
    reg  [31:0] memory_write_data;

    MREQ U_MEM_REQ (
        .ram_addr   (ex_alu_c),
        .ram_rop    (ex_ram_rop),
        .da_ren     (mem_req_ren),
        .da_addr    (mem_req_addr),
        .ram_wop    (ex_ram_wop),
        .ram_wdata  (ex_rs2_fwd),
        .da_wen     (mem_req_wen),
        .da_wdata   (mem_req_wdata)
    );

    wire [31:0] load_result;
    MEXT U_MEM_EXT (
        .op         (ex_ram_rop),
        .din        (daccess_rdata),
        .byte_offs  (memory_prepared ? memory_addr[1:0] : ex_alu_c[1:0]),
        .ext        (load_result)
    );

    wire memory_request_valid = (|(mem_req_ren | mem_req_wen));
    wire memory_misaligned = ex_is_memory & !memory_prepared &
                             !memory_request_valid;
    // A response pulse from the preceding memory instruction can still be
    // visible when the next load/store first enters EX.  Do not let that stale
    // pulse complete a request which has not been launched yet.
    wire memory_done = memory_started &&
                       (ex_is_load ? daccess_rvalid : daccess_wresp);
    wire mul_div_done = mul_div_started & !ex_mul_div_busy;

    // A slow EX operation holds itself and all younger instructions. Older
    // instructions continue through MEM/WB, so forwarding state stays valid.
    wire ex_wait = ex_valid && ((ex_is_memory && !memory_misaligned && !memory_done) |
                                (ex_mul_div && !mul_div_finished));

    wire [31:0] branch_target = (ex_npc_op == `NPC_JALR) ? ((ex_rs1_fwd + ex_ext) & 32'hffff_fffe) :
                                (ex_pc + ex_ext);
    wire ex_redirect = ex_valid && ((ex_npc_op == `NPC_JMP) |
                                    (ex_npc_op == `NPC_JALR) |
                                    ((ex_npc_op == `NPC_BRA) && ex_branch_true));

    reg [31:0] ex_final_result;
    always @(*) begin
        case (ex_rf_wsel)
            `WB_RAM: ex_final_result = load_result;
            `WB_PC4: ex_final_result = ex_pc + 32'd4;
            `WB_EXT: ex_final_result = ex_ext;
            default: ex_final_result = ex_mul_div ? mul_div_result : ex_alu_c;
        endcase
    end

    wire id_is_memory = (id_ram_rop != `RAM_EXT_N) | (id_ram_wop != `RAM_WE_N);
    wire id_is_slow = id_is_memory | id_is_mul | id_is_div;
    wire pause_ifetch = ex_wait | (id_valid & id_is_slow);

    // Redirect requests take priority.  Otherwise, issue one sequential fetch
    // per cycle whenever the IF/ID path is able to make progress.
    assign ifetch_req  = ifetch_ready & (first_req | ex_redirect | !pause_ifetch);
    assign ifetch_addr = ex_redirect ? branch_target : fetch_pc;

    // Data requests are single-cycle pulses.  The EX instruction then waits
    // for the corresponding read-valid or write-response indication.
    always @(*) begin
        daccess_ren   = 4'h0;
        daccess_addr  = memory_prepared ? memory_addr : mem_req_addr;
        daccess_wen   = 4'h0;
        daccess_wdata = memory_prepared ? memory_write_data : mem_req_wdata;
        if (ex_valid && ex_is_memory && !memory_started && daccess_ready) begin
            daccess_ren = memory_prepared ? memory_read_enable : mem_req_ren;
            daccess_wen = memory_prepared ? memory_write_enable : mem_req_wen;
        end
    end

    /************************ Pipeline registers ****************/
    // Pipeline state uses synchronous reset.  Besides matching the clocked
    // pipeline model, this prevents asynchronously-reset address registers
    // from driving BRAM address pins (Vivado DRC REQP-1840).
    always @(posedge cpu_clk) begin
        if (cpu_rst) begin
            fetch_pc           <= `PC_INIT_VAL;
            request_pc         <= `PC_INIT_VAL;
            discard_fetch      <= 1'b0;
            id_valid           <= 1'b0;
            id_pc              <= 32'h0;
            id_inst            <= 32'h0000_0013;
            ex_valid           <= 1'b0;
            ex_pc              <= 32'h0;
            ex_rs1             <= 5'h0;
            ex_rs2             <= 5'h0;
            ex_rd              <= 5'h0;
            ex_rs1_data        <= 32'h0;
            ex_rs2_data        <= 32'h0;
            ex_ext             <= 32'h0;
            ex_npc_op          <= `NPC_PC4;
            ex_rf_wsel         <= `WB_ALU;
            ex_alu_op          <= `ALU_ADD;
            ex_alua_sel        <= `ALU_A_RS1;
            ex_alub_sel        <= `ALU_B_RS2;
            ex_ram_rop         <= `RAM_EXT_N;
            ex_ram_wop         <= `RAM_WE_N;
            ex_is_mul          <= 1'b0;
            ex_is_div          <= 1'b0;
            ex_rf_we           <= 1'b0;
            mem_valid          <= 1'b0;
            mem_pc             <= 32'h0;
            mem_rd             <= 5'h0;
            mem_rf_we          <= 1'b0;
            mem_result         <= 32'h0;
            wb_valid           <= 1'b0;
            wb_pc              <= 32'h0;
            wb_rd              <= 5'h0;
            wb_rf_we           <= 1'b0;
            wb_result          <= 32'h0;
            memory_prepared    <= 1'b0;
            memory_started     <= 1'b0;
            memory_read_enable <= 4'h0;
            memory_addr        <= 32'h0;
            memory_write_enable <= 4'h0;
            memory_write_data  <= 32'h0;
            mul_div_started    <= 1'b0;
            mul_div_finished   <= 1'b0;
            mul_div_result     <= 32'h0;
        end else begin
            if (ex_redirect) begin
                // A cache miss can keep ready low beyond the single cycle in
                // which EX resolves the branch.  Preserve the target until it
                // can be accepted and discard the one old-path response that
                // may still be outstanding.
                fetch_pc <= ifetch_req ? branch_target + 32'd4 : branch_target;
                if (ifetch_req)
                    request_pc <= branch_target;
                discard_fetch <= !ifetch_valid;
            end else begin
                if (ifetch_req) begin
                    request_pc <= ifetch_addr;
                    fetch_pc   <= ifetch_addr + 32'd4;
                end
                if (ifetch_valid && discard_fetch)
                    discard_fetch <= 1'b0;
            end

            // MEM -> WB always drains, even while EX is stalled.
            wb_valid  <= mem_valid;
            wb_pc     <= mem_pc;
            wb_rd     <= mem_rd;
            wb_rf_we  <= mem_rf_we;
            wb_result <= mem_result;

            if (ex_wait) begin
                // The previous MEM value has moved to WB; do not replay it.
                mem_valid <= 1'b0;
                // A fetch launched before the slow instruction entered EX
                // may return while EX is stalled.  Keep that response in the
                // otherwise-empty IF/ID register instead of dropping it.
                if (ifetch_valid && !discard_fetch && !id_valid) begin
                    id_valid <= 1'b1;
                    id_pc    <= request_pc;
                    id_inst  <= ifetch_inst;
                end
                // Keep the effective address and store data stable while the
                // data cache is finishing an older request.  Forwarding
                // sources in MEM/WB are allowed to drain during this stall.
                if (ex_is_memory && !memory_prepared) begin
                    memory_prepared <= 1'b1;
                    memory_read_enable <= mem_req_ren;
                    memory_addr <= mem_req_addr;
                    memory_write_enable <= mem_req_wen;
                    memory_write_data <= mem_req_wdata;
                end
                if (ex_is_memory && !memory_started && daccess_ready)
                    memory_started <= 1'b1;
                if (ex_mul_div && !mul_div_started)
                    mul_div_started <= 1'b1;
                if (ex_mul_div && mul_div_done && !mul_div_finished) begin
                    // Latch the iterative unit result before allowing the EX
                    // instruction to advance.  This also inserts the required
                    // idle boundary between consecutive M-extension starts.
                    mul_div_result   <= ex_alu_c;
                    mul_div_finished <= 1'b1;
                end
            end else begin
                // EX -> MEM
                mem_valid  <= ex_valid;
                mem_pc     <= ex_pc;
                mem_rd     <= ex_rd;
                mem_rf_we  <= ex_rf_we & !memory_misaligned;
                mem_result <= ex_final_result;

                memory_prepared <= 1'b0;
                memory_started  <= 1'b0;
                mul_div_started <= 1'b0;
                mul_div_finished <= 1'b0;

                if (ex_redirect) begin
                    // The ID instruction and the response currently returning
                    // to IF/ID are both on the mispredicted path.
                    ex_valid <= 1'b0;
                    id_valid <= 1'b0;
                end else begin
                    // ID -> EX
                    ex_valid    <= id_valid;
                    ex_pc       <= id_pc;
                    ex_rs1      <= id_inst[19:15];
                    ex_rs2      <= id_inst[24:20];
                    ex_rd       <= id_inst[11:7];
                    ex_rs1_data <= id_rs1_data;
                    ex_rs2_data <= id_rs2_data;
                    ex_ext      <= id_ext;
                    ex_npc_op   <= id_npc_op;
                    ex_rf_wsel  <= id_rf_wsel;
                    ex_alu_op   <= id_alu_op;
                    ex_alua_sel <= id_alua_sel;
                    ex_alub_sel <= id_alub_sel;
                    ex_ram_rop  <= id_ram_rop;
                    ex_ram_wop  <= id_ram_wop;
                    ex_is_mul   <= id_is_mul;
                    ex_is_div   <= id_is_div;
                    ex_rf_we    <= id_rf_we;

                    // A response belongs to the request_pc saved when its
                    // request was issued one cycle earlier.
                    if (ifetch_valid && !discard_fetch) begin
                        id_valid <= 1'b1;
                        id_pc    <= request_pc;
                        id_inst  <= ifetch_inst;
                    end else begin
                        id_valid <= 1'b0;
                    end
                end
            end
        end
    end

    /********************* Your CPU ends here *********************/

`ifdef RUN_TRACE
    wire [31:0] debug_wb_pc    /* verilator public */ ;
    wire        debug_wb_rf_we /* verilator public */ ;
    wire [ 4:0] debug_wb_rf_wR /* verilator public */ ;
    wire [31:0] debug_wb_rf_wD /* verilator public */ ;

    wire [31:0] debug_mem_pc    /* verilator public */ ;
    wire [ 3:0] debug_mem_we    /* verilator public */ ;
    wire [31:0] debug_mem_waddr /* verilator public */ ;
    wire [31:0] debug_mem_wdata /* verilator public */ ;

    assign debug_wb_pc    = wb_pc;
    assign debug_wb_rf_we = wb_valid & wb_rf_we;
    assign debug_wb_rf_wR = wb_rd;
    assign debug_wb_rf_wD = wb_result;

    // Stores become architecturally visible on the write response, not when
    // the EX stage first launches the request.  This preserves program order
    // with an older register write retiring from WB in the same cycle.
    assign debug_mem_pc    = ex_pc;
    assign debug_mem_we    = daccess_wresp ? memory_write_enable : 4'h0;
    assign debug_mem_waddr = memory_addr;
    assign debug_mem_wdata = memory_write_data;
`endif

endmodule
