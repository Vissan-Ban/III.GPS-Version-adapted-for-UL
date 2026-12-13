# GTA III GPS — Open Limit Adjuster compatibility

[![Build GTA III GPS](https://github.com/Vissan-Ban/III.GPS-Version-adapted-for-UL/actions/workflows/build-gta3-gps.yml/badge.svg?branch=dev%2Fola-pathfind-compat)](https://github.com/Vissan-Ban/III.GPS-Version-adapted-for-UL/actions/workflows/build-gta3-gps.yml)
![Platform](https://img.shields.io/badge/platform-Win32%20%7C%20x86-blue)
![Game](https://img.shields.io/badge/game-GTA%20III%201.0-orange)
![Language](https://img.shields.io/badge/language-C%2B%2B-00599C?logo=cplusplus&logoColor=white)
![Status](https://img.shields.io/badge/status-T1--T3%20reported%20pass-yellow)

**中文 | English**

本项目为 GTA III 1.0 的 III.GPS.asi 制作 GPS 侧兼容补丁，处理它与 GTA3 UL 地图环境所使用的 **Open Limit Adjuster（OLA）Paths 扩展**之间的路径对象冲突。

> **当前状态：静态机制分析、Win32 Release 自动构建已完成；T1–T3 三个核心游戏内场景已收到依次测试成功的反馈。**
>
> 测试所用 ASI 哈希和完整环境记录尚未补齐；异常锚点故障注入也未验证。因此目前是“核心场景报告通过”，不是无条件稳定版声明。

## 项目范围

- 目标：GTA III **1.0**、32 位、III.GPS.asi。
- 只修改 GPS 插件；不修改、不重编译 OLA。
- 尽可能保留原 GPS 的寻路参数、节点缓冲、路线绘制、雷达绘制和热键行为。
- 当路径对象状态不完整或无法验证时，跳过本次路径搜索，而不是把不确定的指针传给 OLA。
- III.Upstate.asi 是 UL 地图环境的依赖项，但**不是本项目的修改对象，也不在本轮冲突修复范围内**。

## 问题与关键发现

GPS 原本把固定地址 0x008F6754 作为 DoPathSearch 的 this 对象，并调用 GTA III 入口 0x42B040。

在研究的 OLA upstate Paths 实现中，启用 Paths 扩展后会：

1. 在 GTA III 的 0x41C105 与 0x41C175 两处改写路径对象指针立即数；
2. 将原版对象地址 0x008F6754 替换为 OLA 的全局对象 TheNewPaths；
3. 将 0x42B040 Hook 到 CPathFindRe::DoPathSearch。

因此，GPS 若仍向已被 OLA 接管的函数传入原版对象，函数就可能按扩展对象布局解释错误的 this 指针。这是本项目当前针对的核心冲突机制。

## 当前实现策略

兼容补丁在执行原有寻路调用前解析活动路径对象：

| 运行状态 | GPS 的处理 |
|---|---|
| OLA 未加载 | 使用原版对象 0x008F6754 |
| OLA 已加载，Paths 未改写对象锚点 | 使用原版对象 |
| 两个锚点均指向同一 OLA 可写映像节区地址，且 PE32 校验通过 | 使用该扩展对象地址 |
| 锚点不一致、读取失败或结构校验失败 | 跳过本次路线搜索和路线绘制 |

其余 GPS 流程继续运行。该实现依赖 GTA III 1.0 固定地址和当前 OLA Paths 实现，存在明确的版本边界。

## 构建

GitHub Actions 在 Windows Server 2022 上使用 MSBuild 构建 Win32 Release。上游 GPS 源码固定到：

- 上游： [ThirteenAG/III.VC.GPS](https://github.com/ThirteenAG/III.VC.GPS)
- 上游提交：[9a12001c107bfa9c969ad62d0257d3e734153596](https://github.com/ThirteenAG/III.VC.GPS/commit/9a12001c107bfa9c969ad62d0257d3e734153596)
- 兼容补丁：[patches/0001-gta3-ola-pathfind-object.patch](patches/0001-gta3-ola-pathfind-object.patch)

[查看最近一次 GitHub Actions 构建记录（Run #15）](https://github.com/Vissan-Ban/III.GPS-Version-adapted-for-UL/actions/runs/48844374735)

最近一次已确认成功的固定源码构建（2026-12-11）：

- 兼容仓库 Commit：`09f61b5b11a748b6f691332fa123865c57aa40d5`
- 上游 GPS Commit：`9a12001c107bfa9c969ad62d0257d3e734153596`
- Artifact：`III-GPS-OLA-compat-win32-release`（56,006 bytes）
- Artifact ZIP SHA-256：`d8352ea41f756e56365ce08375107df2675726164a993815465c0b8288be813f`
- 构建状态：补丁应用、Win32 Release 编译、来源信息写入及上传全部成功

该 Artifact 是 Actions 临时构建产物，预计于 2027-03-11 过期；它不是正式 Release。当前尚未确认用户实际测试所用 ASI 与该次构建是否为同一二进制。

## 测试状态

| 场景 | 状态 |
|---|---|
| 补丁能应用到固定上游源码 | 已由 CI 验证 |
| Win32 Release 编译成功 | 已由 CI 验证 |
| T1：GTA III 1.0，不加载 OLA | 用户反馈通过 |
| T2：OLA 已加载，Paths 未启用 | 用户反馈通过 |
| T3：OLA 已加载，Paths 已启用 | 用户反馈通过 |
| 异常锚点故障注入 | 未测试（非 T1–T3 核心场景） |

详细步骤和验证边界见 [测试计划](docs/TEST-PLAN-zh-CN.md)。T1–T3 已收到通过反馈；在补齐测试二进制哈希与环境记录、完成更长时间稳定性观察前，不标记为正式稳定版。

## 文档

- [项目时间线与研究里程碑](docs/PROJECT-CHRONOLOGY-zh-CN.md)
- [技术分析与对象解析策略](docs/TECHNICAL-NOTES-zh-CN.md)
- [代码路径与兼容边界](docs/ARCHITECTURE-zh-CN.md)
- [构建与复现说明](docs/BUILDING-zh-CN.md)
- [游戏内测试计划与记录模板](docs/TEST-PLAN-zh-CN.md)
- [变更记录](CHANGELOG.md)
- [参与与问题反馈](CONTRIBUTING.md)

## 致谢与来源

- 原 GPS 项目及源码：ThirteenAG — [III.VC.GPS](https://github.com/ThirteenAG/III.VC.GPS)。
- OLA Paths 机制研究来源：Adi23041999 — [III.VC.SA.LimitAdjuster](https://github.com/Adi23041999/III.VC.SA.LimitAdjuster)，研究分支为 upstate。
- 本仓库保存 GPS 侧兼容补丁、构建流程和研究记录；上游 GPS 源码在 CI 中按固定提交检出，不在本仓库重复镜像。

本项目为社区兼容性研究。GTA、Grand Theft Auto 及相关商标归其各自权利人所有。本仓库目前未声明独立软件许可证；请分别遵守上游项目与相关组件的许可条款。

---

## English

A GPS-side compatibility patch for **GTA III 1.0**. The project addresses a path-finding object mismatch between the original III.GPS.asi and the Paths extension implemented by the Open Limit Adjuster (OLA) build used in the UL map setup.

**Scope:** modify GPS only; do not modify or rebuild OLA. Preserve the original GPS path-search parameters, node buffer, drawing, radar and hotkey logic wherever possible. III.Upstate.asi is an environment dependency, not a target of this patch.

**Current status:** static analysis and the pinned Win32 Release CI build are complete. The tester has reported successful sequential results for the three core scenarios (T1–T3). Exact test-binary provenance and environment details are not yet archived; fault-injection and extended stability testing remain outstanding.

See the Chinese technical documents above for the verified address-level findings, implementation strategy, reproducible build details and test matrix.
