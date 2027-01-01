package funkin.backend.scripting;

import flixel.FlxState;
import funkin.backend.assets.ModsFolder;
import funkin.backend.scripting.events.CancellableEvent;
import funkin.backend.system.Conductor;
import funkin.options.PlayerSettings;

#if GLOBAL_SCRIPT
/**
 * Class for THE Global Script, aka script that runs in the background at all times.
 */
class GlobalScript {
	public static var scripts:ScriptPack;

	private static var initialized:Bool = false;
	private static var reloading:Bool = false;
	private static var _lastAllow_Reload:Bool = false;

	public static function init() {
		if(initialized) return;
		initialized = true;
		#if MOD_SUPPORT
		ModsFolder.onModSwitch.add(onModSwitch);
		#end

		Conductor.onBeatHit.add(beatHit);
		Conductor.onStepHit.add(stepHit);

		FlxG.signals.focusGained.add(function() {
			call("focusGained");
		});
		FlxG.signals.focusLost.add(function() {
			call("focusLost");
		});
		FlxG.signals.gameResized.add(function(w:Int, h:Int) {
			call("gameResized", [w, h]);
		});
		FlxG.signals.postDraw.add(function() {
			call("postDraw");
		});
		FlxG.signals.postGameReset.add(function() {
			call("postGameReset");
		});
		FlxG.signals.postGameStart.add(function() {
			call("postGameStart");
		});
		FlxG.signals.postStateSwitch.add(function() {
			call("postStateSwitch");
		});
		FlxG.signals.postUpdate.add(function() {
			callOne("postUpdate", FlxG.elapsed);

			if (reloading) {
				reloading = false;
				MusicBeatState.ALLOW_DEV_RELOAD = _lastAllow_Reload;
			}
		});
		FlxG.signals.preDraw.add(function() {
			call("preDraw");
		});
		FlxG.signals.preGameReset.add(function() {
			call("preGameReset");
		});
		FlxG.signals.preGameStart.add(function() {
			call("preGameStart");
		});
		FlxG.signals.preStateCreate.add(function(state:FlxState) {
			callOne("preStateCreate", state);
		});
		FlxG.signals.preStateSwitch.add(function() {
			call("preStateSwitch");

			if (Flags.PATHS_CACHE_RESET_ON_SWITCH_STATE) { Paths.assetsTree.resetAssetPathCache(); Paths.resetExistingPathCache(); }

			var stateName = Type.getClassName(Type.getClass(@:privateAccess FlxG.game._requestedState));
			stateName = stateName.substring(stateName.lastIndexOf(".") + 1);
			if (Flags.MOD_REDIRECT_STATES.exists(stateName)) {
				@:privateAccess {
					var classFromString = Type.resolveClass(Flags.MOD_REDIRECT_STATES.get(stateName));
					if (classFromString != null) FlxG.game._requestedState = Type.createInstance(classFromString, []);
					else FlxG.game._requestedState = new funkin.backend.scripting.ModState(Flags.MOD_REDIRECT_STATES.get(stateName));
				}
			}
		});

		FlxG.signals.preUpdate.add(function() {
			callOne("preUpdate", FlxG.elapsed);
			callOne("update", FlxG.elapsed);

			if (FlxG.keys.pressed.SHIFT) {
				// If we want, we could just make reseting GlobalScript it's own keybind, but for now this works.
				if (PlayerSettings.solo.controls.DEV_RELOAD) {
					reloading = true;
					Logs.trace("Reloading Global Scripts...", INFO, YELLOW);

					// yeah its a bit messy, sorry. This just prevents actually reloading the actual state.
					_lastAllow_Reload = MusicBeatState.ALLOW_DEV_RELOAD;
					MusicBeatState.ALLOW_DEV_RELOAD = false;

					// Would be better to just re-initalize GlobalScript so there aren't any lose ends.
					onModSwitch(#if MOD_SUPPORT ModsFolder.currentModFolder #else null #end);
				}
			}
		});
	}

	public static function onModSwitch(newMod:String) {
		destroy();
		scripts = new ScriptPack("GlobalScript");
		for (lib in funkin.backend.assets.ModsFolder.getLoadedModsLibs()) {
			var modName = lib.modName;
			var path = Paths.script('data/global/LIB_$modName');
			var script = Script.create(path);
			// [Y-E] 绝大多数模组用的是单文件 data/global.hx；官方这里只找 data/global/LIB_<mod>.hx，
			// 于是 global.hx 从来没被执行 —— 模组在 new() 里设的 StateRedirects（标题画面/开场动画）
			// 和存档默认值全部丢失，表现就是「模组进了但流程不对」。
			if (script is DummyScript) script = Script.create(Paths.script('data/global'));
			if (script is DummyScript) continue;
			script.remappedNames.set(script.fileName, '$modName:${script.fileName}');
			// so you can get the current mod's library in GloablScript :)
			// you should not make this a static variable then all scripts will try to reference the 1 static variable, which will be overwritten :yoikes:
			script.set("MOD_LIBRARY", lib);
			scripts.add(script);
			script.load();
		}
	}

	public static inline function event<T:CancellableEvent>(name:String, event:T):T {
		if (scripts != null)
			scripts.event(name, event);
		return event;
	}

	public static inline function call(name:String, ?args:Array<Dynamic>)
		if (scripts != null) scripts.call(name, args);

	public static inline function callOne(name:String, ?args:Dynamic)
		if (scripts != null) scripts.callOne(name, args);

	public static inline function beatHit(curBeat:Int)
		callOne("beatHit", curBeat);

	public static inline function stepHit(curStep:Int)
		callOne("stepHit", curStep);

	public static inline function destroy() if (scripts != null) {
		call("destroy");
		scripts = FlxDestroyUtil.destroy(scripts);
	}
}
#end