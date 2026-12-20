# PixelOS 17.2 (Android 17 QPR2) for the Xiaomi Mi A2 (jasmine_sprout)

Local manifest for building PixelOS `seventeen-qpr2` for the Mi A2.

**First install may need a one-time repartition** (erases all data): see [repartition/](repartition/).
No warranty: you flash at your own risk; the authors are not responsible for bricked devices or lost data.

## Build

```
repo init -u https://github.com/PixelOS-AOSP/android_manifest -b seventeen-qpr2 --git-lfs
mkdir -p .repo/local_manifests
curl -o .repo/local_manifests/jasmine_sprout.xml https://raw.githubusercontent.com/jasmine-pixelos/local_manifests/seventeen-qpr2/jasmine_sprout.xml
repo sync -c -j8 --force-sync --no-tags
. build/envsetup.sh
breakfast jasmine_sprout user
m pixelos
```

## Credits

These repos are forks; every upstream commit keeps its original author. The device changes sit on top.

| Repo | Forked from | What came from there |
|---|---|---|
| device/xiaomi/jasmine_sprout | [lineageos-sdm660](https://github.com/lineageos-sdm660/android_device_xiaomi_jasmine_sprout) | Device tree |
| device/xiaomi/wayne-common | [lineageos-sdm660](https://github.com/lineageos-sdm660/android_device_xiaomi_wayne-common) | Shared Mi A2 / Mi 6X tree |
| device/xiaomi/sdm660-common | [lineageos-sdm660](https://github.com/lineageos-sdm660/android_device_xiaomi_sdm660-common) | SDM660 platform tree |
| vendor/xiaomi/* | [lineageos-sdm660](https://github.com/lineageos-sdm660) | Proprietary blobs (Xiaomi) |
| Camera setup (wayne-common) | [LineageOS-wayne](https://github.com/LineageOS-wayne) | Source-built QCamera2 HAL setup, CAF mm-camera blob set (LA.UM.9.11) and jasmine camera configs |
| kernel/xiaomi/sdm660 | [iamimmanuelraj](https://github.com/iamimmanuelraj/android_kernel_xiaomi_sdm660) | 4.19 kernel |
| hardware/qcom-caf/sdm660/camera | [iamimmanuelraj](https://github.com/iamimmanuelraj/android_hardware_qcom-caf_sdm660_camera) | CAF QCamera2 HAL |
| hardware/xiaomi | [LineageOS](https://github.com/LineageOS/android_hardware_xiaomi) | Xiaomi HALs |
| vendor/qcom/opensource/vibrator | [PixelOS-External](https://github.com/PixelOS-External/android_vendor_qcom_opensource_vibrator) | QTI vibrator HAL |
| frameworks/base, native, av | [PixelOS-AOSP](https://github.com/PixelOS-AOSP) | PixelOS frameworks |
| packages/apps/Settings, modules/Bluetooth, modules/Connectivity | [PixelOS-AOSP](https://github.com/PixelOS-AOSP) | PixelOS apps and modules |
| Everything else | [PixelOS](https://github.com/PixelOS-AOSP), [LineageOS](https://github.com/LineageOS), [AOSP](https://source.android.com) | The ROM itself |

Thanks to the LineageOS, PixelOS, lineageos-sdm660 and LineageOS-wayne maintainers, and to Immanuel Raj for the kernel and camera work this builds on.
