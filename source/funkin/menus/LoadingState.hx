package funkin.menus;

import flixel.FlxSprite;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import funkin.backend.MusicBeatState;
import funkin.ui.FunkinText;
import lime.utils.AssetType;

/**
 * [Y-E] 启动加载界面，Psych Engine 那种：背景图 + 底部进度条 + 百分比。
 *
 * 进度条走的是**真实**进度：把 assetsTree 里所有库的图片、声音资源排成队列，
 * 每帧预读若干个（Assets.getBitmapData / getSound），done / total 就是进度。
 * 不走固定时长的假动画。
 */
class LoadingState extends MusicBeatState {
	var bg:FlxSprite;
	var barBg:FlxSprite;
	var barFill:FlxSprite;
	var percentText:FunkinText;

	/** 待预读的资源：'I|<id>' 或 'S|<id>' */
	var queue:Array<String> = [];
	var total:Int = 0;
	var done:Int = 0;
	var finished:Bool = false;

	override function create() {
		super.create();

		bg = new FlxSprite().loadGraphic(Paths.image('menus/loading_bg'));
		bg.setGraphicSize(Std.int(FlxG.width), Std.int(FlxG.height));
		bg.updateHitbox();
		add(bg);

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

		// 收集所有库里的资源（图片 + 声音）
		if (Paths.assetsTree != null && Paths.assetsTree.libraries != null) {
			for (lib in Paths.assetsTree.libraries) {
				if (lib == null) continue;
				try {
					final imgs = lib.list(AssetType.IMAGE);
					if (imgs != null) for (id in imgs) queue.push('I|' + id);
				} catch (e:Dynamic) {}
				try {
					final sfx = lib.list(AssetType.SOUND);
					if (sfx != null) for (id in sfx) queue.push('S|' + id);
				} catch (e:Dynamic) {}
			}
		}
		total = queue.length;
	}

	override function update(elapsed:Float) {
		super.update(elapsed);

		// 每帧预读 8 个，进度 = 已完成 / 总数
		for (i in 0...8) {
			if (queue.length == 0) break;
			final item = queue.pop();
			final kind = item.substr(0, 1);
			final id = item.substr(2);
			try {
				if (kind == 'I') openfl.utils.Assets.getBitmapData(id);
				else openfl.utils.Assets.getSound(id);
			} catch (e:Dynamic) {}
			done++;
		}

		final p:Float = total == 0 ? 1.0 : done / total;
		barFill.scale.x = p;
		percentText.text = Std.int(p * 100) + '%';
		percentText.x = (FlxG.width - percentText.width) / 2;

		if (queue.length == 0 && !finished) {
			finished = true;
			new FlxTimer().start(0.2, function(_) {
				MusicBeatState.skipTransIn = MusicBeatState.skipTransOut = true;
				FlxG.switchState(new TitleState());
			});
		}
	}
}
