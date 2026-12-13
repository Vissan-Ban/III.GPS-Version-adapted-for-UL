# 参与项目与问题反馈

报告问题时请提供 GTA III 版本、GPS ASI 哈希、OLA 版本/模块名、Paths 配置、UL 地图环境、其他插件清单、复现步骤和崩溃日志。

请勿混淆 III.Upstate.asi 与 OLA：前者是 UL 环境依赖，后者是本轮路径对象冲突研究对象。

## 代码原则
- 优先保持 GPS 原有逻辑，只修正路径对象选择；
- 不修改或重编译 OLA；
- 固定地址变化必须重新核验 GTA III exe；
- CI 编译成功不等于游戏内验证通过；
- 补丁必须能应用到固定上游 commit，并通过 Win32 Release 构建；
- 明确区分事实、推断、假设和实测结果。

分支：`main` 为对外入口；`dev/ola-pathfind-compat` 为当前开发分支。
