ADD_ASM_MACRO ?= -D__ASSEMBLY__=1

FLAGS = -O2 -funroll-loops -fpeel-loops -fgcse-sm -fgcse-las $(ADD_FLAGS)

CFLAGS_COMMON = -static -std=gnu99 -fno-common -fno-builtin-printf -DTCM=$(TCM)
CFLAGS_ARCH = -Wa,-march=rv32$(ARCH) -march=rv32$(ARCH) -mabi=$(ABI)

CFLAGS := $(FLAGS) $(EXT_CFLAGS) \
$(CFLAGS_COMMON) \
$(CFLAGS_ARCH) \
$(ADD_CFLAGS)

LDFLAGS   ?= -nostartfiles -nostdlib -Wl,--build-id=none -lc -lgcc \
	-march=rv32$(ARCH) -mabi=$(ABI)

ifeq (,$(findstring 0,$(TCM)))
ld_script := $(inc_dir)/ram.lds
asm_src   ?= init_asm.S
else
ld_script := $(inc_dir)/ram.lds
asm_src   ?= init_asm.S
endif

VPATH += $(src_dir) $(inc_dir) $(ADD_VPATH)
inc_dirs := $(src_dir) $(inc_dir) $(ADD_VPATH)

# Vitis supplies a Windows RISC-V toolchain.  When it is called from WSL, its
# wrapper needs Windows-form absolute paths and must not inherit WSL's PWD.
VITIS_WSL ?= 0
ifeq ($(VITIS_WSL),1)
tool_path = $(shell wslpath -w "$(abspath $(1))")
tool_incs = $(foreach dir,$(inc_dirs),-I"$(call tool_path,$(dir))")
RUN_TOOL = unset PWD;
else
tool_path = $(1)
tool_incs = $(foreach dir,$(inc_dirs),-I$(dir))
RUN_TOOL =
endif

c_objs   := $(addprefix $(bld_dir)/,$(patsubst %.c, %.o, $(c_src)))
asm_objs := $(addprefix $(bld_dir)/,$(patsubst %.S, %.o, $(asm_src)))

.PHONY: all
all: $(bld_dir)/coremark.dump $(bld_dir)/coremark.hex

$(bld_dir)/%.o: %.S
	$(RUN_TOOL) $(RISCV_GCC) $(CFLAGS) $(ADD_ASM_MACRO) -c $(tool_incs) \
		"$(call tool_path,$<)" -o "$(call tool_path,$@)"

$(bld_dir)/%.o: %.c
	$(RUN_TOOL) $(RISCV_GCC) $(CFLAGS) -c $(tool_incs) \
		"$(call tool_path,$<)" -o "$(call tool_path,$@)"

$(bld_dir)/coremark.elf: $(ld_script) $(c_objs) $(asm_objs)
	$(RUN_TOOL) $(RISCV_GCC) -o "$(call tool_path,$@)" \
		-T "$(call tool_path,$(ld_script))" \
		$(foreach obj,$(c_objs) $(asm_objs),"$(call tool_path,$(obj))") $(LDFLAGS)

$(bld_dir)/coremark.bin: $(bld_dir)/coremark.elf
	$(RUN_TOOL) $(RISCV_OBJCOPY) -O binary \
		"$(call tool_path,$<)" "$(call tool_path,$@)"

$(bld_dir)/coremark.hex: $(bld_dir)/coremark.bin
	od -t x4 -An -w4 -v $^ > $@

$(bld_dir)/coremark.dump: $(bld_dir)/coremark.elf
	$(RUN_TOOL) $(RISCV_OBJDUMP) "$(call tool_path,$<)" > $@
