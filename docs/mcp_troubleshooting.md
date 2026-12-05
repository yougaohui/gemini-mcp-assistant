# MCP 与浏览器自动化踩坑笔记

## 1. Chrome 144+ 远程调试连不上（DevToolsActivePort）
- **关键词**：Chrome 144、DevToolsActivePort、--autoConnect、remote-debugging
- **现象**：`chrome-devtools` 启动或调用工具时连接 Chrome 失败。
- **根因**：Chrome 144+ 通过 `chrome://inspect/#remote-debugging` 的 `DevToolsActivePort` 提供 WebSocket 连接，旧端口参数易失效。
- **正确做法**：`config.json` 中 `chrome-devtools` 启用 `--autoConnect`，并在 Chrome 打开 `chrome://inspect/#remote-debugging` 开启远程调试，首次弹窗点击「允许」。

## 2. 多 Chrome Profile 启动错账号
- **关键词**：Chrome Profile、快捷方式、账号、start_chrome_debug
- **现象**：调起调试浏览器时开了空白或错误账号的配置文件，导致登录态丢失。
- **根因**：调试快捷方式或参数未限制只打开上次使用的 Chrome 配置。
- **正确做法**：使用 `start_chrome_debug.ps1` / 桌面 `Chrome (MCP Debug)` 快捷方式，确保仅打开上次使用的 Chrome Profile，并用 `--autoConnect` 附着当前浏览器。

## 3. 慢网页导航 10 秒超时后循环重试或卡住
- **关键词**：Navigation timeout、navigate_page、new_page、10s 超时
- **现象**：页面加载慢触发 10s `Navigation timeout` 后，模型反复对同一 URL 重试或结果滞留未发。
- **根因**：`chrome-devtools` 导航 10s 报错后若继续重试同一地址会形成死循环。
- **正确做法**：扩展已对 `Navigation timeout` 自动附加禁重试提示并补发结果；模型收到该提示后不得对同一 URL 再次调用 `navigate_page` / `new_page`，应直接向用户说明。

## 4. 网页端 Gemini 工具结果滞留输入框或卡在 `...`
- **关键词**：自动提交、autoSubmit、输入框卡住、停止按钮、90s 超时
- **现象**：工具执行完后 `<function_result>` 留在输入框里没发出去，或 Gemini 一直转 `...` 不结束。
- **根因**：Gemini 尚未结束生成（按钮仍为停止态）时提前灌入文本并点击发送失败，或生成假死无新输出。
- **正确做法**：`extension-patched/content/index.iife.js` 已加入生成态保护与 90s 无新输出自动点停止补发；若本地拉取了新补丁，需在 `chrome://extensions/` 重新加载扩展并刷新 Gemini 标签页。

## 5. 用 `windows-mcp.Snapshot` 读浏览器导致卡死
- **关键词**：windows-mcp.Snapshot、use_dom、Browser (5/5)、卡死
- **现象**：读取或操作网页时卡死或工具冲突。
- **根因**：`windows-mcp.Snapshot`（尤其 `use_dom: true`）遍历浏览器 DOM 树开销极大，且内置 `Browser (5/5)` 会与 `chrome-devtools` 冲突。
- **正确做法**：操作网页统一用 `chrome-devtools.*`（`list_pages` -> `select_page` -> `take_snapshot`），并在扩展侧边栏取消勾选自带 `Browser (5/5)`。
