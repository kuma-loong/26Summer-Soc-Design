# CPU 设计课程工作区（2026 夏季）

本仓库整合了课程指导书与目前已发布的 LAB1 资料，适用于哈尔滨工业大学（深圳）2026 夏季小学期 CPU 设计课程。

## 目录结构

```text
.
├── docs/                 # 课程指导书（MkDocs 源文件）
├── materials/lab1/       # LAB1 原始代码包、表格与课件
│   ├── starter-kits/     # 四种 ISA/开发板组合的 Vivado demo 压缩包
│   ├── references/       # 指令速查表与数据通路/控制信号模板
│   ├── slides/           # LAB1 课件
│   ├── README.md         # 资料清单、选型和使用说明
│   └── SHA256SUMS        # 下载文件完整性校验值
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

先阅读 [`docs/lab1/0-overview.md`](docs/lab1/0-overview.md) 和 [`docs/lab1/1-warmup.md`](docs/lab1/1-warmup.md)，再用 Vivado 打开 [`projects/lab1-miniRV-ego1/miniRV.xpr`](projects/lab1-miniRV-ego1/miniRV.xpr)。工程的使用说明见 [`projects/lab1-miniRV-ego1/README.md`](projects/lab1-miniRV-ego1/README.md)。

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

- 课程指导书：<https://git.cs-lab.top/cslab/cpu-design>
- 课程资料站（校园网）：<http://10.249.14.10:2012/>
- 下载整理日期：2026-07-14

为控制 Git 仓库体积，`materials/lab1/starter-kits/*.zip` 仅保存在本机，不提交到远程；当前选定的 miniRV + EGO1 工程源码已经解压并纳入版本控制。Vivado 可根据保留的 `.xci` 文件重新生成 IP 输出文件。
