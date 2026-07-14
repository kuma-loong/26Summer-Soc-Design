from pathlib import Path

from openpyxl import load_workbook
from openpyxl.styles import Alignment, Border, Font, PatternFill, Side


REPO_ROOT = Path(__file__).resolve().parents[1]
TEMPLATE = REPO_ROOT / "materials/lab1/references/datapath-control-template-miniRV.xlsx"
OUTPUT = REPO_ROOT / "projects/lab1-miniRV-ego1/deliverables/datapath-control-miniRV-complete.xlsx"

GROUP_DEMO = "模板示例（8条）"
GROUP_A = "A组（18条）"
GROUP_B = "B组（18条）"


def inst(group, name, opcode, funct3="-", funct7="-", kind="r", alu="ALU_ADD",
         sext="EXT_I", npc="NPC_PC4", rf_we=1, rf_wsel="WB_ALU",
         alua="ALU_A_RS1", alub="ALU_B_RS2", ram_r="RAM_EXT_N",
         ram_w="RAM_WE_N", is_mul=0, is_div=0):
    return {
        "group": group, "name": name, "opcode": opcode, "funct3": funct3,
        "funct7": funct7, "kind": kind, "alu": alu, "sext": sext,
        "npc": npc, "rf_we": rf_we, "rf_wsel": rf_wsel, "alua": alua,
        "alub": alub, "ram_r": ram_r, "ram_w": ram_w,
        "is_mul": is_mul, "is_div": is_div,
    }


INSTRUCTIONS = [
    inst(GROUP_DEMO, "addi", "0010011", "000", kind="i", alub="ALU_B_EXT"),
    inst(GROUP_DEMO, "ori", "0010011", "110", kind="i", alu="ALU_OR", alub="ALU_B_EXT"),
    inst(GROUP_DEMO, "slli", "0010011", "001", "0000000", kind="i", alu="ALU_SLL", alub="ALU_B_EXT"),
    inst(GROUP_DEMO, "lui", "0110111", kind="lui", sext="EXT_U", rf_wsel="WB_EXT"),
    inst(GROUP_DEMO, "lw", "0000011", "010", kind="load", sext="EXT_I", alub="ALU_B_EXT",
         rf_wsel="WB_RAM", ram_r="RAM_EXT_W"),
    inst(GROUP_DEMO, "beq", "1100011", "000", kind="branch", alu="ALU_EQ", sext="EXT_B",
         npc="NPC_BRA", rf_we=0),
    inst(GROUP_DEMO, "bne", "1100011", "001", kind="branch", alu="ALU_NE", sext="EXT_B",
         npc="NPC_BRA", rf_we=0),
    inst(GROUP_DEMO, "jal", "1101111", kind="jal", sext="EXT_J", npc="NPC_JMP", rf_wsel="WB_PC4"),

    inst(GROUP_A, "sll", "0110011", "001", "0000000", alu="ALU_SLL"),
    inst(GROUP_A, "srl", "0110011", "101", "0000000", alu="ALU_SRL"),
    inst(GROUP_A, "srli", "0010011", "101", "0000000", kind="i", alu="ALU_SRL", alub="ALU_B_EXT"),
    inst(GROUP_A, "sra", "0110011", "101", "0100000", alu="ALU_SRA"),
    inst(GROUP_A, "srai", "0010011", "101", "0100000", kind="i", alu="ALU_SRA", alub="ALU_B_EXT"),
    inst(GROUP_A, "add", "0110011", "000", "0000000"),
    inst(GROUP_A, "sub", "0110011", "000", "0100000", alu="ALU_SUB"),
    inst(GROUP_A, "auipc", "0010111", kind="auipc", sext="EXT_U", alua="ALU_A_PC", alub="ALU_B_EXT"),
    inst(GROUP_A, "xor", "0110011", "100", "0000000", alu="ALU_XOR"),
    inst(GROUP_A, "xori", "0010011", "100", kind="i", alu="ALU_XOR", alub="ALU_B_EXT"),
    inst(GROUP_A, "lb", "0000011", "000", kind="load", alub="ALU_B_EXT", rf_wsel="WB_RAM", ram_r="RAM_EXT_B"),
    inst(GROUP_A, "lbu", "0000011", "100", kind="load", alub="ALU_B_EXT", rf_wsel="WB_RAM", ram_r="RAM_EXT_BU"),
    inst(GROUP_A, "lh", "0000011", "001", kind="load", alub="ALU_B_EXT", rf_wsel="WB_RAM", ram_r="RAM_EXT_H"),
    inst(GROUP_A, "lhu", "0000011", "101", kind="load", alub="ALU_B_EXT", rf_wsel="WB_RAM", ram_r="RAM_EXT_HU"),
    inst(GROUP_A, "sw", "0100011", "010", kind="store", sext="EXT_S", alub="ALU_B_EXT", rf_we=0, ram_w="RAM_WE_W"),
    inst(GROUP_A, "sb", "0100011", "000", kind="store", sext="EXT_S", alub="ALU_B_EXT", rf_we=0, ram_w="RAM_WE_B"),
    inst(GROUP_A, "sh", "0100011", "001", kind="store", sext="EXT_S", alub="ALU_B_EXT", rf_we=0, ram_w="RAM_WE_H"),
    inst(GROUP_A, "jalr", "1100111", "000", kind="jalr", npc="NPC_JALR", alub="ALU_B_EXT", rf_wsel="WB_PC4"),

    inst(GROUP_B, "mul", "0110011", "000", "0000001", alu="ALU_MUL", is_mul=1),
    inst(GROUP_B, "mulh", "0110011", "001", "0000001", alu="ALU_MULH", is_mul=1),
    inst(GROUP_B, "mulhu", "0110011", "011", "0000001", alu="ALU_MULHU", is_mul=1),
    inst(GROUP_B, "div", "0110011", "100", "0000001", alu="ALU_DIV", is_div=1),
    inst(GROUP_B, "divu", "0110011", "101", "0000001", alu="ALU_DIVU", is_div=1),
    inst(GROUP_B, "rem", "0110011", "110", "0000001", alu="ALU_REM", is_div=1),
    inst(GROUP_B, "remu", "0110011", "111", "0000001", alu="ALU_REMU", is_div=1),
    inst(GROUP_B, "slt", "0110011", "010", "0000000", alu="ALU_SLT"),
    inst(GROUP_B, "slti", "0010011", "010", kind="i", alu="ALU_SLT", alub="ALU_B_EXT"),
    inst(GROUP_B, "sltu", "0110011", "011", "0000000", alu="ALU_SLTU"),
    inst(GROUP_B, "sltiu", "0010011", "011", kind="i", alu="ALU_SLTU", alub="ALU_B_EXT"),
    inst(GROUP_B, "or", "0110011", "110", "0000000", alu="ALU_OR"),
    inst(GROUP_B, "and", "0110011", "111", "0000000", alu="ALU_AND"),
    inst(GROUP_B, "andi", "0010011", "111", kind="i", alu="ALU_AND", alub="ALU_B_EXT"),
    inst(GROUP_B, "blt", "1100011", "100", kind="branch", alu="ALU_SLT", sext="EXT_B", npc="NPC_BRA", rf_we=0),
    inst(GROUP_B, "bge", "1100011", "101", kind="branch", alu="ALU_GE", sext="EXT_B", npc="NPC_BRA", rf_we=0),
    inst(GROUP_B, "bltu", "1100011", "110", kind="branch", alu="ALU_SLTU", sext="EXT_B", npc="NPC_BRA", rf_we=0),
    inst(GROUP_B, "bgeu", "1100011", "111", kind="branch", alu="ALU_GEU", sext="EXT_B", npc="NPC_BRA", rf_we=0),
]


GROUP_FILL = {
    GROUP_DEMO: PatternFill("solid", fgColor="C6E0B4"),
    GROUP_A: PatternFill("solid", fgColor="B7DEE8"),
    GROUP_B: PatternFill("solid", fgColor="FCD5B4"),
    "综合": PatternFill("solid", fgColor="D9EAD3"),
}
HEADER_FILL = PatternFill("solid", fgColor="1F4E78")
HEADER_FONT = Font(color="FFFFFF", bold=True)
THIN = Side(style="thin", color="A6A6A6")


def immediate_source(kind):
    return {
        "i": "IN.inst[31:20]",
        "load": "IN.inst[31:20]",
        "jalr": "IN.inst[31:20]",
        "store": "IN.inst[31:25|11:7]",
        "branch": "IN.inst[31|7|30:25|11:8]",
        "lui": "IN.inst[31:12]",
        "auipc": "IN.inst[31:12]",
        "jal": "IN.inst[31|19:12|20|30:21]",
    }.get(kind, "-")


def datapath_row(item):
    row = {
        "PC.npc": "NPC.npc", "NPC.pc": "PC.pc", "NPC.offset": "-",
        "NPC.target": "-", "NPC.br": "-", "RF.rR1": "-", "RF.rR2": "-",
        "RF.wR": "-", "RF.wD": "-", "SEXT.imm": immediate_source(item["kind"]),
        "ALU.A": "-", "ALU.B": "-", "MREQ.ram_addr": "-",
        "MREQ.ram_wdata": "-", "MEXT.din": "-", "MEXT.byte_offs": "-",
    }
    kind = item["kind"]
    if kind == "r":
        row.update({"RF.rR1": "IN.inst[19:15]", "RF.rR2": "IN.inst[24:20]",
                    "RF.wR": "IN.inst[11:7]", "RF.wD": "ALU.C",
                    "ALU.A": "RF.rD1", "ALU.B": "RF.rD2"})
    elif kind == "i":
        row.update({"RF.rR1": "IN.inst[19:15]", "RF.wR": "IN.inst[11:7]",
                    "RF.wD": "ALU.C", "ALU.A": "RF.rD1", "ALU.B": "SEXT.ext"})
    elif kind == "load":
        row.update({"RF.rR1": "IN.inst[19:15]", "RF.wR": "IN.inst[11:7]",
                    "RF.wD": "MEXT.ext", "ALU.A": "RF.rD1", "ALU.B": "SEXT.ext",
                    "MREQ.ram_addr": "ALU.C", "MEXT.din": "IN.daccess_rdata",
                    "MEXT.byte_offs": "ALU.C[1:0]"})
    elif kind == "store":
        row.update({"RF.rR1": "IN.inst[19:15]", "RF.rR2": "IN.inst[24:20]",
                    "ALU.A": "RF.rD1", "ALU.B": "SEXT.ext", "MREQ.ram_addr": "ALU.C",
                    "MREQ.ram_wdata": "RF.rD2"})
    elif kind == "branch":
        row.update({"NPC.offset": "SEXT.ext", "NPC.br": "ALU.br",
                    "RF.rR1": "IN.inst[19:15]", "RF.rR2": "IN.inst[24:20]",
                    "ALU.A": "RF.rD1", "ALU.B": "RF.rD2"})
    elif kind == "lui":
        row.update({"RF.wR": "IN.inst[11:7]", "RF.wD": "SEXT.ext"})
    elif kind == "auipc":
        row.update({"RF.wR": "IN.inst[11:7]", "RF.wD": "ALU.C",
                    "ALU.A": "PC.pc", "ALU.B": "SEXT.ext"})
    elif kind == "jal":
        row.update({"NPC.offset": "SEXT.ext", "RF.wR": "IN.inst[11:7]",
                    "RF.wD": "NPC.pc4"})
    elif kind == "jalr":
        row.update({"NPC.target": "ALU.C", "RF.rR1": "IN.inst[19:15]",
                    "RF.wR": "IN.inst[11:7]", "RF.wD": "NPC.pc4",
                    "ALU.A": "RF.rD1", "ALU.B": "SEXT.ext"})
    return row


def format_sheet(ws, widths):
    ws.freeze_panes = "A2"
    ws.auto_filter.ref = ws.dimensions
    for cell in ws[1]:
        cell.fill = HEADER_FILL
        cell.font = HEADER_FONT
        cell.alignment = Alignment(horizontal="center", vertical="center", wrap_text=True)
    for row in ws.iter_rows():
        for cell in row:
            cell.border = Border(left=THIN, right=THIN, top=THIN, bottom=THIN)
            cell.alignment = Alignment(horizontal="center", vertical="center", wrap_text=True)
    for column, width in widths.items():
        ws.column_dimensions[column].width = width


def build_workbook():
    workbook = load_workbook(TEMPLATE)
    for sheet_name in ("指令分组", "完整数据通路表", "完整控制信号表", "实现说明"):
        if sheet_name in workbook.sheetnames:
            del workbook[sheet_name]

    grouping = workbook.create_sheet("指令分组", 0)
    grouping.append(["分组", "指令", "数量", "说明"])
    for group in (GROUP_DEMO, GROUP_A, GROUP_B):
        names = [item["name"] for item in INSTRUCTIONS if item["group"] == group]
        grouping.append([group, ", ".join(names), len(names),
                         "模板已实现" if group == GROUP_DEMO else "本实验需完成"])
    grouping.append(["合计", ", ".join(item["name"] for item in INSTRUCTIONS), len(INSTRUCTIONS),
                     "miniRV 基础37条 + M扩展7条"])
    format_sheet(grouping, {"A": 20, "B": 110, "C": 10, "D": 28})
    for row in range(2, grouping.max_row + 1):
        group = grouping.cell(row, 1).value
        if group in GROUP_FILL:
            for cell in grouping[row]:
                cell.fill = GROUP_FILL[group]

    datapath_headers = [
        "分组", "指令", "PC.npc", "NPC.pc", "NPC.offset", "NPC.target", "NPC.br",
        "RF.rR1", "RF.rR2", "RF.wR", "RF.wD", "SEXT.imm", "ALU.A", "ALU.B",
        "MREQ.ram_addr", "MREQ.ram_wdata", "MEXT.din", "MEXT.byte_offs",
    ]
    datapath = workbook.create_sheet("完整数据通路表", 1)
    datapath.append(datapath_headers)
    for item in INSTRUCTIONS:
        paths = datapath_row(item)
        datapath.append([item["group"], item["name"]] + [paths[h] for h in datapath_headers[2:]])
    datapath.append([
        "综合", "完整", "NPC.npc", "PC.pc", "SEXT.ext", "ALU.C", "ALU.br",
        "IN.inst[19:15]", "IN.inst[24:20]", "IN.inst[11:7]",
        "ALU.C / MEXT.ext / SEXT.ext / NPC.pc4", "IN.inst[31:7]",
        "RF.rD1 / PC.pc", "RF.rD2 / SEXT.ext", "ALU.C", "RF.rD2",
        "IN.daccess_rdata", "ALU.C[1:0]",
    ])
    format_sheet(datapath, {"A": 20, "B": 12, "C": 14, "D": 14, "E": 18, "F": 16,
                            "G": 14, "H": 20, "I": 20, "J": 20, "K": 30, "L": 34,
                            "M": 20, "N": 22, "O": 22, "P": 24, "Q": 24, "R": 22})
    for row in range(2, datapath.max_row + 1):
        group = datapath.cell(row, 1).value
        for cell in datapath[row]:
            cell.fill = GROUP_FILL[group]

    control_headers = [
        "分组", "指令", "opcode", "funct3", "funct7", "npc_op", "rf_we", "rf_wsel",
        "sext_op", "alua_sel", "alub_sel", "alu_op", "ram_r_op", "ram_w_op", "is_mul", "is_div",
    ]
    control = workbook.create_sheet("完整控制信号表", 2)
    control.append(control_headers)
    for item in INSTRUCTIONS:
        control.append([
            item["group"], item["name"], item["opcode"], item["funct3"], item["funct7"],
            item["npc"], item["rf_we"], item["rf_wsel"], item["sext"], item["alua"],
            item["alub"], item["alu"], item["ram_r"], item["ram_w"], item["is_mul"], item["is_div"],
        ])
    format_sheet(control, {"A": 20, "B": 12, "C": 12, "D": 10, "E": 12, "F": 14,
                           "G": 10, "H": 14, "I": 14, "J": 16, "K": 16, "L": 14,
                           "M": 16, "N": 16, "O": 10, "P": 10})
    for row in range(2, control.max_row + 1):
        group = control.cell(row, 1).value
        for cell in control[row]:
            cell.fill = GROUP_FILL[group]

    notes = workbook.create_sheet("实现说明", 3)
    notes.append(["项目", "内容"])
    notes.append(["来源", f"基于课程模板 {TEMPLATE.relative_to(REPO_ROOT)} 补充完整表格"])
    notes.append(["范围", "miniRV 模板8条 + A组18条 + B组18条，共44条；B组包含7条M扩展指令"])
    notes.append(["乘除法", "自研 Radix-2 Booth 迭代乘法器和恢复余数迭代除法器；未使用乘除运算符或IP核"])
    notes.append(["多周期", "访存和乘除法通过标志寄存器保持目标寄存器、地址、操作类型，完成后再写回和取下一条指令"])
    notes.append(["对齐", "字节访问任意对齐；半字要求地址bit0=0；字要求bit[1:0]=0；未对齐时不发访存请求"])
    notes.append(["JALR", "NPC新增target输入，下一PC取 (rs1 + sext(offset)) & ~1"])
    notes.append(["一致性", "控制信号名称和值与 defines.vh、Controller.v、cpu_core.v 保持一致"])
    format_sheet(notes, {"A": 18, "B": 120})

    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    workbook.save(OUTPUT)


if __name__ == "__main__":
    if len(INSTRUCTIONS) != 44:
        raise RuntimeError(f"instruction table must contain 44 rows, got {len(INSTRUCTIONS)}")
    build_workbook()
    print(OUTPUT)
