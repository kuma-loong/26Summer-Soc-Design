# 四个 SoC 下板测试使用指南

本文适用于 `projects/lab1-miniRV-ego1` 的 EGO1 工程，覆盖以下四个程序：

| 测试 | 目录 | 主要覆盖内容 |
|---|---|---|
| UART | `0_uart_test` | 串口收发、拨码、LED、数码管 |
| FormatIO | `1_formatIO_test` | 格式化输出、行输入、整数/字符/字符串解析 |
| Sort | `2_sort_test` | 快速排序、计时器、`malloc`、`memset`、`free` |
| CoreMark | `4_coremark` | CPU、流水线、Cache、AXI、主存、计时器综合负载 |

四个程序共用同一个 `src/coe/program.mem`，一次 bitstream 只能包含其中一个程序。
切换程序后必须重新综合、实现并生成 bitstream。

## 1. 测试前准备

### 1.1 硬件与串口

1. 使用 EGO1 的下载/串口 USB 接口连接电脑。
2. 在 Windows 设备管理器确认新出现的 COM 端口。
3. 串口终端使用：

```text
波特率：115200
数据位：8
校验位：None
停止位：1
流控：None
```

推荐使用 MobaXterm。VOFA+ 更适合数值流显示，不适合需要交互输入的字符终端。
同一时刻只能让一个软件打开该 COM 端口。

工程中的 UART FPGA 管脚为：

| 信号 | FPGA 管脚 |
|---|---|
| `rx` | N5 |
| `tx` | T4 |

最低位 LED 为 `led[0]`，FPGA 管脚 K3。FormatIO 使用它指示输入整数是否为负数。

### 1.2 已有 COE 与重新编译

如果没有修改 C 源码，可以直接使用各目录已有的 `main.coe`，无需重新编译。

修改 C 源码后，应在 WSL/Linux 中使用支持 RV32IM/ILP32 和裸机 C 库的 GNU
RISC-V 工具链重新编译。普通测试在相应目录运行：

```bash
RISCV_PREFIX=riscv64-unknown-elf sh compile.sh
```

FormatIO 和 Sort 使用标准库头文件/函数，工具链必须提供 newlib 或 picolibc。
遇到 `stdlib.h: No such file`、`cannot find -lc` 时应补齐裸机 C 库，不能简单删除
库依赖来掩盖链接错误。

CoreMark 在其目录运行：

```bash
make coremark ARCH=im ABI=ilp32 ITERATIONS=700
```

更多编译说明见工程的 `software/README.md` 和 `4_coremark/README.md`。

## 2. 把目标程序写入工程

在 Windows PowerShell 中进入仓库根目录：

```powershell
cd C:\Users\DELL\Desktop\26Summer-Soc-Design
```

四个程序分别使用下面的命令。一次只执行目标测试对应的一条。

### UART

```powershell
.\scripts\coe-to-mem.ps1 -InputCoe ".\projects\lab1-miniRV-ego1\software\c_test\0_uart_test\main.coe" -OutputMem ".\projects\lab1-miniRV-ego1\src\coe\program.mem"
```

### FormatIO

```powershell
.\scripts\coe-to-mem.ps1 -InputCoe ".\projects\lab1-miniRV-ego1\software\c_test\1_formatIO_test\main.coe" -OutputMem ".\projects\lab1-miniRV-ego1\src\coe\program.mem"
```

### Sort

```powershell
.\scripts\coe-to-mem.ps1 -InputCoe ".\projects\lab1-miniRV-ego1\software\c_test\2_sort_test\main.coe" -OutputMem ".\projects\lab1-miniRV-ego1\src\coe\program.mem"
```

### CoreMark

```powershell
.\scripts\coe-to-mem.ps1 -InputCoe ".\projects\lab1-miniRV-ego1\software\c_test\4_coremark\main.coe" -OutputMem ".\projects\lab1-miniRV-ego1\src\coe\program.mem"
```

转换成功会输出：

```text
Wrote <字数> words to ...\program.mem
```

检查 `program.mem` 确实在当前时间更新：

```powershell
Get-Item ".\projects\lab1-miniRV-ego1\src\coe\program.mem" |
    Select-Object FullName,Length,LastWriteTime
```

## 3. 强制生成包含新程序的 bitstream

`program.mem` 是 XPM BRAM 的综合输入。只按 S6、只重新打开 Hardware Manager
或直接点击旧的 Program Device，都不会把新程序装进旧 bitstream。

在 Vivado Tcl Console 中逐行运行：

```tcl
reset_run synth_1
launch_runs synth_1 -jobs 10
wait_on_run synth_1
reset_run impl_1
launch_runs impl_1 -to_step write_bitstream -jobs 10
wait_on_run impl_1
```

确认实现状态：

```tcl
get_property STATUS [get_runs synth_1]
get_property STATUS [get_runs impl_1]
```

然后在 PowerShell 检查 bit 文件时间：

```powershell
Get-Item ".\projects\lab1-miniRV-ego1\miniRV.runs\impl_1\miniRV_SoC.bit" |
    Select-Object FullName,Length,LastWriteTime
```

烧录时明确选择：

```text
C:\Users\DELL\Desktop\26Summer-Soc-Design\projects\lab1-miniRV-ego1\miniRV.runs\impl_1\miniRV_SoC.bit
```

建议先打开串口终端，再执行 Program Device，以免错过程序启动输出。重新配置
FPGA 会重新初始化 BRAM；S6 只复位逻辑，不保证恢复程序运行过程中修改过的全部
主存数据。需要干净初始状态时，应重新 Program Device。

## 4. 测试 0：UART

### 4.1 开始前

至少将一个拨码开关拨到 1。程序每收到一个字符后都会检查拨码值；如果全部拨码
为 0，会立即结束。

烧录正确程序后应看到：

```text
miniRV-EGO1 Test #0 - UART simple test:
<Phase 0> - Output test:
Hello World!

<Phase 1> - Input test:
Enter a char:
```

### 4.2 输入与预期

输入字符：

```text
A
```

预期串口显示：

```text
Input received: A
```

字符 `A` 的 ASCII 码是 `0x41`，因此：

- 数码管显示十六进制 `41`；
- LED 显示 `0x0041` 对应的二进制位。

可继续测试 `0`、`z` 等字符。结束时把全部拨码拨到 0，再发送任意一个字符，
预期显示：

```text
Test ended.
```

### 4.3 通过标准

- 固定字符串完整且无乱码；
- 每次发送一个字符只回显一次，字符不丢失；
- 数码管和 LED 与该字符的 ASCII 码一致；
- 全部拨码为 0 后能正常结束。

## 5. 测试 1：FormatIO

### 5.1 固定输出阶段

启动后应看到：

```text
miniRV-EGO1 Test #1 - Formatted input/output test:
<Phase 0> - Formatted output test:
123
0x456
c
Hello World!
98.765400
```

缺字、乱码或浮点格式错误均应记录。

### 5.2 交互输入阶段

看到提示后输入一整行：

```text
123 x hello
```

预期：

```text
Input received: int=123, char='x', string="hello"
```

数码管按十六进制显示原始数值，所以十进制 123 显示为：

```text
7b
```

123 为正数，`led[0]` 熄灭。

建议继续测试：

| 输入 | 串口解析结果 | 数码管 | `led[0]` |
|---|---|---|---|
| `42 a test` | `42, 'a', "test"` | `2a` | 熄灭 |
| `255 z soc` | `255, 'z', "soc"` | `ff` | 熄灭 |
| `-45 q demo` | `-45, 'q', "demo"` | `2d` | 点亮 |
| `0 b zero` | `0, 'b', "zero"` | `0` | 熄灭 |

结束时输入：

```text
0 x end
```

预期打印：

```text
Input received: int=0, char='x', string="end"
Test ended.
```

程序在识别到 `end` 后直接退出，因此结束行不会再刷新 LED 和数码管。

## 6. 测试 2：Sort

### 6.1 固定长度排序

启动后应看到：

```text
miniRV-EGO1 Test #2 - Sorting test:
<Phase 0> - Fixed size sorting test:
Enter 8 integers:
```

一次输入：

```text
8 3 7 1 6 2 5 4
```

预期：

```text
Sorted array:
1 2 3 4 5 6 7 8
Time consumed: ... ms
```

排序结果必须完全正确；耗时数值可以因实现版本不同而变化。

### 6.2 动态内存排序

随后出现：

```text
<Phase 1> - Malloc test:
Enter the size of the array:
```

推荐先输入：

```text
16
```

程序会输出 `array generated:`、16 个伪随机数、`Sorted array:` 以及排序后的
数字。人工检查时至少确认：

- 数字个数为 16；
- 排序后为非递减顺序；
- 没有 `malloc failed`；
- 最后出现 `malloc released.`。

EGO1 只有 128 KiB 片上主存，不应输入非常大的数组长度。基础验收使用 16 或 32
即可。

Sort 不使用 LED 或数码管，主要观察串口结果。

## 7. 测试 4：CoreMark

CoreMark 不需要输入。烧录后会自动运行，当前 700 次迭代通常需要二十秒左右。
不要因为数秒内没有新输出就复位开发板。

当前已验证程序的关键结果为：

```text
seedcrc          : 0xe9f5
[0]crclist       : 0xe714
[0]crcmatrix     : 0x1fd7
[0]crcstate      : 0x8e3a
[0]crcfinal      : 0x65c5
Correct operation validated. See README.md for run and reporting rules.
...
FINISH
```

一次实测参考性能为：

```text
Iterations       : 700
Total time (secs): 22
CoreMark 1.0     : 30.8864
CoreMark/MHz     : 0.6177
```

具体性能数值可能随 CPU、Cache 和编译选项变化，不要求逐字相同。通过标准是：

1. `crclist`、`crcmatrix`、`crcstate` 正确；
2. 出现 `Correct operation validated.`；
3. 不出现 `ERROR!` 或 `Errors detected`；
4. 最后出现 `FINISH`；
5. 正式报告运行时间应不少于 10 秒。

仅出现 `FINISH` 不能证明通过。如果前面出现 `Errors detected`，仍应判为失败。

## 8. 如何确认烧录的是正确程序

四个程序的首行分别为：

| 测试 | 正确首行 |
|---|---|
| UART | `miniRV-EGO1 Test #0 - UART simple test:` |
| FormatIO | `miniRV-EGO1 Test #1 - Formatted input/output test:` |
| Sort | `miniRV-EGO1 Test #2 - Sorting test:` |
| CoreMark | `CoreMark 1.0` |

如果首行仍属于上一个程序，按顺序检查：

1. `program.mem` 的 `LastWriteTime`；
2. 是否 Reset 并重新运行了 `synth_1`；
3. `miniRV_SoC.bit` 的 `LastWriteTime`；
4. Program Device 是否明确选择了当前工程的 bit 文件；
5. 是否只是按了 S6，而没有重新配置 FPGA。

## 9. 建议的验收记录

每个程序至少保存以下信息：

```text
测试日期：
RTL Git 提交：
main.coe 来源/生成时间：
program.mem 生成时间：
bitstream 生成时间：
串口号与参数：
输入：
完整关键输出：
LED/数码管现象：
结果：PASS / FAIL
```

若测试失败，应同时保留串口原始输出，不要只记录“没有反应”。CPU 指令层问题先
运行[Trace 测试](../trace/usage-rules.md)，外设问题再结合 MMIO 仿真和下板现象
定位。
