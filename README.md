# CPU 设计课程工作区（2026 夏季）

本仓库整合了课程指导书与目前已发布的 LAB1、LAB2 资料，适用于哈尔滨工业大学（深圳）2026 夏季小学期 CPU 设计课程。

## 目录结构

```text
.
├── docs/                 # 课程指导书（MkDocs 源文件）
│   ├── lab2-A/           # LAB2 A：流水线 CPU 指导书与资源
│   └── lab2-B/           # LAB2 B：SoC 指导书与资源
├── materials/lab1/       # LAB1 原始代码包、表格与课件
│   ├── starter-kits/     # 四种 ISA/开发板组合的 Vivado demo 压缩包
│   ├── references/       # 指令速查表与数据通路/控制信号模板
│   ├── slides/           # LAB1 课件
│   ├── README.md         # 资料清单、选型和使用说明
│   └── SHA256SUMS        # 下载文件完整性校验值
├── materials/lab2/       # LAB2 在线指导书归档说明与校验值
├── projects/
│   └── lab1-miniRV-ego1/ # 当前使用的 miniRV + EGO1 Vivado 工程
├── mkdocs.yml            # 课程指导书站点配置
└── requirements.txt      # 指导书构建依赖
```

## 当前选型

- 上课教室：T2507
- 开发板：EGO1
- 指令集：miniRV
- 当前工程：`projects/lab1-miniRV-ego1/miniRV.xpr`

课程指导书明确说明：T2210、T2507 使用 `ego1` 后缀工程；T2506、T2612 使用 `minisys` 后缀工程。

## 快速开始

LAB1 从 [`docs/lab1/0-overview.md`](docs/lab1/0-overview.md) 开始；LAB2 分为
[`docs/lab2-A/0-overview.md`](docs/lab2-A/0-overview.md) 的流水线 CPU 设计和
[`docs/lab2-B/0-overview.md`](docs/lab2-B/0-overview.md) 的 SoC 设计。当前 Vivado 工程仍为
[`projects/lab1-miniRV-ego1/miniRV.xpr`](projects/lab1-miniRV-ego1/miniRV.xpr)。

第一次参与实验二开发，请先阅读
[`实验2-快速入门及上手.md`](projects/lab1-miniRV-ego1/deliverables/实验2-快速入门及上手.md)；
它包含环境确认、五分钟仿真、程序替换、完整回归和 Git 协作流程。

如需在本地预览课程指导书：

```powershell
python -m venv .venv
.venv\Scripts\python -m pip install -r requirements.txt
.venv\Scripts\mkdocs serve
```

## Vivado 命令行

本机已验证 Vivado 2023.2。仓库提供统一入口：

```powershell
.\scripts\vivado.ps1 check
.\scripts\vivado.ps1 simulate
.\scripts\vivado.ps1 synthesis
.\scripts\vivado.ps1 bitstream
```

完整环境说明和 Agent 操作约定见 [`AGENTS.md`](AGENTS.md)。

项目每次工作的内容、验证结果和已知问题记录在 [`HISTORY.md`](HISTORY.md)。

## 资料来源

- 课程在线指导书：<https://cpu-design.p.cs-lab.top/>
- 课程资料站（校园网）：<http://10.249.14.10:2012/>
- LAB1 下载整理日期：2026-07-14
- LAB2 下载整理日期：2026-07-22

为控制 Git 仓库体积，LAB1 starter kit 和 LAB2 参考 bitstream 仅保存在本机，不提交到远程；当前选定的 miniRV + EGO1 工程源码已经解压并纳入版本控制。Vivado 可根据保留的 `.xci` 文件重新生成 IP 输出文件。
