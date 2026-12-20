package funkin.options;

import haxe.xml.Access;
import flixel.util.typeLimit.OneOfThree;
import funkin.editors.ui.UIState;
import funkin.options.categories.*;
import funkin.options.type.*;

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
