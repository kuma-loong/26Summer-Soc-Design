# LAB1 工作工程：miniRV + EGO1

此目录由课程资料站的 `miniRV_basic_ego1.zip` 原样解压并规范命名，适用于 **T2507** 教室。

## 打开工程

使用课程指定版本的 Vivado 打开 `miniRV.xpr`。首次打开后，Vivado 可能会生成缓存、仿真、综合和实现目录；这些生成物由仓库根目录的 `.gitignore` 排除。

## 主要目录

```text
lab1-miniRV-ego1/
├── miniRV.xpr          # Vivado 工程入口
├── src/
│   ├── rtl/            # CPU、SoC 和存储器 RTL/IP
│   ├── sim/            # 仿真 testbench
│   ├── coe/            # 指令/数据存储器初始化文件
│   └── xdc/            # EGO1 引脚与时钟约束
├── soc_simple_tb.wcfg  # 仿真波形配置
└── update_coe.tcl      # 更新 COE 的辅助脚本
```

课程代码中的明确待完成项目前可在 `src/rtl/divider.v`、`src/rtl/multiplier.v` 和 `src/rtl/MREQ.v` 中找到。完整任务顺序以 `docs/lab1/12-step.md` 和课程教师要求为准。

原始压缩包保存在本机的 `materials/lab1/starter-kits/miniRV_basic_ego1.zip`，需要恢复时可重新解压对照。该压缩包和 Vivado 生成的 IP 输出文件不会提交到远程；工程保留了三个 `.xci` 配置文件，Vivado 可据此重新生成 IP。
