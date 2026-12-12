# BikeFitAI — 纯原生 iOS 端侧 AI 自行车 Fitting 应用

基于 **Swift 5.9 + SwiftUI + SwiftData + Vision + AVFoundation + CoreMotion + Charts** 构建，**零第三方依赖**，100% 本地端侧推理，无需上传视频即可完成 2D 侧视骑行生物力学评估与调车决策。

## 核心功能模块
1. **用户与车辆档案**：骑手生理数据（身高/跨高/柔韧性/核心力量）、6 项骑行痛点勾选、3 种骑行目标（舒适耐力 / 综合竞技 / 气动激进）、多车车库管理。
2. **视频采集、水平仪与预处理**：6 项拍摄规范引导、60fps 相机录制（对焦/曝光锁定 + CoreMotion 陀螺仪水平仪 + 构图框）、相册导入与 10 秒片段裁剪、两点比例尺标定（700c 622mm / 曲柄长度 / 自定义）与车头朝向锁定、关键帧 9 关节点拖拽微调并同步全视频偏移。
3. **端侧 AI 姿态识别与生物力学解算**：本地 `VNDetectHumanBodyPoseRequest` 推理（预留 `PoseBackendProtocol` 便于后续接入 CoreML RTMPose）、纵横比校正、遮挡跳变插值 + Savitzky-Golay 平滑、5–10 周期自动切分与 9 项关节内角/KOPS 指标解算。
4. **智能调车引擎、回放与复测对比**：严格按「脚/锁片 → 臀/座垫 → 手/把组」优先级输出确定性调车方案，结合痛点交叉验证，限制单次调整 ≤10mm、>20mm 分阶段适应提示、座垫/把立冲突消解横幅；支持 0.25x/0.5x/1.0x 慢放与 ±1 帧骨骼步进、0°–360° Swift Charts 踩踏曲线、Before/After 历史双骨骼叠加对比。
5. **实用工具与一键内置演示**：内置 4 套基于真实逆运动学的 60fps 演示案例（含预置 Before/After 数据）、LeMond (0.883) / 109% 初始座高估算器、骑行调车百科。

## 免费云端编译 .ipa（GitHub Actions）
无需 Mac，推送至 GitHub **Public（公开）仓库** 即可免费触发 `.github/workflows/ios-build.yml`：
1. 在 GitHub 新建公开仓库 `BikeFitAI`（保持空仓库）。
2. 解压本压缩包后，在项目根目录执行：
   ```powershell
   git init -b main
   git add .
   git commit -m "init BikeFitAI"
   git remote add origin https://github.com/<你的用户名>/BikeFitAI.git
   git push -u origin main
   ```
3. 打开仓库顶部 **Actions** → 等待 `iOS Build & Unsigned IPA` 变绿 → 拉到页面底部 **Artifacts** 下载 `BikeFitAI-unsigned-ipa`，解压得到 `BikeFitAI-unsigned.ipa`。
4. 使用 **Sideloadly / AltStore / SideStore** 将 `.ipa` 自签安装到 iPhone（需在 iPhone 开启开发者模式）。

## 在 Mac 本地运行
```bash
brew install xcodegen
xcodegen generate
open BikeFitAI.xcodeproj
```
在 Xcode 15.2+ / 16+ 中按 `⌘R` 运行，按 `⌘U` 执行 `BikeFitAIEngineTests` 单元测试。
