from copy import copy
from importlib.util import module_from_spec, spec_from_file_location
from pathlib import Path

from openpyxl import Workbook, load_workbook
from openpyxl.utils import get_column_letter


REPO_ROOT = Path(__file__).resolve().parents[1]
TEMPLATE = REPO_ROOT / "materials/lab1/references/datapath-control-template-miniRV.xlsx"
SOURCE_SCRIPT = REPO_ROOT / "scripts/generate-lab1-tables.py"
OUTPUT = REPO_ROOT / "projects/lab1-miniRV-ego1/deliverables/datapath-control-miniRV-group-A-submission.xlsx"


def load_table_source():
    spec = spec_from_file_location("lab1_table_source", SOURCE_SCRIPT)
    module = module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def copy_cell(source, target):
    target.value = source.value
    if source.has_style:
        target._style = copy(source._style)
    if source.number_format:
        target.number_format = source.number_format
    target.font = copy(source.font)
    target.fill = copy(source.fill)
    target.border = copy(source.border)
    target.alignment = copy(source.alignment)
    target.protection = copy(source.protection)


def copy_row(source_sheet, source_row, target_sheet, target_row, first_column, last_column):
    for column in range(first_column, last_column + 1):
        copy_cell(source_sheet.cell(source_row, column), target_sheet.cell(target_row, column))
    source_height = source_sheet.row_dimensions[source_row].height
    if source_height is not None:
        target_sheet.row_dimensions[target_row].height = source_height


def copy_sheet_layout(source_sheet, target_sheet, first_column, last_column):
    for column in range(first_column, last_column + 1):
        letter = get_column_letter(column)
        target_sheet.column_dimensions[letter].width = source_sheet.column_dimensions[letter].width
        target_sheet.column_dimensions[letter].hidden = source_sheet.column_dimensions[letter].hidden
    target_sheet.sheet_view.showGridLines = source_sheet.sheet_view.showGridLines
    target_sheet.sheet_properties = copy(source_sheet.sheet_properties)
    target_sheet.page_margins = copy(source_sheet.page_margins)
    target_sheet.page_setup = copy(source_sheet.page_setup)
    target_sheet.print_options = copy(source_sheet.print_options)


def build_datapath_sheet(template_sheet, output_sheet, instructions, table_source):
    copy_sheet_layout(template_sheet, output_sheet, 1, 17)

    # Reuse the blank student section of the course template, without retaining
    # the example block or unused rows.
    for source_row, target_row in ((19, 1), (20, 2), (21, 3)):
        copy_row(template_sheet, source_row, output_sheet, target_row, 1, 17)
    for target_row in range(4, 22):
        copy_row(template_sheet, 22, output_sheet, target_row, 1, 17)
    for source_row, target_row in ((46, 22), (47, 23), (48, 24)):
        copy_row(template_sheet, source_row, output_sheet, target_row, 1, 17)

    for cell_range in (
        "C1:F1", "G1:K1", "L1:M1", "N1:Q1",
        "D2:F2", "G2:J2", "L2:M2", "N2:O2", "P2:Q2",
    ):
        output_sheet.merge_cells(cell_range)

    output_sheet["E3"] = "offset/target"
    for row_index, item in enumerate(instructions, start=4):
        paths = table_source.datapath_row(item)
        # The course template predates the dedicated JALR target input. Reuse
        # its NPC offset column and label it offset/target to represent both.
        npc_offset_or_target = paths["NPC.target"] if paths["NPC.target"] != "-" else paths["NPC.offset"]
        values = [
            item["name"], paths["PC.npc"], paths["NPC.pc"], npc_offset_or_target,
            paths["NPC.br"], paths["RF.rR1"], paths["RF.rR2"], paths["RF.wR"],
            paths["RF.wD"], paths["SEXT.imm"], paths["ALU.A"], paths["ALU.B"],
            paths["MREQ.ram_addr"], paths["MREQ.ram_wdata"], paths["MEXT.din"],
            paths["MEXT.byte_offs"],
        ]
        for column, value in enumerate(values, start=2):
            output_sheet.cell(row_index, column).value = value

    summary = [
        "完整", "NPC.npc", "PC.pc", "ALU.C", "-", "IN.inst[19:15]",
        "IN.inst[24:20]", "IN.inst[11:7]", "ALU.C\nMEXT.ext\nNPC.pc4",
        "IN.inst[31:7]", "RF.rD1\nPC.pc", "RF.rD2\nSEXT.ext", "ALU.C",
        "RF.rD2", "IN.daccess_rdata", "ALU.C[1:0]",
    ]
    operation_controls = [
        "操作选择信号", "-", "npc_op", "-", "-", "-", "-", "rf_we", "-",
        "sext_op", "alu_op", "-", "ram_rop", "ram_wop", "ram_rop", "-",
    ]
    mux_controls = [
        "多路选择信号", "-", "-", "-", "-", "-", "-", "-", "rf_wsel", "-",
        "alua_sel", "alub_sel", "-", "-", "-", "-",
    ]
    for row_index, values in ((22, summary), (23, operation_controls), (24, mux_controls)):
        for column, value in enumerate(values, start=2):
            output_sheet.cell(row_index, column).value = value

    output_sheet.freeze_panes = "B4"
    output_sheet.print_area = "B1:Q24"
    output_sheet.print_title_rows = "1:3"
    output_sheet.page_setup.orientation = "landscape"
    output_sheet.page_setup.fitToWidth = 1
    output_sheet.page_setup.fitToHeight = 0
    output_sheet.sheet_properties.pageSetUpPr.fitToPage = True
    output_sheet.oddHeader.center.text = "miniRV A组指令数据通路表"


def strip_prefix(value, prefix):
    return value[len(prefix):] if value.startswith(prefix) else value


def control_values(item):
    npc = {
        "NPC_PC4": "PC4", "NPC_JALR": "JALR", "NPC_BRA": "BRANCH", "NPC_JMP": "JUMP",
    }[item["npc"]]
    sext = {
        "EXT_I": "I_TYPE", "EXT_S": "S_TYPE", "EXT_B": "B_TYPE",
        "EXT_U": "U_TYPE", "EXT_J": "J_TYPE",
    }[item["sext"]]
    alua = {"ALU_A_RS1": "SEL_RS1", "ALU_A_PC": "SEL_PC"}[item["alua"]]
    alub = {"ALU_B_RS2": "SEL_RS2", "ALU_B_EXT": "SEL_EXT"}[item["alub"]]
    ram_read = {
        "RAM_EXT_N": "0", "RAM_EXT_W": "WORD_EXT", "RAM_EXT_B": "BYTE_EXT",
        "RAM_EXT_BU": "BYTE_ZERO_EXT", "RAM_EXT_H": "HALF_EXT",
        "RAM_EXT_HU": "HALF_ZERO_EXT",
    }[item["ram_r"]]
    ram_write = {
        "RAM_WE_N": "0", "RAM_WE_B": "BYTE_WE", "RAM_WE_H": "HALF_WE", "RAM_WE_W": "WORD_WE",
    }[item["ram_w"]]
    return [
        item["name"], item["opcode"], item["funct3"], item["funct7"], npc,
        item["rf_we"], item["rf_wsel"] if item["rf_we"] else "-", sext,
        alua, alub, strip_prefix(item["alu"], "ALU_"), ram_read, ram_write, None,
    ]


def build_control_sheet(template_sheet, output_sheet, instructions):
    copy_sheet_layout(template_sheet, output_sheet, 1, 15)
    for source_row, target_row in ((15, 1), (16, 2)):
        copy_row(template_sheet, source_row, output_sheet, target_row, 1, 15)
    for target_row in range(3, 21):
        copy_row(template_sheet, 17, output_sheet, target_row, 1, 15)

    for cell_range in ("B1:B2", "C1:C2", "D1:D2", "E1:E2", "F1:O1"):
        output_sheet.merge_cells(cell_range)

    signal_headers = (
        "npc_op", "rf_we", "rf_wsel", "sext_op", "alua_sel", "alub_sel",
        "alu_op", "ram_rop", "ram_wop", None,
    )
    for column, value in enumerate(signal_headers, start=6):
        output_sheet.cell(2, column).value = value

    for row_index, item in enumerate(instructions, start=3):
        for column, value in enumerate(control_values(item), start=2):
            output_sheet.cell(row_index, column).value = value

    output_sheet.freeze_panes = "F3"
    output_sheet.auto_filter.ref = "B2:N20"
    output_sheet.print_area = "B1:O20"
    output_sheet.print_title_rows = "1:2"
    output_sheet.page_setup.orientation = "landscape"
    output_sheet.page_setup.fitToWidth = 1
    output_sheet.page_setup.fitToHeight = 0
    output_sheet.sheet_properties.pageSetUpPr.fitToPage = True
    output_sheet.oddHeader.center.text = "miniRV A组指令控制信号取值表"


def build_workbook():
    table_source = load_table_source()
    instructions = [item for item in table_source.INSTRUCTIONS if item["group"] == table_source.GROUP_A]
    if len(instructions) != 18:
        raise RuntimeError(f"group A must contain 18 instructions, got {len(instructions)}")

    template = load_workbook(TEMPLATE)
    workbook = Workbook()
    datapath = workbook.active
    datapath.title = "数据通路表(含控制信号)"
    control = workbook.create_sheet("控制信号取值表")

    build_datapath_sheet(template["数据通路表(含控制信号)"], datapath, instructions, table_source)
    build_control_sheet(template["控制信号取值表"], control, instructions)

    workbook.calculation.fullCalcOnLoad = True
    workbook.calculation.forceFullCalc = True
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    workbook.save(OUTPUT)
    return instructions


if __name__ == "__main__":
    group_a = build_workbook()
    print(f"OUTPUT={OUTPUT}")
    print(f"GROUP_A_COUNT={len(group_a)}")
    print("GROUP_A=" + " ".join(item["name"] for item in group_a))
