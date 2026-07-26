# Trace 测试使用规范与命令

本文给出 miniRV + EGO1 工程运行课程 Trace 测试的完整规范。命令以 Windows
仓库位于 `C:\Users\DELL\Desktop\26Summer-Soc-Design`、WSL 用户为 `echo` 为例；
仓库位置不同时，只需要修改 `SOC_REPO`。

## 1. Trace 测试解决什么问题

Trace 是 Linux/WSL 中运行的差分仿真，不需要连接开发板，也不需要生成 COE、
`program.mem` 或 bitstream。测试框架让参考模型和待测 SoC 执行同一个二进制，
逐条比较：

- 寄存器写回的 PC、目标寄存器和数据；
- Store 指令提交时的地址、字节写使能和写数据；
- 后续 Load 指令实际读到的数据。

Trace 适合检查指令译码、ALU、分支跳转、流水线冒险、乘除法、Load/Store、
Cache 和 AXI 主存链路。它不测试 UART、LED、数码管、拨码开关或计时器。因此：

> Trace 全部通过是下板测试的前提，但不能代替下板测试。

本工程通过 `RUN_TRACE` 宏在 Trace 环境中实例化课程提供的 `bram_axi`，因此运行
的是包含 CPU、I/D Cache 和 AXI 主机的 AXI Trace。

## 2. 代码必须遵守的接口规范

复制到 `cdp-tests/mySoC` 的代码必须满足以下要求：

1. 顶层层次保持为 `miniRV_SoC` → `cpu_top` → `cpu_core`。
2. 顶层复位 `fpga_rst` 为高电平有效，复位后的首条指令地址为 `0x00000000`。
3. 不修改或删除 `RUN_TRACE` 条件编译代码。
4. 不修改或删除 `/* verilator public */` 注释。
5. `debug_wb_*` 只在寄存器写回真正提交的一个时钟周期有效。
6. `debug_mem_*` 只在 Store 真正提交的一个时钟周期有效。
7. 同一条指令不能重复产生 Trace 提交脉冲。
8. 只复制 HDL 源文件，不复制 Vivado IP、`.xci`、仿真模型、COE 或 bitstream。

流水线 CPU 不要求信号一定来自名为 WB/MEM 的流水级；要求的是它们反映架构上
真正发生的写回和写存储事件。对于具有响应通道的总线，Store Trace 应在写响应
确认时提交，不能只在请求刚发出时提交。

## 3. WSL 环境准备

### 3.1 检查依赖

在 WSL 中运行：

```bash
verilator --version
make --version
g++ --version
python3 --version
git --version
```

缺少依赖时可在 Ubuntu/Debian WSL 中安装：

```bash
sudo apt update
sudo apt install -y verilator make g++ python3 git
```

建议使用课程环境指定的 Verilator 版本。若自行安装了新版 Verilator，应至少确认
它能正常编译当前测试框架。

### 3.2 获取 miniRV 测试框架

首次使用时运行：

```bash
cd ~
git clone https://gitee.com/hitsz-cslab/cdp-tests.git
cd ~/cdp-tests
git branch --show-current
```

miniRV 工程应处于 `miniRV` 分支。miniLA 使用另一分支，不能混用。

如果目录已经存在，不要重复克隆。可以先检查状态，再决定是否更新：

```bash
cd ~/cdp-tests
git status --short
git branch --show-current
```

测试框架中可能包含课程地址修补等本地修改，不能在未检查状态的情况下直接执行
`git reset --hard`。

## 4. 将当前 RTL 复制到测试框架

在 WSL 中执行：

```bash
export SOC_REPO=/mnt/c/Users/DELL/Desktop/26Summer-Soc-Design
export SOC_RTL="$SOC_REPO/projects/lab1-miniRV-ego1/src/rtl"

cp "$SOC_RTL"/*.v "$HOME/cdp-tests/mySoC/"
cp "$SOC_RTL"/*.vh "$HOME/cdp-tests/mySoC/"
```

然后确认关键文件确实更新：

```bash
ls -lh \
  ~/cdp-tests/mySoC/miniRV_SoC.v \
  ~/cdp-tests/mySoC/cpu_top.v \
  ~/cdp-tests/mySoC/cpu_core.v \
  ~/cdp-tests/mySoC/cache.v \
  ~/cdp-tests/mySoC/axi_master.v
```

若从 Windows 资源管理器复制后产生 `Zone.Identifier` 文件，可以仅删除这些附加
文件：

```bash
find ~/cdp-tests/mySoC -maxdepth 1 -type f \
  -name '*Zone.Identifier*' -delete
```

不要把 `src/rtl/ip`、DRAM/IROM 的生成目录或 Vivado 仿真文件复制到 `mySoC`。

## 5. 编译仿真模型

每次修改 RTL 并重新复制后，都执行一次干净构建：

```bash
cd ~/cdp-tests
make clean
make build
```

成功后应生成：

```text
~/cdp-tests/obj_dir/VminiRV_SoC
```

如果只运行 `make run_for_python` 而没有在源码变化后重新构建，可能仍在测试旧的
Verilator 模型。

## 6. 运行单项测试

查看全部测试名称：

```bash
cd ~/cdp-tests
find bin -maxdepth 1 -name '*.bin' -printf '%f\n' | sort
```

例如测试 `lw`：

```bash
make run TEST=lw
```

成功结果的关键内容为：

```text
ECALL at PC = 0x........, Stop now.
Test Point Pass!
```

`ECALL` 表示测试程序正常到达结束点，`Test Point Pass!` 才表示比较通过。出现
`Test Failed`、寄存器/存储器对比不一致或进程异常退出，都应判为失败。

访存相关问题建议至少单独运行：

```bash
for t in lb lbu lh lhu lw sb sh sw; do
    echo "===== $t ====="
    make run TEST="$t" || break
done
```

## 7. 批量运行全部测试

先完成一次 `make clean && make build`，再执行：

```bash
cd ~/cdp-tests

passed=0
failed=0

for image in bin/*.bin; do
    test_name=$(basename "$image" .bin)
    echo "===== TRACE TEST: $test_name ====="

    if make --no-print-directory run_for_python TEST="$test_name"; then
        passed=$((passed + 1))
    else
        failed=$((failed + 1))
    fi
done

echo "TRACE_PASSED_COUNT=$passed"
echo "TRACE_FAILED_COUNT=$failed"
test "$failed" -eq 0
```

当前 miniRV 测试框架包含 45 项（包括 `start`）。本工程的验收基线是：

```text
TRACE_PASSED_COUNT=45
TRACE_FAILED_COUNT=0
```

不能只汇报“最后一项通过”，应记录通过数、失败数和使用的 RTL 提交版本。

## 8. `start` 地址不一致的处理

本工程数码管地址为 `0xFFFF2000`。若只有 `start` 失败，并发现测试框架仍把
Digit 注册在 `0xFFFFF000`，先检查：

```bash
grep -n 'register_peripheral("Digit"' \
  ~/cdp-tests/golden_model/emu.c
```

确认是课程测试框架地址差异后，可以应用仓库中已有的补丁：

```bash
export SOC_REPO=/mnt/c/Users/DELL/Desktop/26Summer-Soc-Design
git -C ~/cdp-tests apply \
  "$SOC_REPO/scripts/patches/cdp-tests-minirv-start-digit-address.patch"
```

再次执行 `grep`，结果应为 `0xFFFF2000`。不要为了适配旧参考地址而修改正常的
SoC 外设地址。

## 9. 失败后的调试顺序

### 9.1 找到第一处错误

优先看测试输出中的第一条不一致记录，并记下：

- 出错测试名称；
- PC；
- 参考值和 DUT 值；
- 错误类型是寄存器写回还是存储器写入。

后续错误可能只是第一处错误引起的连锁反应。

### 9.2 查看反汇编

例如 `lw` 测试：

```bash
less ~/cdp-tests/asm/lw.dump
```

在文件中查找出错 PC，确认该指令、前后依赖指令和目标寄存器。

### 9.3 查看波形

单项测试后，波形通常位于：

```text
~/cdp-tests/waveform/<测试名>.vcd
```

可以使用 Surfer 或 GTKWave 打开。流水线问题重点检查：

- IF/ID/EX/MEM/WB 的 valid、PC 和指令；
- 前递、暂停、冲刷信号；
- Cache 的 ready/valid 和状态机；
- AXI 的 AW/W/B、AR/R 握手；
- `debug_wb_*` 和 `debug_mem_*` 是否只脉冲一个周期。

修改 RTL 后要重新复制源码、重新 `make clean && make build`，再刷新波形。

## 10. 常见问题

| 现象 | 优先检查 |
|---|---|
| `verilator: command not found` | 安装 Verilator，确认 WSL 的 `PATH` |
| `g++: command not found` | 安装 `g++` |
| 找不到 `~/cdp-tests` | 是否克隆到了其他用户或其他目录 |
| 编译仍使用旧接口 | 是否重新复制 RTL，并执行了 `make clean` |
| 顶层或内部信号找不到 | 模块名、实例层次、`RUN_TRACE` 和 public 注释是否被修改 |
| 只有 `start` 的 Digit 地址失败 | 检查参考模型是 `0xFFFFF000` 还是 `0xFFFF2000` |
| Trace 全过但串口失败 | Trace 不测试 MMIO 外设，继续做下板软件测试 |
| Store Trace 重复 | 写使能是否保持多周期，是否在请求和响应阶段各提交了一次 |
| Load 偶发读到旧数据 | 检查 Cache ready、响应归属及流水线等待期间的地址稳定性 |

## 11. 建议记录格式

每次完整 Trace 后至少记录：

```text
日期：
RTL Git 提交：
cdp-tests 分支/提交：
Verilator 版本：
通过数：
失败数：
失败项目：
备注：
```

Trace 通过后，再按[四个 SoC 下板测试使用指南](../lab2-B/8-board-tests.md)验证
UART、格式化输入输出、排序、动态内存、计时器和 CoreMark。
