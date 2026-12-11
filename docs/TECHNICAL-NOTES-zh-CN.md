# GTA III GPS × Open Limit Adjuster（OLA）兼容研究记录

## 项目目标

针对 GTA III 1.0 中 GPS 插件与 Open Limit Adjuster（OLA）的 Paths 调整器并存时，路线搜索可能把错误的路径对象传入 OLA 替换函数的问题，制作 GPS 单边兼容补丁。

约束：
- 只修改 GPS，不修改或重编译 OLA。
- 保留 GPS 原有路线搜索参数、节点缓冲、路线绘制、雷达绘制与热键。
- 不将未编译、未实测的源码称为可用成品。

## 已核实的 OLA 机制

研究对象为 OLA 仓库 `Adi23041999/III.VC.SA.LimitAdjuster` 的 `upstate` 分支。

`src/limits/Paths/Paths.cpp` 中，`PathsIII::ChangeLimit` 在 `std::stoi(value) > 0` 时执行路径扩展补丁，其中包括：

```cpp
WriteMemory(0x41C105, &TheNewPaths, true);
WriteMemory(0x41C175, &TheNewPaths, true);
MakeJMP(0x42B040, &CPathFindRe::DoPathSearch);
```

`src/limits/Paths/PathFindIII.cpp` 定义全局对象 `CPathFindRe TheNewPaths;`；头文件声明该对象为 extern。

对用户提供的 GTA III 可执行文件（PE32，ImageBase 0x00400000）核对后，两个写入位置分别对应游戏指令中的 32 位立即数：
- 0x41C104 指令的立即数位于 0x41C105；
- 0x41C174 指令的立即数位于 0x41C175。

因此 OLA Paths 激活时，这两处由原版对象地址 0x008F6754 改写为 `&TheNewPaths`。与此同时，OLA 将 0x42B040 改为其 `CPathFindRe::DoPathSearch`。该函数以 this 指针访问扩展对象成员，所以 GPS 若仍传原版 0x008F6754，就会发生对象布局不匹配。

## 当前候选补丁策略

GPS 在执行原有 `DoPathSearch` 前解析活动对象：

1. OLA 模块不存在：使用原版对象 0x008F6754。
2. OLA 存在，但两处立即数仍是 0x008F6754：视为 Paths 调整器未启用，使用原版对象。
3. 两处值不一致、读取失败或状态不完整：跳过本次路径搜索，不传递猜测的 this 指针。
4. 两处值一致且通过 OLA PE 映像可写节区校验：将其作为扩展路径对象传给原有搜索函数指针。

读取通过 VirtualQuery / ReadProcessMemory 进行边界与可读性检查；PE 校验限定为 32 位映像，并检查对象地址位于 OLA 映像的可写节区。

当对象无法安全解析时，只跳过路线搜索和路线绘制，不提前退出整个 ProcessPathfind，避免中断 GPS 其余处理。

## 重要限制

- 固定地址针对 GTA III 1.0。其他 exe 版本、修改过代码段的可执行文件尚未支持。
- 模块检测名为 `III.OpenLimitAdjuster.asi`。如果用户将 OLA 改名，当前检测无法识别。
- 目前只完成源码层静态分析和候选补丁审查，尚未由目标工具链编译，也未在游戏中运行验证。
- 本补丁依赖 OLA Paths 当前实现的两个指针立即数锚点；未来 OLA 改动这些地址或机制时需重新核验。
- GPS 原工程使用 Win32 / x86、VS v140 工具集。构建环境尚未在本项目中验证。

## 测试矩阵

| GPS | OLA | OLA Paths | 预期 |
|---|---|---|---|
| 启用 | 未加载 | — | 使用原版路径对象 |
| 启用 | 已加载 | 未启用 | 使用原版路径对象 |
| 启用 | 已加载 | 已启用 | 使用 OLA 的 TheNewPaths |
| 启用 | 已加载 | 锚点异常 | 不执行路线搜索，不应崩溃 |

## 下一阶段

- 将原始 GPS 工程文件与兼容补丁分开保存，确保可追溯。
- 配置 Win32 Release 自动构建，确认工具链与依赖。
- 编译后进行上述四组测试，并记录 OLA 版本、GPS 构建提交、游戏 exe 版本和日志。
- 只有测试通过后才标记兼容版本或发布二进制。
