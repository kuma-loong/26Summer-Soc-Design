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

# 运行指定的仿真顶层
.\scripts\vivado.ps1 simulate -SimulationTop 'mul_div_tb' -RunTime '10 us'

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

每次完成工作后，先在 `HISTORY.md` 顶部追加本次工作的日期、内容、验证结果和已知问题，再创建 Git commit。

### Commit 命名规范

采用 Conventional Commits 格式：

```text
<type>(<scope>): <summary>
```

- `feat`：新增 CPU、外设或用户可见功能。
- `fix`：修复 RTL、仿真、约束或脚本缺陷。
- `docs`：只修改文档或实验记录。
- `test`：新增或调整 testbench、测试数据和验证流程。
- `build`：修改 Vivado、构建脚本、依赖或工具链配置。
- `refactor`：不改变行为的代码重构。
- `chore`：资料整理、仓库维护等杂项。
- `revert`：撤销已有提交。

`scope` 推荐使用 `lab1`、`rtl`、`sim`、`vivado`、`docs` 等简短名称；无合适 scope 时可省略。`summary` 使用简洁的祈使句，不加句号，不使用 `update files`、`fix bug` 等含糊描述。示例：

```text
feat(rtl): implement branch comparison logic
fix(sim): correct DRAM address alignment
build(vivado): add batch synthesis command
docs(lab1): record baseline simulation results
```

## 注意事项

- `projects/lab1-miniRV-ego1/update_coe.tcl` 来自课程包，但其中引用了当前工程不存在的 `bram_axi` 和 `main.coe`，不要直接用于自动化。
- 课程要求最终只提交源文件，不提交整个 Vivado 工程生成目录。
- 修改 RTL 后至少运行 `check`；涉及功能的改动应运行 `simulate`；涉及时序或下板的改动应运行 `bitstream` 并检查时序报告。
- 自动化不得静默升级 IP。若 Vivado 报告 IP locked/out-of-date，应先记录状态并让用户确认升级。

本机用户目录下的 `C:\Users\kuma\AppData\Roaming\Xilinx\Vivado\init.tcl` 会触发 2023.2 的弃用提示。可在用户确认后将其改名为 `Vivado_init.tcl`；这不影响当前命令行功能。

连接 EGO1 前若 Hardware Manager 无法识别下载器，可由用户以管理员权限运行 `D:\Tools\vivado\Xilinx\Vivado\2023.2\data\xicom\cable_drivers\nt64\install_drivers_wrapper.bat`。不要由 Agent 在未获明确授权时安装系统驱动。
