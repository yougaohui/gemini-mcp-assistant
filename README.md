# Gemini 网页端 MCP 桌面与浏览器助手

用于让网页版 `gemini.google.com` 通过本地 MCP 代理操作 Windows 桌面、文件系统与 Chrome 浏览器（`chrome-devtools-mcp` + `desktop-commander` + `windows-mcp`），从而充分利用网页端 Gemini 独立额度。

## 目录结构

- `install.bat` / `setup.ps1`：一键部署入口（自动补装缺失的 Node.js / `uv` / `windows-mcp`、`npm install`、生成本机 `config.json`、创建带 `9222` 调试端口的桌面 Chrome 快捷方式、启动 `3006` 后台代理、并将扩展路径复制到剪贴板）。
- `extension-patched/`：本地修复版 **MCP SuperAssistant**（`0.7.3`），已包含两项关键补丁：
  1. 兼容中文版 Gemini 新 DOM 发送按钮（`.send-button button` / `button[aria-label*="发送"]`），修复 `Auto Submit` 卡在输入框问题；
  2. 将 `localStorage` 历史去重限制在打开/切换对话页的前 6 秒内，修复同对话内重复调用同一工具（如 `take_snapshot`）被误跳过问题。
- `start_mcp_proxy_hidden.vbs` / `run_proxy_daemon.ps1`：后台静默启动 `localhost:3006/sse` 代理。
- `start_mcp_proxy.bat` / `stop_mcp_proxy.bat`：前台启动 / 停止 3006 代理。
- `gemini_gem_instructions.md`：粘贴到 Gemini 技能（Skill / Gem）的系统指令。
- `docs/`：按主题拆分的避坑与实战经验库（`docs/index.md` 为总索引；私有笔记可放 `docs/local/`，已加入 `.gitignore`）。

## 新电脑部署步骤

### 1. 拉取仓库并双击一键初始化
```powershell
git clone https://github.com/yougaohui/gemini-mcp-assistant.git
```
进入目录后**双击运行 `install.bat`**（或在 PowerShell 执行 `.\setup.ps1`）。脚本会自动完成：
1. 检查并自动补装缺失的 **Node.js LTS**（通过 `winget`）与 **uv / `windows-mcp`**；
2. 执行 `npm install` 安装代理及 MCP 依赖；
3. 按新电脑实际路径生成本机 `config.json`（已加入 `.gitignore`）；
4. 在桌面创建 `Chrome (MCP Debug)` 快捷方式（仅打开上次使用的 Chrome 配置；`chrome-devtools` 使用 `--autoConnect` 连接当前 Chrome，不另开新账号浏览器）；
5. 静默启动 `http://localhost:3006/sse` 本地代理；
6. 将 `extension-patched` 路径复制到剪贴板。

### 2. 浏览器收尾（每台电脑一次）
1. 在 Chrome 地址栏打开 `chrome://inspect/#remote-debugging` 并开启远程调试（Chrome 144+ 通过 `DevToolsActivePort` 提供 WebSocket 连接；首次调用时请在 Chrome 弹窗点击 **允许**）。如需仅启动上次使用的配置，也可先退出 Chrome 后用桌面 **`Chrome (MCP Debug)`** 快捷方式启动。
2. 地址栏打开 `chrome://extensions/`：
   - 打开右上角 **开发者模式**；
   - 如已安装商店版 `MCP SuperAssistant`，先关闭或移除；
   - 点击 **加载未打包的扩展程序**，直接按 `Ctrl+V` 粘贴路径并确认。
3. 打开 `https://gemini.google.com/app`，在左侧 `MCP SuperAssistant` 面板确认显示 `Connected · 83 tools`，并**取消勾选自带 `Browser (5/5)`**（避免与 `chrome-devtools` 冲突）。
4. 如果是新 Google 账号，打开 `https://gemini.google.com/customize/skills` 新建技能，将 `gemini_gem_instructions.md` 全文粘贴进去并保存（同一 Google 账号跨电脑会自动同步）。
