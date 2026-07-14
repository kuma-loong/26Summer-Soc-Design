# Agent 操作指南

本仓库的当前硬件目标是 **miniRV + EGO1**，Vivado 工程位于 `projects/lab1-miniRV-ego1/miniRV.xpr`。

## Vivado 环境

- 已验证版本：Vivado 2023.2
- 本机安装根目录：`D:\Tools\vivado\Xilinx`
- 命令入口：`D:\Tools\vivado\Xilinx\Vivado\2023.2\bin\vivado.bat`
- FPGA Part：`xc7a35tcsg324-1`
- 综合顶层：`miniRV_SoC`
- 仿真顶层：`soc_simple_tb`

脚本会依次从参数 `-VivadoHome`、环境变量 `VIVADO_HOME`、系统 PATH 和上述默认安装目录寻找 Vivado。一般不需要修改系统 PATH。其他机器建议配置：

```powershell
$env:VIVADO_HOME = 'C:\Xilinx\Vivado\2023.2'
```

## Agent 首选命令

所有命令均在仓库根目录执行：

```powershell
# 查看 Vivado 版本
.\scripts\vivado.ps1 version

# 快速检查工程能否打开、源文件是否齐全、编译顺序是否有效
.\scripts\vivado.ps1 check

# 运行 10 us 行为仿真
.\scripts\vivado.ps1 simulate

# 指定仿真时长
.\scripts\vivado.ps1 simulate -RunTime '100 us'

# 运行综合
.\scripts\vivado.ps1 synthesis -Jobs 8

# 运行综合、实现并生成 bitstream
.\scripts\vivado.ps1 bitstream -Jobs 8

# 打开 GUI
.\scripts\vivado.ps1 gui
```

如需操作其他 `.xpr`，使用 `-Project` 指定路径。不要在自动化脚本中硬编码个人绝对路径。

## 版本控制规则

只提交 RTL、仿真源文件、XDC、COE、`.xpr` 和 `.xci` 等工程输入。不要提交 `.runs`、`.cache`、`.gen`、`.sim`、DCP、网表、bitstream 或 Vivado 日志；这些内容已由根目录 `.gitignore` 排除。

修改 IP 时应提交 `.xci` 配置和它引用的 COE 文件。Vivado 可重新生成其余 IP 输出。

## 注意事项

- `projects/lab1-miniRV-ego1/update_coe.tcl` 来自课程包，但其中引用了当前工程不存在的 `bram_axi` 和 `main.coe`，不要直接用于自动化。
- 课程要求最终只提交源文件，不提交整个 Vivado 工程生成目录。
- 修改 RTL 后至少运行 `check`；涉及功能的改动应运行 `simulate`；涉及时序或下板的改动应运行 `bitstream` 并检查时序报告。
- 自动化不得静默升级 IP。若 Vivado 报告 IP locked/out-of-date，应先记录状态并让用户确认升级。

## 已验证基线（2026-07-14）

- `check`：通过；DRAM、IROM、clk_wiz_0 均未锁定。
- `simulate -RunTime '10 us'`：通过；XSim 可自动生成 IP 并完成行为仿真。
- `synthesis -Jobs 8`：通过；0 errors、0 critical warnings，综合许可证可正常获取。
- `bitstream -Jobs 8`：通过；Implementation 许可证和 bitgen 可用，生成文件位于 `miniRV.runs/impl_1/miniRV_SoC.bit`。
- 课程模板本身存在位宽、未驱动端口、存储器越界读取等 warning。除非任务明确要求修复，不要把这些基线 warning 当作脚本故障，也不要擅自修改课程模板行为。
- 当前模板的 CPU 结果尚未连接到可观察顶层输出，综合会裁剪大量逻辑，基线实现报告甚至显示没有可放置实例。当前生成的 bitstream 只用于验证命令行工具链，不能作为 LAB1 功能完成的证据。
- bitgen 有一条 `CFGBVS-1` warning；真正下板前应根据 EGO1 原理图/官方约束确认并在 XDC 中设置 `CFGBVS` 与 `CONFIG_VOLTAGE`，不要猜测电压值。

本机用户目录下的 `C:\Users\kuma\AppData\Roaming\Xilinx\Vivado\init.tcl` 会触发 2023.2 的弃用提示。可在用户确认后将其改名为 `Vivado_init.tcl`；这不影响当前命令行功能。

连接 EGO1 前若 Hardware Manager 无法识别下载器，可由用户以管理员权限运行 `D:\Tools\vivado\Xilinx\Vivado\2023.2\data\xicom\cable_drivers\nt64\install_drivers_wrapper.bat`。不要由 Agent 在未获明确授权时安装系统驱动。
