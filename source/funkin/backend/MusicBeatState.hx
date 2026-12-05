package funkin.backend;

import flixel.FlxState;
import flixel.FlxSubState;
import funkin.backend.scripting.DummyScript;
import funkin.backend.scripting.Script;
import funkin.backend.scripting.ScriptPack;
import funkin.backend.scripting.events.*;
import funkin.backend.system.Conductor;
import funkin.backend.system.Controls;
import funkin.backend.system.GraphicCacheSprite;
import funkin.backend.system.framerate.Framerate;
import funkin.backend.system.interfaces.IBeatReceiver;
import funkin.backend.system.interfaces.IBeatCancellableReceiver;
import funkin.options.PlayerSettings;
#if TOUCH_CONTROLS
import mobile.funkin.backend.utils.MobileData;
#end

/**
 * Base class for all the states.
 * Handles the scripts, the transitions, and the beat and step events.
**/
class MusicBeatState extends FlxState implements IBeatCancellableReceiver
{
	public static var instance:MusicBeatState;
	public var mobileManager:MobileControls;
	public function getMobilePadButton(name:String) {
		return mobileManager.getButtonFromName(name);
	}
	public function mobileCJustPressed(buttons:Dynamic):Bool {
		if (Std.isOfType(buttons, Array)) {
			for (button in (buttons:Array<String>)) {
				if (mobileManager.checkState(button, "justPressed"))
					return true;
			}
		}
		else if (Std.isOfType(buttons, String)) {
			return mobileManager.checkState((buttons:String), "justPressed");
		}
		return false;
	}
	public function mobileCPressed(buttons:Dynamic):Bool {
		if (Std.isOfType(buttons, Array)) {
			for (button in (buttons:Array<String>)) {
				if (mobileManager.checkState(button, "pressed"))
					return true;
			}
		}
		else if (Std.isOfType(buttons, String)) {
			return mobileManager.checkState((buttons:String), "pressed");
		}
		return false;
	}
	public function mobileCJustReleased(buttons:Dynamic):Bool {
		if (Std.isOfType(buttons, Array)) {
			for (button in (buttons:Array<String>)) {
				if (mobileManager.checkState(button, "justReleased"))
					return true;
			}
		}
		else if (Std.isOfType(buttons, String)) {
			return mobileManager.checkState((buttons:String), "justReleased");
		}
		return false;
	}
	public function mobileCReleased(buttons:Dynamic):Bool {
		if (Std.isOfType(buttons, Array)) {
			for (button in (buttons:Array<String>)) {
				if (mobileManager.checkState(button, "released"))
					return true;
			}
		}
		else if (Std.isOfType(buttons, String)) {
			return mobileManager.checkState((buttons:String), "released");
		}
		return false;
	}
	/* TouchPad / MobileControls —— 照搬 dustin-build 的 mobile.objects 体系 */
	#if TOUCH_CONTROLS
	public var touchPad:mobile.objects.TouchPad;
	public var mobileControls:mobile.objects.IMobileControls;
	public var mobileControlsCam:FlxCamera;
	public var tpadCam:FlxCamera;
	#end

	public function addTouchPad(DPad:String, Action:String)
	{
		#if TOUCH_CONTROLS
		touchPad = new mobile.objects.TouchPad(DPad, Action);
		add(touchPad);
		#end
	}

	public function removeTouchPad():Void
	{
		#if TOUCH_CONTROLS
		if (touchPad != null)
		{
			remove(touchPad);
			touchPad = FlxDestroyUtil.destroy(touchPad);
		}

		if (tpadCam != null)
		{
			FlxG.cameras.remove(tpadCam);
			tpadCam = FlxDestroyUtil.destroy(tpadCam);
		}
		#end
	}

	public function addMobileControls(defaultDrawTarget:Bool = false):Void
	{
		#if TOUCH_CONTROLS
		switch (MobileData.mode)
		{
			case 0: // Pad-Right
				mobileControls = new mobile.objects.TouchPad('RIGHT_FULL', 'NONE');
			case 1: // Pad-Left
				mobileControls = new mobile.objects.TouchPad('LEFT_FULL', 'NONE');
			case 2: // Pad-Custom
				mobileControls = MobileData.getTouchPadCustom(new mobile.objects.TouchPad('RIGHT_FULL', 'NONE'));
			case 3: // Hitbox
				mobileControls = new mobile.objects.Hitbox();
			case 4: // Official（FunkinCrew 手机版 Arrows 布局：判定线箭头当触摸键）
				mobileControls = new mobile.objects.TouchPad('ARROWS', 'NONE');
		}

		mobileControlsCam = new FlxCamera();
		mobileControlsCam.bgColor.alpha = 0;
		FlxG.cameras.add(mobileControlsCam, defaultDrawTarget);

		mobileControls.instance.cameras = [mobileControlsCam];
		mobileControls.instance.visible = false;
		add(mobileControls.instance);
		#end
	}

	public function removeMobileControls()
	{
		#if TOUCH_CONTROLS
		if (mobileControls != null)
		{
			var dead = mobileControls.instance;
			remove(dead);
			mobileControls.instance = FlxDestroyUtil.destroy(dead);
			mobileControls = null;

			// 别让静态单例挂着一具尸体
			if (mobile.funkin.backend.system.input.MobileInputManager.instance == dead)
				mobile.funkin.backend.system.input.MobileInputManager.instance = null;
		}

		if (mobileControlsCam != null)
		{
			FlxG.cameras.remove(mobileControlsCam);
			mobileControlsCam = FlxDestroyUtil.destroy(mobileControlsCam);
		}
		#end
	}

	public function addTouchPadCamera(?defaultDrawTarget:Bool = false) {
		#if TOUCH_CONTROLS
		if (touchPad != null)
		{
			tpadCam = new FlxCamera();
			tpadCam.bgColor.alpha = 0;
			FlxG.cameras.add(tpadCam, defaultDrawTarget);
			touchPad.cameras = [tpadCam];
		}
		#end
	}

	/**
	 * 重新按 `MobileData.mode` 生成手机控件（Pad-Right / Pad-Left / Pad-Custom / Hitbox）。
	**/
	public function applyMobileControlMode(?mode:Int = null):Void {
		#if TOUCH_CONTROLS
		if (mode != null) MobileData.mode = mode;
		removeMobileControls();
		addMobileControls();
		if (mobileControls != null && mobileControls.instance != null)
			mobileControls.instance.visible = true;
		#end
	}

	/* DPad */
	public function addDPad(DPad:String) {
		mobileManager.addDPad(DPad);
	}
	public function removeDPad() {
		mobileManager.removeDPad();
	}
	public function addDPadCamera() {
		mobileManager.addDPadCamera();
	}

	/* Button */
	public function addButton(Action:String) {
		mobileManager.addButton(Action);
	}
	public function removeButton() {
		mobileManager.removeButton();
	}
	public function addButtonCamera() {
		mobileManager.addButtonCamera();
	}

	/* Hitbox */
	public function addHitbox(?mode:String = "Normal"):Void {
		mobileManager.addHitbox(mode);
	}
	public function removeHitbox() {
		mobileManager.removeHitbox();
	}
	public function addHitboxCamera(defaultDrawTarget:Bool = false):Void {
		mobileManager.addHitboxCamera();
	}

	/* JoyStick */
	public function addJoyStick(joy:String) {
		mobileManager.addJoyStick(joy);
	}
	public function removeJoyStick() {
		mobileManager.removeJoyStick();
	}
	public function addJoyStickCamera() {
		mobileManager.addJoyStickCamera();
	}

	private var lastBeat:Float = 0;
	private var lastStep:Float = 0;

	/**
	 * Dummy sprite used to cache graphics to GPU.
	 */
	public var graphicCache:GraphicCacheSprite = new GraphicCacheSprite();
	/**
	 * Whenever the Conductor auto update should be enabled or not.
	 */
	public var cancelConductorUpdate:Bool = false;

	/**
	 * Current step
	 */
	public var curStep(get, never):Int;
	/**
	 * Current beat
	 */
	public var curBeat(get, never):Int;
	/**
	 * Current beat
	 */
	public var curMeasure(get, never):Int;
	/**
	 * Current step, as a `Float` (ex: 4.94, instead of 4)
	 */
	public var curStepFloat(get, never):Float;
	/**
	 * Current beat, as a `Float` (ex: 1.24, instead of 1)
	 */
	public var curBeatFloat(get, never):Float;
	/**
	 * Current beat, as a `Float` (ex: 1.24, instead of 1)
	 */
	public var curMeasureFloat(get, never):Float;
	/**
	 * Current song position (in milliseconds).
	 */
	public var songPos(get, never):Float;

	inline function get_curStep():Int
		return Conductor.curStep;
	inline function get_curBeat():Int
		return Conductor.curBeat;
	inline function get_curMeasure():Int
		return Conductor.curMeasure;
	inline function get_curStepFloat():Float
		return Conductor.curStepFloat;
	inline function get_curBeatFloat():Float
		return Conductor.curBeatFloat;
	inline function get_curMeasureFloat():Float
		return Conductor.curMeasureFloat;
	inline function get_songPos():Float
		return Conductor.songPosition;

	/**
	 * Game Controls. (All players / Solo)
	 */
	public var controls(get, never):Controls;

	/**
	 * Game Controls (Player 1 only)
	 */
	public var controlsP1(get, never):Controls;

	/**
	 * Game Controls (Player 2 only)
	 */
	public var controlsP2(get, never):Controls;

	/**
	 * Current injected script attached to the state. To add one, create a file at path "data/states/stateName" (ex: data/states/FreeplayState)
	 */
	public var stateScripts:ScriptPack;

	/**
	 * 官方 1.1.0-rc4 新增：用单个参数调用 state 脚本的函数。
	**/
	public function callOne(name:String, arg:Dynamic, ?defaultVal:Dynamic):Dynamic {
		if (stateScripts != null)
			return stateScripts.callOne(name, arg);
		return defaultVal;
	}

	public var scriptsAllowed:Bool = true;

	public static var lastScriptName:String = null;
	public static var lastStateName:String = null;

	public var scriptName:String = null;

	public static var skipTransOut:Bool = false;
	public static var skipTransIn:Bool = false;

	public static var ALLOW_DEV_RELOAD:Bool = true;

	inline function get_controls():Controls
		return PlayerSettings.solo.controls;
	inline function get_controlsP1():Controls
		return PlayerSettings.player1.controls;
	inline function get_controlsP2():Controls
		return PlayerSettings.player2.controls;

	public function new(scriptsAllowed:Bool = true, ?scriptName:String) {
		super();
		mobileManager = new MobileControls();
		mobileManager.antialiasing = true;
		this.scriptsAllowed = #if SOFTCODED_STATES scriptsAllowed #else false #end;

		if(lastStateName != (lastStateName = Type.getClassName(Type.getClass(this)))) {
			lastScriptName = null;
		}
		this.scriptName = scriptName != null ? scriptName : lastScriptName;
		lastScriptName = this.scriptName;
	}

	function loadScript() {
		var className = Type.getClassName(Type.getClass(this));
		if (stateScripts == null)
			(stateScripts = new ScriptPack(className)).setParent(this);
		if (scriptsAllowed) {
			if (stateScripts.scripts.length == 0) {
				var scriptName = this.scriptName != null ? this.scriptName : className.substr(className.lastIndexOf(".")+1);
				trace('[Y-E] loadScript $scriptName | mods=${funkin.backend.assets.ModsFolder.getLoadedMods()} | allowed=$scriptsAllowed');
				for (i in funkin.backend.assets.ModsFolder.getLoadedMods()) {
					var path = Paths.script('data/states/${scriptName}/LIB_$i');
					var script = Script.create(path);
					if (script is DummyScript) continue;
					script.remappedNames.set(script.fileName, '$i:${script.fileName}');
					stateScripts.add(script);
					script.load();
				}
				// ===== [Y-E] 兼容「单文件」state 脚本 =====
				// 无论上面的 LIB_<mod>.hx 有没有命中，都再试一次单文件 / 目录内脚本。
				// 有的模组两种布局并存（UndertaleMix 就是），只认 LIB_ 会漏掉单文件那份。
				{
					var plainPath = Paths.script('data/states/${scriptName}');
					var plainScript:Script = (plainPath != null) ? Script.create(plainPath) : null;
					// [Y-E] Assets 层拿不到时，直接扫模组目录找单文件 / 目录内的脚本
					if (plainScript == null || plainScript is DummyScript) {
						var found = __findModStateScript(scriptName);
						if (found != null)
							plainScript = Script.fromString(found.code, found.path);
					}
					var dup = false;
					if (plainScript != null && !(plainScript is DummyScript)) {
						for (sc in stateScripts.scripts)
							if (sc.fileName == plainScript.fileName) { dup = true; break; }
					}
					if (!dup && plainScript != null && !(plainScript is DummyScript)) {
						trace('[Y-E] state script $scriptName -> ${plainScript.fileName}');
						plainScript.remappedNames.set(plainScript.fileName, plainScript.fileName);
						stateScripts.add(plainScript);
						plainScript.load();
					} else if (!dup) {
						trace('[Y-E] state script $scriptName NOT FOUND');
					}
				}
			}
			#if EXPERMENTAL_SCRIPT_RELOADING
			else stateScripts.reload();
			#end
		}
	}

	// [Y-E] 直接扫模组目录找 state 脚本，绕开 Assets / Paths 的路径判断。支持：
	//   data/states/<X>.hx            单文件
	//   data/states/<X>/LIB_<mod>.hx  官方库结构
	//   data/states/<X>/<任意>.hx      目录内第一个脚本
	#if (MOD_SUPPORT && sys)
	private static function __findModStateScript(stateName:String):{code:String, path:String} {
		try {
			for (lib in funkin.backend.assets.ModsFolder.getLoadedModsLibs()) {
				var mod = lib.modName;
				var modRoot = lib.basePath;
				if (modRoot == null) continue;
				var base = '$modRoot/data/states/$stateName';
				for (ext in Script.scriptExtensions) {
					var p = '$base.$ext';
					if (sys.FileSystem.exists(p))
						return {code: sys.io.File.getContent(p), path: p};
				}
				if (sys.FileSystem.isDirectory(base)) {
					for (ext in Script.scriptExtensions) {
						var p = '$base/LIB_$mod.$ext';
						if (sys.FileSystem.exists(p))
							return {code: sys.io.File.getContent(p), path: p};
					}
					for (f in sys.FileSystem.readDirectory(base)) {
						for (ext in Script.scriptExtensions) {
							if (StringTools.endsWith(f, '.$ext')) {
								var p = '$base/$f';
								return {code: sys.io.File.getContent(p), path: p};
							}
						}
					}
				}
			}
		} catch (e:Dynamic) {
			trace('[Y-E] __findModStateScript fail $stateName :: $e');
		}
		return null;
	}
	#end

	public override function tryUpdate(elapsed:Float):Void
	{
		if (persistentUpdate || subState == null) {
			call("preUpdate", [elapsed]);
			update(elapsed);
			call("postUpdate", [elapsed]);
		}

		if (_requestSubStateReset) {
			_requestSubStateReset = false;
			resetSubState();
		}

		if (/*subState == null && */(ALLOW_DEV_RELOAD && controls.DEV_RELOAD)) {
			Logs.trace("Reloading Current State...", INFO, YELLOW);
			FlxG.resetState();
		}

		if (subState != null)
			subState.tryUpdate(elapsed);
	}

	override function create()
	{
		instance = this;
		loadScript();
		Framerate.offset.y = 0;
		super.create();
		add(mobileManager);
		call("create");
	}

	public override function createPost() {
		super.createPost();
		persistentUpdate = true;
		call("postCreate");
		if(!Flags.DISABLE_TRANSITIONS) {
			if (!skipTransIn)
				startTransition(null);
			skipTransIn = false;
			skipTransOut = false;
		}
	}

	public function startTransition(?newState:FlxState, skipSubStates:Bool = false):Bool {
		if (!skipSubStates) {
			var curCheckingSub:FlxSubState = subState;
			var found:FlxSubState = null;  // always gets the last one  - Nex

			while (curCheckingSub != null) {
				if (curCheckingSub is MusicBeatTransition) {
					found = null;  // avoiding infinite loops  - Nex
					break;
				}

				if (curCheckingSub is MusicBeatSubstate && cast(curCheckingSub, MusicBeatSubstate).canOpenCustomTransition) found = curCheckingSub;
				curCheckingSub = curCheckingSub.subState;
			}

			if (found != null) {
				found.openSubState(new MusicBeatTransition(newState));
				return true;  // "Started from a substate?"
			}
		}

		openSubState(new MusicBeatTransition(newState));
		return false;
	}

	public function call(name:String, ?args:Array<Dynamic>, ?defaultVal:Dynamic):Dynamic {
		// calls the function on the assigned script
		if(stateScripts != null)
			return stateScripts.call(name, args);
		return defaultVal;
	}

	public function event<T:CancellableEvent>(name:String, event:T):T {
		if(stateScripts != null)
			stateScripts.call(name, [event]);
		return event;
	}

	override function update(elapsed:Float)
	{
		call("update", [elapsed]);

		super.update(elapsed);
	}

	@:dox(hide) public function stepHit(curStep:Int):Void
	{
		for(e in members) if (e != null && e is IBeatReceiver) ({var _:IBeatReceiver=cast e;_;}).stepHit(curStep);
		call("stepHit", [curStep]);
	}

	@:dox(hide) public function beatHit(curBeat:Int):Void
	{
		for(e in members) if (e != null && e is IBeatReceiver) ({var _:IBeatReceiver=cast e;_;}).beatHit(curBeat);
		call("beatHit", [curBeat]);
	}

	@:dox(hide) public function measureHit(curMeasure:Int):Void
	{
		for(e in members) if (e != null && e is IBeatReceiver) ({var _:IBeatReceiver=cast e;_;}).measureHit(curMeasure);
		call("measureHit", [curMeasure]);
	}

	/**
	 * Shortcut to `FlxMath.lerp` or `CoolUtil.lerp`, depending on `fpsSensitive`
	 * @param v1 Value 1
	 * @param v2 Value 2
	 * @param ratio Ratio
	 * @param fpsSensitive Whenever the ratio should not be adjusted to run at the same speed independent of framerate.
	 */
	public function lerp(v1:Float, v2:Float, ratio:Float, fpsSensitive:Bool = false) {
		if (fpsSensitive)
			return FlxMath.lerp(v1, v2, ratio);
		else
			return CoolUtil.fpsLerp(v1, v2, ratio);
	}

	/**
	 * SCRIPTING STUFF
	 */
	public override function openSubState(subState:FlxSubState) {
		var e = event("onOpenSubState", EventManager.get(StateEvent).recycle(subState));
		if (!e.cancelled)
			super.openSubState(e.substate is FlxSubState ? cast e.substate : subState);
	}
	
	public override function closeSubState() {
		var e = event("onCloseSubState", EventManager.get(StateEvent).recycle(subState));
		if (!e.cancelled)
			super.closeSubState();
	}

	public override function onResize(w:Int, h:Int) {
		super.onResize(w, h);
		event("onResize", EventManager.get(ResizeEvent).recycle(w, h, null, null));
	}

	public override function destroy() {
		super.destroy();
		if (mobileManager != null) mobileManager.destroy();
		instance = null;
		graphicCache.destroy();
		call("destroy");
		stateScripts = FlxDestroyUtil.destroy(stateScripts);
	}

	public override function draw() {
		graphicCache.draw();
		var e = event("draw", EventManager.get(DrawEvent).recycle());
		if (!e.cancelled)
			super.draw();
		event("postDraw", e);
	}

	public override function switchTo(nextState:FlxState) {
		var e = event("onStateSwitch", EventManager.get(StateEvent).recycle(nextState));
		if (e.cancelled)
			return false;

		if(Flags.DISABLE_TRANSITIONS)
			return true;

		if (skipTransOut || (subState is MusicBeatTransition && cast(subState, MusicBeatTransition).newState != null))
			return true;
		startTransition(e.substate);
		persistentUpdate = false;
		return false;
	}

	public override function onFocus() {
		super.onFocus();
		call("onFocus");
	}

	public override function onFocusLost() {
		super.onFocusLost();
		call("onFocusLost");
	}

	public override function resetSubState() {
		super.resetSubState();
		if (subState != null && subState is MusicBeatSubstate) {
			var subState:MusicBeatSubstate = cast subState;
			subState.parent = this;
			subState.onSubstateOpen();
		}
	}
}
