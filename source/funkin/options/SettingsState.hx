package funkin.options;

import flixel.FlxSprite;
import flixel.group.FlxSpriteGroup;
import funkin.backend.MusicBeatState;
import funkin.options.TreeMenu.ITreeOption;
import funkin.options.TreeMenu.ITreeFloatOption;
import funkin.options.categories.*;
import funkin.options.type.OptionType;
import funkin.ui.FunkinText;

/**
 * [Y-E] 新版设置界面。
 *
 * 布局照设计稿：左侧分类列 + 右侧选项行 + 底部描述条。
 * 不经过 TreeMenu / TreeMenuScreen 的默认排布（那套是「居中堆叠 + 透视位移」），
 * 只复用它的 OptionType 子类当行内容，导航、改值、子页面打开都在这里自己做。
 */
class SettingsState extends MusicBeatState {
	// 布局常量，改这里就能调版
	static inline var CAT_W:Float = 272;
	static inline var TOP_H:Float = 76;
	static inline var BOT_H:Float = 76;
	static inline var ROW_H:Float = 68;
	static inline var LIST_X:Float = CAT_W + 32;

	// 配色
	static inline var C_BG:Int = 0xFF180709;
	static inline var C_ACCENT:Int = 0xFFFF9C00;
	static inline var C_LINE:Int = 0x1AFFFFFF;

	var screens:Array<TreeMenuScreen> = [];
	var catLabels:Array<String> = [];
	var catSel:Int = 0;
	var rowSel:Int = 0;

	var catTexts:Array<FunkinText> = [];
	var titleText:FunkinText;
	var descName:FunkinText;
	var descText:FunkinText;
	var selBG:FlxSprite;

	var curScreen:TreeMenuScreen;
	var curOption:OptionType;

	override function create() {
		super.create();

		add(new FlxSprite().makeGraphic(Std.int(FlxG.width), Std.int(FlxG.height), C_BG));

		// 选中行底色：必须在 screens 之前加，不然会盖住行里的文字
		selBG = new FlxSprite(LIST_X - 24, 0).makeGraphic(Std.int(FlxG.width - LIST_X - 16), Std.int(ROW_H) - 2, 0x24FF9C00);
		add(selBG);

		// ── 分类 ──────────────────────────────
		screens = [new GameplayOptions(), new AppearanceOptions(), new MobileOptions()];
		catLabels = ['Gameplay', 'Visuals', 'Mobile'];

		for (i in 0...screens.length) {
			final s = screens[i];
			s.inputEnabled = false;  // 输入统一由本 state 处理
			s.persistentUpdate = true;
			add(s);
		}

		// 分类文字要在 screens 之后加，否则被行内容盖住
		for (i in 0...catLabels.length) {
			final t = new FunkinText(46, 0, CAT_W - 60, catLabels[i], 15, false);
			t.font = Paths.font('NotoSans');
			t.y = TOP_H + 16 + i * 42 + 12;
			t.color = 0xFFB8B0B0;
			catTexts.push(t);
			add(t);
		}

		// ── 顶部标题 ───────────────────────────
		titleText = new FunkinText(24, 22, 0, 'Settings', 22, false);
		titleText.font = Paths.font('NotoSans');
		add(titleText);

		// ── 底部描述 ───────────────────────────
		add(new FlxSprite(0, FlxG.height - BOT_H).makeGraphic(Std.int(FlxG.width), Std.int(BOT_H), 0xFF120506));
		add(new FlxSprite(0, FlxG.height - BOT_H).makeGraphic(Std.int(FlxG.width), 1, C_LINE));

		descName = new FunkinText(24, FlxG.height - BOT_H + 16, 0, '', 14, false);
		descName.font = Paths.font('NotoSans');
		descName.color = C_ACCENT;
		add(descName);

		descText = new FunkinText(24, FlxG.height - BOT_H + 38, FlxG.width - 48, '', 15, false);
		descText.font = Paths.font('NotoSans');
		descText.color = 0xFFCCC4C4;
		add(descText);


		__switchCategory(0);
	}

	/** 点哪儿算哪儿：左侧点分类，右侧点行（再点一次=确认） */
	function __pointerAt(x:Float, y:Float) {
		// 左上角：返回主菜单（手机没有 BACK 键）
		if (x < 120 && y < TOP_H) {
			CoolUtil.playMenuSFX(CANCEL);
			FlxG.switchState(new funkin.menus.MainMenuState());
			return;
		}
		// 左侧分类列
		if (x < CAT_W && y > TOP_H) {
			final i:Int = Math.floor((y - TOP_H - 16) / 42);
			if (i >= 0 && i < screens.length && i != catSel) {
				__switchCategory(i);
				CoolUtil.playMenuSFX();
			}
			return;
		}
		// 右侧行
		if (curScreen == null) return;
		for (i in 0...curScreen.length) {
			final o = curScreen.members[i];
			if (o == null || !(o is ITreeOption)) continue;
			if (y >= o.y && y <= o.y + ROW_H && x >= LIST_X - 24) {
				if (rowSel == i) (cast o : ITreeOption).select();
				else {
					rowSel = i;
					__layoutRows();
					__refreshTexts();
					CoolUtil.playMenuSFX();
				}
				return;
			}
		}
	}

	/** 上下移动，跳过 Separator 这类不可选的行 */
	function __moveRow(dir:Int) {
		if (curScreen == null || curScreen.length == 0) return;
		var i:Int = rowSel;
		for (_ in 0...curScreen.length) {
			i = FlxMath.wrap(i + dir, 0, curScreen.length - 1);
			if (curScreen.members[i] is ITreeOption) {
				rowSel = i;
				__layoutRows();
				__refreshTexts();
				CoolUtil.playMenuSFX();
				return;
			}
		}
	}

	/** 切分类：把上一个分类的行移出显示，把新的排好 */
	function __switchCategory(idx:Int) {
		if (screens.length == 0) return;
		catSel = FlxMath.wrap(idx, 0, screens.length - 1);

		for (i in 0...screens.length) {
			final s = screens[i];
			s.visible = (i == catSel);
			if (i != catSel) continue;
			curScreen = s;
		}

		rowSel = 0;
		__moveRow(1);
		__layoutRows();
		__refreshTexts();
	}

	function __layoutRows() {
		if (curScreen == null) return;
		final s = curScreen;
		for (i in 0...s.length) {
			final o = s.members[i];
			if (o == null) continue;
			o.x = LIST_X - 24;
			o.y = TOP_H + 8 + i * ROW_H;
			if (o is OptionType) (cast o : OptionType).selected = (i == rowSel);
		}
		__refreshSelectionVisual();
	}

	function __refreshSelectionVisual() {
		if (curScreen == null || curScreen.length == 0) return;
		final o = curScreen.members[rowSel];
		if (o == null) return;
		selBG.y = o.y;
		selBG.visible = true;
	}

	function __refreshTexts() {
		if (curScreen == null || curScreen.length == 0) return;
		final o = curScreen.members[rowSel];
		if (o == null || !(o is OptionType)) return;
		final ot:OptionType = cast o;
		descName.text = ot.text;
		descText.text = ot.desc == null ? '' : ot.desc;
	}

	override function update(elapsed:Float) {
		// 分类 / 行的上下移动、左右改值、确认进入
		if (curScreen != null && curScreen.length > 0) {
			if (controls.UP_P) __moveRow(-1);
			if (controls.DOWN_P) __moveRow(1);
			if (controls.LEFT_P) {
				if (curScreen.members[rowSel] is ITreeFloatOption)
					(cast curScreen.members[rowSel] : ITreeFloatOption).changeValue(-1);
				else if (curScreen.members[rowSel] is ITreeOption)
					(cast curScreen.members[rowSel] : ITreeOption).changeSelection(-1);
			}
			if (controls.RIGHT_P) {
				if (curScreen.members[rowSel] is ITreeFloatOption)
					(cast curScreen.members[rowSel] : ITreeFloatOption).changeValue(1);
				else if (curScreen.members[rowSel] is ITreeOption)
					(cast curScreen.members[rowSel] : ITreeOption).changeSelection(1);
			}
			if (controls.ACCEPT && curScreen.members[rowSel] is ITreeOption)
				(cast curScreen.members[rowSel] : ITreeOption).select();
		}

		// 触屏：手机上没有 DPad / A B 键，全部靠点
		for (tp in FlxG.touches.list)
			if (tp.justPressed) __pointerAt(tp.x, tp.y);

		// 桌面调试用鼠标
		if (FlxG.mouse.justPressed && !funkin.backend.system.Controls.instance.mobileC)
			__pointerAt(FlxG.mouse.x, FlxG.mouse.y);

		// 左右切分类（键盘调试用）
		if (FlxG.keys.justPressed.Q) __switchCategory(catSel - 1);
		if (FlxG.keys.justPressed.E) __switchCategory(catSel + 1);

		if (controls.BACK) {
			FlxG.switchState(new funkin.menus.MainMenuState());
			return;
		}

		super.update(elapsed);

		// TreeMenuScreen.update 末尾会按「居中堆叠」重排一次，
		// 这里再压回我们的左列表布局。
		__layoutRows();
	}
}
