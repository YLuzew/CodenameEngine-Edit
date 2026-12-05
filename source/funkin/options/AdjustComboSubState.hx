package funkin.options;

import flixel.FlxSprite;
import flixel.input.touch.FlxTouch;
import flixel.math.FlxPoint;
import funkin.backend.MusicBeatSubstate;
import funkin.ui.FunkinText;

/**
 * [Y-E] 照 Psych Engine 的「Adjust Delay and Combo」做的 combo 位置调整界面。
 *
 * PE 那份把延迟和 combo 放在同一页调；这里只留 combo：屏幕上直接摆一份
 * 「评级图 + 连击数字」的预览，手指拖到哪就是哪，退出即保存到
 * `Options.comboOffsetX` / `comboOffsetY`，PlayState 里读这两个值摆 comboGroup。
 *
 * 操作：
 *   拖动预览      —— 触摸直接拖；桌面也能用鼠标
 *   方向键        —— 一次 2px，按住连续
 *   BACK / ESC    —— 保存并返回
 *   底部两个按钮  —— 重置 / 保存返回
 */
class AdjustComboSubState extends MusicBeatSubstate {
	var preview:FlxSprite;
	var digits:Array<FlxSprite> = [];
	var hint:FunkinText;
	var valueText:FunkinText;

	var btnReset:FlxSprite;
	var btnSave:FlxSprite;
	var btnTexts:Array<FunkinText> = [];

	var curX:Float;
	var curY:Float;

	var dragPointer:FlxTouch;
	var dragOffX:Float = 0;
	var dragOffY:Float = 0;
	var mouseDrag:Bool = false;
	var dragMouseOffX:Float = 0;
	var dragMouseOffY:Float = 0;

	// 键盘微调步长；触摸拖动是跟手的，不走这个值
	static inline var KEY_STEP:Float = 2;

	public function new() {
		super();
		curX = Options.comboOffsetX;
		curY = Options.comboOffsetY;
	}

	override function create() {
		super.create();

		add(new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xC0000000));

		// 预览：评级图 + 三位连击数字，缩放到和游戏里一致的手感
		preview = new FlxSprite().loadGraphic(Paths.image('game/score/sick'));
		preview.scale.set(0.7, 0.7);
		preview.updateHitbox();
		preview.antialiasing = Options.antialiasing;
		add(preview);

		for (i in 0...3) {
			var n = new FlxSprite().loadGraphic(Paths.image('game/score/num${(i + 1) % 10}'));
			n.scale.set(0.7, 0.7);
			n.updateHitbox();
			n.antialiasing = Options.antialiasing;
			digits.push(n);
			add(n);
		}

		var title = new FunkinText(0, 40, FlxG.width, 'ADJUST COMBO', 34);
		title.alignment = "center";
		add(title);

		hint = new FunkinText(0, 88, FlxG.width, '拖动预览 / 方向键微调   ·   BACK 保存返回', 17);
		hint.alignment = "center";
		add(hint);

		valueText = new FunkinText(0, 118, FlxG.width, '', 17);
		valueText.alignment = "center";
		add(valueText);

		final bx:Float = FlxG.width * 0.5 - 190;
		final by:Float = FlxG.height - 150;
		btnReset = makeButton(bx, by, '重置');
		btnSave = makeButton(bx + 260, by, '保存');

		__layout();
	}

	function makeButton(x:Float, y:Float, label:String):FlxSprite {
		var b = new FlxSprite().makeGraphic(120, 56, 0xFF202020);
		b.x = x;
		b.y = y;
		b.antialiasing = Options.antialiasing;
		add(b);
		var t = new FunkinText(x, y + 14, 120, label, 20);
		t.alignment = "center";
		add(t);
		btnTexts.push(t);
		return b;
	}

	/** 预览跟游戏里同一个相对位置：PlayState 里 comboGroup 在 (w*0.55, h*0.5-60) 再加偏移 */
	function __layout() {
		final baseX:Float = FlxG.width * 0.55 + curX;
		final baseY:Float = (FlxG.height * 0.5) - 60 + curY;

		preview.x = baseX - 40;
		preview.y = baseY - 60;

		for (i in 0...digits.length) {
			digits[i].x = baseX + i * 40;
			digits[i].y = baseY;
		}

		valueText.text = 'X ${Std.int(curX)}   Y ${Std.int(curY)}';
	}

	override function update(elapsed:Float) {
		super.update(elapsed);

		var dx:Float = 0;
		var dy:Float = 0;
		if (FlxG.keys.pressed.LEFT) dx -= KEY_STEP;
		if (FlxG.keys.pressed.RIGHT) dx += KEY_STEP;
		if (FlxG.keys.pressed.UP) dy -= KEY_STEP;
		if (FlxG.keys.pressed.DOWN) dy += KEY_STEP;

		// 触摸：按下时若压在预览或数字上，整块跟着手指走
		for (touch in FlxG.touches.list) {
			final p = touch.getScreenPosition();
			if (touch.justPressed) {
				if (__hitsPreview(p)) {
					dragPointer = touch;
					dragOffX = preview.x - p.x;
					dragOffY = preview.y - p.y;
				} else if (__hitButton(p) == 1) {
					curX = 0;
					curY = 0;
					Options.comboOffsetX = curX;
					Options.comboOffsetY = curY;
					Options.save();
					__layout();
				} else if (__hitButton(p) == 2) {
					close();
					return;
				}
			}
		}

		if (dragPointer != null) {
			if (dragPointer.pressed || dragPointer.justReleased) {
				final p = dragPointer.getScreenPosition();
				curX += (p.x + dragOffX) - preview.x;
				curY += (p.y + dragOffY) - preview.y;
				__layout();
			}
			if (dragPointer.justReleased) dragPointer = null;
		}

		// 桌面：鼠标拖动
		if (FlxG.mouse.justPressed && __hitsPreview(FlxG.mouse.getScreenPosition())) {
			mouseDrag = true;
			dragMouseOffX = preview.x - FlxG.mouse.x;
			dragMouseOffY = preview.y - FlxG.mouse.y;
		}
		if (mouseDrag && FlxG.mouse.pressed) {
			curX += (FlxG.mouse.x + dragMouseOffX) - preview.x;
			curY += (FlxG.mouse.y + dragMouseOffY) - preview.y;
			__layout();
		}
		if (!FlxG.mouse.pressed) mouseDrag = false;

		if (dx != 0 || dy != 0) {
			curX += dx;
			curY += dy;
			__layout();
		}

		if (controls.BACK) {
			close();
			return;
		}

		Options.comboOffsetX = curX;
		Options.comboOffsetY = curY;
	}

	function __hitsPreview(p:FlxPoint):Bool {
		if (preview.overlapsPoint(p, true)) return true;
		for (d in digits)
			if (d.overlapsPoint(p, true)) return true;
		return false;
	}

	/** 0 = 没点到，1 = 重置，2 = 保存 */
	function __hitButton(p:FlxPoint):Int {
		if (btnReset != null && btnReset.overlapsPoint(p, true)) return 1;
		if (btnSave != null && btnSave.overlapsPoint(p, true)) return 2;
		return 0;
	}

	override function close() {
		Options.comboOffsetX = curX;
		Options.comboOffsetY = curY;
		Options.save();
		super.close();
	}
}
