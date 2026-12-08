# 域校屿商家 / Campura One Merchant Desktop

[中文](#中文) · [English](#english)

---

## 中文

面向 Campura One 演示的 Flutter 桌面商家端第一阶段原型。正式目标为 Windows，macOS runner 用于当前开发、预览和测试。学生 Android 端虽也使用 Flutter 构建，但其为另一个独立应用，不与本工程共用 runner 或业务状态。

按商业转型规划，商户端属于暂缓投入方向：当前以现有原型做演示，是否继续开发由学校访谈与付费意向决定。

## 当前功能

- 已审批商家的本地演示登录和会话恢复，持久化文件不保存密码。
- 总览：展示商品统计、分类分布与最近更新。主商户与子商户的账户层级位于左下角账户菜单。
- 商品：搜索、分类、具体主店/子商户管理范围筛选、排序、详情和本地新增/编辑/删除；主商户可维护直营商品并代管名下子商户商品。
- 营销工作台：先建立促销事件，再在选中促销下新增、编辑和删除关联广告；支持 1:1 小广告与 3:1 横幅的内置素材预览。
- 基于 Google Material 3 的桌面组件体系：状态容器、Filter Chip、Menu、tonal 按钮、响应式卡片与完整焦点/悬停反馈。
- 工作区式布局：左侧总览/商品/营销导航，外观与账户管理位于左下角；右侧顶栏只显示当前页面，右侧留白。导航侧栏、商品列表和促销列表的分隔线均可拖动并记住宽度，双击恢复自动宽度；导航拖窄后收起文字。
- 内置暖橙、蜂蜜黄、日落橙黄、湖青和鲜绿 5 套主题，可跟随系统或手动选择浅色/深色。
- 1280×800 宽屏使用列表+右侧详情，窄窗口自动切换为独立详情页。
- 视觉分析入口：macOS 从菜单栏展开原生系统菜单，Windows 从侧栏或托盘打开独立窗口。画面区域使用内置的三位学生购物演示图；初始值为店内 3 人、线上 2 单、每单 2.5 min、预计等待 2 分钟。等待时间为演示预设；调整线上单数或每单时间后改用原有单工位公式试算，不把店内人数重复计为订单。
- macOS 关闭主窗口后菜单栏入口仍保留，可从菜单重新显示商家端或退出应用。
- 首次启动从只读 seed 初始化数据；原子写入失败会回滚，损坏文件会保留时间戳副本并恢复 seed。

促销与广告仍是本机演示数据，不会发布到学生端；广告只能选择内置素材，没有上传、审核或投放功能。当前只实现主商户账号视角，子商户登录后的低权限界面尚未实现。**本阶段不连接生产 API，不修改 PHP 或数据库，也不实现申请审批、订单、库存和排队。**

视觉分析入口目前不接入摄像头或独立的 `CampuraOne_Vision_Plugin` 仓库。三个可调整数值只保留在当前菜单/窗口的内存中，重启后恢复初始值；线下订单与在制状态尚未参与估算。

## 演示账号

- 账号：`demo_merchant`
- 密码：`CampuraDemo!2026`

登录页的「使用演示账号」会自动填入并登录。该账号仅用于本机演示，不是生产认证。

## 开发和验证

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d macos
flutter build macos
```

如果工程放在 macOS File Provider 管理的目录中，签名阶段可能报告 `resource fork, Finder information, or similar detritus not allowed`。这属于目录扩展属性问题；将同一份源码复制到普通本地目录（不携带扩展属性）后构建即可。

Windows runner 已纳入工程，但 Flutter 要求在 Windows 环境中设置并构建 Windows 目标。将仓库拉取到 Windows 后执行：

```powershell
flutter doctor -v
flutter pub get
flutter run -d windows
flutter build windows
```

**macOS 构建不代表 Windows 构建已通过。** 工程包含 `.vscode/` 推荐扩展和 macOS/Windows 调试配置，可直接用 Visual Studio Code 打开本目录。

## 快捷键

| 操作 | 快捷键 |
| --- | --- |
| 新增商品 | `Ctrl/Cmd+N` |
| 定位搜索 | `Ctrl/Cmd+F` |
| 保存编辑 | `Ctrl/Cmd+S` |
| 取消编辑/返回 | `Esc` |

## 代码结构

- `lib/src/domain/`：服务器字段形状、价格精度、查询和校验。
- `lib/src/data/`：可替换的 Auth/Catalog/Marketing Repository 与原子 JSON 持久化。
- `lib/src/state/`：Riverpod 应用状态与未保存修改标记。
- `lib/src/ui/`：Material 3 桌面主题、登录、总览、商品列表/详情/编辑和营销工作台。
- `assets/demo/`：只读目录 seed 和四张内置演示图。
- `test/`：领域映射、持久化与 Widget 流程测试。

应用支持目录中会生成 `session_v1.json`、`catalog_v1.json`、`marketing_v1.json` 和 `appearance_v1.json`。未来接入后端时，保留当前领域模型和 `{code,message,data}` 响应合同，替换 Repository 实现即可。

## 许可

为保证项目正常开发与协作，本仓库当前暂时使用自定义许可：源码公开可见，便于开发、评审与教学演示；版权归 Lin Shay（LShayc1owN）所有，目的在于防止他人冒名顶替或挪用本项目及 Codex 协助产出的劳动成果。商业使用、生产部署与再分发需另行取得书面授权。

---

## English

A first-stage Flutter desktop merchant prototype for Campura One demonstrations. Windows is the formal target; the macOS runner is used for current development, preview and tests. The student Android app is also built with Flutter but is a separate application that shares neither runners nor business state with this project.

Under the commercial transition plan the merchant client is a deferred investment: the existing prototype is used for demonstrations, and further development depends on school interviews and willingness to pay.

## Current features

- Local demo login and session restore for approved merchants; persisted files never store passwords.
- Overview: product statistics, category distribution and recent updates. The main-shop / sub-shop account hierarchy lives in the bottom-left account menu.
- Products: search, category filter, management-scope filter by specific main/sub shop, sorting, detail and local create/edit/delete; a main shop maintains its direct products and manages products of its sub shops.
- Marketing workspace: create a promotion event first, then add, edit and delete its linked advertisements under the selected promotion; supports built-in asset previews for 1:1 small ads and 3:1 banners.
- Google Material 3 desktop component system: state containers, filter chips, menus, tonal buttons, responsive cards and complete focus/hover feedback.
- Workspace layout: overview/products/marketing navigation on the left with appearance and account management at the bottom left; the right top bar shows only the current page and leaves the right side blank. Dividers of the nav sidebar, product list and promotion list are draggable and remember their width, double-click restores automatic width, and a narrowed nav collapses its labels.
- Five built-in themes (warm orange, honey yellow, sunset orange, lake teal and fresh green) that can follow the system or be set to light/dark manually.
- At 1280×800 the wide layout uses list plus right-side detail; narrow windows switch to a separate detail page.
- Visual analysis entry: macOS expands a native system menu from the menu bar, Windows opens a separate window from the sidebar or tray. The picture area uses a built-in demo image of three students shopping; initial values are 3 people in store, 2 online orders, 2.5 min per order and an estimated wait of 2 minutes. The wait is a demo preset; after adjusting online orders or per-order time it uses the original single-station formula and never double-counts in-store people as orders.
- On macOS the menu bar entry survives closing the main window, and you can show the merchant app again or quit from the menu.
- First launch initialises data from a read-only seed; a failed atomic write rolls back, and a corrupted file is preserved as a timestamped copy while the seed is restored.

Promotions and advertisements are still local demo data and are never published to the student app; advertisements can only pick built-in assets and there is no upload, review or placement. Only the main-shop account view is implemented, and the low-privilege UI after a sub-shop login is not. **This stage does not connect to a production API, does not modify PHP or the database, and does not implement application/approval, orders, inventory or queues.**

The visual analysis entry currently connects neither a camera nor the separate `CampuraOne_Vision_Plugin` repository. The three adjustable values live only in the memory of the current menu/window and reset on restart; offline orders and in-progress status do not yet take part in the estimate.

## Demo account

- Username: `demo_merchant`
- Password: `CampuraDemo!2026`

"使用演示账号" on the login page fills these in and signs in automatically. This account is for local demonstration only and is not production authentication.

## Development and verification

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d macos
flutter build macos
```

If the project sits in a directory managed by macOS File Provider, the signing stage may report `resource fork, Finder information, or similar detritus not allowed`. That is a directory extended-attribute issue; copy the same source into an ordinary local directory without extended attributes and build there.

The Windows runner is included, but Flutter requires the Windows target to be configured and built on Windows. After cloning on Windows run:

```powershell
flutter doctor -v
flutter pub get
flutter run -d windows
flutter build windows
```

**A macOS build does not prove a Windows build passed.** The project includes `.vscode/` recommended extensions and macOS/Windows debug configurations, so you can open this directory directly in Visual Studio Code.

## Shortcuts

| Action | Shortcut |
| --- | --- |
| New product | `Ctrl/Cmd+N` |
| Focus search | `Ctrl/Cmd+F` |
| Save edit | `Ctrl/Cmd+S` |
| Cancel edit / back | `Esc` |

## Code structure

- `lib/src/domain/`: server field shapes, price precision, queries and validation.
- `lib/src/data/`: replaceable Auth/Catalog/Marketing repositories and atomic JSON persistence.
- `lib/src/state/`: Riverpod application state and unsaved-change markers.
- `lib/src/ui/`: Material 3 desktop theme, login, overview, product list/detail/editor and the marketing workspace.
- `assets/demo/`: read-only catalogue seed and four built-in demo images.
- `test/`: domain mapping, persistence and widget flow tests.

The app support directory will contain `session_v1.json`, `catalog_v1.json`, `marketing_v1.json` and `appearance_v1.json`. When a backend is connected later, keep the current domain models and the `{code,message,data}` response contract and simply replace the repository implementations.

## License

To keep development and collaboration working, this repository temporarily uses a custom license: the source is publicly visible for development, review and teaching demonstrations, while copyright remains with Lin Shay (LShayc1owN). The purpose is to prevent others from falsely claiming or appropriating the work of this project and of the Codex-assisted output. Commercial use, production deployment and redistribution require separate written authorization.
