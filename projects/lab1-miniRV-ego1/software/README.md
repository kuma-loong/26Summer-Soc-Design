# Lab 2 软件测试说明

`c_test/0_uart_test`、`1_formatIO_test`、`2_sort_test` 已完成课程包中的全部 TODO；
`4_coremark` 保留课程提供的 50 MHz UART/计时器移植。程序默认链接在 EGO1 的
128 KiB 主存内，栈顶为 `0x0002_0000`。

在带 GNU RISC-V 工具链的 Linux/WSL 环境中，可直接进入测试目录执行：

```sh
sh compile.sh
```

脚本默认使用 `riscv32-unknown-elf`，也可以指定工具前缀和 Windows 可执行文件后缀：

```sh
RISCV_PREFIX=/path/to/riscv64-unknown-elf \
RISCV_EXE_SUFFIX=.exe \
sh compile.sh
```

CoreMark 使用原生 Linux 工具链时执行：

```sh
cd c_test/4_coremark
make coremark ARCH=im ABI=ilp32
```

若在 WSL 中调用 Vitis 2023.2 的 Windows 工具链，需要启用路径转换：

```sh
VITIS_HOME=/mnt/d/Tools/vivado/Xilinx/Vitis/2023.2
p="$VITIS_HOME/gnu/riscv/nt/riscv64-unknown-elf/bin/riscv64-unknown-elf"
make coremark ARCH=im ABI=ilp32 VITIS_WSL=1 \
  RISCV_GCC="$p-gcc.exe" \
  RISCV_OBJDUMP="$p-objdump.exe -D" \
  RISCV_OBJCOPY="$p-objcopy.exe -O verilog" \
  RISCV_READELF="$p-readelf.exe -s"
```

生成的 `main.coe` 可转换为当前 XPM 主存使用的文件：

```powershell
.\scripts\coe-to-mem.ps1 `
  -InputCoe .\projects\lab1-miniRV-ego1\software\c_test\0_uart_test\main.coe `
  -OutputMem .\projects\lab1-miniRV-ego1\src\coe\program.mem
```

随后重新运行行为仿真或生成 bitstream。测试 0 中的标识字符串使用
`miniRV-EGO1`；正式提交前可替换为实际学号。

LLAMA2 仅提供 `compile_use_ddr.sh`，课程指南也明确要求迁移到带 DDR 的 Minisys。
EGO1 的片上存储不足，因此本工程选择指南允许的 CoreMark 路线。
