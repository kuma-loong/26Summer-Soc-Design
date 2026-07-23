# RV32IM CoreMark

本目录是适配 miniRV + EGO1 的裸机 CoreMark：

- `src/common/sc_print.c` 使用 SoC UART；
- `src/common/ram.lds` 使用 128 KiB 片上主存布局；
- `src/common/init_asm.S` 初始化栈并清零 `.bss`；
- `src/coremark/core_portme.c` 使用 50 MHz MMIO 计时器。

原生 Linux GNU RISC-V 工具链：

```sh
make coremark ARCH=im ABI=ilp32 ITERATIONS=700
```

在 WSL 中调用 Vitis 2023.2 Windows 工具链：

```sh
VITIS_HOME=/mnt/d/Tools/vivado/Xilinx/Vitis/2023.2
p="$VITIS_HOME/gnu/riscv/nt/riscv64-unknown-elf/bin/riscv64-unknown-elf"
make coremark ARCH=im ABI=ilp32 ITERATIONS=700 VITIS_WSL=1 \
  RISCV_GCC="$p-gcc.exe" \
  RISCV_OBJDUMP="$p-objdump.exe -D" \
  RISCV_OBJCOPY="$p-objcopy.exe -O verilog" \
  RISCV_READELF="$p-readelf.exe -s"
```

成功后生成 `main.coe` 与 `main.s`。这些是本地构建产物，不提交；如需运行，
将 `main.coe` 转换成工程的 `src/coe/program.mem`。

源码基于 EEMBC CoreMark 与 Syntacore SCR1 的移植模板。
