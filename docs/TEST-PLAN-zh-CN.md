# 游戏内兼容性测试计划

## 测试前记录
记录 GTA III 版本及 gta3.exe SHA-256、GPS ASI SHA-256、OLA 版本/来源/模块文件名、OLA Paths 开关、UL 地图环境、其他 ASI/CLEO 插件、测试地点与路线目标。

## 核心测试矩阵
| 编号 | OLA | Paths | 预期行为 |
|---|---|---|---|
| T1 | 不加载 | — | 使用原版对象 0x008F6754 |
| T2 | 已加载 | 未启用 | 使用原版对象 0x008F6754 |
| T3 | 已加载 | 已启用 | 使用 OLA TheNewPaths |
| T4 | 已加载 | 锚点异常 | 跳过本次路径搜索 |

T4 只在可恢复的独立测试副本验证。

## 测试步骤
1. 启动游戏并进入可驾驶状态。
2. 设置 GPS 目的地，观察路线生成、连续性及雷达显示。
3. 多次更换目的地。
4. 跨区域驾驶，测试短途和长途路线。
5. 取消路线后重新设置。
6. 记录失败、冻结或崩溃；出现异常时停止重复测试并保存日志。

## 通过标准
- 游戏不崩溃、不冻结；
- 路线能正常计算、更新和绘制；
- 雷达与 GPS 原有功能正常；
- 多次更换目标及跨区域移动后仍稳定；
- 不加载 OLA 时原版 GPS 无回归。

## 测试报告模板
```text
Test ID / Date:
GTA III version:
gta3.exe SHA-256:
GPS ASI SHA-256:
OLA version/source/module:
OLA Paths setting:
UL map / other plugins:
Scenario (T1/T2/T3/T4):
Start area / destination:
Number of route changes:
Result:
Crash address / log:
Notes:
```

**状态：** 截至 2026-12-12，尚无 T1–T4 游戏内结论。CI 仅证明补丁应用和 Win32 编译成功，不证明运行时兼容。
