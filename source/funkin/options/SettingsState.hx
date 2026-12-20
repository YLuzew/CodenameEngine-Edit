package funkin.options;
import haxe.xml.Access;
import flixel.util.typeLimit.OneOfThree;
import funkin.editors.ui.UIState;
import funkin.options.type.*;

import flixel.FlxSprite;
import flixel.group.FlxSpriteGroup;
import flixel.math.FlxPoint;
import flixel.util.FlxColor;
import funkin.backend.MusicBeatState;
import funkin.options.TreeMenu.ITreeOption;
import funkin.options.TreeMenu.ITreeFloatOption;
import funkin.options.categories.*;
import funkin.options.categories.ExperimentalOptions;
import funkin.options.type.OptionType;
import funkin.ui.FunkinText;

/**
 * [Y-E] 新版设置界面。
 *
 * 布局照设计稿：左侧分类列 + 右侧选项行 + 底部描述条。
 * 右侧控件是这里用纯色矩形画的（圆角开关 / 细滑条 / 右侧当前值），
 * 不复用原版 checkboxThingie 与 menus/options/slider 那两套位图素材 ——
 * 它们是为 120px 行设计的，缩到 68px 会变成另一个东西。
 *
 * 交互全部走触摸：点分类切换、点行选中/确认、点滑条按比例改值、左上角返回。
 */
class SettingsState extends MusicBeatState {
	// 布局
	static inline var CAT_W:Float = 272;
	static inline var TOP_H:Float = 76;
	static inline var BOT_H:Float = 76;
	static inline var ROW_H:Float = 68;
	public static inline var LIST_X:Float = CAT_W + 32;
	static inline var CAT_ROW:Float = 42;
	static inline var CAT_TOP:Float = 16;

	// 配色（来自设计稿）
	static inline var C_BG:Int = 0xFF180709;
	static inline var C_ACCENT:Int = 0xFFFF9C00;
	static inline var C_LINE:Int = 0x1AFFFFFF;
	static inline var C_VAR:Int = 0xFFB8B0B0;
	static inline var C_LABEL:Int = 0xFFCFC7C7;
	static inline var C_VALUE:Int = 0xFF9A9090;

	/** 实际屏幕宽 / 设计稿 1280。手机是 2400x1080，不缩放的话整页会显得又小又散 */
	public static var S:Float = 1;

	var screens:Array<TreeMenuScreen> = [];
	// 分类名与 screens 一一对应；值为 null 的格子是 substate 页，点开单独弹
	var catLabels:Array<String> = [];
	var catSel:Int = 0;
	var rowSel:Int = 0;

	var catTexts:Array<FunkinText> = [];
	var catCounts:Array<FunkinText> = [];
	var catDots:Array<FlxSprite> = [];
	var catBG:FlxSprite;
	var rows:Array<RowView> = [];
	var selBG:FlxSprite;

	var titleText:FunkinText;
	var backBtn:FlxSprite;
	var resetBtn:FlxSprite;
	var searchBox:FlxSprite;
	var searchText:FunkinText;
	var resetText:FunkinText;
	var backText:FunkinText;
	var descName:FunkinText;
	var descText:FunkinText;

	var curScreen:TreeMenuScreen;
	/** 子页面栈（Gameplay 里的 Advanced 这类），parent 为 null 时走这里 */
	var stack:Array<{label:String, screen:TreeMenuScreen}> = [];
	var _needStripControls:Bool = false;

	// 滚动
	// 搜索
	var searchQuery:String = "";
	var searchField:openfl.text.TextField;
	var searching:Bool = false;

	var scrollY:Float = 0;
	var dragTouch:flixel.input.touch.FlxTouch;
	var dragStartY:Float = 0;
	var dragStartScroll:Float = 0;
	var dragMoved:Bool = false;
	var dragMouse:FlxPoint;

	public static var instance:SettingsState;

	override function create() {
		super.create();
		instance = this;

		// CNE 用 FunkinRatioScaleMode 把 1280x720 等比拉到屏幕，
		// 逻辑坐标本来就是 1280 宽，这里不再按 FlxG.width 缩放。
		S = 1;

		_needStripControls = true;

		add(new FlxSprite().makeGraphic(Std.int(FlxG.width), Std.int(FlxG.height), C_BG));
		final bgGlow = new FlxSprite().loadGraphic(Paths.image('ui/settings/bg_glow'));
		bgGlow.setGraphicSize(Std.int(FlxG.width), Std.int(FlxG.height));
		bgGlow.updateHitbox();
		bgGlow.alpha = 0.9;
		add(bgGlow);

		// 分类选中底
		catBG = new FlxSprite(0, (TOP_H + CAT_TOP) * S).makeGraphic(Std.int(CAT_W * S), Std.int(CAT_ROW * S), 0x26FF9C00);
		add(catBG);

		// 行选中底
		selBG = new FlxSprite((LIST_X - 24) * S, 0).makeGraphic(Std.int((FlxG.width / S - LIST_X - 16) * S), Std.int((ROW_H - 2) * S), 0x24FF9C00);
		add(selBG);

		screens = [new GameplayOptions(), new AppearanceOptions(), new MobileOptions(), new MiscOptions()];
		catLabels = ['Gameplay', 'Visuals', 'Mobile', 'Misc'];

		// 开了 dev 才显示 Debug
		if (Options.devMode) {
			screens.push(new DebugOptions());
			catLabels.push('Debug');
		}

		// 语言
		#if TRANSLATIONS_SUPPORT
		screens.push(new LanguageOptions());
		catLabels.push('Language');
		#end

		// 实验性
		screens.push(new ExperimentalOptions());
		catLabels.push('Experimental');

		// Controls / Adjust Combo 是 substate 页面：占位 null，点开单独弹
		screens.push(null); catLabels.push('Controls');
		screens.push(null); catLabels.push('Adjust Combo');
		for (s in screens) {
			if (s == null) continue;
			s.inputEnabled = false;
			s.visible = false;
			// FlxSpriteGroup 的 visible 只作用于组自身，成员要逐个关，
			// 否则会看到原版 Alphabet 那套大字盖在我们自己的行上面。
			for (m in s.members) if (m != null) m.visible = false;
			add(s);
		}

		// 顶栏
		titleText = __text(24 * S, 22 * S, 'Settings', Std.int(22 * S), 0xFFFFFFFF);
		// 顶栏分割线
		add(new FlxSprite(0, TOP_H * S - 1).makeGraphic(Std.int(FlxG.width), 1, C_LINE));

		// 左上：返回（圆角图标按钮）
		backBtn = new FlxSprite(20 * S, 20 * S).loadGraphic(Paths.image('ui/settings/btn_bg'));
		backBtn.setGraphicSize(Std.int(40 * S), Std.int(36 * S));
		backBtn.updateHitbox();
		add(backBtn);
		backText = __text(backBtn.x + 14 * S, backBtn.y + 8 * S, '<', Std.int(15 * S), 0xFFD8D0D0);

		// 右上：Reset to default
		resetBtn = new FlxSprite(0, 20 * S).loadGraphic(Paths.image('ui/settings/btn_bg'));
		resetBtn.setGraphicSize(Std.int(150 * S), Std.int(36 * S));
		resetBtn.updateHitbox();
		resetBtn.x = 1240.0 - resetBtn.width;
		add(resetBtn);
		resetText = __text(resetBtn.x + 16 * S, resetBtn.y + 8 * S, 'Reset to default', Std.int(14 * S), 0xFFD8D0D0);

		// 搜索框（视觉占位，点开暂无输入）
		searchBox = new FlxSprite(0, 20 * S).loadGraphic(Paths.image('ui/settings/search_bg'));
		searchBox.setGraphicSize(Std.int(300 * S), Std.int(36 * S));
		searchBox.updateHitbox();
		searchBox.x = 120 * S;
		add(searchBox);
		searchText = __text(searchBox.x + 16 * S, searchBox.y + 8 * S, 'Search settings', Std.int(14 * S), 0xFF7E7474);

		// 分类
		for (i in 0...catLabels.length) {
			final y = (TOP_H + CAT_TOP + i * CAT_ROW) * S;
			final t = __text(46 * S, y + 12 * S, catLabels[i], Std.int(15 * S), C_LABEL);
			catTexts.push(t);

			// 右侧数量
			final cnt:Int = (screens[i] != null) ? Std.int(screens[i].length) : 0;
			final c = __text(CAT_W * S - 40 * S, y + 13 * S, Std.string(cnt), Std.int(12 * S), 0xFF6E6464);
			catCounts.push(c);
			final d = new FlxSprite(26 * S, y + 19 * S);
			d.makeGraphic(Std.int(6 * S), Std.int(6 * S), C_ACCENT);
			d.visible = false;
			catDots.push(d);
			add(d);
		}

		// 底部描述
		add(new FlxSprite(0, FlxG.height - BOT_H).makeGraphic(Std.int(FlxG.width), Std.int(BOT_H), 0xFF120506));
		add(new FlxSprite(0, FlxG.height - BOT_H).makeGraphic(Std.int(FlxG.width), 1, C_LINE));
		descName = __text(24 * S, FlxG.height - BOT_H * S + 16 * S, '', Std.int(14 * S), C_ACCENT);
		descText = __text(24 * S, FlxG.height - BOT_H * S + 38 * S, '', Std.int(15 * S), 0xFFCCC4C4);
		descText.fieldWidth = FlxG.width - 48;

		__switchCategory(0);
	}

	function __text(x:Float, y:Float, txt:String, size:Int, color:Int):FunkinText {
		final t = new FunkinText(x, y, 0, txt, size, false);
		t.font = Paths.font('HarmonyOS_Sans.ttf');
		t.color = color;
		add(t);
		return t;
	}

	// ── 分类 ──────────────────────────────────
	function __switchCategory(idx:Int) {
		if (screens.length == 0) return;
		catSel = FlxMath.wrap(idx, 0, catLabels.length - 1);

		// substate 页：直接弹出，不切列表
		if (screens[catSel] == null) {
			catBG.y = (TOP_H + CAT_TOP + catSel * CAT_ROW) * S;
			for (i in 0...catTexts.length) {
				catTexts[i].color = (i == catSel) ? 0xFFFFFFFF : C_LABEL;
				catDots[i].visible = (i == catSel);
			}
			__openSub(catLabels[catSel]);
			return;
		}

		curScreen = screens[catSel];

		catBG.y = (TOP_H + CAT_TOP + catSel * CAT_ROW) * S;
		for (i in 0...catTexts.length) {
			catTexts[i].color = (i == catSel) ? 0xFFFFFFFF : C_LABEL;
			if (i < catCounts.length) catCounts[i].color = (i == catSel) ? 0xFFB8A080 : 0xFF6E6464;
			catDots[i].visible = (i == catSel);
		}

		rowSel = 0;
		__rebuildRows();
	}

	/** 子页面总入口：先看是不是 substate，再走列表页 */
	public function enterSubPage(which:String) {
		final st = funkin.backend.MusicBeatState.instance;
		// 进二级界面不能把触摸板带出来
		#if TOUCH_CONTROLS
		removeDPad();
		removeButton();
		#end
		switch (which) {
			case 'Pad Customize':
				// 这个界面在 #if TOUCH_CONTROLS 里，桌面构建没有它
				#if TOUCH_CONTROLS
				if (st != null) st.openSubState(new mobile.funkin.backend.system.MobileControlSelectSubState());
				#end
				return;
			case 'Adjust Combo':
				if (st != null) st.openSubState(new funkin.options.AdjustComboSubState());
				return;
		}
		pushSubPage(which);
	}

	/** 进子页面：把它压到栈顶、当成新的列表来源 */
	public function pushSubPage(which:String) {
		var scr:TreeMenuScreen = null;
		switch (which) {
			case 'Advanced':
				// [Y-E] 同一个 "Advanced" 在三个分类里指向三个不同页面。
				// 这些类都是文件里的非主类，编译期拿不到类型，只能运行时解析。
				var clsName:String = 'funkin.options.categories.AdvancedGameplayOptions';
				if (curScreen != null) {
					if (Std.isOfType(curScreen, AppearanceOptions))
						clsName = 'funkin.options.categories.AdvancedAppearanceOptions';
					else if (Std.isOfType(curScreen, MobileOptions))
						clsName = 'funkin.options.categories.AdvancedMobileOptions';
				}
				final cls = Type.resolveClass(clsName);
				if (cls != null) scr = Type.createInstance(cls, []);
				else return;
		}
		if (scr == null) return;

		scr.inputEnabled = false;
		scr.visible = false;
		for (m in scr.members) if (m != null) m.visible = false;
		add(scr);

		#if TOUCH_CONTROLS
		removeDPad();
		removeButton();
		#end
		stack.push({label: which, screen: scr});
		curScreen = scr;
		catBG.visible = false;
		for (t in catTexts) t.visible = false;
		for (d in catDots) d.visible = false;
		titleText.text = which;
		scrollY = 0;
		rowSel = 0;
		__rebuildRows();
	}

	/** 退一层：有子页面先退子页面 */
	public function popSubPage():Bool {
		if (stack.length == 0) return false;
		final top = stack.pop();
		top.screen.destroy();
		curScreen = screens[catSel];
		catBG.visible = true;
		for (t in catTexts) t.visible = true;
		titleText.text = 'Settings';
		scrollY = 0;
		rowSel = 0;
		__rebuildRows();
		return true;
	}

	/** 打开搜索：起一个透明的原生 TextField 拉软键盘，边打边过滤 */
	function __openSearch() {
		if (searching) { __closeSearch(); return; }
		searching = true;

		searchField = new openfl.text.TextField();
		searchField.type = openfl.text.TextFieldType.INPUT;
		searchField.text = searchQuery;
		searchField.width = 1;
		searchField.height = 1;
		searchField.x = -200;
		searchField.y = -200;
		searchField.textColor = 0xFFFFFF;
		searchField.background = false;
		searchField.needsSoftKeyboard = true;

		openfl.Lib.current.stage.addChild(searchField);
		openfl.Lib.current.stage.focus = searchField;
		searchField.setSelection(0, searchQuery.length);
		#if (openfl >= "9.0.0") searchField.requestSoftKeyboard(); #end

		searchField.addEventListener(openfl.events.Event.CHANGE, __onSearchChange);

		searchText.text = searchQuery == "" ? "Type to filter..." : searchQuery;
		searchText.color = 0xFFFFFFFF;
	}

	function __closeSearch() {
		searching = false;
		if (searchField != null) {
			searchField.removeEventListener(openfl.events.Event.CHANGE, __onSearchChange);
			if (searchField.parent != null) searchField.parent.removeChild(searchField);
			searchField = null;
		}
		searchText.text = searchQuery == "" ? "Search settings" : searchQuery;
		searchText.color = 0xFF7E7474;
	}

	function __onSearchChange(_) {
		if (searchField == null) return;
		searchQuery = searchField.text;
		searchText.text = searchQuery == "" ? "Type to filter..." : searchQuery;
		rowSel = 0;
		scrollY = 0;
		__rebuildRows();
	}

	/** Reset to default：把设置恢复成 Options 的出厂值（不碰模组与存档） */
	function __resetDefaults() {
		CoolUtil.playMenuSFX(CONFIRM);
		final fresh = Type.createEmptyInstance(funkin.options.Options);
		for (f in Type.getInstanceFields(funkin.options.Options)) {
			if (f.indexOf('__save') == 0 || f == 'devMode') continue;
			final v:Dynamic = Reflect.field(fresh, f);
			if (v == null) continue;
			if (Std.isOfType(v, Bool) || Std.isOfType(v, Int) || Std.isOfType(v, Float) || Std.isOfType(v, String))
				Reflect.setField(Options, f, v);
		}
		__rebuildRows();
		descText.text = 'Settings restored to defaults.';
	}

	function __openSub(which:String) {
		final st = funkin.backend.MusicBeatState.instance;
		if (st == null) return;
		switch (which) {
			case 'Controls':
				st.openSubState(new funkin.options.keybinds.KeybindsOptions());
			case 'Adjust Combo':
				st.openSubState(new funkin.options.AdjustComboSubState());
		}
	}

	// ── 行 ────────────────────────────────────
	function __rebuildRows() {
		for (r in rows) r.destroy();
		rows = [];
		if (curScreen == null) return;

		var vi:Int = 0;
		for (i in 0...curScreen.length) {
			final o = curScreen.members[i];
			if (o == null || !(o is OptionType)) continue;
			final ot:OptionType = cast o;

			// 搜索过滤：标签或变量名命中才保留
			if (searchQuery != "") {
				final q = searchQuery.toLowerCase();
				final nm:String = (Reflect.field(ot, 'optionName') == null) ? "" : Std.string(Reflect.field(ot, 'optionName')).toLowerCase();
				final lb:String = (ot.text == null) ? "" : ot.text.toLowerCase();
				if (lb.indexOf(q) < 0 && nm.indexOf(q) < 0) continue;
			}

			final r = new RowView(vi, ot);
			r.y = (TOP_H + 8 + vi * ROW_H) * S - scrollY;
			rows.push(r);
			add(r);
			vi++;
		}

		rowSel = 0;
		__refreshSelection();
	}

	/** 列表可滚范围：内容高 - 可视区高 */
	function __maxScroll():Float {
		if (rows.length == 0) return 0;
		final contentH:Float = (rows.length * ROW_H + 8) * S;
		final viewH:Float = FlxG.height - (TOP_H + BOT_H) * S;
		return Math.max(0, contentH - viewH);
	}

	function __applyScroll() {
		scrollY = Math.max(0, Math.min(__maxScroll(), scrollY));
		for (i in 0...rows.length) rows[i].y = (TOP_H + 8 + i * ROW_H) * S - scrollY;
		if (rows.length > 0) selBG.y = rows[rowSel].y;
	}

	function __refreshSelection() {
		for (i in 0...rows.length) rows[i].setSelected(i == rowSel);
		if (rows.length == 0) return;
		final r = rows[rowSel];
		selBG.y = r.y;
		selBG.visible = true;
		descName.text = r.title;
		descText.text = r.descText;
	}

	function __moveRow(dir:Int) {
		if (rows.length == 0) return;
		rowSel = FlxMath.wrap(rowSel + dir, 0, rows.length - 1);
		__refreshSelection();
		CoolUtil.playMenuSFX();
	}

	// ── 输入 ──────────────────────────────────
	function __pointerAt(x:Float, y:Float) {
		// 左上角返回
		if (searching) { __closeSearch(); return; }

		if (backBtn != null && x >= backBtn.x - 8 && x <= backBtn.x + backBtn.width + 8
			&& y >= backBtn.y - 8 && y <= backBtn.y + backBtn.height + 8) {
			CoolUtil.playMenuSFX(CANCEL);
			if (popSubPage()) return;
			FlxG.switchState(new funkin.menus.MainMenuState());
			return;
		}
		// 分类
		if (x < CAT_W * S && y > TOP_H * S) {
			final i:Int = Math.floor((y - (TOP_H + CAT_TOP) * S) / (CAT_ROW * S));
			if (i >= 0 && i < screens.length && i != catSel) {
				__switchCategory(i);
				CoolUtil.playMenuSFX();
			}
			return;
		}
		// 行
		for (i in 0...rows.length) {
			final r = rows[i];
			if (y < r.y || y > r.y + ROW_H * S) continue;
			if (x < (LIST_X - 24) * S) continue;

			// 先给拖滑条机会（右半区）
			if (r.trySlide(x)) {
				rowSel = i;
				__refreshSelection();
				return;
			}
			if (rowSel == i) r.activate();
			else {
				rowSel = i;
				__refreshSelection();
				CoolUtil.playMenuSFX();
			}
			return;
		}
	}

	override function update(elapsed:Float) {
		// 手机上不要虚拟按键：全部走触摸。放在第一帧做，
		// 因为 create() 时 mobileManager 的 sprite 可能还没挂到 state 上。
		if (_needStripControls) {
			_needStripControls = false;
			#if TOUCH_CONTROLS
			removeDPad();
			removeButton();
			#end
		}

		// 触摸：按下记起点，拖动滚动，松手若几乎没动才算点击
		for (tp in FlxG.touches.list) {
			if (tp.justPressed) {
				dragTouch = tp;
				dragStartY = tp.y;
				dragStartScroll = scrollY;
				dragMoved = false;
			}
		}
		if (dragTouch != null) {
			if (dragTouch.pressed || dragTouch.justReleased) {
				final dy:Float = dragTouch.y - dragStartY;
				if (Math.abs(dy) > 12 * S) dragMoved = true;
				if (dragMoved) {
					scrollY = dragStartScroll - dy;
					__applyScroll();
				}
				if (dragTouch.justReleased) {
					if (!dragMoved) __pointerAt(dragTouch.x, dragStartY);
					dragTouch = null;
				}
			}
		}

		// 桌面：鼠标同样一套
		if (FlxG.mouse.justPressed && !funkin.backend.system.Controls.instance.mobileC) {
			dragMouse = FlxPoint.get(FlxG.mouse.x, FlxG.mouse.y);
			dragStartY = FlxG.mouse.y;
			dragStartScroll = scrollY;
			dragMoved = false;
		}
		if (dragMouse != null && FlxG.mouse.pressed) {
			final dy:Float = FlxG.mouse.y - dragStartY;
			if (Math.abs(dy) > 12 * S) dragMoved = true;
			if (dragMoved) {
				scrollY = dragStartScroll - dy;
				__applyScroll();
			}
		}
		if (dragMouse != null && FlxG.mouse.justReleased) {
			if (!dragMoved) __pointerAt(dragMouse.x, dragMouse.y);
			dragMouse = null;
		}

		super.update(elapsed);
	}
}

/**
 * 一行：变量名小字 + 标签 + 右侧控件（开关 / 滑条+当前值 / 箭头）
 * 控件全是纯色矩形画的。
 */
class RowView extends FlxSpriteGroup {
	static inline var W_SW:Int = 38;
	static inline var H_SW:Int = 21;
	static inline var W_BAR:Int = 140;
	static inline var H_BAR:Int = 5;
	static inline var RIGHT_PAD:Float = 40;

	public var title:String;
	public var descText:String;

	var option:OptionType;
	var kind:String;   // bool | num | text
	var optionName:String;

	var label:FunkinText;
	var varText:FunkinText;
	var valueText:FunkinText;
	var chev:FunkinText;

	var sw:FlxSprite;
	var knob:FlxSprite;
	var barBg:FlxSprite;
	var barFill:FlxSprite;
	var minusBtn:FunkinText;
	var plusBtn:FunkinText;

	public function new(index:Int, o:OptionType) {
		super();
		option = o;
		title = o.text;
		descText = o.desc == null ? '' : o.desc;

		// 取字段名与类型
		optionName = Reflect.field(o, 'optionName');
		// 用类型判断，比 Reflect.hasField 稳（属性在编译后不一定是字段）
		kind = 'text';
		if (Std.isOfType(o, funkin.options.type.Checkbox)) kind = 'bool';
		else if (Std.isOfType(o, funkin.options.type.SliderOption) || Std.isOfType(o, funkin.options.type.NumOption))
			kind = 'num';
		else if (Std.isOfType(o, funkin.options.type.ArrayOption)) kind = 'array';

		// 变量名
		varText = new FunkinText(0, 8 * SettingsState.S, 0, optionName == null ? '' : optionName, Std.int(12 * SettingsState.S), false);
		varText.font = Paths.font('HarmonyOS_Sans.ttf');
		varText.color = 0xFFB8B0B0;
		add(varText);

		// 标签
		label = new FunkinText(0, 26 * SettingsState.S, 0, title, Std.int(20 * SettingsState.S), false);
		label.font = Paths.font('HarmonyOS_Sans.ttf');
		label.color = 0xFFCFC7C7;
		add(label);

		// 右侧
		if (kind == 'bool') {
			// 素材是预先画好放进 assets 的（不是运行时现画），抗锯齿和圆角都定了
			sw = new FlxSprite().loadGraphic(Paths.image('ui/settings/switch_off'));
			sw.setGraphicSize(Std.int(W_SW * SettingsState.S), Std.int(H_SW * SettingsState.S));
			sw.updateHitbox();
			add(sw);
			knob = new FlxSprite().loadGraphic(Paths.image('ui/settings/knob'));
			knob.setGraphicSize(Std.int(15 * SettingsState.S), Std.int(15 * SettingsState.S));
			knob.updateHitbox();
			add(knob);
		} else if (kind == 'num') {
			valueText = new FunkinText(0, 24, 0, '', 15, false);
			valueText.font = Paths.font('HarmonyOS_Sans.ttf');
			valueText.color = 0xFF9A9090;
			add(valueText);

			barBg = new FlxSprite().loadGraphic(Paths.image('ui/settings/bar_bg'));
			barBg.setGraphicSize(Std.int(W_BAR * SettingsState.S), Std.int(H_BAR * SettingsState.S));
			barBg.updateHitbox();
			add(barBg);
			minusBtn = new FunkinText(0, 24 * SettingsState.S, 0, '-', Std.int(17 * SettingsState.S), false);
			minusBtn.font = Paths.font('HarmonyOS_Sans.ttf');
			minusBtn.color = 0xFF9A9090;
			add(minusBtn);

			plusBtn = new FunkinText(0, 24 * SettingsState.S, 0, '+', Std.int(17 * SettingsState.S), false);
			plusBtn.font = Paths.font('HarmonyOS_Sans.ttf');
			plusBtn.color = 0xFF9A9090;
			add(plusBtn);

			barFill = new FlxSprite().loadGraphic(Paths.image('ui/settings/bar_fill'));
			barFill.setGraphicSize(Std.int(W_BAR * SettingsState.S), Std.int(H_BAR * SettingsState.S));
			barFill.updateHitbox();
			barFill.origin.set(0, 2.5);   // 从左往右拉伸，圆角不跑位
			add(barFill);
		} else if (kind == 'array') {
			valueText = new FunkinText(0, 24, 0, '', 16, false);
			valueText.font = Paths.font('HarmonyOS_Sans.ttf');
			valueText.color = 0xFFD8D0D0;
			add(valueText);

			chev = new FunkinText(0, 22, 0, '›', 18, false);
			chev.font = Paths.font('HarmonyOS_Sans.ttf');
			chev.color = 0xFF8A8080;
			add(chev);

			// 设计稿里 array 行只有右箭头，向左切改成点值本身
		} else {
			// 普通文本行（子页面入口 / 只读信息）：右侧值 + 箭头
			valueText = new FunkinText(0, 24, 0, '', 15, false);
			valueText.font = Paths.font('HarmonyOS_Sans.ttf');
			valueText.color = 0xFF9A9090;
			add(valueText);

			chev = new FunkinText(0, 22, 0, '›', 18, false);
			chev.font = Paths.font('HarmonyOS_Sans.ttf');
			chev.color = 0xFF6E6464;
			add(chev);
		}

		__layoutX();
		__sync();
	}

	function __layoutX() {
		final baseX:Float = SettingsState.LIST_X * SettingsState.S;
		varText.x = baseX;
		label.x = baseX;

		if (kind == 'bool') {
			// 设计稿基准：右边缘 1240（1280 - 40）
			sw.x = 1240.0 - (W_SW + 24) * SettingsState.S;
			sw.y = 16 * SettingsState.S;
			knob.x = sw.x + (__boolValue() ? 20 : 3) * SettingsState.S;
			knob.y = 19 * SettingsState.S;
		} else if (kind == 'num') {
			final right:Float = 1240.0;
			final plusW:Float = 26 * SettingsState.S;

			if (plusBtn != null) {
				plusBtn.x = right - plusW;
				plusBtn.y = 22 * SettingsState.S;
			}

			barBg.x = right - plusW - 10 * SettingsState.S - W_BAR * SettingsState.S;
			barBg.y = 28 * SettingsState.S;

			// barFill 之前漏了定 x，一直挂在组原点，所以橙条跑到左上角
			barFill.x = barBg.x;
			barFill.y = 28 * SettingsState.S;

			if (minusBtn != null) {
				minusBtn.x = barBg.x - 10 * SettingsState.S - plusW;
				minusBtn.y = 22 * SettingsState.S;
			}

			valueText.x = barBg.x - 96 * SettingsState.S;
			valueText.fieldWidth = 88 * SettingsState.S;
			valueText.alignment = 'right';
			__syncBar();
		} else if (kind == 'array') {
			chev.x = 1240.0 - 4 * SettingsState.S;
			valueText.x = chev.x - 260 * SettingsState.S;
			valueText.fieldWidth = 240 * SettingsState.S;
			valueText.alignment = 'right';
			__syncArray();
		} else {
			valueText.x = 1240.0 - 210 * SettingsState.S;
			valueText.fieldWidth = 180 * SettingsState.S;
			valueText.alignment = 'right';
			chev.x = 1240.0 + 4;
		}
	}

	function __boolValue():Bool {
		if (optionName == null) return false;
		final v = Reflect.field(Options, optionName);
		return v == true;
	}

	function __numValue():Float {
		if (optionName == null) return 0;
		final v = Reflect.field(Options, optionName);
		return v == null ? 0 : cast v;
	}

	function __sync() {
		if (kind == 'bool') {
			final on:Bool = __boolValue();
			sw.loadGraphic(Paths.image(on ? 'ui/settings/switch_on' : 'ui/settings/switch_off'));
			knob.x = sw.x + (on ? 20 : 3) * SettingsState.S;
		} else if (kind == 'num') {
			__syncBar();
		} else if (kind == 'array') {
			__syncArray();
		} else {
			valueText.text = '';
			chev.visible = true;
		}
	}

	function __syncArray() {
		final disp:Dynamic = Reflect.field(option, 'displayOptions');
		final rawSel:Dynamic = Reflect.field(option, 'currentSelection');
		if (disp == null || rawSel == null) return;
		final arr:Array<String> = cast disp;
		final sel:Int = cast rawSel;
		if (sel < 0 || sel >= arr.length) return;
		valueText.text = arr[sel];
	}

	function __syncBar() {
		final min:Float = Reflect.field(option, 'min');
		final max:Float = Reflect.field(option, 'max');
		final v:Float = __numValue();
		final r:Float = (max > min) ? Math.max(0, Math.min(1, (v - min) / (max - min))) : 0;

		barFill.scale.set(Math.max(0.001, r), 1);
		barFill.visible = r > 0.01;

		// 当前值文本
		valueText.text = (max <= 1.001 && min >= -0.001)
			? '${Std.int(Math.round(v * 100))}%'
			: '${Std.int(v)}';
	}

	public function setSelected(v:Bool) {
		label.color = v ? 0xFFFFFFFF : 0xFFCFC7C7;
		if (v) label.text = title; else label.text = title;
	}

	public function activate() {
		if (kind == 'bool') {
			if (optionName != null) {
				final nv:Bool = !__boolValue();
				Reflect.setField(Options, optionName, nv);
				CoolUtil.playMenuSFX(nv ? CHECKED : UNCHECKED);
			}
			__sync();
			return;
		}
		if (kind == 'array') {
			(cast option : ITreeOption).changeSelection(1);
			CoolUtil.playMenuSFX();
			__syncArray();
			return;
		}

		// text / 子页面类型：不能调 option.select()，
		// 那些回调是 () -> parent.addMenu(...)，而 screens 没有 TreeMenu 父级，
		// 一点就 Null Object Reference（就是点 Advanced 崩的原因）。
		CoolUtil.playMenuSFX(CONFIRM);
		__enterSubPage();
		__sync();
	}

	/** 根据行标题进对应子页面；没有对应项就什么都不做 */
	function __enterSubPage() {
		final host = SettingsState.instance;
		if (host == null) return;
		host.enterSubPage(title);
	}

	/** − / + 按一步改值 */
	function __nudge(dir:Int) {
		if (kind != 'num' || optionName == null) return;
		final min:Float = Reflect.field(option, 'min');
		final max:Float = Reflect.field(option, 'max');
		final raw:Dynamic = Reflect.field(option, 'step');
		final step:Float = raw == null ? 1 : cast raw;
		var v:Float = __numValue() + dir * (step > 0 ? step : 1);
		v = Math.max(min, Math.min(max, v));
		Reflect.setField(Options, optionName, v);
		CoolUtil.playMenuSFX();
		__syncBar();
	}

	/** 点在滑条区域：按 x 比例改值。返回是否吃掉了这次点击 */
	public function trySlide(x:Float):Bool {
		if (kind == 'array') {
			if (minusBtn != null && x >= minusBtn.x - 10 && x <= minusBtn.x + 30) {
				(cast option : ITreeOption).changeSelection(-1);
				CoolUtil.playMenuSFX();
				__syncArray();
				return true;
			}
			if (chev != null && x >= chev.x - 10 && x <= chev.x + 40) {
				(cast option : ITreeOption).changeSelection(1);
				CoolUtil.playMenuSFX();
				__syncArray();
				return true;
			}
			return false;
		}
		if (kind != 'num' || barBg == null) return false;

		// 先判断 − / + 按钮
		if (minusBtn != null && x >= minusBtn.x - 8 && x <= minusBtn.x + 30) {
			__nudge(-1);
			return true;
		}
		if (plusBtn != null && x >= plusBtn.x - 8 && x <= plusBtn.x + 30) {
			__nudge(1);
			return true;
		}
		if (x < barBg.x - 4 || x > barBg.x + W_BAR + 4) return false;

		final min:Float = Reflect.field(option, 'min');
		final max:Float = Reflect.field(option, 'max');
		final r:Float = Math.max(0, Math.min(1, (x - barBg.x) / W_BAR));
		var v:Float = min + (max - min) * r;

		final raw:Dynamic = Reflect.field(option, 'step');
		if (raw != null) {
			final step:Float = cast raw;
			if (step > 0) v = Math.round(v / step) * step;
		}

		if (optionName != null) Reflect.setField(Options, optionName, v);
		__syncBar();
		return true;
	}
}


// ═══════════════════════════════════════════════════════════════
// 原版 OptionsMenu（CNE 原样）—— 和上面的新版 SettingsState 同一个文件。
// 有模组启用时走这一版，模组的同名 OptionsMenu.hx 叠在它上面。
// ═══════════════════════════════════════════════════════════════


typedef OptionCategory = {
	var name:String;
	var desc:String;
	var ?state:OneOfThree<TreeMenuScreen, Class<TreeMenuScreen>, (name:String, desc:String) -> TreeMenuScreen>;
	var ?substate:OneOfThree<MusicBeatSubstate, Class<MusicBeatSubstate>, (name:String, desc:String) -> MusicBeatSubstate>;
	var ?suffix:String;
}

class OptionsMenu extends TreeMenu {
	/**
	 * [Y-E] 当前是否启用了模组。
	 *
	 * 有模组时，OptionsMenu 回退到 CNE 原版的外观与菜单项，
	 * 好让模组自带的同名 OptionsMenu.hx 叠在「原版」上，
	 * 而不是叠在 CN-E 的修改版上（会错位 / 对不上）。
	 */
	public static var modded:Bool = false;

	public static var mainOptions:Array<OptionCategory> = [
		{  // name and desc are actually the translations ids!  - Nex
			name: 'optionsTree.controls-name',
			desc: 'optionsTree.controls-desc',
			suffix: '',
			substate: funkin.options.keybinds.KeybindsOptions
		},
		{
			name: 'optionsTree.gameplay-name',
			desc: 'optionsTree.gameplay-desc',
			state: GameplayOptions
		},
		{
			// [Y-E] 搬 PE 的 Adjust Delay and Combo（只要 combo 部分）。
			// 放在设置根目录，不走 Gameplay 子页，避免菜单栈里套子界面。
			name: 'optionsTree.adjustCombo-name',
			desc: 'optionsTree.adjustCombo-desc',
			suffix: '',
			substate: funkin.options.AdjustComboSubState
		},
		{
			name: 'optionsTree.appearance-name',
			desc: 'optionsTree.appearance-desc',
			state: AppearanceOptions
		},
		{
			name: 'optionsTree.mobile-name',
			desc: 'optionsTree.mobile-desc',
			state: MobileOptions
		},
		#if TRANSLATIONS_SUPPORT
		{
			name: 'optionsTree.language-name',
			desc: 'optionsTree.language-desc',
			state: LanguageOptions
		},
		#end
		{
			name: 'optionsTree.miscellaneous-name',
			desc: 'optionsTree.miscellaneous-desc',
			state: MiscOptions
		},
		// [Y-E] 实验性设置（PE 判定开关）——OptionsMenu 这边也要能进
		{
			name: 'Experimental',
			desc: 'Experimental options (PE judgement, special notes).',
			state: funkin.options.categories.ExperimentalOptions
		}
	];

	var bg:FlxSprite;
	var debugOption:TextOption;

	override function create() {
		super.create();

		CoolUtil.playMenuSong();

		DiscordUtil.call("onMenuLoaded", ["Options Menu"]);

		// [Y-E] 模组检测：有模组 → 走原版样式（给模组的同名 OptionsMenu.hx 当底）
		modded = false;
		#if MOD_SUPPORT
		// 「启用了模组」= 当前真的挂着一个模组（ModsFolder.currentModFolder 非空），
		// 不是「mods 文件夹里有东西」——getModsList() 把没启用的也算进去，
		// 之前拿它判断，结果没开模组也退回原版紫背景了。
		modded = funkin.backend.assets.ModsFolder.currentModFolder != null;
		#end

		if (!modded) {
			// [Y-E] 新版背景：暗红底（#180709）上压一层原版背景当纹理，透明度压到 0.18
			add(new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xFF180709));
		}
		add(bg = new FlxSprite().loadAnimatedGraphic(Paths.image('menus/menuBGBlue')));
		bg.antialiasing = true;
		bg.scrollFactor.set();
		bg.alpha = modded ? 1 : 0.18;
		updateBG();

		for (i in mainOptions) if (i.name == "optionsTree.language-name" && Flags.DISABLE_LANGUAGES) mainOptions.remove(i);

		// [Y-E] 原版没有 Adjust Combo；模组启用时构造列表里跳过它。
		// 不能直接 mainOptions.remove()——那是 static 数组，删了就永久没了。
		var __visible = [for (o in mainOptions) if (!modded || o.name != "optionsTree.adjustCombo-name") o];

		addMenu(new TreeMenuScreen('optionsMenu.header.title', 'optionsMenu.header.desc', [for (o in __visible) new TextOption(o.name, o.desc, o.suffix != null ? o.suffix : " >", () -> {
			if (o.substate != null) {
				persistentUpdate = false;
				persistentDraw = true;

				if (o.substate is MusicBeatSubstate)
					openSubState(o.substate);
				else if(Reflect.isFunction(o.substate)) {
					var substate:(name:String, desc:String) -> MusicBeatSubstate = o.substate;
					openSubState(substate(o.name, o.desc));
				}
				else // o.substate is Class<TreeMenuScreen>
					openSubState(Type.createInstance(o.substate, [o.name, o.desc]));
			}
			else {
				if (o.state is TreeMenuScreen)
					addMenu(o.state);
				else if (Reflect.isFunction(o.state)) {
					var state:(name:String, desc:String) -> TreeMenuScreen = o.state;
					addMenu(state(o.name, o.desc));
				}
				else { // o.state is Class<TreeMenuScreen>
					addMenu(Type.createInstance(o.state, [o.name, o.desc]));
				}
			}
		})]));

		checkDebugOption();
		var first = tree.first();

		for (i in funkin.backend.assets.ModsFolder.getLoadedMods()) {
			var xmlPath = Paths.xml('config/options/LIB_$i');

			if (Paths.assetsTree.existsSpecific(xmlPath, "TEXT")) {
				var access:Access = null;
				try access = new Access(Xml.parse(Paths.assetsTree.getSpecificAsset(xmlPath, "TEXT")))
				catch(e) Logs.trace('Error while parsing options.xml: ${Std.string(e)}', ERROR);
				if (access != null) for (o in parseOptionsFromXML(first, access)) first.add(o);
			}
		}

		addDPad("UP_DOWN");
		addButton("A_B");
		addDPadCamera();
		addButtonCamera();
	}

	function checkDebugOption() {
		var first = tree.first();
		if (Options.devMode) {
			if (debugOption == null) {
				first.insert(CoolUtil.minInt(first.length, mainOptions.length),
					debugOption = new TextOption('optionsTree.debug-name', 'optionsTree.debug-desc', ' >', () -> addMenu(new DebugOptions()))
				);
			}
		}
		else if (debugOption != null) {
			first.remove(debugOption, true);
			debugOption = flixel.util.FlxDestroyUtil.destroy(debugOption);
			if (first.curSelected >= first.length) first.changeSelection(0, true);
		}
	}

	public function updateBG() {
		var scaleX:Float = FlxG.width / bg.width;
		var scaleY:Float = FlxG.height / bg.height;
		bg.scale.x = bg.scale.y = Math.max(scaleX, scaleY) * 1.15;
		bg.screenCenter();
	}

	override function onResize(width:Int, height:Int) {
		super.onResize(width, height);
		if (!UIState.resolutionAware) return;

		updateBG();
	}

	override function menuChanged() {
		super.menuChanged();
		checkDebugOption();
	}

	override function exit() {
		Options.save();
		Options.applySettings();
		FlxG.save.flush();
		super.exit();
	}

	// XML STUFF
	public function parseOptionsFromXML(screen:TreeMenuScreen, xml:Access):Array<FlxSprite> {
		var options:Array<FlxSprite> = [];

		for(node in xml.elements) {
			switch(node.name) {
				case "separator":
					options.push(new Separator(node.has.height ? Std.parseFloat(node.att.height) : 67));
			}

			if (!node.has.name) {
				Logs.warn("An option node requires a name attribute.");
				continue;
			}
			var name = node.getAtt("name");
			var desc = node.getAtt("desc").getDefault("optionsMenu.desc-missing");
			if (screen.prefix?.length > 0) {
				name = screen.prefix + name;
				if (node.has.desc) desc = screen.prefix + desc;
			}

			switch(node.name) {
				case "checkbox":
					if (!node.has.id) {
						Logs.warn("A checkbox option requires an \"id\" for option saving.");
						continue;
					}
					options.push(new Checkbox(name, desc, node.att.id, null, FlxG.save.data));
				case "number":
					if (!node.has.id) {
						Logs.warn("A number option requires an \"id\" for option saving.");
						continue;
					}
					var step = node.has.change ? Std.parseFloat(node.att.change) : (node.has.step ? Std.parseFloat(node.att.step) : null);
					options.push(new NumOption(name, desc, Std.parseFloat(node.att.min), Std.parseFloat(node.att.max), step, node.att.id, null, FlxG.save.data));
				case "choice":
					if (!node.has.id) {
						Logs.warn("A choice option requires an \"id\" for option saving.");
						continue;
					}

					var optionOptions:Array<Dynamic> = [];
					var optionDisplayOptions:Array<String> = [];

					for(choice in node.elements) {
						optionOptions.push(choice.att.value);
						optionDisplayOptions.push(choice.att.name);
					}

					if(optionOptions.length > 0)
						options.push(new ArrayOption(name, desc, optionOptions, optionDisplayOptions, node.att.id, null, FlxG.save.data));
				case 'radio':
					if (!node.has.id) {
						Logs.warn("A radio option requires an \"id\" for option saving.");
						continue;
					}
					var f = Std.parseFloat(node.att.value);
					options.push(new RadioButton(screen, name, desc, node.att.id, Math.isNaN(f) ? node.att.value : f, null, FlxG.save.data, node.has.forId ? node.att.forId : null));
				case 'slider':
					if (!node.has.id) {
						Logs.warn("A slider option requires an \"id\" for option saving.");
						continue;
					}
					var step = node.has.change ? Std.parseFloat(node.att.change) : (node.has.step ? Std.parseFloat(node.att.step) : null);
					var segments = node.has.segments ? Std.parseInt(node.att.segments) : 5;
					options.push(new SliderOption(name, desc, Std.parseFloat(node.att.min), Std.parseFloat(node.att.max), step, segments, node.att.id, Std.parseInt(node.att.barWidth), null, FlxG.save.data));
				case "menu":
					options.push(new TextOption(name, desc, ' >', () -> {
						var screen = new TreeMenuScreen(name, desc, node.getAtt("prefix").getDefault(""));
						for (o in parseOptionsFromXML(screen, node)) screen.add(o);
						addMenu(screen);
					}));
			}
		}

		return options;
	}

	// [Y-E] 新版布局：描述固定在底部一条，标题压在左上
	override function update(elapsed:Float) {
		super.update(elapsed);
		if (modded) return;   // 原版布局：不覆盖 titleLabel / descLabel 位置

		if (descLabel != null) {
			descLabel.x = 24;
			descLabel.y = FlxG.height - 56;
			descLabel.fieldWidth = FlxG.width - 48;
		}
		if (titleLabel != null) {
			titleLabel.x = 24;
			titleLabel.y = 22;
		}
	}

}
