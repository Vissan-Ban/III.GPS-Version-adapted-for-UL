# 构建与复现

## 自动构建环境
- Windows Server 2022 / Visual Studio MSBuild
- Win32 x86 / Release
- PlatformToolset v143
- WindowsTargetPlatformVersion 10.0

工作流：`.github/workflows/build-gta3-gps.yml`。流程为检出兼容仓库、检出固定上游源码、检查并应用补丁、编译项目、上传 ASI 和 build-info.txt。

## 固定上游
- [ThirteenAG/III.VC.GPS](https://github.com/ThirteenAG/III.VC.GPS)
- Commit: [9a12001c107bfa9c969ad62d0257d3e734153596](https://github.com/ThirteenAG/III.VC.GPS/commit/9a12001c107bfa9c969ad62d0257d3e734153596)

## 本地复现（PowerShell）
需要 Windows、Git、Visual Studio C++ 桌面开发组件及 MSBuild。

```powershell
git clone https://github.com/Vissan-Ban/III.GPS-Version-adapted-for-UL.git
cd III.GPS-Version-adapted-for-UL
git clone https://github.com/ThirteenAG/III.VC.GPS.git upstream-gps
git -C upstream-gps checkout 9a12001c107bfa9c969ad62d0257d3e734153596
git -C upstream-gps apply --check .\patches\0001-gta3-ola-pathfind-object.patch
git -C upstream-gps apply .\patches\0001-gta3-ola-pathfind-object.patch
msbuild .\upstream-gps\III.GPS\III.GPS.vcxproj /m /p:Configuration=Release /p:Platform=Win32 /p:PlatformToolset=v143 /p:WindowsTargetPlatformVersion=10.0
```

## 已知构建记录
- [Actions Run #48838491964](https://github.com/Vissan-Ban/III.GPS-Version-adapted-for-UL/actions/runs/48838491964)
- Compatibility commit: d0bdde6d8009c26741aa09ff33298ca7205285cb
- 产物：III.GPS.asi，PE32 / Intel i386
- ASI SHA-256：58ff9527c035d189bb29b90917696b43cd863ffc8402a1ca936023dc59e41bc7

原始 GPS 工程使用 v140，当前 CI 覆盖为 v143；应保留这一工具集差异记录。Actions artifact 有保存期限，不等于永久 Release。正式发布前必须完成游戏内测试。
