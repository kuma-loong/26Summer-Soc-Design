# 工作与实验记录

本文件按时间倒序记录仓库中的每次工作、验证结果和已知问题。稳定的 Agent 操作规范放在 `AGENTS.md`，不要混入本文件。

## 2026-07-26：补充 Trace 与四项下板测试操作文档

### 工作内容

- 新增面向当前 miniRV AXI SoC 的 Trace 使用规范，覆盖 WSL 环境、RTL 复制要求、单项/批量命令、45 项验收基线、波形与反汇编调试流程。
- 新增 UART、FormatIO、Sort 和 CoreMark 四项下板测试指南，统一记录 COE 转换、强制重建 bitstream、串口设置、输入示例和 PASS/FAIL 标准。
- 将两篇指南加入 MkDocs 的 Trace 与实验二 B 导航。

### 验证结果

- 两篇文档的本地相对链接检查通过，输出 `DOC_LINK_CHECK=PASS`。
- `git diff --check` 通过，未发现空白或补丁格式问题。
- 文档内容已按真实下板结果校准：FormatIO 的十进制 123 显示为十六进制 `7b`；CoreMark 使用本次有效结果 `crcfinal=0x65c5` 和 `Correct operation validated.` 作为参考。

### 已知问题

- 当前 Windows Python 环境未安装 `mkdocs`，因此未执行完整站点渲染；依赖版本已记录在根目录 `requirements.txt`，安装后可运行 `python -m mkdocs build`。

## 2026-07-26：修复连续访存时的数据 Cache 握手

### 工作内容

- 将数据 Cache 的 `cpu_ready` 接回流水线核心，只在 Cache 能接受请求时启动 load/store。
- 在慢访存等待期间锁存读写掩码、有效地址和写数据，避免 MEM/WB 前递源排空后改变仍在 EX 级等待的请求。
- 要求当前请求已经启动后才接受读/写响应，防止相邻访存误用上一条指令的响应。
- 扩展 MMIO testbench，覆盖主存四个字节通道的单字节、半字和整字写掩码。

### 验证结果

- 使用实际 `1_formatIO_test` 程序、CPU、I/D Cache、AXI 主机、XPM 主存和 UART 的完整 XSim 成功复现板上故障；修复后输入 `123 x hello` 输出 `Input received: int=123, char='x', string="hello"`，数码管写值为 `0x0000007b`。
- WSL Basic Trace 全部 45 项通过，输出 `TRACE_SUMMARY passed=45 total=45`。
- AXI RAM/MMIO XSim 输出 `MMIO_TEST_RESULT=PASS`，包含字节写掩码回归。
- Vivado 2023.2 对 `cpu_top` 完成独立综合，报告 0 个综合 Error、0 个综合 Critical Warning，并保留 `cpu_core`、I/D Cache 和 AXI 主机实例。

### 已知问题

- 当前 Vivado GUI 仍打开，因此未覆盖原工程的综合/实现结果；下板前必须 Reset Runs 并重新生成 bitstream，旧 bitstream 不包含本次 CPU 修复。
- 本机独立综合完成后，Vivado 在退出阶段清理其 `.Xil/realtime/tmp` 目录时报文件不存在并返回失败码；综合报告本身明确为 0 Error，此环境清理异常不属于 RTL 失败。

## 2026-07-26：为板上 UART 增加接收 FIFO

### 工作内容

- 将 UART 的单字节 RX 缓冲替换为 16 字节硬件 FIFO，保持课程软件使用的 AXI UartLite 寄存器地址和状态位定义不变。
- 支持接收数据保序排队、读取 RX 寄存器逐字节弹出、满/非空状态指示，以及控制寄存器位 1 清空全部接收数据。
- 扩展 MMIO 回环 testbench，覆盖 12 字节连续接收、按序读回和 RX FIFO 清空。

### 验证结果

- 独立 UART XSim 覆盖 12 字节保序、16 字节满状态、满时丢弃额外字节、完整排空和控制寄存器清空，输出 `UART_FIFO_TEST_RESULT=PASS`。
- 独立 AXI RAM/MMIO XSim 输出 `MMIO_TEST_RESULT=PASS`。
- Vivado 2023.2 对 `uart_mmio` 独立综合成功，16×8 位 FIFO 映射到分布式 RAM，输出 `UART_SYNTH_RESULT=PASS`。

### 已知问题

- 当前 Vivado GUI/XSim 会话仍占用工程的 `simulate.log`，因此本次未在原工程运行完整 bitstream；下板前需关闭该会话后重新综合、实现并检查时序。
- FIFO 满且软件来不及读取时会丢弃最新到达的字节；当前四位状态接口没有额外的溢出标志。

## 2026-07-23：完成实验二任务 B AXI Cache SoC

### 工作内容

- 为五级流水线加入独立的 64 行直接映射 I-Cache/D-Cache；实现读分配、写穿透/失效和 MMIO 不缓存策略。
- 实现单未决事务 AXI4 主机 FSM 与缓存侧 ready/valid 接受握手，接入 128 KiB XPM Block RAM 主存。
- 实现课程地址空间中的拨码开关、LED、八位数码管、115200 baud UART 和 64 位计时器，并增加 AXI MMIO/UART 回环 testbench。
- 完成 C_TEST 0、1、2 的全部 TODO，修复模板计时常量拼写和首次 `scanf` 空指针问题；导入并适配 CoreMark，所有软件链接区域限制在 EGO1 的 128 KiB 主存内。
- 新增 COE 到 XPM `program.mem` 的转换脚本、软件使用说明，以及“任务完成情况”和“重要数据与信息”两份中文交付文档。
- 新增面向合作者的“快速入门及上手”文档，并在根 README 提供入口，覆盖环境检查、快速仿真、程序替换、完整回归、Git 协作和常见故障。
- 强制所有 Shell 脚本使用 LF 并启用遇错退出；修复 CoreMark 在 WSL 调用 Vitis Windows 工具链时的路径转换、错误传播和裸机 build-id 冲突。
- 保留任务 A、任务 B 的独立分支和 Conventional Commits，将任务 B fast-forward 合并到 `main`，并原子推送三个分支到 `origin`。

### 验证结果

- 最终 AXI Trace（含 `start`）45/45 通过，`TRACE_FAILED_COUNT=0`、`TRACE_RESULT=PASS`；初版 0/44、第一次协议修复后 29/45 的失败均记录在任务 B 报告中。
- `vivado.ps1 check` 通过，3 个既有 IP 均为 `LOCKED=0`，没有升级 IP。
- 100 us 主 SoC 行为仿真约 23.54 us 检测到 ECALL并输出 `Test Passed!`；MMIO 专用仿真覆盖五类外设并输出 `MMIO_TEST_RESULT=PASS`。
- C_TEST 0/1/2 均以 RV32IM/ILP32 实际编译通过；CoreMark 50 MHz UART/计时器移植编译链接通过。
- 最终复查首次直接运行 C_TEST 因 CRLF 失败且旧脚本返回 0；修复 LF/`set -e` 后三项重新编译通过。CoreMark 又先后暴露 WSL 路径解析和 build-id 地址重叠并明确失败，修复后完整对象编译、链接及 COE/反汇编生成通过。
- 第三次 Vivado 实现成功生成 bitstream；50 MHz routed timing 为 WNS=1.514 ns、TNS=0，报告明确显示全部时序约束满足。
- 布局后资源为 3074 个 Slice LUT（14.78%）、2108 个 Slice Register（5.07%）、32 个 RAMB36（64%）、0 个 DSP。
- 推送后重新读取远端引用，`main`、`feat/lab2-a-pipeline`、`feat/lab2-b-soc` 与本地分别为相同提交，分支祖先关系检查通过。

### 已知问题

- 按任务范围未执行真正下板验证；bitstream 仅用于构建、DRC 和静态时序验证，且生成文件不提交。
- 指南明确说明 EGO1 存储不足以运行 LLAMA2，需迁移到带 DDR 的 Minisys；本工程按“CoreMark 或 LLAMA2”要求选择 CoreMark 路线。
- Routed DRC 无 Error/Critical Warning，仍有 1 条既有 `CFGBVS-1` 配置 Bank 电压属性警告；未在未核实 EGO1 原理图电压前猜测设置。
- C_TEST 0 的 `miniRV-EGO1` 标识在正式课程提交前仍需由用户替换为实际学号。

## 2026-07-22：完成实验二任务 A 五级流水线 CPU

### 工作内容

- 将 miniRV 单周期核心改造为 IF/ID/EX/MEM/WB 五级顺序流水线，保留实验一全部 miniRV 指令。
- 实现默认预测不跳转的静态分支预测，在 EX 级解析条件分支、`jal` 和 `jalr`，预测失败时冲刷年轻指令并从正确目标重新取指。
- 实现 EX/MEM/WB 数据前递和 WB 到 ID 的同拍旁路；访存与迭代乘除法在 EX 级暂停年轻流水级，完成后恢复取指。
- 为访存请求保存地址、写掩码和写数据，使慢操作期间的字节偏移保持稳定；存储 Trace 在写响应时按架构顺序提交。
- 在任务 A 的顶层用 LED 显示当前取指 PC 的低 16 个字，避免未连接外设的空壳工程在实现时把 CPU 整体优化掉；任务 B 将用正式外设替换该观察接口。

### 验证结果

- WSL Basic Trace 首轮为 32/44 通过，失败 12 项（7 项乘除法、2 项字节加载、3 项存储）；逐项修正后 44/44 通过。
- 包含 `start.bin` 的完整 Trace 为 45/45 通过，`TRACE_FAILED_COUNT=0`、`TRACE_RESULT=PASS`；测试框架的数码管地址修复已按仓库补丁应用。
- `vivado.ps1 check` 通过，3 个 IP 均为 `LOCKED=0`，没有执行 IP 升级。
- 100 us Vivado 行为仿真输出 `Test Passed!` 与 `SIM_RESULT=PASS`。首次重试前曾因上一进程短暂占用 `elaborate.log` 失败，进程退出后同一命令通过。
- Vivado 2023.2 完成综合、实现和 bitstream，`BUILD_RESULT=PASS`；50 MHz CPU 时钟下 WNS=0.119 ns、TNS=0，5221 个时序端点均通过，未发现无时钟或未约束内部端点。
- 布局后资源占用为 2206 个 Slice LUT（10.61%）、1320 个 Slice Register（3.17%）、37.5 个 BRAM Tile（75%）、0 个 DSP。

### 已知问题

- 按任务范围未执行真正下板验证；bitstream 仅用于构建与静态时序验证，且未提交生成文件。
- 任务 A 尚未实现实验二 B 的 AXI、Cache 和五类外设；顶层 LED 只是 PC 观察口，将在任务 B 分支替换。
- bitstream DRC 无 Error/Critical Warning；同步复位改造已消除 BRAM 地址异步控制类警告，仍有 1 条既有配置电压属性缺失的 `CFGBVS-1` Warning，未被掩盖。

## 2026-07-22：归档实验二在线指导书与材料

### 工作内容

- 从 `https://cpu-design.p.cs-lab.top/` 归档实验二 A（流水线 CPU）和 B（SoC）全部 16 个页面。
- 在课程 Git 平台不可访问的情况下，从 MkDocs 页面正文语义化还原 Markdown，保留标题、列表、公式、告示框、标签页、代码块、复杂表格和站内链接。
- 下载页面引用的全部资源，包括 68 张 LAB2 图片、`bin2coe.py`、两套 C 测试包、Minisys DDR3 UCF 和 5 个课程参考 bitstream；另同步一张实验二引用的 LAB1 共享图片。
- 新增可复现抓取脚本 `scripts/scrape-lab2-guide.py`，并为 16 页指导书和 78 个资源生成 `materials/lab2/SHA256SUMS`。
- 启用 `mkdocs.yml` 中实验二 A/B 导航，更新根 README、文档依赖及资料归档说明。

### 验证结果

- 94 个归档文件全部通过 SHA-256 校验；16 个 Markdown 文件均包含有效一级标题，且没有残留 MkDocs 页面壳、脚本标签或语法高亮 span。
- 本地重新构建后的 16 页正文与在线页面逐页进行文本对比，正文保持一致；差异来自代码行号和告示框图标等展示性内容。
- 68 张 LAB2 PNG 文件头检查通过；两套 C 测试包可正常读取且各包含 48 个条目；抓取脚本和 GB18030 解码后的 `bin2coe.py` 均通过 Python AST 语法检查。
- MkDocs 普通构建成功，实验二未产生缺失资源或断链警告；构建仍报告实验一实现记录中 3 个指向 `projects/` 的既有链接警告。

### 已知问题

- 课程 Git 平台不可访问，因此本地 Markdown 是由公开 HTML 还原的语义等价版本，不是原始 Markdown 的逐字节副本。
- 课程材料站在本次检查时仍只公开 LAB1 目录，没有独立 LAB2 starter kit；在线指导书直接引用的材料均已归档。
- 5 个参考 bitstream 按仓库规则仅保存在本机并由 `*.bit` 忽略，不纳入 Git 提交；`bin2coe.py` 按线上原文件保留 GB18030 编码且没有编码声明，Python 3 使用前需另存为 UTF-8。
- 本次仅更新指导书和课程材料，未修改 RTL，因此未运行 Vivado 检查或仿真。

## 2026-07-18：生成B组数据通路与控制信号提交版

### 工作内容

- 基于课程原始 `datapath-control-template-miniRV.xlsx` 单独生成B组作业提交文件。
- 提交版仅保留模板样式的“数据通路表(含控制信号)”和“控制信号取值表”两张工作表，不包含模板示例、A组内容或实现日志。
- 按课程顺序填写B组18条指令，覆盖7条M扩展、比较、逻辑和条件分支指令。
- 在控制信号表中明确列出 `is_mul` 和 `is_div`；由于当前实现共需11个控制信号，在模板原有10个控制列后增加一个同样式列。
- 新增可复现生成脚本 `scripts/generate-lab1-group-b-submission.py`。

### 验证结果

- 工作簿可由openpyxl正常重新加载，文件包含且仅包含两张指定工作表。
- Microsoft Excel以只读方式打开通过，未报告修复提示；两张表的有效区域分别为 `A1:Q24` 和 `A1:P20`。
- 两张表分别包含18条B组指令，顺序均为 `mul` 至 `bgeu`，没有A组指令。
- `mul`、`mulh`、`mulhu` 的 `is_mul` 及 `div`、`divu`、`rem`、`remu` 的 `is_div` 检查通过；四条条件分支的立即数和比较结果通路检查通过。
- 合并单元格、模板样式、打印区域、冻结窗格及生成脚本Python语法检查通过。

### 已知问题

- 本次只生成课程表格交付物，未修改RTL，因此未重复运行Vivado或Trace测试。
- 44条完整版和A组提交版工作簿在工作区存在用户改动，本次未覆盖或纳入提交。

## 2026-07-18：生成A组数据通路与控制信号提交版

### 工作内容

- 基于课程原始 `datapath-control-template-miniRV.xlsx` 单独生成A组作业提交文件。
- 提交版仅保留模板样式的“数据通路表(含控制信号)”和“控制信号取值表”两张工作表，不包含模板示例、B组内容或实现日志。
- 按课程顺序填写A组18条指令，并补充JALR目标通路、AUIPC的 `alua_sel` 以及store的 `ram_wop`。
- 新增可复现生成脚本 `scripts/generate-lab1-group-a-submission.py`。

### 验证结果

- 工作簿可由openpyxl正常重新加载，文件包含且仅包含两张指定工作表。
- Microsoft Excel以只读方式打开通过，未报告修复提示；两张表的有效区域分别为 `A1:Q24` 和 `A1:O20`。
- 两张表分别包含18条A组指令，顺序均为 `sll` 至 `jalr`，没有B组指令。
- 合并单元格、模板样式、打印区域、冻结窗格及JALR/store关键单元格检查通过。

### 已知问题

- 本次只生成课程表格交付物，未修改RTL，因此未重复运行Vivado或Trace测试。
- 已有44条完整版工作簿在工作区存在用户改动，本次未覆盖或纳入提交。
- 一次过程检查误用PowerShell解析器读取Python脚本并返回失败；随后使用Python AST重新检查，语法通过。

## 2026-07-18：安装项目级 XLSX skill

### 工作内容

- 从 `anthropics/skills` 的 `skills/xlsx` 安装完整 skill 到 `.codex/skills/xlsx`，包含 `SKILL.md`、许可证、工作簿重算脚本和 Office 校验资源。
- 将 skill 保存在仓库内，使其仅随当前项目使用和版本控制，不修改用户全局 skill 目录。

### 验证结果

- 使用本机 Codex 的 `debug prompt-input` 检查项目上下文，确认 `xlsx` 已被自动发现，来源为当前仓库的 `.codex/skills/xlsx/SKILL.md`。
- GitHub 直连下载成功，未使用本地 `7897` 端口代理。

### 已知问题

- skill 要到新的 Codex 会话或后续轮次才会出现在可用 skill 列表中；当前正在执行的会话不会回溯加载新安装内容。
- 本次仅安装 Agent skill，未修改硬件工程，因此未运行 Vivado 检查或仿真。

## 2026-07-14：修复课程start测试的数码管地址回归

### 工作内容

- 核对四份starter kit、当前与旧版 `start.bin`、`start.dump`、golden model及提交历史，确认课程提交 `af81241` 更新了测试程序地址但漏改参考模型。
- 将本机WSL2 `cdp-tests/golden_model/emu.c` 的Digit地址由 `0xFFFF_F000` 修正为课程当前地址 `0xFFFF_2000`。
- 新增透明的一行补丁和 `trace-wsl.ps1 -ApplyStartAddressFix` 参数，便于重新克隆测试框架后复现，不修改CPU或测试程序。

### 验证结果

- 单独运行 `start`：通过；数码管从 `0x25000000` 递增到 `0x25000025`，37/37个功能点完成。
- `trace-wsl.ps1 -IncludeStart`：45/45通过，包括44条单指令和 `start`，`TRACE_FAILED_COUNT=0`。

### 已知问题

- 第一次手动重编译未设置用户级Verilator的 `VERILATOR_ROOT`，因找不到 `verilated_std.sv` 失败；使用与仓库脚本一致的环境变量后重编译通过。
- `start` 的通过依赖已披露的第三方测试框架地址补丁；上游修复后需要重新审查，不应无条件重复应用。

## 2026-07-14：完成LAB1 miniRV A/B组指令与Trace验证

### 工作内容

- 在 `feat/lab1-minirv-ab` 分支完成模板、A组和B组共44条miniRV指令，包括7条M扩展指令。
- 补齐译码、立即数、跳转/分支、访存字节使能与加载扩展，并实现JALR目标对齐和未对齐访存抑制。
- 使用自写Radix-2 Booth迭代乘法器和恢复余数迭代除法器；数据运算未使用 `*`、`/`、`%` 或乘除IP。
- 在WSL2 Ubuntu 24.04中以用户级方式部署Verilator 5.020和课程 `cdp-tests` miniRV分支，新增可复现的Trace脚本。
- 生成44条指令的完整数据通路/控制信号工作簿，并新增实验实现、验证和未完成项记录。
- 将乘除法专项testbench加入Vivado仿真文件集，修正testbench及BRAM接口位宽。
- 修复批处理构建可能复用旧Vivado run快照的问题，综合和bitstream构建现在会显式重置run。

### 验证结果

- `scripts/trace-wsl.ps1`：44/44条Basic Trace通过，`TRACE_FAILED_COUNT=0`。
- 乘除法专项testbench：Verilator与XSim均11/11通过，覆盖有/无符号乘除、高位乘积、余数、除零和 `INT_MIN / -1`。
- Vivado `check`：通过；器件、顶层、编译顺序正常，3个IP均未锁定。
- Vivado 100 µs行为仿真：通过，11.4801 µs打印 `Test Passed!`。
- 强制干净综合：通过，0 errors、0 critical warnings；确认从当前RTL重新生成网表。
- 实现与bitstream：`write_bitstream completed successfully`，生成物由Git忽略。

### 已知问题与跳过项

- 按任务约定未执行EGO1实际下板验证。
- 模板顶层没有把CPU状态连接到可观察输出，Vivado裁剪全部CPU/BRAM逻辑；placed报告为0 LUT、0寄存器、0 BRAM，WNS/TNS为 `NA`。因此bitstream只证明工具流程成功，不能证明真实CPU时序或下板功能。
- XSim通过后仍在测试结束附近报告IROM地址 `0x7c03` 越界读取。
- `start.bin` 使用的 `0xFFFF_2000` 数码管地址与课程参考模型注册的 `0xFFFF_F000` 不一致，参考C模型在差分前越界失败；没有修改golden model伪造通过。44条单指令Trace不受影响。
- 课程材料缺少官方报告模板和学生身份信息，未伪造最终PDF；技术报告保存在 `docs/lab1/14-implementation-record.md`。
- 例外与中断为指导书标注的选做内容，本次未实现。

## 2026-07-14：拆分工作记录与 Agent 规范

### 工作内容

- 新建 `HISTORY.md`，集中保存项目工作和实验验证记录。
- 将 Vivado 已验证基线及实验现象从 `AGENTS.md` 迁移至本文件。
- 在 `AGENTS.md` 中加入 Conventional Commits 命名规范。
- 规定每次提交前必须更新本文件。

### 验证结果

- 文档结构和 Git diff 检查通过。

## 2026-07-14：建立 Vivado 命令行自动化

### 工作内容

- 识别本机 Vivado 2023.2，入口为 `D:\Tools\vivado\Xilinx\Vivado\2023.2\bin\vivado.bat`。
- 新增 `scripts/vivado.ps1`，提供 `version`、`check`、`simulate`、`synthesis`、`bitstream` 和 `gui` 命令。
- 新增工程检查、行为仿真以及综合/实现 Tcl 脚本。
- 自动根据 `.xci` 生成未纳入 Git 的 IP 输出文件。
- 批处理结束后恢复 Vivado 自动改写的 XPR 元数据，避免验证过程污染 Git。
- 在 `.gitignore` 中排除 Vivado 生成目录。

### 验证结果

- `check`：通过；工程器件为 `xc7a35tcsg324-1`，DRAM、IROM、clk_wiz_0 均未锁定。
- `simulate -RunTime '10 us'`：通过；XSim 自动生成 IP 并完成 10 us 行为仿真。
- `synthesis -Jobs 8`：通过；0 errors、0 critical warnings，综合许可证可正常获取。
- `bitstream -Jobs 8`：通过；Implementation 许可证、DRC、布局布线和 bitgen 均可用。
- 生成 `miniRV.runs/impl_1/miniRV_SoC.bit`，大小约 2.1 MiB；该文件被 Git 忽略。

### 已知问题

- 课程模板存在位宽不匹配、未驱动端口和存储器越界读取等 warning。
- 当前模板的 CPU 结果尚未连接到可观察顶层输出，综合会裁剪大量逻辑，基线实现报告显示没有可放置实例。因此当前 bitstream 仅证明工具链可用，不能证明 LAB1 功能完成。
- bitgen 报告 `CFGBVS-1` warning；真正下板前需根据 EGO1 原理图或官方约束确认 `CFGBVS` 与 `CONFIG_VOLTAGE`。
- 用户目录中的旧名 `init.tcl` 会触发 Vivado 2023.2 弃用提示，但不影响命令行功能。

## 2026-07-14：配置 GitHub 仓库与忽略规则

### 工作内容

- 配置 GitHub 远程仓库 `git@github.com:kuma-loong/26Summer-Soc-Design.git` 为 `origin`。
- 保留课程指导仓库为 `upstream`，用于后续同步课程更新。
- 将当前工作分支设为 `main` 并推送到 GitHub。
- 忽略四个约 23.5 MiB 的课程原始 ZIP，以及 Vivado 自动生成的 DCP、网表、仿真模型和运行目录。
- 从尚未推送的初始提交中移除上述大文件，同时保留本机文件。
- 保留 `.xpr`、RTL、XDC、COE 和 `.xci` 等可复现工程所需输入。

### 验证结果

- Git 中不存在“已跟踪但又被忽略”的文件。
- 本机四个课程 ZIP 保留完整。
- `main` 与 `origin/main` 同步。

## 2026-07-14：初始化 LAB1 miniRV + EGO1 工作区

### 工作内容

- 下载课程指导仓库及当时已发布的全部 LAB1 资料。
- 按 `starter-kits`、`references` 和 `slides` 分类整理课程文件。
- 根据 T2507 教室选择 EGO1 工程，根据用户选择确定 miniRV 指令集。
- 将 `miniRV_basic_ego1.zip` 解压到 `projects/lab1-miniRV-ego1/`。
- 添加项目结构说明、资料名称映射、SHA-256 清单和 Git 属性配置。
- 初始化独立工作分支并创建首个项目提交。

### 验证结果

- 10 个下载文件均通过 SHA-256 校验。
- 四个课程 ZIP 均可正常读取。
- miniRV EGO1 Vivado 工程入口为 `projects/lab1-miniRV-ego1/miniRV.xpr`。
