# Arduino 電路實驗室：LED 與超音波

兩關互動式 Arduino 電路偵錯教學遊戲，對象為高中與大專學生。

- 第一關：LED 極性、220 Ω 限流電阻與閃爍程式。
- 第二關：HC-SR04 Trig/Echo、距離換算與蜂鳴器提示。
- 玩家可接線、編輯程式、診斷故障並測試電路；每關最高 100 分，完成後解鎖 KEY 並查看學習成果。
- 低電壓 5 V 模擬；不是可供實際導航使用的輔具。

## 線上遊玩

[Arduino 電路實驗室：LED 與超音波](https://rita114061221.github.io/Game2/)

## 部署

GitHub Pages 使用 .github/workflows/pages.yml 透過 GitHub Actions 部署。推送至 main 後會自動發布。也可以在 Netlify 匯入此 repository；netlify.toml 已設定靜態發布根目錄，無需建置指令。

開啟網頁需網路連線以載入固定版本的 Three.js 與 Google Fonts。Blender GLB 已內嵌於 HTML，同時也以獨立檔案保留於 assets/models/。

## 原始專案

source/ 收錄 Godot 專案、繁中字型、Godot 腳本、Blender 場景、模型產生腳本與設計紀錄。
