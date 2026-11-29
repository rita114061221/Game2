# Assistive Lab · 智慧輔具工程師

兩關互動式 Arduino 電路偵錯教學遊戲，對象為高中與大專學生。

- 第一關：LED 極性、220 Ω 限流電阻與閃爍程式。
- 第二關：HC-SR04 Trig/Echo、距離換算與蜂鳴器提示。
- 點擊工作桌端子自由接線，編輯程式，選故障與因果說明，再測試取得 KEY。每關 100 分，完成後顯示學習成果。
- 低電壓 5 V 模擬；不是可供實際導航使用的輔具。

## 部署

- **GitHub Pages**：Settings → Pages → Deploy from a branch → `main` → `/(root)`。
- **Netlify**：連結此 repository；`netlify.toml` 已設定靜態發布根目錄，無需建置指令。

開啟網頁需網路連線以載入固定版本的 Three.js 與 Google Fonts。Blender GLB 已內嵌於 HTML，同時也以獨立檔案保留於 `assets/models/`。

## 原始專案

`source/` 收錄 Godot 專案、繁中字型、Godot 腳本、Blender `.blend` 場景、模型產生腳本與設計紀錄。
