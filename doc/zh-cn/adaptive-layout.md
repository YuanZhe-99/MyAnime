# 自适应布局

P5 共享自动或用户选择列数及设置设计分栏，见 [shared-ui.md](shared-ui.md)。

P2 使用公共导航和实际内容约束，见 [shared-ui.md](shared-ui.md)。

公共实现归属及全新克隆的接入说明见 [shared-ui.md](shared-ui.md)。

这是全应用范围内关于**布局何时可以拆分**的规则——拆成动画详情页与设置页的两栏，或拆成三个数据浏览模块、
假名页与资料库更新审阅页的多列——以及一旦可以拆分后**分几列**。另有一条更窄的规则决定**导航放在哪里**。两者都位于
[`lib/shared/utils/adaptive_layout.dart`](functions/shared/utils/adaptive_layout.md)，该模块刻意只导入
`dart:core`，因此每一个判定都可以在没有控件树的情况下直接进行单元测试。

在本文件存在之前，该规则只活在详情页自己的辅助函数里，读起来像是一条详情页专属的规则。它不是：同样的三个阈值
现在同时门控多列列表、假名页与设置页分栏，因此同一台设备在应用各处都给出同样的答案。

## 何时拆分

以下**三条全部**成立时才拆分：

| 常量 | 取值 | 含义 |
|---|---|---|
| `splitMinWidth` | `600.0` | Material 的 *medium* 宽度类；Android 的 `sw600dp`。 |
| `splitMinHeight` | `480.0` | compact 与 medium 高度类的边界。 |
| `splitMinAspect` | `0.82` | 宽度除以高度。 |

```dart
bool canSplitLayout(double width, double height) {
  if (width < splitMinWidth) return false;
  if (height < splitMinHeight) return false;
  if (height <= 0) return false;
  return width / height >= splitMinAspect;
}
```

每一个条件都有其存在的理由，且任何一条单独都不够。

### 宽高比测试是承重的那一项

**它正是这条规则不是一个单纯宽度断点的原因，而 Galaxy Z Fold 8 是它必须存在的原因。** Fold 8 展开后是 4:3 的
**横向**面板（2448 × 1848 px），因此竖持时它是 3:4——**相对其高度比它所替代的近方形 Fold 7 更窄**，尽管它更
新——而 Fold 8 Ultra 却走向了相反的方向。同一代产品展开后现在横跨约 672 到 954 逻辑像素，于是一台设备需要在
同一个宽度下给出两个不同的答案。

像素数是权威依据；逻辑像素取决于密度桶以及三星那个用户可调的**显示尺寸**设置，因此这里给出一个合理区间。

| 设备 | 内屏面板，px | 竖持宽:高 | 竖持宽度，dp | 竖持 | 横持 |
|---|---|---|---|---|---|
| Galaxy Z Fold 5 | 1812 × 2176 | 0.83 | 659–690 | 拆分 | 拆分 |
| Galaxy Z Fold 6 | 1856 × 2160 | 0.86 | 675–707 | 拆分 | 拆分 |
| Galaxy Z Fold 7 | 1968 × 2184 | 0.90 | 716–750 | 拆分 | 拆分 |
| **Galaxy Z Fold 8** | **2448 × 1848（4:3 横向）** | **0.755** | **672–704** | **单栏** | **拆分** |
| Galaxy Z Fold 8 Ultra | 2256 × 2504 | 0.90 | 820–859 | 拆分 | 拆分 |
| Pixel 9 / 10 Pro Fold | 2076 × 2152 | 0.96 | 755–791 | 拆分 | 拆分 |

`0.82` 位于 Fold 8 竖持的 `0.755` 与 Fold 7 / Fold 8 Ultra 竖持的 `0.90` 之间那道空隙的中部附近，两侧各留出
约 9% 的余量。`720` 这样的阈值会直接把 Fold 8、Fold 5 与 Fold 6 一并挡在门外；`840` 则只会剩下 Ultra。

### 宽度下限

即便在密度区间较密的一端，每一块展开面板也都至少超出 600 dp 达 59 dp，而每一块折叠状态的外屏都远在其下：
Z Fold 7 / 8 Ultra 约 360 dp，Z Fold 8 约 356–416 dp，Pixel 10 Pro Fold 约 411 dp。

### 高度下限

单靠宽高比测试会放行*又宽又矮*的视口。没有这条下限，一台折叠状态、旋转到横向的 Z Fold 8 外屏
（约 657 × 416 dp）以及一台普通手机横持（约 915 × 412 dp）都会被拆成两个逼仄的栏。Google 独立地给出了同样的
建议：对于手机或展开的翻盖机横持，窗口宽度通常是 medium 而高度是 compact，两栏布局在那里并不实用。

### 值得知道的一个后果

这条规则针对的是**形状而非设备类别**，因此 4:3 平板竖持（768 × 1024 → 0.75）与 16:10 平板竖持（0.625）同样
保持单栏，与 Fold 8 竖持完全一样。两者横持时都会拆分。

## 分几列

一旦允许拆分，列数取决于内容实际获得的宽度以及每列的最小宽度：

```dart
int columnCapacity(
  double contentWidth, {
  required double minItemWidth,
  double gap = listTileGap,
  int maxColumns = listMaxColumns,
}) => ((contentWidth + gap) / (minItemWidth + gap))
        .floor()
        .clamp(1, maxColumns);
```

这是 Google 为 feed 布局推荐的自适应最小宽度做法——在空间允许的范围内塞下尽可能多的、不低于某个最小宽度的
列——而非为每个断点写死一个列数。每个调用方带来自己内容所需要的那个最小值：

| 调用方 | 最小宽度 | 上限 | 该数字的由来 |
|---|---|---|---|
| 动画列表（`listColumnCapacity`） | `320` | 4 | 列表条目在其 40 × 56 封面、两行文字和最多两个尾部图标按钮把标题挤到无处容身之前所需要的宽度。 |
| 假名表 | `330` | 2 | 五列表格要为行标签花掉 44，因此 330 每格约留 57——与同一张表在手机单列下所得持平。 |
| 假名规则卡 | `320` | 2 | 段落式卡片；第三列会让行宽低于舒适的阅读尺度。 |
| 排行筛选下拉框 | `280` | 2 | 一个 `OutlineInputBorder` 下拉框，其最长的本地化标签是日文；再窄标签就会在箭头之前被截断。它也管着其下方的自定义区间按钮。 |
| 资料库更新卡片 | `360` | 4 | 一张提案卡自身要花 24 的内边距，卡内每一行变更还要花 24 给复选框、8 给间距、固定的 84 给字段标签。360 给带删除线的旧值、箭头与新值留下约 220，足以把常见的一对值保持在一行内。 |

`listColumnCount` 把门控与容量合起来：`canSplitLayout` 为假时返回 1，否则在用户偏好为 `listColumnsAuto` 时
返回容量，再否则返回被钳制到容量的偏好值。钳制而非拒绝，正是让在桌面端设定的偏好能在被带到折叠状态的手机上
存活下来、并在展开时回来的原因。

内容宽度是 `shellContentWidth(screenWidth)` 再减去页面自身的内边距——参见
[下面一节](#门控量屏幕容量量内容)。

| 视口 | 是否拆分 | 列表内容宽 | 动画列表列数 | 假名表列数 |
|---|---|---|---|---|
| Z Fold 8 横向 933 × 704 | 是 | 852 | 2 | 2 |
| Z Fold 8 竖向 704 × 933 | 否 | — | 1 | 1 |
| Z Fold 8 Ultra 954 × 859 / 859 × 954 | 是 | 873 / 778 | 2 / 2 | 2 / 2 |
| Pixel 10 Pro Fold 791 × 820 | 是 | 710 | 2 | 2 |
| Z Fold 7 832 × 750 / 750 × 832 | 是 | 751 / 669 | 2 / 2 | 2 / 1 |
| Z Fold 6 675 × 786 · Z Fold 5 659 × 791 | 是 | 594 / 578 | 1 / 1 | 1 / 1 |
| 平板 1024 × 768 | 是 | 943 | 2 | 2 |
| 平板 768 × 1024 | 否 | — | 1 | 1 |
| 手机横持 915 × 412 | 否 | — | 1 | 1 |
| 桌面 1600 × 900 | 是 | 1519 | 4 | 2 |

**平板横持现在得到两列动画列表，而 1.5.3 给的是三列。** 导航栏从它的 1024 中取走了 81，而剩下的 943 若分三
列则每列 306 宽——低于 320 这个最小值。变的是空间，不是规则。

条目按**从左到右、然后从上到下**排布。至于那为什么是一个基于行的构建器而非 `GridView`，见
[`functions/shared/widgets/adaptive_tile_grid.md`](functions/shared/widgets/adaptive_tile_grid.md)。

## 两块内容并排：在拆分规则之上再加一道宽度底线

有些布局需要两个问题都得到回答。统计摘要是最清楚的例子：四个状态计数压在一张 200 dp 高的趋势图之上，在 Z Fold 8
约 640 dp 的 body 里，第一行番剧出现之前就已经花掉约 340。把计数改成 2 × 2 网格放到图表旁边可以收回约 150——但
仅限于图表仍有地方作图的场合。

```dart
canSplitLayout(screenWidth, screenHeight)   // 窗口有这个形状吗？
  && useStatsSideBySide(contentWidth)       // 两块内容都放得下吗？
  && _trendData.isNotEmpty                  // 到底有没有图表？
```

`useStatsSideBySide` 是 `contentWidth >= 260 + 380 + 12`。这两个最小值分别是摘要栏（2 × 2 网格中的四张卡片，
每张约 124）与图表（32 dp 的固定 y 轴，加上约七组 50 dp 的柱）。仅有拆分规则并不够：Z Fold 5、Z Fold 6 与
Z Fold 7 竖持都能通过它，却会让图表只剩 215 到 245 dp。它们保持堆叠布局，并且不需要为此设立自己的断点——与假名
表所用的是同一道双重门控。

`statsSummaryPaneWidth` 是 `(contentWidth * 0.34).clamp(260, 360)`，且与 `settingsLeftPaneWidth` 不同，**没有
右侧上限**。任何上限都不可能生效：在门控之上，栏宽按宽度的 0.34 增长而图表按 0.66 增长，因此图表的底线在边界处
恰好被满足，往上只会更宽裕。这条不变式在 `test/adaptive_layout_test.dart` 中对整个区间做了断言，而不是靠第二个
钳制去防守。

第三个条件不是防御性的冗余。空图表渲染为 `SizedBox.shrink()`，没有它的话卡片会挤在 260 dp 的栏里、旁边是空白的
另一半，而不会退回它们的整宽一行。

**这个 2 × 2 网格是相对图表上下居中的，而不是吊在它顶端。** 1.5.5 让这一行按起始对齐，于是卡片下方留出一块显眼
的空洞：网格高约 160 逻辑像素，而图表块约 268。由于网格是较矮的那个子控件，并且是一个普通的 `SizedBox` 而非
`Expanded`，这一行的高度**就是**图表的高度，因此 `CrossAxisAlignment.center` 就是全部的修复——不需要
`IntrinsicHeight`，也不需要任何测量。`test/statistics_layout_ui_test.dart` 通过比较该栏与其所在行的矩形把它钉住。

| 视口 | 拆分 | 内容宽 | 数字与图表并排 | 栏宽 | 图表 |
|---|---|---|---|---|---|
| Z Fold 8 横向 933 × 704 | 是 | 820 | **是** | 279 | 529 |
| Z Fold 8 竖向 704 × 933 | 否 | — | 否 | — | — |
| Z Fold 8 Ultra 954 / 859 | 是 | 841 / 746 | **是** / **是** | 286 / 260 | 543 / 474 |
| Pixel 10 Pro Fold 791 × 820 | 是 | 678 | **是** | 260 | 406 |
| Z Fold 7 832 / 750 | 是 | 719 / 637 | **是** / 否 | 260 / — | 447 / — |
| Z Fold 6 675 · Z Fold 5 659 | 是 | 562 / 546 | 否 / 否 | — | — |
| 平板 1024 / 768 | 是 / 否 | 911 / — | **是** / 否 | 310 / — | 589 / — |
| 手机横持 915 × 412 | 否 | — | 否 | — | — |
| 桌面 1600 × 900 | 是 | 1487 | **是** | 360 | 1115 |

**把它挂在 `canSplitLayout` 上的代价：**手机横持于 915 × 412 保持堆叠布局，尽管它是所有视口里高度最紧缺的一个。
一条只看宽度的规则——`useNavigationRail` 所用的那条，也是下文排行筛选面板所用的那条——本可以帮到它。这里刻意
选择了全应用统一的拆分规则，以与详情页、设置页和假名页保持一致。

## 导航放在哪里

这是**第二条规则，并且刻意更窄**：

```dart
bool useNavigationRail(double screenWidth) => screenWidth >= navRailMinWidth; // 600.0
```

`useNavigationRail` 判定窗口何时宽到足以在侧边放一个 `NavigationRail`；自 1.7.2 起，外壳是否真的使用它是一项设置。
`AppSettings.navPlacement`（`NavPlacement`；**设置 › 通用 › 导航栏位置**；两种界面风格通用）有三个取值：**全部底部**（默认：每个窗口都用底栏，
宽窗口也不例外；1.7.2 之前宽窗口总是使用侧边导航栏）、**宽屏侧边**（`useNavigationRail` 为真时用侧边导航栏，窄于它时用底栏）与**全部侧边**（每个窗口都用侧边导航栏，包括手机；不推荐，因为侧边导航栏会占用内容的宽度）。外壳据此计算 `showRail`。第二项设置 `navRailOnRight`（*侧边导航栏位置*，位置不是全部底部时显示）在两种风格下都把侧边导航栏移到窗口右侧。

底栏随界面风格而定。**Expressive**（默认）显示*紧凑悬浮栏*（`_ExpressiveNavBar`，1.7.2 重新设计）：宽度就是各项的宽度、居中、与屏幕边缘留有边距的胶囊，选中的目的地在色调胶囊里并排显示图标与标签，其余只显示带提示的轮廓图标。它**悬浮在页面之上**：此时外壳使用 `Scaffold(extendBody: true)`，页面因此绘制到底栏之后，最后的内容可以滚到它的下面。当**设置 › 通用 › 界面风格**为 **Material 3** 时，底栏是经典的通栏 `NavigationBar`，内容停在其上方。显示侧边导航栏时该样式设置没有效果。

**在悬浮栏之下滚动的页面必须为它留出空间。** `navBarAwarePadding(context, padding)` 把 `MediaQuery.paddingOf(context).bottom` 加到页面自己的内边距上：有悬浮栏时那就是底栏的高度（`extendBody` 上报的值），其他情形则只是系统内边距，因此调用无害。每个应用 `shellListBottomInset` 的列表都用它包住自己的内边距（管理页的四个列表、统计页的主列表、假名页的主列表）；首页与设置不设显式内边距，它们的列表会自动获得这份内边距。外壳还把传给其子级的 `viewPadding.bottom` 抬到同一个值，因为页面自己的 `Scaffold` 按 `viewPadding` 摆放 FAB；没有这一步，FAB 会落在底栏后面。这对外壳导航器里的每个页面都成立，不只是五个标签页：设置页双栏的详情页（桌面小组件、AI、WebDAV、备份、重复检查、隐私政策、许可）同样包住自己的内边距，`SingleChildScrollView` 则把 `EdgeInsets.zero` 经由它传入，因为只有内边距为 null 的 `ListView` 才会自己加上这份内边距。位于 `ShellRoute` 之外的路由与 `rootNavigator: true` 的推入处于底栏之上。从外壳页面打开的模态底部面板（动漫操作面板）使用 `useRootNavigator: true`，因此会盖住底栏，而不是在它下面打开。

两者都由
[`shell_scaffold.dart`](functions/shared/widgets/shell_scaffold.md) 中同一份目的地列表（四个，开启假名标签时为五个）构建，
因此不可能彼此走样。侧边导航栏将其目的地**居中**（`groupAlignment: 0`）而非采用默认的顶部对齐：顶部对齐是为了让导航栏坐落
在一个前导菜单按钮或 FAB 之下，而这里两者都没有，于是这些目的地挤在一条 704 dp 高的导航栏顶端会让它整个下半
部分空着。

**这里只看宽度是刻意的，绝不可改为走 `canSplitLayout`。** 侧边导航栏不是一次拆分。它拿宽度——在这个测试通过时
总是充裕的那一维——去换高度，而高度并不充裕。它帮助最大的那个情形，恰恰是拆分规则刻意拒绝的那个：一台普通
手机横持于 915 × 412，底栏在此花掉 19% 的高度用于导航，而 915 逻辑像素的宽度闲置着。Z Fold 8 横向时窗口也
只有 704 高，同样的交换成立。

有两个后果会贯穿应用其余部分：

- `shellContentWidth(screenWidth)` 在侧边导航栏显示时减去 `navRailWidth`（81 = 80 dp 的导航栏加其 1 dp 的
  分隔线）。每一处容量都由此测量，绝不使用未经处理的屏幕宽度。
- `shellListBottomInset(screenWidth)` 在没有底栏时，把滚动页面为底栏预留的 80 dp 降到 16——否则这份预留恰好
  会在垂直空间最紧缺的时刻变成一片死区。这个 80 是 FAB 的避让空间；悬浮栏自身的高度由 `navBarAwarePadding` 叠加在其上，见上文。

**已知的近似（1.7.2）。** `shellContentWidth` 与其他宽度辅助函数仍按 `useNavigationRail(width)` 而非所选的位置计算。因此宽窗口上使用底栏时，它们会低估内容宽度约 81 dp，这是安全的（最坏少一列）；手机上使用侧边导航栏（*全部侧边*）时，它们会高估侧边导航栏那么宽的内容宽度，内容可能比容量所假设的略紧。

刻意没有做：在 1240 dp 以上使用 `NavigationDrawer`。侧边导航栏在这里直到 extra-large 都是正确的，而第三种导航
形态不值得它的代价。

## 门控量屏幕，容量量内容

`canSplitLayout` 与 `useNavigationRail` 读取 `MediaQuery.sizeOf(context)`——整块屏幕。而容量与栏宽读取内容
实际获得的宽度。这份不对称是刻意的，出于两个彼此独立的理由：

- 拿 `Scaffold` 的 body 来量拆分判定，会从高度中减去应用栏并抬高比值，把 Z Fold 8 竖持读成 `0.80` 而不是
  `0.755`，在阈值之下几乎不留余量。
- 门控问的是窗口的*形状*，而侧边导航栏并不改变形状。容量问的是还剩多少空间，而侧边导航栏对此影响甚大。

**能放进设置详情栏的页面是内容，而不是屏幕。** 详情栏原样传递窗口的 `MediaQuery`（MyApps-UI 只在折痕把栏
分开时改写其尺寸），因此这类页面不能读取 `MediaQuery.sizeOf` 来决定自己的分栏——它会看到整个窗口，实际却
只画在一半里。它要用 `LayoutBuilder` 量自己的区域。1.9.8 在 MyApps-AI 的线上来源页发现了这个问题：它按窗口
宽度 840 分栏，把编辑器挤成列表旁的一条窄带；MyApps-AI v0.6.4 改为量页面本身。对 `lib/` 和内嵌包的检索
没有发现其他可从详情栏到达、却读取窗口尺寸的页面。

## 折叠与展开

`android/app/src/main/AndroidManifest.xml` 在其 activity 的 `configChanges` 中声明了
`screenLayout|screenSize|smallestScreenSize|density`，因此折叠或展开会调整窗口尺寸而**不重启 activity**。于是
一切读取 `MediaQuery.sizeOf` 的代码都会在下一帧重新求值，这正是"设备展开时自动切换"所需要的全部——不需要生命
周期处理，也没有状态需要保存与恢复。

## 这些规则用在哪里

| 调用点 | 拆分规则 | 备注 |
|---|---|---|
| `anime_detail_page.dart` | 是 | 经由 `useDetailTwoPane`，一个转发到 `canSplitLayout` 的单行委托。 |
| `home_page.dart`、`management_page.dart`、`statistics_page.dart` | 是 | 经由 `listColumnCount`。 |
| `management_page.dart`（搜索行与视图／筛选弹窗） | 是 | `canSplitLayout` 成立时在搜索框旁内联展示季度／系列 `SegmentedButton`，并将筛选／排序面板作为居中 `Dialog`（上限 560 dp）打开；否则在搜索框旁放单个柔和色调图标按钮并打开根导航器 `ModalBottomSheet`——没有新的断点。 |
| `settings_page.dart` | 是 | 两栏：左边一级列表，右边它所通向的二级页面。 |
| `kana_page.dart` | 是 | 先由 `canSplitLayout` 门控，再看两张 330 dp 的表是否放得下。 |
| `anime_edit_page.dart` | 是 | 经由 `useDetailTwoPane`，与详情页相同。封面与两个标题字段固定在左侧；其下的一切在右侧滚动。 |
| `statistics_page.dart`（摘要） | 是 | 先由 `canSplitLayout` 门控，再由 `useStatsSideBySide` 门控；见上文。 |
| `statistics_page.dart`（排行筛选） | 否——只看宽度 | 把控件打包到一行是排布问题，不是分栏问题。 |
| `metadata_updates_page.dart` | 是 | 先由 `canSplitLayout` 门控，再由 `metaUpdateCardMinWidth` 上的 `columnCapacity` 门控。它被推到外壳**之外**，因此量的是原始窗口——不用 `shellContentWidth`，也不用 `shellListBottomInset`。 |
| `recommendations_page.dart` | 是 | 通过 `listColumnCount`，使用**首页的列数偏好**（`homeListColumns`）；本页没有自己的列数按钮（1.6.0）。它被推到外壳之外，因此量的是原始窗口：屏幕宽度就是内容宽度。 |
| `anime_episode_page.dart` | 是 | 通过 `useDetailTwoPane`（1.6.5）：季数对应表单位于宽度为 `detailLeftPaneWidth` 的左栏，正片与特典在右栏按 `episodeTileMinWidth`（360）计算 `columnCapacity` 分列。它被推到外壳之外，因此量的是原始窗口。展开的 Fold 8 横屏时表单旁保留一列分集；1400 dp 的桌面窗口得到两列。1.6.5 之前它是一个平铺列表，内边距直接设在 `ListView` 上，这在手势导航手机上还丢掉了底部安全区内边距；现在内边距位于滚动视图内部。 |
| `series_widgets.dart`（管理面板） | 是 | `showSeriesManageSheet`（1.6.0）在 `canSplitLayout` 成立时打开上限 560 × 640 的 `Dialog`，否则打开模态底部面板——没有新的断点。系列卡片本身不需要规则：它位于 `_buildDetailChildren` 中，因此由详情页自己的分栏把它放进右栏。 |
| `category_widgets.dart`（分类编辑器） | 是 | `showCategoryEditor`（1.6.0）在 `canSplitLayout` 成立时打开宽度上限 560 的 `Dialog`，否则打开模态底部面板——与系列管理面板的做法相同。分类标签本身位于 `_buildHeaderChildren` 中，因此在详情页的双栏布局中留在左栏。 |
| `shell_scaffold.dart` | 否——`useNavigationRail` | 只看宽度；见上文。 |
| `MyAppsOnlineSourcesPage`（MyApps-AI） | 否——看自身宽度 | 页面自身区域达到 840 时编辑器在列表旁（MyApps-AI v0.6.4）；从设置详情栏进入。 |

**1.5.3 在此记录的那条 `kana_page.dart` 例外已经解除。** 它曾为规则卡的双列 `Wrap` 带着自己内联的
`constraints.maxWidth >= 720`，当时被刻意放过，因为改动它会改变没有人问起过的平板竖持行为。而 1.5.4 把它接入
`columnCapacity` 之后，结果是**保住**了那个行为而非改变它：侧边导航栏使平板竖持只剩 655 dp 的规则宽度，那个
`720` 字面量会在此落空，而共用的算式则通过。

**1.5.5 作出的更正。** 本节曾在 1.5.4 之后宣称 `lib/` 中不再有第二条布局规则。那是错的：`statistics_page.dart`
仍带着一处内联的 `constraints.maxWidth < 560`，用于决定排行视图的两个自定义区间按钮是否共处一行。之所以被漏掉，
是因为得出那句结论的检索只覆盖了 1.5.4 改动过的页面，而非整棵树。它现在以与其上方筛选下拉框完全相同的方式问同
一个问题——在 `rankingFilterMinWidth` 上调用 `columnCapacity`——这把阈值从 560 移到 572，此外别无改变。把它并入
之后，那句结论便成立了：**`lib/` 中的每一处宽度判定现在都经由 `adaptive_layout.dart`。**

**1.5.6 发现的一个完全没有规则的页面。** 上面那句结论说的是已经存在的判定，而 `metadata_updates_page.dart`
一条也没有：没有 `LayoutBuilder`，没有 `MediaQuery`，也没有任何断点——提案卡永远只有一列，被拉伸到窗口有多宽
就多宽，在展开的折叠屏上每一行都是好几百逻辑像素的空白。它现在以自己的最小宽度采用与假名表格相同的双重门控。
有两点使它不同于上表中它上方的页面：它被推到外壳**之外**，因此量的是原始窗口，绝不能去减一条并不存在的侧边导航
栏，也不能为并不存在的底部栏预留空间；以及它保留了 `ListView.builder`，因此用 `adaptiveTileRow` 而不是
`adaptiveTileRows` 来组行——后者会把每一个 tile 都实例化出来，从而丢掉列表的虚拟化。

### 排行筛选面板为何分道

排行面板的两处配对都**只看宽度**，且刻意不用 `canSplitLayout`：

- 时间与类型两个下拉框从面板宽 572 dp 起共处一行（`columnCapacity`，最小宽度 280）；
- 排序依据、评分来源与升降序从 674 dp 起共处一行（`useRankingSortRow`，即 `200 + 280 + 170` 再加两个间距——
  一个下拉框加两个分段按钮，而非两个等分的一半，这正是它要单独设一个更大阈值的原因）。

把控件打包到一行问的是它们放不放得下，而不是窗口有没有分两栏的形状。若按拆分来解读，就会把手机横持排除在外，
而那里面板要花掉 412 dp 中的 244——按比例算是全应用最糟的情形，也正是配对帮助最大的那个。572 以下一切照旧，
因此手机竖持的布局与从前分毫不差。

**排序行内部的顺序在 1.5.6 变了，阈值没有变。** 1.5.5 由评分来源领头，于是一个胶囊按钮落在「时间」下拉框那条
描边的左缘之下，整行读起来像是一个下拉框被两个胶囊夹在中间。现在由排序依据领头，因此它与上方的下拉框左对齐，
两个分段按钮成组靠右。`useRankingSortRow` 是一个和，对顺序视而不见，仍是 674。

**这个一行内的顺序不会带进堆叠形态**——在那里评分来源仍然独占排序依据与升降序之上的一行。674 以下没有东西可以
对齐（排序依据本来就从左缘开始），而把评分来源放到它所控制的下拉框下方，会让人先读到「按 X 排序」，才知道 X 是
自己的评分还是某个资料库。

| 视口 | 面板宽 | 筛选行 | 排序行 | 面板高 |
|---|---|---|---|---|
| Z Fold 8 横向 933 | 820 | 是 | 是 | 244 → **124** |
| Z Fold 8 竖向 704 | 591 | 是 | 否 | 244 → **176** |
| Pixel 10 Pro Fold 791 | 678 | 是 | 是 | 244 → **124** |
| Z Fold 7 832 / 750 | 719 / 637 | 是 / 是 | 是 / 否 | **124** / **176** |
| Z Fold 6 675 · Z Fold 5 659 | 562 / 546 | 否 | 否 | 244（不变） |
| 平板 1024 / 768 | 911 / 655 | 是 | 是 / 否 | **124** / **176** |
| 手机横持 915 × 412 | 802 | 是 | 是 | 244 → **124** |
| 手机竖持 412 | 380 | 否 | 否 | 244（不变） |

## 与 Google 规范的分歧

Google 的自适应布局规范称窗口尺寸类"明确地不由设备屏幕的尺寸决定"，且"不打算用于 *isTablet* 那类逻辑"，并
指引应用依据可用宽度而非宽高比来做判断。本应用在一点上**刻意分歧**：宽高比测试。这不是疏漏。单靠宽度无法让
Fold 8 在其两个方向上给出两个不同的答案，而那个行为——横持拆分、竖持保持原本的单栏——正是这条规则存在所要
满足的需求。

其余一切都严格遵循 Google：宽度与高度下限就是它的断点，列容量就是它的 feed 规范，而 medium 宽度及以上使用
侧边导航栏是它的建议，「宽屏侧边」这一导航栏位置遵循它（自 1.7.2 起默认是每个窗口都用底栏，只需一项设置即可切换）。

## 测试

- `test/adaptive_layout_test.dart`——门控、导航栏规则、内容宽度、容量、偏好钳制、设置栏宽以及行数运算，全部
  钉在上表中每一台设备的真实逻辑像素几何上，并在注释中写明设备名，这样一次回归会说出它会弄坏的那台设备。它
  还断言 `useDetailTwoPane` 与 `canSplitLayout` 仍然一致，使这条委托无法悄然走样。
- `test/detail_layout_test.dart`——详情页的栏宽与封面尺寸。
- `test/list_columns_ui_test.dart`、`test/detail_layout_ui_test.dart`、`test/detail_header_ui_test.dart`、`test/kana_layout_ui_test.dart`、
  `test/settings_two_pane_ui_test.dart`、`test/statistics_layout_ui_test.dart`、
  `test/metadata_updates_layout_ui_test.dart` 与 `test/shell_nav_ui_test.dart`——在同样的几何下，通过真实页面
  驱动出来的渲染结果。

`flutter_test` 把其默认字体的每一个字形都渲染成一个完整的 em 方块，这会把一个标签的宽度抬高到其真实宽度的约
两倍半。这正是 `settings_two_pane_ui_test.dart` 以简体中文运行的原因：英文选项标签会在测试环境——且仅在测试
环境——撑破它们所在的行，而较短的中文标签让测试量到的是真实布局，而不是围着一个假的布局去过滤错误。

## 模型管理

本地模型管理使用可滚动的独立导航页面，不新增分栏阈值。共享模型条目使用可用内容宽度，设置父页面保留既有布局。MyAnime 在线来源管理使用共享可滚动编辑页。

资源选择页遵循 `useDetailTwoPane` 和 `detailLeftPaneWidth`。展开时左侧显示绑定与选集，右侧显示筛选与来源。折叠后合并为单列，保留选集、筛选和未提交的输入。
