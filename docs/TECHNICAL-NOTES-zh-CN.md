# GTA III GPS × Open Limit Adjuster（OLA）兼容研究记录

## 1. 项目目标与边界

针对 GTA III 1.0 中 III.GPS.asi 与 OLA Paths 调整器并存时，GPS 可能把原版路径对象传入 OLA 替换函数的问题，制作 GPS 单边兼容补丁。

明确约束：

- 只修改 GPS，不修改或重编译 OLA。
- 尽量保留原 GPS 路线搜索参数、节点缓冲、路线绘制、雷达绘制和热键。
- 不把“补丁能应用”或“编译成功”误称为“游戏内兼容已修复”。
- III.Upstate.asi 属于 UL 地图环境依赖，不是本轮修改目标。
- 目标环境限定 GTA III 1.0 / Win32 x86；其他可执行文件版本不在已验证范围内。

## 2. 已核实的 OLA 机制

研究对象：Adi23041999/III.VC.SA.LimitAdjuster 的 upstate 分支。研究时记录的 OLA 源码提交：93b7c67ba2509816e437cf371041b6d2cf64a9bb。

关键文件：

- src/limits/Paths/Paths.cpp
- src/limits/Paths/PathFindIII.cpp
- src/limits/Paths/PathFindIII.h

PathFindIII.cpp 定义全局对象 CPathFindRe TheNewPaths;，头文件以 extern 声明。启用 Paths 扩展时，PathsIII::ChangeLimit 执行的关键操作包括：

~~~cpp
WriteMemory(0x41C105, &TheNewPaths, true);
WriteMemory(0x41C175, &TheNewPaths, true);
MakeJMP(0x42B040, &CPathFindRe::DoPathSearch);
~~~

这里的 WriteMemory 是把变量地址写入目标地址所指向的内存，不是复制对象内容。

## 3. GTA III 1.0 地址核验

用户提供的 gta3.exe 经核验：

- PE32 / x86
- ImageBase：0x00400000
- 两个被 OLA 写入的位置原始值均为 0x008F6754
- 0x42B040 为原版 CPathFind::DoPathSearch 入口

指令立即数位置：

- 指令起点 0x41C104，32-bit immediate 位于 0x41C105
- 指令起点 0x41C174，32-bit immediate 位于 0x41C175

因此，OLA Paths 激活后会把这两处原版路径对象指针改为 &TheNewPaths，并 Hook 0x42B040。GPS 原代码仍传 gPathfind = (void*)0x8F6754。如果 Hook 已生效，扩展函数就可能把原版对象按 CPathFindRe 布局解释，形成 this 对象布局不匹配。

## 4. GPS 原始调用

原 GPS 在 III.GPS/dllmain.cpp 中将函数入口与对象定义为：

~~~cpp
DoPathSearch = (void(__thiscall *)(void *, unsigned char, CVector, int, CVector,
    CPathNode **, short *, short, CVehicle *, float *, float, int))0x42B040;
gPathfind = (void *)0x8F6754;
~~~

原有调用的寻路类型、起点、终点、节点缓冲、最大点数、车辆参数和距离参数均保留；补丁只在调用前解析第一个参数（路径对象）。

## 5. 候选补丁策略

补丁文件：patches/0001-gta3-ola-pathfind-object.patch。

1. OLA 模块 III.OpenLimitAdjuster.asi 未加载：使用原版对象 0x008F6754。
2. OLA 已加载，但两个对象锚点都仍为 0x008F6754：按 Paths 未接管对象处理，使用原版对象。
3. 两处值相同、非零、非原版地址，且通过 OLA PE32 映像与可写节区检查：使用该地址。
4. 两处值不一致、读取失败、PE 结构异常或地址不在 OLA 可写节区：返回空指针，跳过本次路线搜索和路线绘制。
5. 无论寻路是否跳过，ProcessPathfind 中其余 GPS 处理仍继续执行。

安全读取通过 VirtualQuery 与 ReadProcessMemory 检查内存区域、状态、保护属性和读取长度。模块校验检查 PE32 / I386 与映像大小；候选对象必须位于模块映像的可写节区并满足 4 字节对齐。

## 6. 已知限制与风险

- 固定地址只针对 GTA III 1.0；其他 exe 版本、修改过相关代码的 exe 未支持。
- 模块检测使用精确名称 III.OpenLimitAdjuster.asi；重命名 OLA 后无法识别。
- 目前只验证了源码机制、补丁应用和编译产物格式；游戏内对象布局、节点结构读取与绘制兼容仍未实测。
- GPS 使用的节点结构与 OLA 扩展节点结构是否在绘制所读取字段上完全兼容，必须通过运行测试确认，不能只凭字段前部相似就推断。
- OLA Paths 的初始化时机、配置状态与两个锚点的实际运行状态仍需实测。
- 对锚点异常的安全退化只表示“不传递未经验证的对象指针”；它不等于证明所有异常状态下都不会崩溃。
- 上游 GPS 的工程原始工具集为 VS v140；当前 CI 明确覆盖为 v143。工具集差异需保留记录。

## 7. 测试矩阵

见 [测试计划](TEST-PLAN-zh-CN.md)。在四类核心运行场景和多轮路线变更测试完成之前，不发布“已兼容”结论。
