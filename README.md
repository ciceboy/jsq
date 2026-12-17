# DuoCalc · Duo 优先计算器

面向 iPhone Duo 折叠屏设计的计算器，同时兼容 iPhone 18 Pro 等其他 iPhone。
无 Mac 也能出包：工程用 XcodeGen 描述，GitHub Actions 在云端 macOS（Xcode 27.2）编译出**未签名 ipa** 与模拟器截图。

## 三种形态

| 姿态 | 布局 |
|---|---|
| 折叠（外屏） / 半折（笔记本姿态） | 上半：左上齿轮、右上可上下滑动的历史列表、右下大号结果；下半：4 列键盘（`C ÷ × ←` / `7 8 9 −` / `4 5 6 +` / `1 2 3 =` / `0` 跨两格 + `.`） |
| 展开竖屏 | 与折叠态同样的上下结构，整体放大；无左侧历史栏、无科学模式、无模式切换按钮 |
| 展开横屏（Duo 内屏横向） | 左侧历史栏默认展开，右侧计算区；左上齿轮、右上计算器图标可切换**普通 / 科学**（5×10 布局）；两栏用 `ArrangementView` + `.split` 自动避开折痕 |

## 交互规则

- 轻点**显示区**：`求和` / `清空` / `取消`
- 轻点**某条历史**：`插入备注` / `求和` / `复制该行` / `删除该行` / `清空` / `取消`
  - 选中行高亮；`插入备注` 弹出输入框，备注显示在该行左侧；`复制该行` 复制「整行文字 + 备注」
  - `求和` 为全部历史结果之和，并**替换显示区当前数字**
  - `清空` 清空全部历史，需二次确认
- 历史保存在本地（UserDefaults），最多 500 条，结果按设置的小数位数格式化（末尾不补 0）

## 设置（左上齿轮）

| 项 | 内容 |
|---|---|
| 音效 | 12 项：水滴（默认）、机械键、气泡、木鱼、琴键、八音盒、玻璃、沙沙、像素、脉冲、真人女声、关闭。点击即试听。前 10 套为本地合成 wav；真人女声优先用构建时 `say` 预生成的 wav，缺失时回退到 `AVSpeechSynthesizer` 中文女声 |
| 主题 | 10 套：午夜绿（默认）、晨白、暖砂、朱砂、樱粉、雾蓝、石墨、苔藓、紫夜、奶油。全部颜色（含科学键区）随主题切换 |
| 触感 | 开关，默认开。数字键轻触，运算符中等，`=` 重触 |
| 字体大小 | 独立页：上半实时预览历史文字，下半白色滑杆面板（5 档，默认第 3 档）；作用于显示数字与历史列表，键帽字号不变 |
| 小数位数 | 0–8 位，默认 6；四舍五入、末尾不补 0 |

## 工程结构

```
DuoCalc/
├── project.yml                       XcodeGen 工程描述（iOS 27.0，iPhone only）
├── .github/workflows/build.yml       云端编译 → 未签名 ipa + 模拟器截图
└── DuoCalc/
    ├── DuoCalcApp.swift              入口，注入 SettingsStore / CalculatorModel
    ├── Models/
    │   ├── CalcKey.swift             按键枚举、模式
    │   ├── CalculatorModel.swift     输入状态机、历史、菜单动作、音效/触感触发
    │   ├── Evaluator.swift           递归下降表达式求值（四则、括号、三角/反三角/双曲、阶乘、幂、^、ʸ√、E 记数）
    │   ├── HistoryEntry.swift        历史条目（表达式、结果、备注、时间）
    │   ├── SettingsStore.swift       设置持久化（UserDefaults）
    │   └── SoundPack.swift           音效包定义
    ├── Services/
    │   ├── AudioService.swift        AVAudioPlayer 播 wav / AVSpeechSynthesizer 回退
    │   └── Haptics.swift             UIImpactFeedbackGenerator 封装
    ├── Supporting/Theme.swift        10 套主题配色
    ├── Views/
    │   ├── RootView.swift            尺寸类判定（regular×regular 且横宽 → 展开横屏）+ 铰链监听 + 弹窗
    │   ├── VerticalLayoutView.swift  折叠 / 半折 / 展开竖屏（同一个上下结构，按宽度缩放）
    │   ├── LandscapeLayoutView.swift 展开横屏：ArrangementView 两栏、历史栏、计算区、模式切换
    │   ├── HistoryListView.swift     历史行 + 行菜单
    │   ├── DisplayView.swift         小字算式 + 大字结果
    │   ├── KeypadGrid.swift          网格按键组件（4×5 平铺 / 10×5 圆角）
    │   ├── BasicKeypadView.swift     普通 4 列键盘
    │   ├── ScientificKeypadView.swift 科学 5×10 键盘（2nd 切换反三角/反双曲，Rad/Deg 切换）
    │   ├── TopControls.swift         齿轮、模式切换菜单按钮
    │   └── SettingsView.swift        设置主页 + 音效/主题/字体大小/小数位二级页
    ├── Resources/Audio/              20 个合成音效 wav（voice_*.wav 由 CI 生成）
    └── Assets.xcassets/              占位 App 图标与强调色
```

## Duo 适配要点

- 只用 `horizontalSizeClass` / `verticalSizeClass` 判断形态，不读 `UIDeviceOrientation`、不读 `UIScreen.main`
- 展开横屏的两栏用 `ArrangementView { 历史栏 } secondary: { 计算区 }` + `.arrangementViewStyle(.split)` + `.splitArrangementLayoutRatio(0.42)`
- 半折姿态由 `onHingeChange` 监听 `DeviceHinge.status == .partiallyOpen`，把键盘占比从 56% 调到 50%，正好落在下半屏
- 所有 iOS 27.1 的 Duo API 都包在 `if #available(iOS 27.1, *)` 内，部署目标 27.0 的 iPhone 18 Pro 走普通 `HStack` 分支

## 上传 GitHub 后怎么出包

1. 新建一个 **Public** 仓库（公开仓库的 macOS Actions 分钟数不计费），把本目录全部内容推上去（`.github/` 要一起）
2. 打开 Actions → `Build IPA` → Run workflow（或 push 自动触发）
3. 流水线会：
   - 切到 `Xcode_27.2.app` 并打印版本与 Duo / 18 Pro 模拟器列表
   - 用 `say`（zh_CN 女声）尝试生成 `voice_*.wav`，没有该语音时只打印提示不失败
   - `xcodegen generate` → Release 无签名编译 `iphoneos` → 打包 `DuoCalc-unsigned.ipa`
   - 再以 `iPhone Duo, OS=27.2` 模拟器 Debug 编译、启动并截图
4. 产物：`DuoCalc-unsigned-ipa`（未签名 ipa）与 `duo-simulator-screenshot`

## 已知限制

- 沙箱内没有 Xcode，这份 Swift 代码未经本地编译；首次 CI 若有编译报错，请把日志里的 `error:` 行贴回来修改
- CI 里无法像本地 Device Hub 那样切换折叠姿态，截图只能拍到默认姿态；半折 / 闭合的布局变化需要在本地 Xcode 27.1+ 的模拟器控制条里点
- 「真人女声」没有真人录音素材，用的是系统中文女声声线（构建时 `say` 或运行时语音合成）
