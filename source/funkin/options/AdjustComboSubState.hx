package funkin.options;

import flixel.FlxSprite;
import flixel.input.touch.FlxTouch;
import flixel.math.FlxPoint;
import funkin.backend.MusicBeatSubstate;
import funkin.ui.FunkinText;

/**
 * [Y-E] 照 Psych Engine 的「Adjust Delay and Combo」做的 combo 位置调整界面。
 *
 * PE 那份把延迟和 combo 放同一页、combo 部分就是**直接拖**；这里照它的做法：
 * 屏幕上摆一份「评级图 + 三位连击数字」，按住哪个就拖哪个，两者各自记偏移，
 * 和 PE 的 comboOffset[0..3] 一一对应：
 *
 *   comboOffsetX / comboOffsetY       ← 评级图（sick）
 *   comboNumOffsetX / comboNumOffsetY ← 连击数字
 *
 * 退出即保存，PlayState 在 displayRating / displayCombo / displayRatingNumbers
 * 里读这四个值摆位置。
 */
class AdjustComboSubState extends MusicBeatSubstate {
	var rating:FlxSprite;
	var digits:Array<FlxSprite> = [];
	var hint:FunkinText;
	var valueText:FunkinText;

	var btnReset:FlxSprite;
	var btnSave:FlxSprite;
	var btnTexts:Array<FunkinText> = [];

	// 当前值（拖的时候实时改）
	var rX:Float;
	var rY:Float;
	var nX:Float;
	var nY:Float;

	// 拖拽状态：0 = 没在拖，1 = 拖评级，2 = 拖数字
	var dragTarget:Int = 0;
	var startMouseX:Float = 0;
	var startMouseY:Float = 0;
	var startOffX:Float = 0;
	var startOffY:Float = 0;
	var dragTouch:FlxTouch;

	public function new() {
		super();
		rX = Options.comboOffsetX;
		rY = Options.comboOffsetY;
		nX = Options.comboNumOffsetX;
		nY = Options.comboNumOffsetY;
	}

	override function create() {
		super.create();
		try { __createUI(); } catch (e:Dynamic) trace('[Y-E] AdjustCombo create fail: $e');
	}

	function __createUI() {
		add(new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xC0000000));

		rating = new FlxSprite();
		try rating.loadGraphic(Paths.image('game/score/sick')) catch (e:Dynamic) rating.makeGraphic(160, 60, 0xFFFF3355);
		rating.scale.set(0.7, 0.7);
		rating.updateHitbox();
		rating.antialiasing = Options.antialiasing;
		add(rating);

		for (i in 0...3) {
			var n = new FlxSprite();
			try n.loadGraphic(Paths.image('game/score/num${(i + 1) % 10}')) catch (e:Dynamic) n.makeGraphic(40, 50, 0xFFFF3355);
			n.scale.set(0.7, 0.7);
			n.updateHitbox();
			n.antialiasing = Options.antialiasing;
			digits.push(n);
			add(n);
		}

		var title = new FunkinText(0, 40, FlxG.width, 'ADJUST COMBO', 34);
		title.alignment = "center";
		add(title);

		hint = new FunkinText(0, 88, FlxG.width, 'Drag the rating or the combo numbers   -   BACK to save', 17);
		hint.alignment = "center";
		add(hint);

		valueText = new FunkinText(0, 118, FlxG.width, '', 17);
		valueText.alignment = "center";
		add(valueText);

		final bx:Float = FlxG.width * 0.5 - 190;
		final by:Float = FlxG.height - 150;
		btnReset = makeButton(bx, by, 'RESET');
		btnSave = makeButton(bx + 260, by, 'SAVE');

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

	/** 和 PlayState 里同一套基准：comboGroup 在 (w*0.55, h*0.5-60)，评级 -40/-60，数字 -90/+80 */
	function __layout() {
		final baseX:Float = FlxG.width * 0.55;
		final baseY:Float = (FlxG.height * 0.5) - 60;

		rating.x = baseX - 40 + rX;
		rating.y = baseY - 60 + rY;

		for (i in 0...digits.length) {
			digits[i].x = baseX - 90 + nX + i * 43;
			digits[i].y = baseY + 80 + nY;
		}

		valueText.text = 'Rating ${Std.int(rX)}, ${Std.int(rY)}     Numbers ${Std.int(nX)}, ${Std.int(nY)}';
	}

	override function update(elapsed:Float) {
		super.update(elapsed);
		try __updateUI(elapsed) catch (e:Dynamic) trace('[Y-E] AdjustCombo update fail: $e');
	}

	function __updateUI(elapsed:Float) {

		// —— 触摸 ——
		for (touch in FlxG.touches.list) {
			final p = touch.getScreenPosition();
			if (touch.justPressed) {
				final btn:Int = __hitButton(p);
				if (btn == 1) {
					rX = rY = nX = nY = 0;
					__layout();
				} else if (btn == 2) {
					close();
					return;
				} else {
					__beginDrag(p, touch);
				}
			}
		}
		if (dragTouch != null) {
			if (dragTouch.pressed || dragTouch.justReleased) {
				__drag(dragTouch.getScreenPosition());
				if (dragTouch.justReleased) dragTouch = null;
			}
		}

		// —— 桌面鼠标 ——
		if (FlxG.mouse.justPressed) {
			final mp = FlxG.mouse.getScreenPosition();
			if (__hitButton(mp) == 1) {
				rX = rY = nX = nY = 0;
				__layout();
			} else if (__hitButton(mp) == 2) {
				close();
				return;
			} else {
				__beginDrag(mp, null);
			}
		}
		if (dragTarget != 0 && FlxG.mouse.pressed) __drag(FlxG.mouse.getScreenPosition());
		if (!FlxG.mouse.pressed && dragTouch == null) dragTarget = 0;

		if (controls.BACK) {
			close();
			return;
		}
	}

	function __beginDrag(p:FlxPoint, t:FlxTouch) {
		dragTarget = 0;
		if (__pointIn(rating, p)) {
			dragTarget = 1;
			startOffX = rX;
			startOffY = rY;
		} else {
			var hitNum = false;
			for (d in digits)
				if (__pointIn(d, p)) {
					hitNum = true;
					break;
				}
			if (hitNum) {
				dragTarget = 2;
				startOffX = nX;
				startOffY = nY;
			}
		}
		if (dragTarget == 0) return;
		startMouseX = p.x;
		startMouseY = p.y;
		dragTouch = t;
	}

	function __drag(p:FlxPoint) {
		if (dragTarget == 0) return;
		final dx:Float = p.x - startMouseX;
		final dy:Float = p.y - startMouseY;
		if (dragTarget == 1) {
			rX = Math.round(startOffX + dx);
			rY = Math.round(startOffY + dy);
		} else {
			nX = Math.round(startOffX + dx);
			nY = Math.round(startOffY + dy);
		}
		__layout();
	}

	function __push() {
		Options.comboOffsetX = rX;
		Options.comboOffsetY = rY;
		Options.comboNumOffsetX = nX;
		Options.comboNumOffsetY = nY;
	}

	inline function __pointIn(s:FlxSprite, p:FlxPoint):Bool
		return s != null && s.overlapsPoint(p, true);

	/** 0 = 没点到，1 = 重置，2 = 保存 */
	function __hitButton(p:FlxPoint):Int {
		if (btnReset != null && __pointIn(btnReset, p)) return 1;
		if (btnSave != null && __pointIn(btnSave, p)) return 2;
		return 0;
	}

	override function close() {
		__push();
		super.close();
	}
}
