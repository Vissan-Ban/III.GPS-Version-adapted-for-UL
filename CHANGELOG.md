# Changelog

项目目前处于兼容性研究与游戏内验证阶段。

## Unreleased
- 补齐项目时间线、架构、构建复现和测试计划；
- 固定 CI 上游 GPS 源码提交；
- 构建产物附带来源与测试状态信息；
- 首个 Win32 Release ASI 已生成，运行时兼容性仍待验证。

## 2026-12-11 — First CI build
- 完成 GPS 侧 OLA Paths 路径对象兼容候选补丁；
- 修正补丁 diff hunk；
- 为 Windows runner 配置 MSBuild；
- GitHub Actions 成功应用补丁、编译并上传 III.GPS.asi；
- 不代表游戏内兼容已经通过。
