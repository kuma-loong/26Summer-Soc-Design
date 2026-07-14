`timescale 1ns / 1ps

`include "defines.vh"

module Controller (
    input  wire [ 6:0]  opcode,
    input  wire [ 2:0]  funct3,
    input  wire [ 6:0]  funct7,
    output reg  [ 1:0]  npc_op,
    output reg  [ 2:0]  sext_op,
    output reg          alua_sel,
    output reg          alub_sel,
    output reg  [ 4:0]  alu_op,
    output reg          is_mul,
    output reg          is_div,
    output reg  [ 2:0]  ram_r_op,
    output reg  [ 3:0]  ram_w_op,
    output reg          rf_we,
    output reg  [ 1:0]  rf_wsel
);

    always @(*) begin
        npc_op   = `NPC_PC4;
        sext_op  = `EXT_I;
        alua_sel = `ALU_A_RS1;
        alub_sel = `ALU_B_RS2;
        alu_op   = `ALU_ADD;
        is_mul   = 1'b0;
        is_div   = 1'b0;
        ram_r_op = `RAM_EXT_N;
        ram_w_op = `RAM_WE_N;
        rf_we    = 1'b0;
        rf_wsel  = `WB_ALU;

        case (opcode)
            7'b0110011: begin                         // R type and M extension
                case (funct7)
                    7'b0000000: begin
                        case (funct3)
                            3'b000: begin alu_op = `ALU_ADD;  rf_we = 1'b1; end
                            3'b001: begin alu_op = `ALU_SLL;  rf_we = 1'b1; end
                            3'b010: begin alu_op = `ALU_SLT;  rf_we = 1'b1; end
                            3'b011: begin alu_op = `ALU_SLTU; rf_we = 1'b1; end
                            3'b100: begin alu_op = `ALU_XOR;  rf_we = 1'b1; end
                            3'b101: begin alu_op = `ALU_SRL;  rf_we = 1'b1; end
                            3'b110: begin alu_op = `ALU_OR;   rf_we = 1'b1; end
                            3'b111: begin alu_op = `ALU_AND;  rf_we = 1'b1; end
                            default: begin alu_op = `ALU_ADD; rf_we = 1'b0; end
                        endcase
                    end
                    7'b0100000: begin
                        case (funct3)
                            3'b000: begin alu_op = `ALU_SUB; rf_we = 1'b1; end
                            3'b101: begin alu_op = `ALU_SRA; rf_we = 1'b1; end
                            default: begin alu_op = `ALU_ADD; rf_we = 1'b0; end
                        endcase
                    end
                    7'b0000001: begin
                        case (funct3)
                            3'b000: begin alu_op = `ALU_MUL;   is_mul = 1'b1; rf_we = 1'b1; end
                            3'b001: begin alu_op = `ALU_MULH;  is_mul = 1'b1; rf_we = 1'b1; end
                            3'b011: begin alu_op = `ALU_MULHU; is_mul = 1'b1; rf_we = 1'b1; end
                            3'b100: begin alu_op = `ALU_DIV;   is_div = 1'b1; rf_we = 1'b1; end
                            3'b101: begin alu_op = `ALU_DIVU;  is_div = 1'b1; rf_we = 1'b1; end
                            3'b110: begin alu_op = `ALU_REM;   is_div = 1'b1; rf_we = 1'b1; end
                            3'b111: begin alu_op = `ALU_REMU;  is_div = 1'b1; rf_we = 1'b1; end
                            default: begin alu_op = `ALU_ADD; rf_we = 1'b0; end
                        endcase
                    end
                    default: begin
                        alu_op = `ALU_ADD;
                        rf_we  = 1'b0;
                    end
                endcase
            end

            7'b0010011: begin                         // I-type ALU
                sext_op  = `EXT_I;
                alub_sel = `ALU_B_EXT;
                case (funct3)
                    3'b000: begin alu_op = `ALU_ADD;  rf_we = 1'b1; end // addi
                    3'b010: begin alu_op = `ALU_SLT;  rf_we = 1'b1; end // slti
                    3'b011: begin alu_op = `ALU_SLTU; rf_we = 1'b1; end // sltiu
                    3'b100: begin alu_op = `ALU_XOR;  rf_we = 1'b1; end // xori
                    3'b110: begin alu_op = `ALU_OR;   rf_we = 1'b1; end // ori
                    3'b111: begin alu_op = `ALU_AND;  rf_we = 1'b1; end // andi
                    3'b001: begin
                        alu_op = `ALU_SLL;
                        rf_we  = (funct7 == 7'b0000000);
                    end
                    3'b101: begin
                        case (funct7)
                            7'b0000000: begin alu_op = `ALU_SRL; rf_we = 1'b1; end
                            7'b0100000: begin alu_op = `ALU_SRA; rf_we = 1'b1; end
                            default: begin alu_op = `ALU_ADD; rf_we = 1'b0; end
                        endcase
                    end
                    default: begin alu_op = `ALU_ADD; rf_we = 1'b0; end
                endcase
            end

            7'b0000011: begin                         // Load
                sext_op  = `EXT_I;
                alub_sel = `ALU_B_EXT;
                alu_op   = `ALU_ADD;
                rf_wsel  = `WB_RAM;
                case (funct3)
                    3'b000: begin ram_r_op = `RAM_EXT_B;  rf_we = 1'b1; end
                    3'b001: begin ram_r_op = `RAM_EXT_H;  rf_we = 1'b1; end
                    3'b010: begin ram_r_op = `RAM_EXT_W;  rf_we = 1'b1; end
                    3'b100: begin ram_r_op = `RAM_EXT_BU; rf_we = 1'b1; end
                    3'b101: begin ram_r_op = `RAM_EXT_HU; rf_we = 1'b1; end
                    default: begin ram_r_op = `RAM_EXT_N; rf_we = 1'b0; end
                endcase
            end

            7'b0100011: begin                         // Store
                sext_op  = `EXT_S;
                alub_sel = `ALU_B_EXT;
                alu_op   = `ALU_ADD;
                case (funct3)
                    3'b000: ram_w_op = `RAM_WE_B;
                    3'b001: ram_w_op = `RAM_WE_H;
                    3'b010: ram_w_op = `RAM_WE_W;
                    default: ram_w_op = `RAM_WE_N;
                endcase
            end

            7'b1100011: begin                         // Conditional branch
                sext_op  = `EXT_B;
                alub_sel = `ALU_B_RS2;
                case (funct3)
                    3'b000: begin npc_op = `NPC_BRA; alu_op = `ALU_EQ;   end
                    3'b001: begin npc_op = `NPC_BRA; alu_op = `ALU_NE;   end
                    3'b100: begin npc_op = `NPC_BRA; alu_op = `ALU_SLT;  end
                    3'b101: begin npc_op = `NPC_BRA; alu_op = `ALU_GE;   end
                    3'b110: begin npc_op = `NPC_BRA; alu_op = `ALU_SLTU; end
                    3'b111: begin npc_op = `NPC_BRA; alu_op = `ALU_GEU;  end
                    default: begin npc_op = `NPC_PC4; alu_op = `ALU_ADD; end
                endcase
            end

            7'b0110111: begin                         // lui
                sext_op = `EXT_U;
                rf_we   = 1'b1;
                rf_wsel = `WB_EXT;
            end

            7'b0010111: begin                         // auipc
                sext_op  = `EXT_U;
                alua_sel = `ALU_A_PC;
                alub_sel = `ALU_B_EXT;
                alu_op   = `ALU_ADD;
                rf_we    = 1'b1;
                rf_wsel  = `WB_ALU;
            end

            7'b1101111: begin                         // jal
                npc_op  = `NPC_JMP;
                sext_op = `EXT_J;
                rf_we   = 1'b1;
                rf_wsel = `WB_PC4;
            end

            7'b1100111: begin                         // jalr
                if (funct3 == 3'b000) begin
                    npc_op   = `NPC_JALR;
                    sext_op  = `EXT_I;
                    alub_sel = `ALU_B_EXT;
                    alu_op   = `ALU_ADD;
                    rf_we    = 1'b1;
                    rf_wsel  = `WB_PC4;
                end
            end

            default: begin
                npc_op = `NPC_PC4;
                rf_we  = 1'b0;
            end
        endcase
    end

endmodule
