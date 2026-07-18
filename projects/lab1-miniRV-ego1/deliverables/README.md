# LAB1 交付物说明

本目录保存实验一中不属于Vivado生成物的设计交付文件。

- `datapath-control-miniRV-complete.xlsx`：基于课程模板补全的44条miniRV指令分组、完整数据通路表和控制信号表。
- `datapath-control-miniRV-group-A-submission.xlsx`：严格按课程模板样式拆分的A组18条指令提交版，仅保留数据通路表和控制信号取值表。
- `datapath-control-miniRV-group-B-submission.xlsx`：与A组提交版格式一致的B组18条指令提交版，包含乘除法及 `is_mul`、`is_div` 控制信号。
- 实现、验证环境、测试结果和未完成项见 `docs/lab1/14-implementation-record.md`。
- 单周期CPU RTL位于 `src/rtl/`，乘除法专项testbench位于 `src/sim/mul_div_tb.v`。
- 现有乘除法演示程序为 `src/coe/mul_div_test.asm` 和 `src/coe/mul_div_test.coe`。

乘除法专项XSim命令：

```powershell
.\scripts\vivado.ps1 simulate -SimulationTop 'mul_div_tb' -RunTime '10 us'
```

最终Basic Trace回归为44/44通过；显式修正课程golden model的数码管地址回归后，包含 `start` 的完整回归为45/45通过。Vivado可完成行为仿真、综合、实现和bitstream生成，但模板顶层会裁剪未连接到可观察输出的CPU与存储器，因此当前bitstream不作为真实下板功能或时序通过证据；详细限制已记录在上述实现记录中。

没有提交Vivado生成目录、DCP、网表、bitstream或仿真波形。官方实验报告模板和学生身份信息不在仓库中，因此未生成或伪造最终PDF。
