#!/bin/bash
#设置环境

# 交叉编译器路径
export PATH="$(pwd)/../Compiler/Google/clang-r547379/bin:$PATH"
export CC=clang
export LD=ld.lld
export LLVM=1
export LLVM_IAS=1
export CLANG_TRIPLE=aarch64-linux-gnu-
export CROSS_COMPILE=aarch64-linux-gnu-
export CROSS_COMPILE_ARM32=arm-linux-gnueabi-
export CONFIG_BUILD_ARM64_DT_OVERLAY=y

export ARCH=arm64
export SUBARCH=arm64
# export DTC_EXT=dtc

if [ ! -d "out" ]; then
	mkdir out
fi

start_time=$(date +%Y.%m.%d-%I_%M)

start_time_sum=$(date +%s)


# define the device
read -p "Please enter the version keyword (A/a is URSA version.B/b is DIPPER version.C/c is equuleus version): " version

if [ "$version" == "" ]; then
    echo "No version specified. Exiting."
    exit 1
fi
case $version in
    [Aa]*)
		make ARCH=arm64 O=out CC=clang LD=ld.lld LLVM=1 LLVM_IAS=1 vendor/xiaomi/mi845_defconfig vendor/xiaomi/extra.config vendor/xiaomi/ursa.config
		device_name=ursa
		;;
	[Bb]*)
        make ARCH=arm64 O=out CC=clang LD=ld.lld LLVM=1 LLVM_IAS=1 vendor/xiaomi/mi845_defconfig vendor/xiaomi/extra.config vendor/xiaomi/dipper.config
		device_name=dipper
    	;;
	[Cc]*)
		make ARCH=arm64 O=out CC=clang LD=ld.lld LLVM=1 LLVM_IAS=1 vendor/xiaomi/mi845_defconfig vendor/xiaomi/extra.config vendor/xiaomi/equuleus.config
		device_name=equuleus
		;;
	*)
        echo "Invalid option. Exiting."
        exit 1
        ;;
esac
# define end

# 定义编译线程数
make ARCH=arm64 O=out CC=clang LD=ld.lld LLVM=1 LLVM_IAS=1 -j$(nproc --all) 2>&1 | tee kernel_log-${start_time}.log

end_time_sum=$(date +%s)

end_time=$(date +%Y.%m.%d-%I_%M)

# 计算运行时间（秒）
duration=$((end_time_sum - start_time_sum))

# 将秒数转化为 "小时:分钟:秒" 形式输出
hours=$((duration / 3600))
minutes=$(((duration % 3600) / 60))
seconds=$((duration % 60))

# 打印运行时间
echo "脚本运行时间为：${hours}小时 ${minutes}分钟 ${seconds}秒"

if [ -f out/arch/arm64/boot/Image.gz-dtb ]; then
	echo "***Packing kernel...***"
	cp out/arch/arm64/boot/Image.gz tools/AnyKernel3/Image.gz
	cp out/arch/arm64/boot/Image.gz-dtb tools/AnyKernel3/Image.gz-dtb
	cp -vf tools/AnyKernel3_sh/anykernel.sh tools/AnyKernel3/
	cd tools/AnyKernel3
	zip -r9 Mi8_${device_name}_LOS22_Kernel-${end_time}.zip * >/dev/null
	cd ../..
	mv tools/AnyKernel3/Mi8_${device_name}_LOS22_Kernel-${end_time}.zip Mi8_${device_name}_LOS22_Kernel-${end_time}.zip
	rm -rf tools/AnyKernel3/Image.gz
	rm -rf tools/AnyKernel3/Image.gz-dtb
	echo " "
	echo "***Sucessfully built kernel...***"
	echo " "
	exit 0
else
	echo " "
	echo "***Failed!***"
	exit 0
fi