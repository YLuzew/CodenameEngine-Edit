package funkin.menus;

import flixel.FlxSprite;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import funkin.backend.MusicBeatState;
import funkin.ui.FunkinText;

/**
 * [Y-E] 启动加载界面，Psych Engine 那种：背景图 + 底部进度条 + 百分比。
 *
 * CNE 的启动流程是 MainState（加载模组库）→ WarningState / TitleState。
 * 这里插在 MainState 之后、WarningState / TitleState 之前：
 * 资源已经在 MainState 里加载完了，所以进度条按真实时间来推进
 * （PE 也是这么做的，只不过 PE 的量是异步资源）。
 */
class LoadingState extends MusicBeatState {
	/** 进度条走完大概要多久（秒）。太短看不清，太长烦人。 */
	static inline var DURATION:Float = 1.8;

	var bg:FlxSprite;
	var barBg:FlxSprite;
	var barFill:FlxSprite;
	var percentText:FunkinText;
	var progress:Float = 0;
	var done:Bool = false;
	var nextState:Class<flixel.FlxState>;

	public function new(?next:Class<flixel.FlxState>) {
		super();
		nextState = next ?? TitleState;
	}

	override function create() {
		super.create();

		bg = new FlxSprite().loadGraphic(Paths.image('menus/loading_bg'));
		bg.setGraphicSize(Std.int(FlxG.width), Std.int(FlxG.height));
		bg.updateHitbox();
		add(bg);

		// 进度条：底部居中，900 宽
		final barW:Float = 900;
		final barX:Float = (FlxG.width - barW) / 2;
		final barY:Float = FlxG.height - 70;

		barBg = new FlxSprite(barX, barY).makeGraphic(Std.int(barW), 10, 0x33FFFFFF);
		add(barBg);

		barFill = new FlxSprite(barX, barY).makeGraphic(1, 10, 0xFFFF9C00);
		barFill.origin.set(0, 0);
		barFill.scale.x = 0;
		add(barFill);

		percentText = new FunkinText(0, barY - 34, 0, '0%', 20, false);
		percentText.font = Paths.font('HarmonyOS_Sans.ttf');
		percentText.color = 0xFFFFFFFF;
		percentText.x = (FlxG.width - percentText.width) / 2;
		add(percentText);

		// 进度推进
		new FlxTimer().start(0.016, function(t:FlxTimer) {
			if (done) return;
			progress = Math.min(1, progress + 0.016 / DURATION);
			barFill.scale.x = progress;
			percentText.text = Std.int(progress * 100) + '%';
			percentText.x = (FlxG.width - percentText.width) / 2;

			if (progress >= 1) {
				done = true;
				t.cancel();
				// 等一帧再切，确保进度条画出来
				new FlxTimer().start(0.25, function(_) {
					MusicBeatState.skipTransIn = MusicBeatState.skipTransOut = true;
					FlxG.switchState(Type.createInstance(nextState, []));
				});
			}
		}, 0);
	}
}
