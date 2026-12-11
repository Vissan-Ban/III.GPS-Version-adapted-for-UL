# 架构说明与兼容边界

## 原 GPS 调用链

```text
GPS ProcessPathfind()
  └─ DoPathSearch(this = 0x008F6754, ...)
       └─ GTA III 入口 0x42B040
```

原版 GPS 将固定地址 `0x008F6754` 作为路径对象，并调用 `0x42B040`。

## OLA Paths 接管后的调用链

```text
OLA Paths 初始化
  ├─ 将 0x41C105 的立即数改为 &TheNewPaths
  ├─ 将 0x41C175 的立即数改为 &TheNewPaths
  └─ Hook 0x42B040 -> CPathFindRe::DoPathSearch

GPS ProcessPathfind()
  └─ DoPathSearch(this = &TheNewPaths, ...)
       └─ OLA 扩展路径搜索
```

关键契约：函数入口实际执行的实现与第一个参数 `this` 指向的对象布局必须匹配。

## 补丁边界

补丁只选择传给原有 `DoPathSearch` 的路径对象。它不主动改变寻路类型、起点、终点、节点缓冲区、最大节点数、车辆参数、距离参数、雷达绘制、GPS 热键或 OLA 本身。

对象状态无法验证时，补丁跳过本次路径搜索及对应路线绘制；GPS 其余流程继续执行。

## GTA III 1.0 地址表

| 地址 | 含义 |
|---|---|
| `0x008F6754` | 原版路径对象 |
| `0x41C105` | OLA 改写的第一处 32-bit 对象指针立即数 |
| `0x41C175` | OLA 改写的第二处 32-bit 对象指针立即数 |
| `0x42B040` | 原版 DoPathSearch 入口，也是 OLA Hook 点 |

这些地址只针对已核验的 GTA III 1.0 可执行文件，不应套用到其他版本或修改版 exe。

## OLA 识别与限制

当前实现通过模块名 `III.OpenLimitAdjuster.asi` 识别 OLA。模块改名、不同 OLA 构建、不同 Paths 实现或初始化流程变化，均可能导致识别逻辑不适用。

## 尚待实测的事项

- OLA 扩展节点结构与 GPS 绘制读取字段是否兼容；
- Paths 开启、关闭时两个地址的真实运行状态；
- OLA 与 GPS 的初始化先后顺序；
- 其他插件是否再次改写锚点或 Hook；
- 锚点异常时退化路径在游戏内是否稳定。

当前不能把静态机制分析或 CI 构建成功等同于运行时兼容。
