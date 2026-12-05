package funkin.backend.system;

#if mobile
import flixel.FlxG;
import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.Sprite;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.filters.GlowFilter;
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
	public static var maxLines:Int = 28;
	public static var enabled:Bool = false;

	static var __container:Sprite;
	static var __bg:Bitmap;
	static var __tf:TextField;
	static var __bgTries:Int = 0;
	static var __fallback:Sprite;

	static inline var BG_ALPHA:Float = 0.42; // 全屏背景图透明度
	static inline var FONT_RATIO:Float = 0.024; // 字号 = 屏幕高 * 0.024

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
		__ensureBg();
		__refresh();
	}

	public static function clear() {
		lines = [];
		__refresh();
	}

	public static function show() {
		enabled = true;
		if (!__build()) return;
		__ensureBg();
		__container.visible = true;
		__refresh();
	}

	public static function hide() {
		enabled = false;
		if (__container != null) __container.visible = false;
	}

	/** 建面板；FlxG.game 还没就绪时返回 false，下次 push 再试 */
	/**
		[Y-E] 背景图延迟加载：模组可以自己放一张 images/mobile_console_bg.png 覆盖，
		但 install() 跑在模组库挂载之前，必须等 show()/push() 时再取一次。
	**/
	static function __ensureBg() {
		if (__container == null || __bg != null || __bgTries >= 8) return;
		__bgTries++;
		var w:Float = FlxG.width;
		var h:Float = FlxG.height;
		try {
			var bd:BitmapData = openfl.Assets.getBitmapData('assets/images/mobile_console_bg.png');
			if (bd == null) return;
			__bg = new Bitmap(bd);
			__bg.scaleX = w / bd.width;
			__bg.scaleY = h / bd.height;
			__bg.alpha = BG_ALPHA;
			__container.addChildAt(__bg, 0);
			if (__fallback != null) {
				__container.removeChild(__fallback);
				__fallback = null;
			}
		} catch (e:Dynamic) {
			if (__fallback == null) {
				__fallback = new Sprite();
				__fallback.graphics.beginFill(0xFFFFFF, 0.5);
				__fallback.graphics.drawRect(0, 0, w, h);
				__fallback.graphics.endFill();
				__container.addChildAt(__fallback, 0);
			}
		}
	}

	static function __build():Bool {
		if (__container != null) return true;
		if (FlxG.game == null) return false;

		var w:Float = FlxG.width;
		var h:Float = FlxG.height;

		__container = new Sprite();
		__container.mouseEnabled = false;
		__container.mouseChildren = false;

		// 背景图铺满整个屏幕（1280x720 整屏图），再压低透明度，不挡画面。
		// 注意：install() 发生在 Main.hx 的 Paths.init() 之前，那时模组库还没挂，
		// 所以这里只是先试一次，取不到会留占位，之后 show()/push() 再补。
		__ensureBg();

		__tf = new TextField();
		__tf.x = w * 0.02;
		__tf.y = h * 0.025;
		__tf.width = w * 0.96;
		__tf.height = h * 0.95;
		__tf.multiline = true;
		__tf.wordWrap = true;
		__tf.selectable = false;
		__tf.mouseEnabled = false;
		__tf.background = false;
		__tf.filters = [new GlowFilter(0x000000, 1, 6, 6, 8, 2)];
		var fmt = new TextFormat(null, Std.int(h * FONT_RATIO), 0xFFFFFF);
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
		var fmt = new TextFormat(null, Std.int(FlxG.height * FONT_RATIO), 0xFFFFFF);
		__tf.setTextFormat(fmt);
		#if !html5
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
