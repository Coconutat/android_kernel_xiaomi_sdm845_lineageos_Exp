# Xiaomi SDM845 LineageOS 22.2 Kernel
***
### Looking for a new kernel that’s built in a more timely manner? Take a look at this.
If you are interested in more timely nightly builds, you might want to check out this project:[sdm845-origin-builder](https://github.com/1992Ade/sdm845-origin-builder) by 1992Ade.  
A few days ago, I saw a post on the XDA forums. [Xiaomi SDM845 Kernels with OriginSU](https://xdaforums.com/t/originsu-susfs-kernel-for-lineageos-e-os-automated-weekly-builds.4808692/)  
1992Ade has created a GitHub Action workflow that automatically builds kernels. I think it’s a great project—if you can’t wait for a new kernel, give this a try.  
I will personally continue to maintain the BakaSU kernel in this repository.
***
### Build Kernel Tips
Need clang-r547379:[download](https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86/+archive/refs/heads/android16-release/clang-r547379.tar.gz)  
***

### Kernel Features:
1. Support KernelSU(BakaSU) + SUSFS v2.4.0
2. Backport Xbox and Playstation Input
3. Droidspaces-OSS support (full Linux containers via LXC)
4. Cortex-A55 tuned build, zram lz4 default, swappiness up to 200 (All patch by 1992Ade)
5. Add nomount and Baseband-guard
6. More ...

### Devices Support
1. ursa version for Xiaomi MI 8 EE (This model is sold exclusively in mainland China.)  
2. dipper version for Xiaomi MI 8 Standard Version  
3. equuleus version for Xiaomi MI 8 Pro Version  

### About ZRAM
If you need use ZRAM, you should install some SWAP/ZRAM modules.  
Such as:
- [ZRAM-Module](https://github.com/FurLC/ZRAM-Module)
- [SwapBoost-Pro](https://github.com/yadavnikhil03/SwapBoost-Pro)
- [ZRAM-SWAP-Optimizer](https://github.com/zwajton/ZRAM-SWAP-Optimizer)  
**These are just examples; you can search for the modules that are truly suitable for your needs.**

## Credits and Acknowledgments
- LineageOS — For the original Xiaomi SDM845 kernel source and device support.  
- osm0sis — For AnyKernel3.  
- tiann/KernelSU — KSU main repo.  
- BakaSU — A KSU fork of support old devices.  
- JackA1ltman — Thanks to him, porting non-GKI kernels has become easier.  
- ravindu644 — For Droidspaces.  
- 1992Ade — An excellent maintainer of the Xiaomi SDM845 kernel.  
