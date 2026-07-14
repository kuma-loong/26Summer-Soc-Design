# LAB1：单周期 CPU 设计

本目录保存课程资料站于 2026-07-14 发布的全部 LAB1 文件。文件按用途分类，并改用便于跨平台处理的英文名称；下表保留原始名称映射。

## Demo 工程选择

| 指令集 | EGO1（T2210 / T2507） | Minisys（T2506 / T2612） |
| --- | --- | --- |
| miniRV | `starter-kits/miniRV_basic_ego1.zip` | `starter-kits/miniRV_basic_minisys.zip` |
| miniLA | `starter-kits/miniLA_basic_ego1.zip` | `starter-kits/miniLA_basic_minisys.zip` |

当前选择为 **T2507 + miniRV**，因此使用 `miniRV_basic_ego1.zip`。该工程已解压至 `projects/lab1-miniRV-ego1/`。四套原始压缩包保留在本机作为归档，但由 `.gitignore` 排除，不上传到远程仓库。

## 文件清单

| 本地文件 | 资料站原始名称 |
| --- | --- |
| `starter-kits/miniLA_basic_ego1.zip` | `miniLA_basic_ego1.zip` |
| `starter-kits/miniLA_basic_minisys.zip` | `miniLA_basic_minisys.zip` |
| `starter-kits/miniRV_basic_ego1.zip` | `miniRV_basic_ego1.zip` |
| `starter-kits/miniRV_basic_minisys.zip` | `miniRV_basic_minisys.zip` |
| `references/instruction-quickref-miniLA.xlsx` | `指令速查表_miniLA.xlsx` |
| `references/instruction-quickref-miniRV.xlsx` | `指令速查表_miniRV.xlsx` |
| `references/datapath-control-template-miniLA.xlsx` | `数据通路表、控制信号取值表_miniLA - 模板.xlsx` |
| `references/datapath-control-template-miniRV.xlsx` | `数据通路表、控制信号取值表_miniRV - 模板.xlsx` |
| `slides/lab1-example-simulation.pdf` | `Lab1-PPT-单周期CPU设计-1（示例代码仿真）.pdf` |
| `slides/theory-single-cycle-cpu.pdf` | `Theory1-PPT-单周期CPU设计.pdf` |

## 完整性校验

在仓库根目录运行：

```powershell
Get-Content materials/lab1/SHA256SUMS | Where-Object { $_.Trim() } | ForEach-Object {
    $hash, $path = $_ -split '  ', 2
    if ((Get-FileHash $path -Algorithm SHA256).Hash.ToLowerInvariant() -ne $hash) {
        Write-Error "校验失败: $path"
    }
}
```
