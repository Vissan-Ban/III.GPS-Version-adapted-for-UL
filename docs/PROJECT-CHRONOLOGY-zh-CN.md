# 项目时间线与研究里程碑

> 记录 GPS 与 UL 地图环境的兼容性研究、GPS 单边补丁、自动构建和游戏内验证反馈。区分源码分析、CI 构建与实际运行测试。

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
2. 第二轮：Windows runner 未将 msbuild 加入 PATH；加入 microsoft/setup-msbuild。
3. 后续：补丁成功应用、Win32 Release 编译成功、ASI artifact 上传成功。

## M6 — 固定上游源码与构建来源记录（2026-12-11）

- 上游 GPS 固定提交：`9a12001c107bfa9c969ad62d0257d3e734153596`。
- Windows 2022 / MSBuild / Win32 Release 自动构建。
- 构建产物附带 `build-info.txt`，记录兼容仓库提交、上游提交、目标平台和工具集。
- Run #15 成功： [Actions 48844374735](https://github.com/Vissan-Ban/III.GPS-Version-adapted-for-UL/actions/runs/48844374735)。

## M7 — 核心游戏内场景通过反馈（2026-12-13）

测试者反馈按顺序完成原定核心矩阵 T1–T3，三个场景均成功：

- **T1：** 不加载 OLA，GPS 使用原版路径对象。
- **T2：** 加载 OLA，但不启用 Paths，GPS 使用原版路径对象。
- **T3：** 加载 OLA 并启用 Paths，GPS 使用 OLA TheNewPaths。

这项记录是测试者明确反馈的结果。测试所用 GPS ASI SHA-256、gta3.exe SHA-256、OLA 精确版本/模块信息、路线地点和重复次数尚未补录，因此结论限定为“三个核心场景已报告通过”，不扩大为所有环境稳定或正式稳定版。

**T4 不属于 T1–T3 核心矩阵。** 它是额外设计的异常锚点故障注入测试：在可恢复的独立副本中人为制造锚点异常，预期 GPS 跳过本次路径搜索。该分支尚无独立游戏内验证结论。

## M8 — 最新文档版本的 CI 构建（2026-12-13）

- 兼容仓库提交：`42d829d0c31aaf01e4d150798ea6efc3d08ee196`。
- Run #17： [Actions 49118668725](https://github.com/Vissan-Ban/III.GPS-Version-adapted-for-UL/actions/runs/49118668725)。
- 补丁应用、Win32 Release 编译、构建来源信息写入和 Artifact 上传全部成功。
- Artifact：`III-GPS-OLA-compat-win32-release`，56,003 bytes。
- Artifact ZIP SHA-256：`6cb0c5de06a5df8ff358bab8e5651778a857de2a423772a84e7616d3bb887dae`。
- Artifact 预计于 2027-03-13 过期；它仍是临时 Actions 构建产物，不是正式 Release。

## M9 — 收尾事项

1. 如能取得本轮实际测试文件，补录测试 ASI 与游戏 exe 哈希、OLA 版本和配置。
2. 对同一构建继续进行更长时间、多路线和跨区域观察；这是增强验证，不改变 T1–T3 的编号。
3. 视需要在独立副本进行 T4 故障注入；不把它作为前三项核心场景的前置条件。
4. 更新 PR 说明和构建状态文字；确认 PR 文件与最新分支一致。
5. 用户确认后将 PR 从 Draft 改为 Ready；再经用户明确授权合并。
6. 合并后再决定是否制作正式 Release。
