package funkin.options.categories;

import flixel.util.FlxTimer;
import funkin.backend.system.Conductor;

class GameplayOptions extends TreeMenuScreen {
	var __metronome = FlxG.sound.load(Paths.sound(Flags.DEFAULT_CHARTER_METRONOME_SOUND));
	var offsetSetting:NumOption;

	public function new() {
		super('optionsTree.gameplay-name', 'optionsTree.gameplay-desc', 'GameplayOptions.', ['FULL', 'A_B']);

		add(new Checkbox(getNameID('downscroll'), getDescID('downscroll'), 'downscroll'));
		add(new Checkbox(getNameID('ghostTapping'), getDescID('ghostTapping'), 'ghostTapping'));
		add(new Checkbox(getNameID('naughtyness'), getDescID('naughtyness'), 'naughtyness'));
		add(new Checkbox(getNameID('camZoomOnBeat'), getDescID('camZoomOnBeat'), 'camZoomOnBeat'));
		add(new Checkbox(getNameID('autoPause'), getDescID('autoPause'), 'autoPause', __changeAutoPause));
		add(offsetSetting = new NumOption(getNameID('songOffset'), getDescID('songOffset'), -999, 999, 1, 'songOffset', __changeOffset));
		add(new SliderOption(getNameID('volumeMusic'), getDescID('volumeMusic'), 0, 1, 1, 5, 'volumeMusic', -1, __changeVolumeMusic));
		add(new SliderOption(getNameID('volumeSFX'), getDescID('volumeSFX'), 0, 1, 1, 5, 'volumeSFX'));
		// 照搬 Psych Engine：命中音效 + 音量
		add(new ArrayOption(getNameID('hitsound'), getDescID('hitsound'), ["None", "hitsound"],
			["None", "Hitsound"], 'hitsound'));
		add(new SliderOption(getNameID('hitsoundVolume'), getDescID('hitsoundVolume'), 0, 1, 1, 10, 'hitsoundVolume'));

		// 搬自 PE 的「Adjust Delay and Combo」：只要 combo，进可视化界面拖着调
		add(new TextOption(getNameID('adjustCombo'), getDescID('adjustCombo'), ' >', __openAdjustCombo));

		add(new Separator());
		add(new TextOption('optionsMenu.advanced', 'optionsTree.gameplay.advanced-desc', ' >', () ->
			parent.addMenu(new AdvancedGameplayOptions())));
	}

	private function __changeAutoPause() FlxG.autoPause = Options.autoPause;

	private function __openAdjustCombo() {
		// 和 OptionsMenu 打开其它子界面一样：先停掉菜单自己的 update/draw，
		// 否则两边同时跑输入，子界面还没来得及接管就被菜单吃掉了。
		persistentUpdate = false;
		persistentDraw = true;
		final st:funkin.backend.MusicBeatState = cast FlxG.state;
		if (st != null) st.openSubState(new funkin.options.AdjustComboSubState());
	}
	private function __changeOffset(offset:Float) Conductor.songOffset = offset;
	private function __changeVolumeMusic(value:Float) FlxG.sound.defaultMusicGroup.volume = value;

	var __lastBeat:Int = 0;
	var __lastSongBeat:Int = 0;

	override function update(elapsed:Float) {
		super.update(elapsed);
		FlxG.camera.zoom = CoolUtil.fpsLerp(FlxG.camera.zoom, 1, 0.1);

		if (offsetSetting.selected) {
			if (__lastBeat != Conductor.curBeat) {
				FlxG.camera.zoom += 0.03;
				__lastBeat = Conductor.curBeat;
			}

			var beat = Math.floor(Conductor.getTimeInBeats(FlxG.sound.music.time));
			if (__lastSongBeat != beat) {
				__metronome.replay();
				__lastSongBeat = beat;
			}
		}
	}

	override function changeSelection(change:Int, force:Bool = false) {
		super.changeSelection(change, force);
		if (offsetSetting.selected) FlxG.sound.music.volume = 0.5;
		else FlxG.sound.music.volume = 1;
	}

	override function close() {
		super.close();

		FlxG.camera.zoom = 1;
		FlxG.sound.music.volume = 1;
	}
}

class AdvancedGameplayOptions extends TreeMenuScreen {
	public function new() {
		super('optionsMenu.advanced', 'optionsTree.gameplay.advanced-desc', 'GameplayOptions.Advanced.', ['UP_DOWN', 'A_B']);

		// Remove locked whenever this PR from FunkinCrew is merged.
		// https://github.com/FunkinCrew/lime/pull/57
		for (checkbox in [
			new Checkbox(getNameID('streamedMusic'), getDescID('streamedMusic'), 'streamedMusic'),
			new Checkbox(getNameID('streamedVocals'), getDescID('streamedVocals'), 'streamedVocals')
		]) {
			checkbox.locked = true;
			add(checkbox);
		}
	}
}