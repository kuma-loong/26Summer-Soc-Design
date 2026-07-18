from copy import copy
from importlib.util import module_from_spec, spec_from_file_location
from pathlib import Path

from openpyxl import Workbook, load_workbook


REPO_ROOT = Path(__file__).resolve().parents[1]
SHARED_SCRIPT = REPO_ROOT / "scripts/generate-lab1-group-a-submission.py"
OUTPUT = REPO_ROOT / "projects/lab1-miniRV-ego1/deliverables/datapath-control-miniRV-group-B-submission.xlsx"


def load_shared_generator():
    spec = spec_from_file_location("lab1_group_submission", SHARED_SCRIPT)
    module = module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def build_workbook():
    shared = load_shared_generator()
    table_source = shared.load_table_source()
    instructions = [item for item in table_source.INSTRUCTIONS if item["group"] == table_source.GROUP_B]
    if len(instructions) != 18:
        raise RuntimeError(f"group B must contain 18 instructions, got {len(instructions)}")

    template = load_workbook(shared.TEMPLATE)
    workbook = Workbook()
    datapath = workbook.active
    datapath.title = "数据通路表(含控制信号)"
    control = workbook.create_sheet("控制信号取值表")

    shared.build_datapath_sheet(
        template["数据通路表(含控制信号)"], datapath, instructions, table_source
    )
    shared.build_control_sheet(template["控制信号取值表"], control, instructions)

    # Replace the A-specific aggregate rows with the union of B-group paths.
    datapath_summary = [
        "完整", "NPC.npc", "PC.pc", "SEXT.ext", "ALU.br", "IN.inst[19:15]",
        "IN.inst[24:20]", "IN.inst[11:7]", "ALU.C", "IN.inst[31:7]",
        "RF.rD1", "RF.rD2\nSEXT.ext", "-", "-", "-", "-",
    ]
    operation_controls = [
        "操作选择信号", "-", "npc_op", "-", "-", "-", "-", "rf_we", "-",
        "sext_op", "alu_op", "is_mul\nis_div", "-", "-", "-", "-",
    ]
    mux_controls = [
        "多路选择信号", "-", "-", "-", "-", "-", "-", "-", "rf_wsel", "-",
        "alua_sel", "alub_sel", "-", "-", "-", "-",
    ]
    for row_index, values in ((22, datapath_summary), (23, operation_controls), (24, mux_controls)):
        for column, value in enumerate(values, start=2):
            datapath.cell(row_index, column).value = value
    datapath.oddHeader.center.text = "miniRV B组指令数据通路表"

    # The template leaves ten control columns. B-group implementation needs
    # both is_mul and is_div in addition to the common nine controls, so extend
    # the same template style by one column rather than hiding either signal.
    control.unmerge_cells("F1:O1")
    for row in range(1, 21):
        shared.copy_cell(control.cell(row, 15), control.cell(row, 16))
    control.column_dimensions["P"].width = control.column_dimensions["O"].width
    control.merge_cells("F1:P1")
    control["O2"] = "is_mul"
    control["P2"] = "is_div"
    for row_index, item in enumerate(instructions, start=3):
        control.cell(row_index, 15).value = item["is_mul"]
        control.cell(row_index, 16).value = item["is_div"]
    control.auto_filter.ref = "B2:P20"
    control.print_area = "B1:P20"
    control.oddHeader.center.text = "miniRV B组指令控制信号取值表"

    workbook.calculation.fullCalcOnLoad = True
    workbook.calculation.forceFullCalc = True
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    workbook.save(OUTPUT)
    return instructions


if __name__ == "__main__":
    group_b = build_workbook()
    print(f"OUTPUT={OUTPUT}")
    print(f"GROUP_B_COUNT={len(group_b)}")
    print("GROUP_B=" + " ".join(item["name"] for item in group_b))
