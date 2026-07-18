# 实验一实现与验证记录

## 1. 范围与完成口径

本次实现选择 **miniRV + EGO1**，工程为 `projects/lab1-miniRV-ego1/miniRV.xpr`。按照课程指令分组表，完成口径是模板已有8条、A组18条、B组18条，共44条指令；B组的7条乘除法扩展也属于本次范围，不能只完成37条基础指令。

| 分组 | 指令 |
| --- | --- |
| 模板8条 | `addi`、`ori`、`slli`、`lui`、`lw`、`beq`、`bne`、`jal` |
| A组18条 | `sll`、`srl`、`srli`、`sra`、`srai`、`add`、`sub`、`auipc`、`xor`、`xori`、`lb`、`lbu`、`lh`、`lhu`、`sw`、`sb`、`sh`、`jalr` |
| B组18条 | `mul`、`mulh`、`mulhu`、`div`、`divu`、`rem`、`remu`、`slt`、`slti`、`sltu`、`sltiu`、`or`、`and`、`andi`、`blt`、`bge`、`bltu`、`bgeu` |

课程导航将例外与中断章节标为“选”并注释掉，因此 `csrrwi`、`mret`、`ecall` 异常处理和外部中断不纳入本次实验一必做范围。Trace中的 `ecall` 仅被测试框架用作程序结束标志。

## 2. 数据通路与控制

完整数据通路表、控制信号表和指令分组表保存在 [datapath-control-miniRV-complete.xlsx](../../projects/lab1-miniRV-ego1/deliverables/datapath-control-miniRV-complete.xlsx)。该文件基于课程模板生成，保留模板示例工作表，并新增44条指令的完整工作表。生成命令为：

```powershell
python .\scripts\generate-lab1-tables.py
```

专用于A组作业提交的干净版本保存在 [datapath-control-miniRV-group-A-submission.xlsx](../../projects/lab1-miniRV-ego1/deliverables/datapath-control-miniRV-group-A-submission.xlsx)。该文件仅包含A组18条指令的两张模板工作表，可用以下命令重新生成：

```powershell
python .\scripts\generate-lab1-group-a-submission.py
```

专用于B组作业提交的干净版本保存在 [datapath-control-miniRV-group-B-submission.xlsx](../../projects/lab1-miniRV-ego1/deliverables/datapath-control-miniRV-group-B-submission.xlsx)。该文件仅包含B组18条指令的两张模板工作表，并明确列出乘除法控制信号 `is_mul` 和 `is_div`，可用以下命令重新生成：

```powershell
python .\scripts\generate-lab1-group-b-submission.py
```

完整数据通路关系如下。实线表示主要数据路径，虚线表示控制或完成握手。

```mermaid
flowchart LR
    PC[PC] -->|ifetch_addr| IROM[Inst_ROM]
    IROM -->|ifetch_inst / valid| INST[指令译码]
    INST --> CU[Controller]
    INST --> RF[RF]
    INST --> SEXT[SEXT]

    RF -->|rD1 / rD2| ALUMUX[ALU输入选择]
    PC -->|pc| ALUMUX
    SEXT -->|ext| ALUMUX
    ALUMUX --> ALU[ALU]
    ALU -->|普通运算/比较| WB[写回选择]
    ALU -->|访存字节地址| MREQ[MREQ]
    RF -->|store数据| MREQ
    MREQ -->|daccess请求| DRAM[Data_RAM]
    DRAM -->|读数据| MEXT[MEXT]
    MEXT --> WB
    SEXT --> WB
    PC -->|pc + 4| WB
    WB --> RF

    ALU --> MUL[Booth迭代乘法器]
    ALU --> DIV[恢复余数迭代除法器]
    MUL --> ALU
    DIV --> ALU

    SEXT -->|分支/JAL偏移| NPC[NPC]
    ALU -->|分支条件/JALR目标| NPC
    PC --> NPC
    NPC --> PC

    CU -.-> NPC
    CU -.-> SEXT
    CU -.-> ALUMUX
    CU -.-> ALU
    CU -.-> MREQ
    CU -.-> WB
    DRAM -.->|rvalid / wresp| DONE[多周期完成控制]
    MUL -.->|busy| DONE
    DIV -.->|busy| DONE
    DONE -.-> PC
    DONE -.-> RF
```

关键实现约束如下：

- `jalr` 的目标地址为 `(rs1 + sext(offset)) & ~1`，NPC新增独立 `target` 输入。
- Store立即数使用S型扩展，写数据来自 `RF.rD2`，不再使用模板中的常数0。
- `lb/lbu/lh/lhu` 先按地址低两位选择字节或半字，再进行符号或零扩展。
- 字节访问可使用任意字节偏移；半字只允许偶地址；字只允许4字节对齐。地址不对齐时不发出访存请求，也不写寄存器或主存。
- 访存及乘除法使用多周期标志寄存器保存目标寄存器、访存地址和操作类型，收到响应或 `busy` 撤销后才写回并取下一条指令。
- 乘法器使用Radix-2 Booth迭代算法，除法器使用恢复余数迭代算法；RTL数据运算未使用 `*`、`/`、`%` 或现成乘除IP。

## 3. 本地WSL2 Trace环境

本机环境为WSL2 Ubuntu 24.04，工具版本为g++ 13.3.0、GNU Make 4.3、Verilator 5.020。由于WSL的 `sudo` 需要用户密码，Verilator采用用户级部署，安装在 `~/.local/opt/verilator`，没有修改系统目录。

测试框架位于 `~/cdp-tests`，使用 `miniRV` 分支，验证时提交为 `af81241848cdbbf4f1af3d1b6bb83ec3b6b7968f`。仓库脚本会复制 `src/rtl` 下的源文件到测试框架的 `mySoC`，不会复制IP目录，也不会修改课程规定的层级、模块名、`RUN_TRACE` 代码或 `verilator public` 信号。

运行全部44条Basic Trace指令测试：

```powershell
.\scripts\trace-wsl.ps1
```

如需额外复现测试包中用于下板显示的 `start.bin`：

```powershell
.\scripts\trace-wsl.ps1 -IncludeStart -ApplyStartAddressFix
```

`-ApplyStartAddressFix` 会显式应用仓库中的一行补丁 `scripts/patches/cdp-tests-minirv-start-digit-address.patch`。它只修正课程测试框架的数码管模型地址，不修改CPU、Trace接口或测试程序。

## 4. 验证记录

| 日期 | 验证项 | 结果 | 说明 |
| --- | --- | --- | --- |
| 2026-07-14 | 未修改模板的Vivado `check` | 通过 | 工程器件、顶层、编译顺序和3个IP状态正常 |
| 2026-07-14 | 未修改模板的10 µs行为仿真 | 只运行完成 | 未出现testbench的 `Test Passed!`，不能作为功能通过证据 |
| 2026-07-14 | 未修改模板的100 µs行为仿真 | 通过 | 11.4801 µs打印 `Test Passed!`；保留模板已有位宽和越界警告 |
| 2026-07-14 | 未修改模板的Basic Trace基线 | 部分通过 | `addi`通过，未实现的`add`按预期发生Trace差异 |
| 2026-07-14 | 首轮完整Basic Trace | 44条通过，`start`失败 | 44个单指令测试全部通过；`start`在参考C模型中触发越界断言 |
| 2026-07-14 | 乘除法专项testbench | Verilator与XSim均11/11通过 | XSim命令为 `vivado.ps1 simulate -SimulationTop mul_div_tb -RunTime '10 us'`；覆盖有/无符号乘除、余数、除零和 `INT_MIN / -1` |
| 2026-07-14 | 最终Vivado `check` | 通过 | part、顶层、编译顺序正常，DRAM、IROM、clk_wiz_0均未锁定 |
| 2026-07-14 | 最终100 µs行为仿真 | 通过 | 11.4801 µs打印 `Test Passed!`；仍有测试结束附近的IROM越界读取警告 |
| 2026-07-14 | 最终Basic Trace回归 | 44/44通过 | `TRACE_FAILED_COUNT=0`，默认明确跳过 `start` |
| 2026-07-14 | 修正课程模型后的完整Trace | 45/45通过 | 44条单指令和 `start` 均通过；`start` 数码管从 `0x25000000` 计数至 `0x25000025` |
| 2026-07-14 | 干净综合 | 通过但有限制 | 强制重置旧run后从当前RTL重建；0 errors、0 critical warnings、61 warnings |
| 2026-07-14 | 实现和bitstream | 工具流程通过但不能证明CPU时序 | `write_bitstream completed successfully`；顶层无可观察CPU输出导致CPU/BRAM被裁剪，WNS/TNS为 `NA` |

`start` 的初始失败没有被隐藏。四份课程starter kit均定义数码管地址为 `0xFFFF_2000`；当前 `start.bin` 在PC `0x0c` 的机器码 `ffff20b7` 也会产生该地址。`cdp-tests` 的旧 `start.bin` 使用 `0xFFFF_F000`，与golden model一致；课程提交 `af81241` 更新二进制为 `0xFFFF_2000` 时没有同步 `golden_model/emu.c`，且新版 `start.dump` 的机器码与地址注释互相矛盾。因此这是测试包回归，不是CPU访存地址计算错误。

本机将golden model的Digit基地址从 `0xFFFF_F000` 改为 `0xFFFF_2000` 后重新编译，`start` 完成37个测试点并通过；包含44条单指令的完整回归为45/45通过。补丁以独立文件保存并由显式参数应用，避免隐藏修改或把失败伪装成通过。

批处理综合还发现Vivado已完成的run可能继续引用旧源快照。`scripts/vivado/run-build.tcl` 现会在每次构建前显式 `reset_run synth_1`，bitstream构建也重置实现run，避免旧网表产生假通过。最终综合日志中不再出现修改前的乘除法或BRAM端口位宽警告。

## 5. 未完成或跳过项

- **FPGA下板验证**：按本次任务约定不执行，不能声称已通过。
- **真实实现利用率与时序**：模板顶层没有把CPU状态、访存结果或外设连接到输出，Vivado会裁剪CPU和BRAM；当前bitstream只证明工程可生成，placed利用率为0个LUT、0个寄存器、0个BRAM，时序WNS/TNS为 `NA`。在补齐可观察外设或调试通路前，不能声称CPU已通过实现时序或可在EGO1上运行。
- **XSim IROM越界警告**：100 µs仿真通过，但测试结束附近仍报告地址 `0x7c03` 超出IROM配置深度；没有把该警告隐藏为成功。
- **官方模板实验报告PDF**：课程材料中未包含报告模板，且仓库没有学号、姓名等信息，因此没有伪造PDF；本文件保存可复核的技术记录。
- **第三方测试框架补丁**：`start` 通过依赖已披露的Digit地址补丁；上游 `cdp-tests` 若修复或改变相关代码，应先重新审查补丁，不能盲目重复应用。
- **例外与中断选做内容**：不属于实验一当前必做范围，暂不实现。
