package funkin.backend.system;

import funkin.options.PlayerSettings;
import flixel.input.keyboard.FlxKey;
import flixel.FlxGame;
import flixel.FlxG;
import openfl.events.KeyboardEvent;

class FunkinGame extends FlxGame {
	var skipNextTickUpdate:Bool = false;

<<<<<<< HEAD
	#if desktop
	var fullscreenListener:KeyboardEvent->Void;

	override function create(_):Void {
		super.create(_);

		if (stage == null) return;

		// In the future, make it so any keybinds are able to toggle fullscreen instead of just F11
		stage.addEventListener(KeyboardEvent.KEY_DOWN, function(e:KeyboardEvent) {
			if (e.keyCode == 122) {
				FlxG.fullscreen = !FlxG.fullscreen;
			}
		});
	}
	#end
=======
>>>>>>> v1.1.0
	public override function switchState() {
		super.switchState();
		// draw once to put all images in gpu then put the last update time to now to prevent lag spikes or whatever
		draw();
		_total = ticks = getTicks();
		skipNextTickUpdate = true;
	}

<<<<<<< HEAD
	public override function onEnterFrame(t) {
		if (skipNextTickUpdate != (skipNextTickUpdate = false)) _total = ticks = getTicks();
		super.onEnterFrame(t);
	}
}
=======
	var __skipNextFullscreenToggle:Bool = false;
	override function __enterFrame(deltaTime:Float) {
		// The state that threw must not update again, or it throws on every frame.
		if (CrashHandler.blocking) {
			ticks = getTicks();
			try {
				draw();
			} catch (_:Dynamic) {}
			return;
		}
		if (skipNextTickUpdate != (skipNextTickUpdate = false)) ticks = getTicks();
		if (manualPause) {
			var prevAutoPause = FlxG.autoPause;
			FlxG.autoPause = true;
			super.__enterFrame(deltaTime);
			FlxG.autoPause = prevAutoPause;
			draw();
			return;
		}
		super.__enterFrame(deltaTime);
	}

	override function step(deltaTime:Float) {
		super.step(deltaTime);
		#if desktop
		#if FLX_RECORD
		if (replaying) return;
		#end

		// Toggling fullscreen tends to call __enterFrame for resizing, so do a debounce
		if (__skipNextFullscreenToggle) __skipNextFullscreenToggle = false;
		else if (funkin.options.PlayerSettings.solo.controls.FULLSCREEN) {
			__skipNextFullscreenToggle = true;
			FlxG.fullscreen = !FlxG.fullscreen;
		}
		#end
	}

	override public function onFocus(_):Void {
		if (manualPause) return;
		super.onFocus(_);
	}

	override public function onFocusLost(event:Event):Void {
		if (manualPause) return;
		super.onFocusLost(event);
	}

	public function toggleManualPause() {
		var prevAutoPause = FlxG.autoPause;
		FlxG.autoPause = true;

		if (!manualPause) {
			onFocusLost(null);
			manualPause = true;
		} else {
			manualPause = false;
			onFocus(null);
		}
		FlxG.autoPause = prevAutoPause;
	}
}
>>>>>>> v1.1.0
