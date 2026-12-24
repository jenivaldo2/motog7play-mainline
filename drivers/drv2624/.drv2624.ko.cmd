savedcmd_drv2624.ko := ld.lld -r -EL  -maarch64elf -z norelro -z noexecstack --build-id=sha1  -T /home/niv/linux/scripts/module.lds -o drv2624.ko drv2624.o drv2624.mod.o .module-common.o
