# 项目时间线与研究里程碑

> 从最初发现 GPS 与 UL 地图环境共存问题，到形成 GPS 单边兼容补丁和首个自动构建产物。未验证的运行时结论均明确标注为待测。

## M0 — 问题提出与范围收敛

最初的问题来自 GTA III 安装 UL 地图环境后 GPS 插件寻路异常，表现为寻路失败或崩溃。排查过程中逐步将范围收敛到 GPS 调用路径搜索时传入的路径对象，是否仍是游戏原版对象，以及 OLA 是否已经接管路径对象与函数入口。

确定的边界：

- 目标插件：III.GPS.asi。
- 冲突来源：UL 环境使用的 Open Limit Adjuster（OLA）Paths 扩展。
- III.Upstate.asi 是 UL 地图依赖，不是本轮修改对象。
- 只修改 GPS，不修改、不重编译 OLA。
- 尽可能保留 GPS 原有功能，不重写寻路系统。

## M1 — 定位 OLA Paths 对象替换机制

检查 OLA 的 upstate 分支源码，找到 CPathFindRe TheNewPaths 全局对象、PathsIII::ChangeLimit 对两处游戏内指针立即数的写入，以及对 0x42B040 的 DoPathSearch Hook。

形成核心机制判断：OLA Paths 激活后，GPS 仍传原版对象 0x008F6754，可能使 OLA 扩展函数收到布局不匹配的 this 指针。

## M2 — 使用目标 gta3.exe 核对地址

核对用户提供的 GTA III 可执行文件：

- PE32 / x86，ImageBase 0x00400000；
- 0x41C105 与 0x41C175 原始值均为 0x008F6754；
- 0x42B040 是原版路径搜索函数入口。

这一步把问题从一般性怀疑收敛为可由 OLA 源码与目标二进制交叉核验的地址级机制。

## M3 — 选择 GPS 单边兼容方案

补丁在原有寻路调用前识别活动路径对象：

- 原版环境走原版对象；
- OLA Paths 接管时，经过 PE32 与可写节区检查后使用 OLA 对象；
- 锚点状态不完整或无法验证时，跳过路线搜索与路线绘制，保留 GPS 其余处理。

## M4 — 建立 GitHub 研究仓库

建立公开仓库 [Vissan-Ban/III.GPS-Version-adapted-for-UL](https://github.com/Vissan-Ban/III.GPS-Version-adapted-for-UL)，并使用 dev/ola-pathfind-compat 作为当前开发分支。采用补丁与上游源码分离的方式，保留研究过程与提交记录。

## M5 — 建立自动构建并修复 CI 问题

Windows x86 Release 自动构建经历两次失败后成功：

1. 第一轮：补丁 diff hunk 元数据不正确，导致无法应用；随后修正 hunk。
2. 第二轮：Windows runner 未将 msbuild 加入 PATH；加入 microsoft/setup-msbuild@v2。
3. 第三轮：补丁成功应用、Win32 Release 编译成功、ASI artifact 上传成功。

## M6 — 首个可测试构建（2026-12-11）

- Actions Run：[48838491964](https://github.com/Vissan-Ban/III.GPS-Version-adapted-for-UL/actions/runs/48838491964)
- 兼容仓库提交：d0bdde6d8009c26741aa09ff33298ca7205285cb
- Artifact：III-GPS-OLA-compat-win32-release
- 产物：III.GPS.asi，101,888 bytes，PE32 / Intel i386
- ASI SHA-256：58ff9527c035d189bb29b90917696b43cd863ffc8402a1ca936023dc59e41bc7

**里程碑定义：首个构建产物已生成，不代表运行时兼容已通过。**

## M7 — 下一阶段：游戏内验证

按 [测试计划](TEST-PLAN-zh-CN.md) 完成原版、OLA 未启用 Paths、OLA 启用 Paths、锚点异常四类场景。记录游戏 exe、OLA 版本与文件名、配置、GPS ASI 哈希、路线位置、重复次数和崩溃信息。只有运行测试支持结论后，才考虑稳定版标记与正式 Release。
