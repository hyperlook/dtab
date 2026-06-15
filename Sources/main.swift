import Cocoa
import Carbon

// 私有 API：从 AXUIElement 取出对应的 CGWindowID（用于精确匹配窗口）
@_silgen_name("_AXUIElementGetWindow")
func _AXUIElementGetWindow(_ element: AXUIElement, _ windowID: inout CGWindowID) -> AXError

// MARK: - 窗口切换核心逻辑

/// Option+Tab 触发：在当前桌面（Space）内的所有可见窗口间循环切换
func cycleWindows() {
    // .optionOnScreenOnly 只返回当前 Space 屏幕上的窗口，正好满足“只在当前桌面”
    let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
    guard let infoList = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else { return }

    let myPID = ProcessInfo.processInfo.processIdentifier

    // 过滤出普通应用窗口（layer == 0），按 z-order 前→后排列
    let windows = infoList.filter { info in
        let layer = info[kCGWindowLayer as String] as? Int ?? -1
        let alpha = info[kCGWindowAlpha as String] as? Double ?? 0
        guard layer == 0, alpha > 0 else { return false }
        guard let pid = info[kCGWindowOwnerPID as String] as? pid_t, pid != pid_t(myPID) else { return false }
        // 过滤掉过小的非内容窗口（如某些工具浮层）
        if let bounds = info[kCGWindowBounds as String] as? [String: CGFloat],
           let w = bounds["Width"], let h = bounds["Height"], w < 80 || h < 80 {
            return false
        }
        return true
    }

    guard !windows.isEmpty else { return }

    // 把 z-order 最底层的窗口提到最前；连续按即可循环遍历所有窗口
    focus(windows.last!)
}

/// 聚焦指定窗口：raise 它并激活其所属应用
func focus(_ info: [String: Any]) {
    guard let pid = info[kCGWindowOwnerPID as String] as? pid_t else { return }
    let targetWID = info[kCGWindowNumber as String] as? CGWindowID ?? 0

    let appElement = AXUIElementCreateApplication(pid)
    var windowsValue: CFTypeRef?
    if AXUIElementCopyAttributeValue(appElement, kAXWindowsAttribute as CFString, &windowsValue) == .success,
       let axWindows = windowsValue as? [AXUIElement] {
        for win in axWindows {
            var wid: CGWindowID = 0
            if _AXUIElementGetWindow(win, &wid) == .success, wid == targetWID {
                AXUIElementPerformAction(win, kAXRaiseAction as CFString)
                AXUIElementSetAttributeValue(win, kAXMainAttribute as CFString, kCFBooleanTrue as CFTypeRef)
                break
            }
        }
    }
    guard let runningApp = NSRunningApplication(processIdentifier: pid) else { return }
    if #available(macOS 14.0, *) {
        runningApp.activate()
    } else {
        runningApp.activate(options: [.activateIgnoringOtherApps])
    }
}

// MARK: - 应用入口

class AppDelegate: NSObject, NSApplicationDelegate {
    var hotKeyRef: EventHotKeyRef?
    var statusItem: NSStatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupMenuBar()
        requestAccessibility()
        registerHotKey()
    }

    /// 菜单栏图标 + 退出菜单
    func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem?.button {
            let img = NSImage(systemSymbolName: "rectangle.on.rectangle",
                              accessibilityDescription: "dtab")
            img?.isTemplate = true // 自动适配菜单栏深/浅色
            button.image = img
        }

        let menu = NSMenu()
        let title = NSMenuItem(title: "dtab · Option+Tab 切换窗口", action: nil, keyEquivalent: "")
        title.isEnabled = false
        menu.addItem(title)
        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: "退出 dtab", action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem?.menu = menu
    }

    @objc func quit() {
        NSApplication.shared.terminate(nil)
    }

    /// 请求辅助功能授权（首次运行会弹窗引导到系统设置）
    func requestAccessibility() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        let opts = [key: true] as CFDictionary
        AXIsProcessTrustedWithOptions(opts)
    }

    /// 注册全局热键 Option + Tab
    func registerHotKey() {
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                      eventKind: OSType(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { (_, _, _) -> OSStatus in
            cycleWindows()
            return noErr
        }, 1, &eventType, nil, nil)

        let hotKeyID = EventHotKeyID(signature: OSType(0x4454_4142), id: 1) // 'DTAB'
        RegisterEventHotKey(UInt32(kVK_Tab), UInt32(optionKey),
                            hotKeyID, GetApplicationEventTarget(), 0, &hotKeyRef)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory) // 无 Dock 图标，纯后台运行
app.run()
