# 工作与实验记录

本文件按时间倒序记录仓库中的每次工作、验证结果和已知问题。稳定的 Agent 操作规范放在 `AGENTS.md`，不要混入本文件。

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

