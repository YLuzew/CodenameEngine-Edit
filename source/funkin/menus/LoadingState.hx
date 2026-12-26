package funkin.menus;

import flixel.FlxSprite;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import funkin.backend.MusicBeatState;
import funkin.ui.FunkinText;
import funkin.game.PlayState;

/**
 * [Y-E] 歌曲加载界面，Psych Engine 那种：背景图 + 底部进度条 + 百分比。
 *
 * 只在进歌时用：调用方先 PlayState.loadSong(...) 把 SONG 定下来，
 * 再切到这个 state。这里按真实进度预读这首歌的资源（Inst / Voices / 谱面 / 脚本），
 * 读完切 PlayState。
 */
class LoadingState extends MusicBeatState {
	var bg:FlxSprite;
	var barBg:FlxSprite;
	var barFill:FlxSprite;
	var percentText:FunkinText;

	/** 待预读的资源：'S|<path>' 声音、'T|<path>' 文本 */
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

		__collectSongAssets();
		total = queue.length;
	}

	/** 把当前这首歌要用的资源排进队列：Inst / Voices、谱面 json、歌曲脚本 */
	function __collectSongAssets() {
		final s = PlayState.SONG;
		if (s == null || s.meta == null) return;
		final name = s.meta.name;

		try {
			final inst = Paths.inst(name);
			if (inst != null && openfl.utils.Assets.exists(inst)) queue.push('S|' + inst);
		} catch (e:Dynamic) {}
		try {
			final voices = Paths.voices(name);
			if (voices != null && openfl.utils.Assets.exists(voices)) queue.push('S|' + voices);
		} catch (e:Dynamic) {}

		// 谱面 json（不同难度分别一份）
		if (PlayState.difficulty != null) {
			try {
				final chart = Paths.chart(name, PlayState.difficulty, PlayState.variation);
				if (chart != null && openfl.utils.Assets.exists(chart)) queue.push('T|' + chart);
			} catch (e:Dynamic) {}
		}

		// 歌曲目录下的脚本（songs/<name>/*.hx）
		try {
			for (lib in Paths.assetsTree.libraries) {
				if (lib == null) continue;
				final texts = lib.list(lime.utils.AssetType.TEXT);
				if (texts == null) continue;
				for (id in texts)
					if (id.indexOf('songs/$name/') >= 0 && id.endsWith('.hx')) queue.push('T|' + id);
			}
		} catch (e:Dynamic) {}
	}

	override function update(elapsed:Float) {
		super.update(elapsed);

		// 每帧预读 4 个
		for (i in 0...4) {
			if (queue.length == 0) break;
			final item = queue.pop();
			final kind = item.substr(0, 1);
			final id = item.substr(2);
			try {
				if (kind == 'S') openfl.utils.Assets.getSound(id);
				else openfl.utils.Assets.getText(id);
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
				FlxG.switchState(new PlayState());
			});
		}
	}
}
