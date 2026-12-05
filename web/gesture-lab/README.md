# 原方案在线手势试验台

入口：https://sd5913.github.io/forlives--Peking_Duck_Beats/gesture-lab/

这是 `feature/real-cooking-gesture-lab` 的六动作方案：转鸭、提起、切鸭、放料、抹酱、双手卷饼。沿用原六张像素图标与判定阈值，独立于正式游戏当前的挥手／下切流程。没有节拍评分，也不改正式游戏的玩法。

在 Safari 或 Chrome 打开，选动作，点“启动摄像头”，允许权限。模型第一次需要加载，最多跟踪双手；只有卷饼要求两只手，其他动作可用左手或右手。图示工具只是说明，实际空手模拟。切到其他标签页会停止摄像头，回来后重新开启。

每动作各做 20 次，点“开始一次测试”后五秒内完成；未识别、切换取消与识别完成分别记录。误触发需手动标记。按方案的 24 步练习时手动下一步，保留三鸭、九刀、六次提起／送盘和配料／卷饼步骤。关闭或刷新前下载 JSON，视频不上传，不保存录像。

`recognizer.mjs` 是 Python 原规则的浏览器实现。`parity-fixtures.json` 从原 Python 的全部 13 项动作测试捕获 23 组逐帧轨迹，浏览器对照事件、状态与进度。自动检查不代表真人准确率。浏览器使用同为 0.10.21 的 MediaPipe Hand Landmarker；与桌面 legacy Hands 接口的模型差异、相机和浏览器性能仍可能改变实际检出效果。

```sh
node --test web/gesture-lab/*.test.mjs
```

发布通过现有网页构建将此文件夹复制到 `build/web/gesture-lab`，复用上一级的固定版本识别模型。组员可从原分支继续调整；正式游戏入口仍在网站根目录。

图标由 AI 辅助生成，来自组内手势试验方案，风格参考项目原有像素手型；生成记录保留在原分支的 `docs/design/cooking_gestures_v2/icons/prompts.json`。
