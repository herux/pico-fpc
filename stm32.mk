# STM32F429 targets, included by the main Makefile
#
#   make stm32_blink                 build one example
#   make stm32_all                   build every STM32 example
#   make stm32_upload_blink          build, then copy it to the Nucleo drive
#   make stm32_check                 check the register maps against ST's header
#
# FPC only compiles here (-Cn); arm-none-eabi-ld links with our own script.
# An undefined symbol therefore stops the build.

# armv6m code also runs on the Cortex-M4 and works with the RTL already used
# for the RP2040. After building an armv7em RTL, use:
#   make stm32_all STM32_CPU=armv7em STM32_RTL=/path/to/armv7em/units
STM32_CPU ?= armv6m
STM32_RTL ?= $(FPC_RTL)

STM32_LD ?= $(patsubst %objcopy,%ld,$(OBJCOPY))
STM32_SIZE ?= $(patsubst %objcopy,%size,$(OBJCOPY))
STM32_MOUNT ?= /Volumes/NODE_F429ZI
STM32_DIR = src/stm32f4
STM32_BUILD = $(BUILD_DIR)/stm32f429
STM32_LDSCRIPT = linker/stm32f429zi.ld
STM32_EXAMPLES = blink uart_echo spi_test can_test watchdog_test

STM32_FLAGS = -Tembedded -Cp$(STM32_CPU) -O2 -CX -Cn -dSTM32F429 \
              -Fu$(STM32_RTL) -Fu$(STM32_DIR)

.PHONY: stm32_all stm32_clean stm32_check \
        $(addprefix stm32_,$(STM32_EXAMPLES)) \
        $(addprefix stm32_upload_,$(STM32_EXAMPLES))

stm32_all: $(addprefix stm32_,$(STM32_EXAMPLES))

# Each example has its own directory, so objects never mix with the RP2040
# build or with another example.
$(addprefix stm32_,$(STM32_EXAMPLES)): stm32_%:
	@mkdir -p $(STM32_BUILD)/$*
	@rm -f $(STM32_BUILD)/$*/*.o $(STM32_BUILD)/$*/*.ppu
	$(FPC) $(STM32_FLAGS) -FE$(STM32_BUILD)/$* -FU$(STM32_BUILD)/$* examples/stm32/$*.pas
	$(AS) -mcpu=cortex-m4 -mthumb -o $(STM32_BUILD)/$*/startup_stm32f429.o $(STM32_DIR)/startup_stm32f429.S
	$(OBJCOPY) --weaken-symbol='SYSTEM_$$$$_SYSTEM_EXIT' $(STM32_RTL)/system.o $(STM32_BUILD)/$*/rtl_system.o
	$(STM32_LD) -T $(STM32_LDSCRIPT) --gc-sections -Map=$(STM32_BUILD)/$*/$*.map \
		-o $(STM32_BUILD)/$*/$*.elf \
		$(STM32_BUILD)/$*/*.o $(STM32_RTL)/objpas.o
	$(OBJCOPY) -O binary $(STM32_BUILD)/$*/$*.elf $(STM32_BUILD)/$*/$*.bin
	$(STM32_SIZE) $(STM32_BUILD)/$*/$*.elf

$(addprefix stm32_upload_,$(STM32_EXAMPLES)): stm32_upload_%: stm32_%
	@if [ -d "$(STM32_MOUNT)" ]; then \
		cp "$(STM32_BUILD)/$*/$*.bin" "$(STM32_MOUNT)/" && echo "Uploaded $*.bin"; \
	else \
		echo "Error: $(STM32_MOUNT) not found. Connect the Nucleo, or set STM32_MOUNT."; \
		exit 1; \
	fi

# CMSIS_F4 = a clone of https://github.com/STMicroelectronics/cmsis_device_f4
stm32_check:
	python3 tests/check_registers.py $(CMSIS_F4)

stm32_clean:
	rm -rf $(STM32_BUILD)
