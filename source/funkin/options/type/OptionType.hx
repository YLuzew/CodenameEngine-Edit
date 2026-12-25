package funkin.options.type;

import flixel.FlxSprite;
import flixel.group.FlxSpriteGroup;
import flixel.util.FlxColor;
import funkin.backend.system.Controls;
import funkin.options.TreeMenu.ITreeOption;

/**
 * Base class for all option types.
 * Used in OptionsMenu.
**/
class OptionType extends FlxSpriteGroup implements ITreeOption {
	public var selected:Bool = false;
	public var locked(default, set):Bool;

	public var text(default, set):String;
	public var rawText(default, set):String;
	public var desc:String;
	public var rawDesc(default, set):String;

	// [Y-E] 行高：新版设置页一行 68；模组模式走原版树菜单，仍是原版的 120。
public var itemHeight:Float = #if MOD_SUPPORT (funkin.options.OptionsMenu.modded ? 120 : 68) #else 68 #end;
	/** [Y-E] 选中时铺满整行的底色，比压暗文字更好认 */
	public var __bg:FlxSprite;

	public var editorFlashColor:FlxColor = FlxColor.WHITE;

	public function new(text:String, desc:String) {
		super();
		rawText = text;
		rawDesc = desc;

		// 底色先加，保证在任何文字/slider 之下
		if (!funkin.options.OptionsMenu.modded) {
			__bg = new FlxSprite(-24, 0).makeGraphic(FlxG.width - 300, Std.int(itemHeight) - 2, 0xFFFF9C00);
			__bg.alpha = 0;
			__bg.scrollFactor.set();
			add(__bg);
		}
	}

	function set_locked(v:Bool) {
		if (locked == (locked = v)) return v;
		color = locked ? 0xFF7F7F7F : 0xFFFFFFFF;
		return v;
	}

	function set_text(v:String) return text = v;
	function set_rawText(v:String) {
		rawText = v;
		text = TU.exists(rawText) ? TU.translate(rawText) : rawText;
		return v;
	}

	function set_rawDesc(v:String) {
		rawDesc = v;
		desc = TU.exists(rawDesc) ? TU.translate(rawDesc) : rawDesc;
		return v;
	}

	public function reloadStrings() {
		rawText = rawText;
		rawDesc = rawDesc;
	}

	public override function update(elapsed:Float) {
		super.update(elapsed);
		alpha = 1;
		if (__bg != null) __bg.alpha = (selected && !locked) ? 0.14 : 0;
	}

	public function changeSelection(change:Int) {}
	public function select() {}

	override function get_height() return itemHeight;
}