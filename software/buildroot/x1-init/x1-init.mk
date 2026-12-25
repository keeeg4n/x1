X1_INIT_VERSION = 1
X1_INIT_SITE = $(BR2_EXTERNAL_X1_PATH)/x1-init/src
X1_INIT_SITE_METHOD = local
# Direct Linux system calls with no target C library or startup objects.
X1_INIT_ADD_TOOLCHAIN_DEPENDENCY = NO
define X1_INIT_BUILD_CMDS
	riscv64-unknown-elf-gcc -march=rv64imac -mabi=lp64 -nostdlib -static \
		-ffreestanding -Os -mno-relax -Wl,-z,max-page-size=4096 -o $(@D)/init $(@D)/init.c
endef
define X1_INIT_INSTALL_TARGET_CMDS
	$(INSTALL) -m 755 $(@D)/init $(TARGET_DIR)/init
	echo 'x1 Buildroot' > $(TARGET_DIR)/etc/issue
endef
$(eval $(generic-package))
