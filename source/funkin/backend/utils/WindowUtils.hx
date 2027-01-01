package funkin.backend.utils;

import openfl.Lib;

final class WindowUtils {
	public static var title(default, set):String;
	private static function set_title(value:String):String {
		title = value;
		updateTitle();
		return value;
	}
	public static var prefix(default, set):String = "";
	private static function set_prefix(value:String):String {
		prefix = value;
		updateTitle();
		return value;
	}
	public static var suffix(default, set):String = "";
	private static function set_suffix(value:String):String {
		suffix = value;
		updateTitle();
		return value;
	}

	public static var preventClosing:Bool = true;
	public static var onClosing:Void->Void;

	static var __triedClosing:Bool = false;
	public static inline function resetClosing() __triedClosing = false;

	@:dox(hide) public static inline function init() {
		Lib.application.window.onClose.add(function () {
			if (preventClosing && !__triedClosing) {
				Lib.application.window.onClose.cancel();
				__triedClosing = true;
			}
			if (onClosing != null) onClosing();
		});
	}

	/**
	 * Resets the window title to the application name and resets the prefix and suffix.
	**/
	public static inline function resetTitle() {
		resetAffixes(false);
<<<<<<< HEAD
		title = Flags.TITLE;
=======
		title = Flags.WINDOW_TITLE_USE_MOD_NAME ? Flags.MOD_NAME : Flags.TITLE;
	}

	/**
	 * Resets the window icon to the application or mod default icons.
	**/
	public static function resetIcon() {
		if (Flags.modIconImages.length == 0) Lib.application.window.setIcon(null);
		else Lib.application.window.setIcons(Flags.modIconImages);
	}

	/**
	 * Changes the window resolution.
	 * @param width The window's resolution width (Defaults to Flags.GAME_WIDTH or 1280).
	 * @param height The window's resolution height (Defaults to Flags.GAME_HEIGHT or 720).
	 * @param updateWindow Should it also update the window size and re-centers the position.
	**/
	public static function setResolution(?width:Int, ?height:Int, updateWindow = true) @:privateAccess {
		if (width == null) width = Flags.GAME_WIDTH;
		if (height == null) height = Flags.GAME_HEIGHT;

		if (FlxG.width == width && FlxG.height == height) return;

		FlxG.width = FlxG.initialWidth = width;
		FlxG.height = FlxG.initialHeight = height;

		if (updateWindow) {
			final window = Lib.application.window;
			final scale = MathUtil.minSmart(window.display.bounds.width / width, window.display.bounds.height / height, 1.0);

			window.resize(Std.int(width * scale), Std.int(height * scale));
			window.move(
				Std.int(window.display.safeArea.x + (window.display.safeArea.width - window.width) * 0.5),
				Std.int(window.display.safeArea.y + (window.display.safeArea.height - window.height) * 0.5)
			);
		}

		if (FlxG.scaleMode != null) FlxG.scaleMode.onMeasure(width, height);
>>>>>>> v1.1.0
	}

	/**
	 * Resets the prefix and suffix.
	 * @param update Should it update window title.
	**/
	public static inline function resetAffixes(update = true) {
		prefix = suffix = "";
		if (update) updateTitle();
	}

	/**
	 * Sets the window title and icon.
	 * @param title The title to set.
	 * @param image The image to set as the icon.
	**/
	public static inline function setWindow(?title:String, ?image:String)
	{
		// TODO: Implement ICON SIZES in Flags.
		WindowUtils.title = title != null ? title : (Flags.WINDOW_TITLE_USE_MOD_NAME ? Flags.MOD_NAME : Flags.TITLE);

		var iconPath = image != null ? image : Flags.MOD_ICON;
		if (Assets.exists(Paths.image(iconPath))) Lib.application.window.setIcon(lime.graphics.Image.fromBytes(Assets.getBytes(Paths.image(iconPath))));
	}

	/**
	 * Updates the window title to have the current title and prefix/suffix.
	**/
	public static inline function updateTitle()
		Lib.application.window.title = '$prefix$title$suffix';

	// backwards compat
	@:noCompletion public static var endfix(get, set):String;
	@:noCompletion private inline static function set_endfix(value:String):String {
		return suffix = value;
	}
	@:noCompletion private inline static function get_endfix():String {
		return suffix;
	}

	@:noCompletion public static var winTitle(get, set):String;
	@:noCompletion private inline static function get_winTitle():String {
		return title;
	}
	@:noCompletion private inline static function set_winTitle(value:String):String {
		return title = value;
	}
}
