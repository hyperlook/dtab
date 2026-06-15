# dtab

macOS 极简窗口切换工具。新增 **Option + Tab** 快捷键，**只在当前桌面（Space）内**循环切换所有可见窗口。

## 原理

- 用 Carbon `RegisterEventHotKey` 注册全局热键 Option+Tab。
- 用 `CGWindowListCopyWindowInfo(.optionOnScreenOnly)` 获取**当前 Space** 的窗口（系统天然按桌面隔离）。
- 每次按键把 z-order 最底层窗口提到最前，连续按即可轮流遍历全部窗口。
- 用 Accessibility API + `_AXUIElementGetWindow` 精确聚焦目标窗口（可区分同一 app 的多窗口）。

## 构建

```bash
./build.sh
```

产物为 `dtab.app`，无需 Xcode GUI，仅用命令行工具链编译。

## 运行

```bash
open dtab.app
```

1. 首次运行会弹窗，引导到 **系统设置 → 隐私与安全性 → 辅助功能**，勾选 dtab 并启用。
2. 启用后按 **Option + Tab** 即可切换当前桌面的窗口。
3. 应用为后台运行（无 Dock 图标、无菜单栏图标）。

### 开机自启（可选）

把 `dtab.app` 拖入 **系统设置 → 通用 → 登录项**。

### 退出

```bash
killall dtab
```
