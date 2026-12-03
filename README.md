# Gemini 网页端 MCP 桌面与浏览器助手

用于让网页版 `gemini.google.com` 通过本地 MCP 代理操作 Windows 桌面、文件系统与 Chrome 浏览器（`chrome-devtools-mcp` + `desktop-commander` + `windows-mcp`），从而充分利用网页端 Gemini 独立额度。

## 目录结构

- `extension-patched/`：本地修复版 **MCP SuperAssistant**（`0.7.3`），已包含两项关键补丁：
  1. 兼容中文版 Gemini 新 DOM 发送按钮（`.send-button button` / `button[aria-label*="发送"]`），修复 `Auto Submit` 卡在输入框问题；
  2. 将 `localStorage` 历史去重限制在打开/切换对话页的前 6 秒内，修复同对话内重复调用同一工具（如 `take_snapshot`）被误跳过问题。
- `setup.ps1`：一键初始化脚本（执行 `npm install`、检查/安装 `windows-mcp`、按当前机器路径生成 `config.json`）。
- `start_mcp_proxy_hidden.vbs` / `run_proxy_daemon.ps1`：后台静默启动 `localhost:3006/sse` 代理。
- `start_mcp_proxy.bat` / `stop_mcp_proxy.bat`：前台启动 / 停止 3006 代理。
- `gemini_gem_instructions.md`：粘贴到 Gemini 技能（Skill / Gem）的系统指令。

## 新电脑部署步骤

### 1. 准备基础环境
- 安装 **Node.js**（LTS）与 **Git**
- 安装 **uv**（用于安装 `windows-mcp`）：
  ```powershell
  powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex"
  ```

### 2. 初始化本仓库
```powershell
powershell -ExecutionPolicy Bypass -File .\setup.ps1
```
脚本会自动：
1. 安装 `package.json` 中的代理与 MCP 依赖（`@srbhptl39/mcp-superassistant-proxy`、`@wonderwhy-er/desktop-commander`、`chrome-devtools-mcp`）；
2. 检测/通过 `uv tool install windows-mcp` 安装 `windows-mcp`；
3. 按新电脑实际路径生成本机 `config.json`（已加入 `.gitignore`）。

### 3. 开启 Chrome 远程调试（9222 端口）
`chrome-devtools-mcp --autoConnect` 需要连接 Chrome 远程调试端口：
- 方式 A：Chrome 地址栏打开 `chrome://inspect/#remote-debugging` 开启远程调试；
- 方式 B：或给 Chrome 桌面快捷方式目标末尾加上 `--remote-debugging-port=9222`。

### 4. 启动本地代理并加载扩展
1. 双击 `start_mcp_proxy_hidden.vbs`（后台监听 `http://localhost:3006/sse`）。
2. Chrome 打开 `chrome://extensions/`：
   - 打开右上角 **开发者模式**；
   - 如已安装商店版 `MCP SuperAssistant`，先关闭或移除；
   - 点击 **加载未打包的扩展程序**，选择本仓库下的 `extension-patched` 文件夹。
3. 打开 `https://gemini.google.com/customize/skills` 新建技能，将 `gemini_gem_instructions.md` 全文粘贴进去并保存。
4. 回到 `https://gemini.google.com/app`，在左侧 `MCP SuperAssistant` 面板确认显示 `Connected · 83 tools`，并**取消勾选自带 `Browser (5/5)`**（避免与 `chrome-devtools` 冲突）。
