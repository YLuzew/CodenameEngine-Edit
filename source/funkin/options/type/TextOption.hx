package funkin.options.type;

import flixel.effects.FlxFlicker;
import funkin.ui.FunkinText;

/**
 * Option type that has text.
**/
class TextOption extends OptionType {
	public static var OPTION_VALUE_PREFIX:String = ': ';

	public var suffix(default, set):String;
	public var selectCallback:Void->Void;

	// [Y-E] 新版设置页：不再用 Alphabet 位图字，改成 TTF（Noto Sans），
	// 这样字号/字重能跟设计稿对上，也不用为每个字号做一套图。
	var __text:FunkinText;
	/** 变量名小字（downscroll / ghostTapping 这种），只有设置项才填 */
	public var varName(default, set):String;
	var __varText:FunkinText;
	override function set_text(v:String) {
		if (__text != null) __text.text = v + suffix;
		return text = v;
	}

	function set_varName(v:String) {
		varName = v;
		if (__varText != null) {
			__varText.text = v == null ? "" : v;
			__varText.visible = v != null && v != "";
		}
		return v;
	}

	function set_suffix(v:String) {
		if (suffix == (suffix = v)) return v;
		if (__text != null) __text.text = text + suffix;
		return v;
	}

	public function new(text:String, desc:String, ?suffix:String = "", ?selectCallback:Void->Void = null) {
		@:bypassAccessor this.suffix = suffix;
		this.selectCallback = selectCallback;

		__text = new FunkinText(24, 26, 0, "", 18, false);
		__text.font = Paths.font('HarmonyOS_Sans.ttf');
		__text.color = 0xFFFFFFFF;

		__varText = new FunkinText(24, 10, 0, "", 11, false);
		__varText.font = Paths.font('HarmonyOS_Sans.ttf');
		__varText.color = 0xFFB8B0B0;
		__varText.visible = false;

		super(text, desc);
		add(__varText);
		add(__text);

		// 子类常在 super() 之前写 varName，那时 __varText 还不存在；
		// 这里再触发一次 setter，把文字真正填进去。
		if (varName != null) varName = varName;
	}

	override function select() {
		if (locked) return;
		CoolUtil.playMenuSFX(CONFIRM);
		FlxFlicker.flicker(this, 1, Options.flashingMenu ? 0.06 : 0.15, true, false);
		if (selectCallback != null) selectCallback();
	}
}
