savedcmd_drv2624.mod := printf '%s\n'   drv2624.o | awk '!x[$$0]++ { print("./"$$0) }' > drv2624.mod
