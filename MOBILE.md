# 手机触摸 + 导出说明

## 游戏内触摸（已接好）

屏幕控件（Autoload `TouchControls`）：

| 控件 | 作用 |
|------|------|
| 左下虚拟摇杆 | 上下左右移动（四向） |
| 右下 **对话 A** | 等同 Z/空格：对话、推进台词 |
| 右下 **确认** | 等同 UI 确认 |
| 右上 **菜单** | 等同 C：打开暂停/图鉴 |

- 标题/战斗/菜单里的 **Button** 本来就能点，无需改。
- 对话框也可 **直接点文字面板** 继续。
- 电脑调试：项目已开 `emulate_touch_from_mouse`，鼠标可当触摸；桌面默认也显示虚拟键。

相关代码：`scripts/ui/touch_controls.gd`

## 导出到 Android

1. Godot 菜单 **Editor → Editor Settings → Export → Android**
   - 配置 JDK、Android SDK（或用 Godot 文档一键安装）
2. **Project → Export → Android**
   - 本仓库已有 `export_presets.cfg` 预设名 `Android`
   - 包名：`com.spiritbeasts.demo`
3. 需要 **Debug keystore**（编辑器可自动生成）才能装到手机
4. 用 USB 调试安装，或导出 APK 传到手机

命令行示例（路径按你的 JDK/SDK 改）：

```text
Godot_v4.7.2-stable_win64_console.exe --path "E:\桌面\Godot\spirit-beasts" --export-debug "Android" "E:\桌面\Godot\spirit-beasts-debug.apk"
```

## 导出到 iOS

需要 macOS + Xcode。Export 选 iOS，签名用你的 Apple 开发者账号。触摸逻辑与 Android 相同。

## 横竖屏

当前：`window/handheld/orientation=4`（传感器横向为主，适配 640×360 横版）。
若要强制横屏，在项目设置 Display → Window → Handheld → Orientation 改为 Landscape。

## 常见问题

- **点了没反应**：看是否点在 UI 按钮上；摇杆要按住拖动。
- **按钮太大挡住画面**：改 `touch_controls.gd` 里 `stick_radius` / 按钮 `custom_minimum_size`。
- **只要手机显示虚拟键**：把脚本里 `force_show_on_desktop` 设为 `false`。
- **战斗按钮太小**：可在 `battle.tscn` 里给 Button 加大 `custom_minimum_size`。
