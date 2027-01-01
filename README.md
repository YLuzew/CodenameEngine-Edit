# CodenameEngine-Edit

<<<<<<< ours
<<<<<<< HEAD
=======
>>>>>>> theirs
> **个人修改版。** 这是 [@恁家牢辕](https://b23.tv/QMLskcX) 做的 Codename Engine 移动端修改版，基于橙子的移动端分支改出来 —— 不是官方版本。目前以自己使用为主，后续会整理成正式发行版。
>
> 想要原版请去上游；这里的改动、问题反馈和更新节奏都以这份分支为准。
>
> **名字是临时的。** 以后可能会改，比如 **The Yuan Engine** 或 **Star Fall Engine** —— 真改了会在 README 最上面写明，仓库地址和包名尽量不动。

改动集中在 **Android 进歌加载性能**、**模组自定义 state 加载** 与 **移动端触摸板体系**，附带一条能直接出 APK 的 GitHub Actions 流水线。

上游基线：[`azmlpoh/CodenameEngine-Mobile`](https://github.com/azmlpoh/CodenameEngine-Mobile)（移动端维护者的仓库，不是官方；官方是 [`CodenameCrew/CodenameEngine`](https://github.com/CodenameCrew/CodenameEngine)）。

构建参数照它的 `.github/workflows/android.yml`。

---

## 1. 引擎改动（`source/`，原始文件留 `.orig`）

进歌比 PE / V-Slice 慢一个数量级，原因有四条，改了前三条，第四条故意没动。

### 1.1 `Paths.hx` —— 路径存在性查询缓存

`getExistingPath()` 每次先 `Assets.exists()`（Android 上是真文件系统调用），失败后按 `Flags.PATHS_UNIX_FIX` 逐段做大小写匹配，每段都调 `assetsTree.getFiles/getFolders` —— 那两个函数遍历**所有已挂载的资源库**，内部 `pushOnce` 是 O(n²)。进一首歌要查上千次路径，大部分是「本曲根本没有这个文件」的失败查询（脚本、事件、note 图集、难度变体…）。

**只缓存命中，不缓存未命中。**

```haxe
static var __existingPathCache:Map<String, String> = [];

public static function resetExistingPathCache():Void { ... }
public static function getExistingPathCacheStats():String { ... }  // Lambda.count 统计

// getExistingPath() 内部
final cacheKey = (nullFail ? "1" : "0") + "|" + prefix + path;
if (__existingPathCache.exists(cacheKey)) return __existingPathCache.get(cacheKey);
```

早期版本还缓存过未命中（`__existingPathMiss`），**已全部删除**。理由：缓存键里没有库上下文，而模组是引擎启动之后才挂载的 —— 启动期查不到的路径会被永久记死，模组挂上来以后依然返回「不存在」。只缓存命中就绕开了这个问题，代价是失败查询每次重查（这部分本来就是少数）。

### 1.2 `Chart.hx` —— 谱面解析缓存

`parse()` 无缓存时，FreeplayState 选歌解析一次，PlayState 之前又解析一次，每次完整走 json 读取 + LEGACY 逐 note 转换 + meta 二次解析 + events 读取。

```haxe
static var __chartCache:Map<String, ChartData> = [];
public static function clearChartCache():Void { ... }
private static function __parseUncached(songName:String, difficulty:String, ?variant:String) { ... 原实现 ... }
// 缓存键：songName|difficulty|variant
```

### 1.3 `AssetsLibraryList.hx` —— 缓存失效

清缓存放在 `resetAssetPathCache()` 里，**不放在 `addLibrary()` 里**：

```haxe
public function resetAssetPathCache() {
    ...
    Paths.resetExistingPathCache();
}

public function addLibrary(lib:AssetLibrary, ?tag:AssetSource, ?addTransLib:Bool = true) {
    libraries.insert(0, lib);   // 首行就是登记，前面不允许插任何可能抛异常的副作用
    ...
}
```

`addLibrary()` 是「把库登记进资产树」这个动作本身。在它前面塞清缓存调用，一旦那里抛异常，`libraries.insert` 就不会执行 —— 库压根没挂上，症状是**所有模组全黑、原版正常**。这个形状在 `9f83cf0f` 上并不存在（那版 `addLibrary()` 首行就是 insert），所以它不是黑屏的原因，但这条纪律要留着。

### 1.4 `Flags.hx` / `GlobalScript.hx`

`PATHS_CACHE_RESET_ON_SWITCH_STATE` 改成 `false`（原版是 `true`）：

```haxe
public static var PATHS_CACHE_RESET_ON_SWITCH_STATE:Bool = false;
```

`GlobalScript.hx` 里那段清缓存改成受开关控制，两个缓存一起清：

```haxe
if (Flags.PATHS_CACHE_RESET_ON_SWITCH_STATE) {
    Paths.assetsTree.resetAssetPathCache();
    Paths.resetExistingPathCache();
}
```

原来每次切 state 都清一遍，进歌时必然是冷缓存 —— 缓存等于没加。改成 `false` 之后，缓存跨 state 存活；模组重载时由 `resetAssetPathCache()` 兜底。

### 1.5 模组脚本加载（五处兜底，关键修复）

模组的内容分几类，原版只在特定布局下能找到。补完之后下面这些全都能跑。

**① `data/states/<X>.hx` 单文件 state 脚本**（`MusicBeatState.loadScript`）

原版只认 `data/states/<X>/LIB_<模组名>.hx`，指望 `ModsFolderLibrary.__parseAsset()` 把它重写成 `<X>.hx`。实测这条链路在手机上没命中（控制台一直刷 `[Y-E] create() ... MainMenuTransitionLIB.hx`），生态里也几乎没有模组这么放。

现在 LIB_ 循环跑完之后，**无条件**再试一次单文件 / 目录内首个脚本，按 `fileName` 去重：

```haxe
var plainPath = Paths.script('data/states/${scriptName}');
var plainScript = Script.create(plainPath);
if (plainScript == null || plainScript is DummyScript) {
    var found = __findModStateScript(scriptName);   // 直接扫 basePath
    if (found != null) plainScript = Script.fromString(found.code, found.path);
}
// 去重后 stateScripts.add + load
```

兜底**不能**挂在 `if (stateScripts.scripts.length == 0)` 上 —— UndertaleMix 这类模组 `LIB_` 与单文件两种布局并存，条件成立时单文件那份就整个被跳过。

**② `<模组>/source/*.hx` 裸类**（`HScript._importFailedCallback` + `__readModHx`）

模组脚本写的是 `import UndertaleText;`（不带 `source.` 前缀），`importFailedCallback` 先试 `assets/source/UndertaleText.hx`。这条要走 `Assets.exists → AssetsLibraryList → ModsFolderLibrary → 路径缓存`，任何一环登记不到就静默返回 null，import 直接失败且不抛错。

现在 `Assets` 拿不到时按物理路径直读：

```haxe
var code = Assets.exists(p) ? Assets.getText(p) : null;
if (code == null || code.length == 0) code = __readModHx('$prefix${cl.join("/")}.$hxExt');
```

`__readModHx` 剥掉 `assets/` 后按 `IModsAssetLibrary.basePath` 倒序找文件。**必须用 `basePath`**：`getLoadedMods()` 返回的 `modName` 是小写的（`loadLibraryFromFolder('$path'.toLowerCase())`），拼 `modsPath + modName` 在 Android 上大小写对不上，永远 `FileSystem.exists` 失败。

**③ `<模组>/data/global.hx`**（`GlobalScript.onModSwitch`）

原版只找 `data/global/LIB_<模组名>.hx`。单文件 `global.hx` 被 `DummyScript` 丢掉，于是模组在 `new()` 里设的 `MOD_REDIRECT_STATES` 全部丢失 —— 表现是**模组进了、但流程不对**。Starry-Night-Revelry 的 `TitleState → starry/TitleState`、`MainMenuState → starry/MainMenuInauguralState` 都写在这份文件里，丢了就跳过开场动画和自定义标题，直接落到 `modpack.ini` 单独重定向的那个 state。

```haxe
if (script is DummyScript) script = Script.create(Paths.script('data/global'));
```

**④ `AssetsLibraryList` 补 `getBytes` / `getText` 转发**

根子在这层：它 `extends lime.utils.AssetLibrary`，却没有自己的 manifest，也没 override 取内容的两个方法。lime 8 基类 `getBytes` 的兜底是 `Bytes.fromFile(getPath(id))`，而 `getPath` 也是空表 → 把 null 传给 `fromFile` 抛异常 → 调用方（`HScript.onCreate`、`_importFailedCallback`、`Chart.parse`）全包在 try/catch 里 → 异常被吞，不报错、不加载。

```haxe
public override function getBytes(id:String):lime.utils.Bytes {
    final lib = getAssetPathLibrary(id, "BINARY", BOTH);
    if (lib != null) { final bytes = lib.getBytes(id); if (bytes != null) return bytes; }
    return super.getBytes(id);
}
```

图片一直正常，是因为 `getAsset` 早就被 override 成 `getSpecificAsset` 转发了 —— 只有文本/字节这条路是断的。

**⑤ 解析前剥离 Haxe 4.3 元数据**（`HScript.__sanitizeMetadata`）

模组脚本会写 `@:bypassAccessor`（Haxe 4.3 新增），hscript 的 parser 不认识，解析阶段直接抛 `Unexpected token: @:bypassAccessor` → 整个脚本不加载 → 调用方报 `Unknown variable: createModifier`。Starry-Night-Revelry 的 descent 就炸在这。

`parseString` 之前把这批只对 Haxe 编译器有意义的元数据剥掉：`@:bypassAccessor`、`@:analyzer`、`@:nullSafety`、`@:multiType`、`@:unreflectiveAccess`、`@:deprecated`。副作用是报错行号会往前偏几行。

**排查手段**：设置 → Debug Options → **On-screen Console** 打开屏幕控制台，脚本加载链路会打这几行 ——

```
[Y-E] loadScript <State> | mods=[...] | allowed=true
[Y-E] state script <State> -> <文件名>      或   NOT FOUND
[Y-E] import fail: <类名> | tried assets/source/....hx
[Y-E] create() no file: <路径> | mods=...
```

最后一行在单文件模组上是**预期噪声**（`LIB_` 拼出来的路径本来就不存在），判成败只看前两行。

### 1.6 移动端触摸板体系（照搬 dustin-build）

原来只有 `mobile-controls`（橙子 fork，`mobile.flixel.controls`）那套 JSON 控件。现在整套搬入 [`QQQEB159/dustin-build`](https://github.com/QQQEB159/dustin-build) 的 `mobile.objects` 体系，两者并存、互不替换：

- `source/mobile/objects/`：`TouchPad` / `TouchButton` / `Hitbox` / `MobileControls` / `IMobileControls` / `Alphabet`
- `source/mobile/funkin/backend/`：`utils/MobileData`、`utils/TouchUtil`、`system/input/MobileInputManager`、`system/input/MobileInputID`、`system/MobileControlSelectSubState`
- `assets/mobile/`：`ActionModes/`、`DPadModes/`、`images/touchpad/`、`images/virtualpad/`、`images/keyboard.png`
- `assets/images/`：`alphabet.png/.xml`、`campaign_menu_UI_assets.png/.xml`（Pad-Custom 界面用）

开启方式：`project.xml` 的 `<define name="TOUCH_CONTROLS" if="mobile || web" />`，`MainState` 里调 `MobileData.init()`。

**`Controls.hx` 一行没改。** 它与 dustin 那份差异过大（513 行 vs 1056 行），整份替换会把输入层推翻；改为在 `source/mobile/flixel/controls/MobileControls.hx` 的 `checkState()` 里用 `checkTouchControls()` 桥接 `MobileInputManager`，`checkMobile("NOTE_LEFT")` 就能查到触摸板按键。

游玩方式在 设置 → Mobile → **Play Mode**（值存 `Options.mobileControlMode`，并同步进 `MobileData.mode`）：

| 值 | 名称 | 说明 |
| --- | --- | --- |
| 0 | Pad-Right | 右下角方向键（`RIGHT_FULL`） |
| 1 | Pad-Left | 左下角方向键（`LEFT_FULL`） |
| 2 | Pad-Custom | 拖动自定义，位置存进 `MobileData.save` |
| 3 | Hitbox | 判定线四键（默认） |
| 4 | Official | 照 FunkinCrew/Funkin 官方手机版的箭头布局：强制 downscroll、敌方箭头挪到左上角、整屏热区 |

拖动界面源自**旧版 Psych Engine** 的拖拽布局界面（PE 老版本那套 `MobileControlSelectSubState`）；dustin-build 里那份是 **qqqeb 自己移植**的，不是 dustin 原创。入口在设置主菜单的 **Pad Customize**（`OptionCategory.substate` 必须传函数式，传 Class 会被 `Type.createInstance(..., [name, desc])` 强塞两个构造参数）。

其余照搬的选项：`Hitbox Opacity`（0–100）、`Pad Opacity`（0–100）、`Old Pad Texture`（切 `virtualpad` 老皮）、`Hitbox Design`（noGradient / noGradientOld / gradient / hidden）、`Hitbox Position`。

`MusicBeatState` 里旧的 `addTouchPad` / `removeTouchPad` / `addTouchPadCamera`（连同 `touchPad`、`tpadCam` 字段）**已移除**，只保留橙子端那套按需挂载的 `addDPad` / `removeDPad` / `addDPadCamera` / `addButton` / `removeButton` / `addButtonCamera`。模组脚本按原名调用即可，不用再区分触摸板整体和单独按键。

**包名**：`com.yoshman29.codenameengine` → `com.luzew.codename.edit`（`project.xml` 两处 + `source/mobile/backend/MobileUtil.hx` 五处路径）。Android 视为全新应用，旧存档与模组目录要手动搬。

### 1.7 屏幕控制台（`MobileConsole.hx`）

Android 上没有可用的游戏内控制台 —— `ConsoleUI` 那一套整个在 `#if IMGUI_ENABLED` 里，而 `lime-imgui` 不在依赖表，等于永远不编译。所以另写了一个纯 openfl 的：

- 挂 `openfl.display.Sprite` 到 `FlxG.game`，不走 flixel 的 camera/state —— state 切换、报错前那一行都留得住
- 数据源是 `Logs.traceColored`，`trace` / `Logs.info` / `Logs.error` 全部进得来
- 开关：设置 → Debug Options → **On-screen Console**（`Options.mobileConsole`，默认关）
- 外观：背景图整屏拉伸、`alpha 0.42`；文字白色 + `GlowFilter` 黑描边，字号 `屏幕高 × 0.024`，保留 28 行
- 背景图 `assets/images/mobile_console_bg.png` **可以被模组覆盖**：模组放一张同名 `images/mobile_console_bg.png` 即可。图是延迟加载的 —— `install()` 跑在 `Main.hx` 的 `Paths.init()` 之前，那时模组库还没挂上，所以首帧只留占位，`show()` / `push()` 时再补

注意 `openfl.text.TextField` 用默认 TextFormat **渲染不了中文**，中文会整段消失。所以写进控制台的日志一律用纯英文。

### 未改动

每首歌扫 5 个脚本目录（`songs/<歌>/scripts`、`scripts/<难度>/`、`data/charts/`、`songs/`）+ `data/notes/<类型>` + `data/events/<事件>`，每个脚本 `HScript.hx:73` 都要 `parser.parseString()` 编译一遍。复用 hscript 的 Expr 树风险高于收益 —— 一旦出错是全游戏脚本一起挂。

**这些是引擎改动，必须重编 APK 才生效，跟 mod 热重载是两条线。**

---

## 2. Android 构建
=======
![Animated-Banner](art/branding/animated-keyart.gif)

<div align="center">

[![Release](https://img.shields.io/github/v/release/CodenameCrew/CodenameEngine?logo=github)](https://github.com/CodenameCrew/CodenameEngine/releases/latest)
[![New Commits](https://img.shields.io/github/commits-since/CodenameCrew/CodenameEngine/latest)](https://github.com/CodenameCrew/CodenameEngine/commits)
[![License](https://img.shields.io/github/license/CodenameCrew/CodenameEngine)](https://github.com/CodenameCrew/CodenameEngine/blob/main/LICENSE)
[![Downloads](https://img.shields.io/github/downloads/CodenameCrew/CodenameEngine/total)](https://github.com/CodenameCrew/CodenameEngine/releases)
[![Stars](https://img.shields.io/github/stars/CodenameCrew/CodenameEngine)](https://github.com/CodenameCrew/CodenameEngine/stargazers)
[![Issues](https://img.shields.io/github/issues/CodenameCrew/CodenameEngine)](https://github.com/CodenameCrew/CodenameEngine/issues)
[![Discord](https://img.shields.io/discord/860561967383445535?logo=discord&logoColor=white&label=Discord)](https://discord.gg/Y7hCgb27zm)<br>
[![Windows](https://img.shields.io/badge/Windows-x64-0078D4?labelColor=24292F)](https://github.com/CodenameCrew/CodenameEngine/releases)
[![MacOS](https://img.shields.io/badge/macOS-Universal-000000?logo=apple&logoColor=white&labelColor=24292F)](https://github.com/CodenameCrew/CodenameEngine/releases)
[![Linux](https://img.shields.io/badge/Linux-x64%20%7C%20ARM64-FCC624?logo=linux&logoColor=white&labelColor=24292F)](https://github.com/CodenameCrew/CodenameEngine/releases)
[![GameBanana](https://img.shields.io/badge/GameBanana-Page-FFCD00?labelColor=24292F)](https://gamebanana.com/mods/598553)
[![GameJolt](https://img.shields.io/badge/GameJolt-Page-CCFF00?logo=gamejolt&logoColor=white&labelColor=24292F)](https://gamejolt.com/games/codename-engine/1135720)
[![itch.io](https://img.shields.io/badge/itch.io-Page-FA5C5C?logo=itchdotio&logoColor=white&labelColor=24292F)](https://nex-isdumb.itch.io/codename-engine)

</div>

Codename Engine is a cross platform [Friday Night Funkin'](https://github.com/FunkinCrew/Funkin) Engine aimed at simplifying modding focusing on softcoding, along with extensibility and ease of use.<br>
It is the the official successor of the previously well known [Yoshi Engine](https://github.com/CodenameCrew/YoshiCrafterEngine).

The engine uses [HaxeFlixel](https://haxeflixel.com/) and it mainly features:
- A full scripting system with an optimized fork of [Hscript](https://lib.haxe.org/p/hscript/) (its name is [Hscript Improved](https://github.com/CodenameCrew/hscript-improved)).
- Uses forks of popular libraries tailored specifically for the engine for the goal of better optimization.
- Modding system and softcoding is as capable as source coding.
- Focuses heavily on optimization, and encourages its users to also take on optimization practices.
- Many modding tools without changing the core gameplay and the base to mod on.
- Allows modularity using addons and mods that apply on top of the core mod.
- Advanced editors which allows for possibly better experience and easiness when creating the mod.
- Advanced 3D rendering system.
- Much more...

> [!NOTE]
> Please keep in mind that, despite these differences, we do not consider our engine to be any better or worse than the others (engine wars are straight up immature and stupid!!).

<<<<<<< ours
---

> [!CAUTION]
> Codename Engine's **source code** is licensed under the [Apache 2.0 license](LICENSE):
> You're free to use and modify it, **as long as you keep the license, copyright notices, and give proper credit** when redistributing (see [NOTICE](NOTICE)).<br>
> We love open source, and we love proper credit for our hard work!
>
> **Note:** *Friday Night Funkin'* assets and trademarks remain the property of *The Funkin' Crew Inc.* (All Rights Reserved). Codename Engine's original branding and artwork are excluded from Apache 2.0.

> [!WARNING]
> Before making issues or if you need help with something, check our [website](https://codename-engine.com/).<br>
> It contains a wiki of how to mod with EXAMPLES, an API, lists of mods made with Codename Engine and more!

> [!TIP]
> Want to stay updated with this project?<br>
> Go follow our socials that you can find in our [website](https://codename-engine.com/)!

---

<img width="1080" height="146" alt="immagine" src="art/branding/logo.png" />
>>>>>>> v1.1.0

`.github/workflows/build-android.yml`。手动触发：Actions → Build Android APK → Run workflow；推 `main` 也会触发（`art/**` 和 `**/*.md` 除外）。

<<<<<<< HEAD
=======
`.github/workflows/build-android.yml`。手动触发：Actions → Build Android APK → Run workflow；推 `main` 也会触发（`art/**` 和 `**/*.md` 除外）。

>>>>>>> theirs
`concurrency` 开了 `cancel-in-progress: true`，同一个 ref 上重复触发会把前一个 run 取消 —— 看到 `cancelled` 通常就是这个，不是失败。

### 踩过的坑

**坑 1：`#if desktop` 在 CI 上恒为真**

`commandline/commands/Setup.hx:67`：

```haxe
var libFile = #if desktop "./building/libs.xml" #else './building/libs-mobile.xml' #end;
```

GitHub runner 是 Linux，`desktop` 为真，`cne setup` 装的是桌面那套依赖。参照移动端仓库的做法，直接 `haxe -cp commandline -D analyzer-optimize --run Main setup -si`（不传 `--lib`）。

**坑 2：`Compiler.getBuildTarget()` 返回 `linux`**

`commandline/commands/Compiler.hx` 按 `Sys.systemName()` 决定目标，Linux 上是 `linux`，所以 `cne release` 在 CI 里永远编桌面版。编 Android 要直接 `haxelib run lime build android`。

**坑 3（真凶）：foxlite 与 openfl old 分支互斥**

```
ERROR foxlite/lights/FoxLightData.hx:181  openfl.geom.Matrix3D has no field transformVectorToOutput
ERROR foxlite/math/FoxMathUtil.hx:358     openfl.geom.Vector3D has no field crossProductToOutput
```

| | openfl | foxlite |
|---|---|---|
| `building/libs.xml`（桌面） | `cne-openfl` ref=`old` | **不装** |
| `building/libs-mobile.xml`（Android） | `cne-openfl` ref=`old` | **装了，拉最新** |

最新 foxlite 要的两个方法只有 openfl **master** 有，`old` 分支一处都没有 —— 这个组合永远编不过。桌面不装 foxlite，所以桌面一直正常；「原来构建成功、现在不成功」是把两套清单搞混了。

处理（与移动端仓库一致）：删掉 `libs-mobile.xml` 的 foxlite 行、`project.xml` 的 `<haxelib name="foxlite" if="THREE_D_SUPPORT"/>`。源码三处引用全是条件编译，define 消失后自动跳过：

```
source/funkin/backend/system/macros/Macros.hx:28   #if foxlite
source/funkin/backend/scripting/Script.hx:77       #if (THREE_D_SUPPORT && foxlite)
source/hscript/Config.hx:26                        #if foxlite
```

`away3d` 保留。

**坑 4：上游 Releases 504 会打断 `setup-haxe`**

`krdlab/setup-haxe@v2` 从 `github.com/HaxeFoundation/neko/releases` 拉包，那个域名偶发 504，run 会在 31 秒内挂掉，报 `curl: (22) The requested URL returned error: 504`。haxe / neko 的官方下载源最终都落到 GitHub Releases，换镜像绕不开。

处理：`setup-haxe` 加 `continue-on-error: true` + `id`，失败时走 apt 源兜底：

```yaml
      - name: Haxe
        id: setup_haxe
        uses: krdlab/setup-haxe@v2
        continue-on-error: true
        with:
          haxe-version: ${{ env.HAXE_VERSION }}

      - name: Haxe 兜底（绕开 GitHub Releases 504）
        if: steps.setup_haxe.outcome == 'failure'
        run: |
          sudo apt-get update -qq
          sudo apt-get install -y haxe neko
```

**坑 5：产物签名**

CI 里加了一步 `apksigner verify --print-certs`，验不过就用仓库自带的 `key.keystore` 兜底重签（alias `psychport`）。当前产物签名：

```
V2 Signer: CN=Lily Ross, O=MobilePorting
SHA-256: c60160598c765ae2702f36e706a6214360a897038b087375c6a6520ef181a867
```

**versionCode 会递增**。手机上已装版本号更高时，系统会静默拒绝降级安装 —— 装完看着没变化，其实是没装进去。

**artifact 下载**：单连接约 20 KB/s，229 MB 要三小时。48 路 range 并发能到分钟级。三个必须遵守的点：

1. 用 API 返回的精确 `size_in_bytes` 切块 —— 同一 workflow 两次构建差几百字节，沿用旧值会让所有块错位。
2. SAS 链接 `se=` 只有约 10 分钟，**取一次链接就要把所有块跑完**，不要边取边下拖时间。
3. 合并必须按数字序 `for i in $(seq 0 47); do cat "p$i"; done`。用 `cat p*` 会按字母序把 `p10` 排在 `p2` 前，文件大小完全正确但 zip 打不开（`BadZipFile`）。

**CNE 的逻辑不在 `classes.dex`**，编译进 `lib/arm64-v8a/libApplicationMain.so`（约 94 MB）。要验证某个改动有没有真的编进 APK，抽 so 后 `strings | grep`。

---

## 3. 目录
=======
<img width="1280" height="720" alt="immagine" src="art/screenshots/mods-switcher.png" />
<img width="1280" height="720" alt="immagine" src="art/screenshots/editors-switcher.png" />
<img width="1280" height="720" alt="immagine" src="art/screenshots/charter.png" />
<img width="1280" height="720" alt="immagine" src="art/screenshots/options.png" />
<img width="1280" height="720" alt="immagine" src="art/screenshots/softcoded-options.png" />
<img width="1280" height="720" alt="immagine" src="art/screenshots/credits.png" />
<img width="1280" height="720" alt="immagine" src="art/screenshots/imgui.png" />
<img width="1280" height="720" alt="immagine" src="art/screenshots/gameplay.png" />
<img width="1280" height="720" alt="immagine" src="art/screenshots/gameover.png" />

---

> [!NOTE]
> Codename Engine as for now supports **Windows x64**, **Mac OS Universal** and **Linux (x64 & ARM64)**.<br>
> More platforms will soon come, stay tuned!<br>
> - [ ] **Web (HTML5) Support**
> - [ ] **Mobile Support**
>>>>>>> v1.1.0

完整工程，1607 个文件 / 473 MB。

<<<<<<< HEAD
```
assets/     1100 个  303M
source/      405 个  3.5M
art/          73 个  164M
building/     10 个   48K   ← 编译脚本与依赖清单
commandline/   6 个   43K   ← cne setup / build 命令实现
addons/ mods/ adb/ key.keystore/ project.xml/ shell.nix/ ...
```
=======
  - Stable builds of the engine can be found on our [Website](https://codename-engine.com/), [GameBanana](https://gamebanana.com/mods/598553), [Game Jolt](https://gamejolt.com/games/codename-engine/1135720) or our [itch.io](https://nex-isdumb.itch.io/codename-engine) pages.
  - Latest *EXPERIMENTAL* builds of the engine can be found in the [Actions](https://github.com/CodenameCrew/CodenameEngine/actions) tab (**REQUIRES A GITHUB ACCOUNT!!**) or on our [Website](https://codename-engine.com/) (**DOES NOT REQUIRE A GITHUB ACCOUNT**).
>>>>>>> v1.1.0

---

## 4. 关于这份分支

<<<<<<< ours
<<<<<<< HEAD
=======
>>>>>>> theirs
| 项 | 说明 |
| --- | --- |
| 性质 | 个人修改版（Personal build），非官方；后续整理成正式发行版 |
| 作者 | B站 [@恁家牢辕](https://b23.tv/QMLskcX) |
| 包名 | `com.luzew.codename.edit` |
| 用途 | 移动端体验（触摸板/键位布局）+ 进歌性能与模组兼容性修补 |
| 名称 | 现在叫 CodenameEngine-Edit；以后可能改名，例如 **The Yuan Engine** 或 **Star Fall Engine** |
| 反馈 | 提 issue 或 B 站留言都行；纯上游的问题请回 `azmlpoh/CodenameEngine-Mobile` 或 `CodenameCrew/CodenameEngine` |
<<<<<<< ours
=======
  Check out our [wiki](https://codename-engine.com/wiki/).
</details>
>>>>>>> v1.1.0

## 5. 改动记录

<<<<<<< HEAD
=======

## 5. 改动记录

>>>>>>> theirs
| 日期 | 内容 |
|---|---|
| 2026-11-07 | 初版：路径缓存、谱面缓存、缓存失效、foxlite 剔除、CI 出包 |
| 2026-11-08 | `Paths` 去掉未命中缓存，只留命中；`PATHS_CACHE_RESET_ON_SWITCH_STATE` 改 `false` |
| 2026-11-13 | `setup-haxe` 加 504 兜底（apt）；`MusicBeatState.loadScript` 加单文件 state 脚本兜底，修「所有模组自定义 state 黑屏」 |
| 2026-11-27 | 包名改 `com.luzew.codename.edit`；`hscript` 回调补 `isWildcard` 三参 |
| 2026-11-28 | 搬入 Psych 的 Hit Sound（全局开关 + 音量，长条不响）；APK 图标换成自己的 |
| 2026-11-29 | `FreeplayState` 三处裸 `FlxG.mouse` 加 `#if desktop`（一次触摸触发两个动作）；Pad-Custom 相机尺寸修正；搬入 `console/` 与 `ImGuiUtil`（条件编译，Android 不参与） |
| 2026-12-04 | `[IC-EDIT]` 标记统一改成 `[Y-E]`；屏幕控制台上线；`AssetsLibraryList` 补 `getBytes`/`getText` 转发（模组脚本静默失效的根因） |
| 2026-12-05 | `source/*.hx` 物理直读、`data/states` 单文件无条件兜底、`data/global.hx` 兜底（修模组流程/开场动画）；`@:bypassAccessor` 兼容；移除 `addTouchPad` 系列；控制台改全屏白字黑描边、支持模组换图；`MobileData.setModMap` 读目录前判存在（修 dustin-mod 闪退） |
<<<<<<< ours
=======
  Check out our [guide](building/README.md).
</details>

<details>
  <summary><h2>Credits</h2></summary>

  - All main Credits can be seen inside the Engine and specifically [HERE](https://github.com/CodenameCrew/CodenameEngine/graphs/contributors?all=1)
  - Credits to MaybeMaru for [flixel-animate](https://github.com/MaybeMaru/flixel-animate) (Animate Atlas support)
  - Credits to Smokey555 for the backup Animate Atlas to spritesheet code
  - Credits to MAJigsaw77 for [hxvlc](https://github.com/MAJigsaw77/hxvlc) (video cutscene/mp4 support) and [hxdiscord_rpc](https://github.com/MAJigsaw77/hxdiscord_rpc) (discord rpc integration)
  - Credits to [Ninjamuffin99](https://github.com/ninjamuffin99) and the [Funkin Crew](https://github.com/FunkinCrew) for the base game Friday Night Funkin'
</details>
>>>>>>> v1.1.0
=======
>>>>>>> theirs
