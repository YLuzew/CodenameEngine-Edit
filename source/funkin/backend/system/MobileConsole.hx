package funkin.backend.system;

#if mobile
import flixel.FlxG;
import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.Sprite;
import openfl.text.TextField;
import openfl.text.TextFormat;
import funkin.options.Options;
#end

/**
 * [Y-E] 手机屏幕控制台。
 *
 * 挂在 FlxGame 上而不是走 flixel 的 camera/state，所以：
 *   - 不受 state 切换影响，报错前那一行也留得住
 *   - 不需要 ConsoleUI / lime-imgui（Android 上根本没有）
 *   - 开关在 Dev Options 里（Options.mobileConsole）
 *
 * 数据来源是 Logs.traceColored，所有 trace / Logs.info / Logs.error 都会进这里。
 */
class MobileConsole {
	#if mobile
	public static var lines:Array<String> = [];
	public static var maxLines:Int = 14;
	public static var enabled:Bool = false;

	static var __container:Sprite;
	static var __bg:Bitmap;
	static var __tf:TextField;

	static inline var PANEL_RATIO:Float = 0.36; // 面板高度 = 屏幕高 * 0.36

	public static function install() {
		if (Options.mobileConsole) setEnabled(true);
	}

	public static function setEnabled(v:Bool) {
		enabled = v;
		if (v)
			show()
		else
			hide();
	}

	public static function push(line:String) {
		// 开关状态跟随 Options，避免每次改选项都要手动同步
		if (Options.mobileConsole != enabled) setEnabled(Options.mobileConsole);
		if (!enabled) return;

		lines.push(line);
		while (lines.length > maxLines)
			lines.shift();
		__refresh();
	}

	public static function clear() {
		lines = [];
		__refresh();
	}

	public static function show() {
		enabled = true;
		if (!__build()) return;
		__container.visible = true;
		__refresh();
	}

	public static function hide() {
		enabled = false;
		if (__container != null) __container.visible = false;
	}

	/** 建面板；FlxG.game 还没就绪时返回 false，下次 push 再试 */
	static function __build():Bool {
		if (__container != null) return true;
		if (FlxG.game == null) return false;

		var w:Float = FlxG.width;
		var h:Float = FlxG.height;
		var panelH:Float = h * PANEL_RATIO;

		__container = new Sprite();
		__container.mouseEnabled = false;
		__container.mouseChildren = false;

		// 背景图（用户提供的渐变条），拉伸填满面板
		try {
			var bd:BitmapData = openfl.Assets.getBitmapData('assets/images/mobile_console_bg.png');
			__bg = new Bitmap(bd);
			__bg.scaleX = w / bd.width;
			__bg.scaleY = panelH / bd.height;
			__container.addChild(__bg);
		} catch (e:Dynamic) {
			// 图丢了就退化成纯色，别让控制台整个失效
			var sp = new Sprite();
			sp.graphics.beginFill(0xFFFFFF, 0.88);
			sp.graphics.drawRect(0, 0, w, panelH);
			sp.graphics.endFill();
			__container.addChild(sp);
		}

		__tf = new TextField();
		__tf.x = w * 0.012;
		__tf.y = panelH * 0.16;
		__tf.width = w * 0.976;
		__tf.height = panelH * 0.80;
		__tf.multiline = true;
		__tf.wordWrap = true;
		__tf.selectable = false;
		__tf.mouseEnabled = false;
		__tf.background = false;
		var fmt = new TextFormat(null, Std.int(panelH * 0.052), 0x1A1A1A);
		__tf.defaultTextFormat = fmt;
		__tf.setTextFormat(fmt);
		__container.addChild(__tf);

		FlxG.game.addChild(__container);
		return true;
	}

	static function __refresh() {
		if (!enabled || __container == null || __tf == null) return;
		__tf.text = lines.join("\n");
		// 直接跟 Format 保证新写入的行字号一致
		var fmt = new TextFormat(null, Std.int(FlxG.height * PANEL_RATIO * 0.052), 0x1A1A1A);
		__tf.setTextFormat(fmt);
		#ifndef html5
		if (__tf.maxScrollV > 1) __tf.scrollV = __tf.maxScrollV;
		#end
	}
	#else
	public static function install() {}
	public static function push(line:String) {}
	public static function clear() {}
	public static function show() {}
	public static function hide() {}
	public static function setEnabled(v:Bool) {}
	#end
}
