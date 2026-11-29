package mobile.funkin.backend.system;

#if TOUCH_CONTROLS
import flixel.FlxObject;
import flixel.addons.display.FlxBackdrop;
import flixel.addons.display.FlxGridOverlay;
import flixel.util.FlxGradient;
import mobile.funkin.backend.utils.TouchUtil;
import flixel.input.touch.FlxTouch;
import flixel.ui.FlxButton as UIButton;
import funkin.backend.MusicBeatSubstate;
import flixel.text.FlxText;
import funkin.game.PlayState;
import mobile.objects.Alphabet;
import mobile.objects.MobileControls;

class MobileControlSelectSubState extends MusicBeatSubstate
{
	var options:Array<String> = ['Pad-Right', 'Pad-Left', 'Pad-Custom', 'Hitbox', 'Official'];
	var control:MobileControls;
	var leftArrow:FlxSprite;
	var rightArrow:FlxSprite;
	var itemText:Alphabet;
	var positionText:FlxText;
	var positionTextBg:FlxSprite;
	var bg:FlxBackdrop;
	var ui:FlxCamera;
	var curOption:Int = MobileData.mode;
	var buttonBinded:Bool = false;
	var bindButton:TouchButton;
	var reset:UIButton;
	var tweenieShit:Float = 0;

	public function new()
	{
		super();
		
		PlayState.qqqeb = true;

		bg = new FlxBackdrop(FlxGridOverlay.createGrid(80, 80, 160, 160, true,
			FlxColor.fromRGB(FlxG.random.int(0, 255), FlxG.random.int(0, 255), FlxG.random.int(0, 255)),
			FlxColor.fromRGB(FlxG.random.int(0, 255), FlxG.random.int(0, 255), FlxG.random.int(0, 255))));
		bg.velocity.set(40, 40);
		bg.alpha = 0;
		bg.antialiasing = Options.antialiasing;
		FlxTween.tween(bg, {alpha: 0.45}, 0.3, {
			ease: FlxEase.quadOut,
			onComplete: (twn:FlxTween) ->
			{
				FlxTween.tween(ui, {alpha: 1}, 0.2, {ease: FlxEase.circOut});
			}
		});
		add(bg);

		FlxG.mouse.visible = !FlxG.onMobile;

		// 关键：FlxCamera 默认宽高是 0，尺寸不给的话 touch.getWorldPosition(ui) 全是错的，
		// 结果就是「只有走默认相机的 FlxButton（Exit & Save）能点，其它全失灵」
		ui = new FlxCamera(0, 0, FlxG.width, FlxG.height);
		ui.bgColor.alpha = 0;
		ui.alpha = 0;
		FlxG.cameras.add(ui, false);

		itemText = new Alphabet(0, 60, '');
		itemText.alignment = LEFT;
		itemText.cameras = [ui];
		add(itemText);

		leftArrow = new FlxSprite(0, itemText.y - 25);
		leftArrow.frames = Paths.getSparrowAtlas('campaign_menu_UI_assets');
		leftArrow.animation.addByPrefix('idle', 'arrow left');
		leftArrow.animation.addByPrefix('press', "arrow push left");
		leftArrow.animation.play('idle');
		leftArrow.cameras = [ui];
		add(leftArrow);

		itemText.x = leftArrow.width + 70;
		leftArrow.x = itemText.x - 60;

		rightArrow = new FlxSprite().loadGraphicFromSprite(leftArrow);
		rightArrow.flipX = true;
		rightArrow.setPosition(itemText.x + itemText.width + 10, itemText.y - 25);
		rightArrow.cameras = [ui];
		add(rightArrow);

		positionText = new FlxText(0, FlxG.height, FlxG.width / 4, '');
		positionText.setFormat(Paths.font("vcr.ttf"), 18, FlxColor.WHITE, FlxTextAlign.LEFT);
		positionText.visible = false;

		positionTextBg = FlxGradient.createGradientFlxSprite(250, 150, [FlxColor.BLACK, FlxColor.BLACK, FlxColor.BLACK, FlxColor.TRANSPARENT], 1, 360);
		positionTextBg.setPosition(0, FlxG.height - positionTextBg.height);
		positionTextBg.visible = false;
		positionTextBg.alpha = 0.8;
		add(positionTextBg);
		positionText.cameras = [ui];
		add(positionText);

		var exit = new UIButton(0, itemText.y - 25, "Exit & Save", () ->
		{
			if (options[curOption].toLowerCase().contains('pad'))
				control.touchPad.setExtrasDefaultPos();
			if (options[curOption] == 'Pad-Extra')
			{
				var nuhuh = new FlxText(0, 0, FlxG.width / 2, 'Pad-Extra Is Just A Binding Option\nPlease Select A Different Option To Exit.');
				nuhuh.setFormat(Paths.font("vcr.ttf"), 32, FlxColor.WHITE, FlxTextAlign.CENTER);
				nuhuh.screenCenter();
				nuhuh.cameras = [ui];
				add(nuhuh);
				FlxTween.tween(nuhuh, {alpha: 0}, 3.4, {
					ease: FlxEase.circOut,
					onComplete: (twn:FlxTween) ->
					{
						nuhuh.destroy();
						remove(nuhuh);
					}
				});
				return;
			}
			MobileData.mode = curOption;
			if (options[curOption] == 'Pad-Custom')
				MobileData.setTouchPadCustom(control.touchPad);
			FlxG.mouse.visible = false;
			FlxG.sound.play(Paths.sound('menu/cancel'));
			MobileData.forcedMode = null;
			close();
			PlayState.qqqeb = false;
		});
		exit.color = FlxColor.LIME;
		exit.setGraphicSize(Std.int(exit.width) * 3);
		exit.updateHitbox();
		exit.x = FlxG.width - exit.width - 70;
		exit.label.setFormat(Paths.font('vcr.ttf'), 28, FlxColor.WHITE, FlxTextAlign.CENTER);
		exit.label.fieldWidth = exit.width;
		exit.label.x = ((exit.width - exit.label.width) / 2) + exit.x;
		exit.label.offset.y = -10; // WHY THE FUCK I CAN'T CHANGE THE LABEL Y
		exit.cameras = [ui];
		add(exit);

		reset = new UIButton(exit.x, exit.height + exit.y + 20, "Reset", () ->
		{
			// 清掉已保存的位置，再按 DPadModes 重新构建，才会回到最初的布局
			MobileData.clearTouchPadCustom();
			changeControls();
			FlxG.sound.play(Paths.sound('menu/cancel'));
		});
		reset.color = FlxColor.RED;
		reset.setGraphicSize(Std.int(reset.width) * 3);
		reset.updateHitbox();
		reset.label.setFormat(Paths.font('vcr.ttf'), 28, FlxColor.WHITE, FlxTextAlign.CENTER);
		reset.label.fieldWidth = reset.width;
		reset.label.x = ((reset.width - reset.label.width) / 2) + reset.x;
		reset.label.offset.y = -10;
		reset.cameras = [ui];
		add(reset);

		changeOption(0);
	}

	override function update(elapsed:Float)
	{
		checkArrowButton(leftArrow, () ->
		{
			changeOption(-1);
		});

		checkArrowButton(rightArrow, () ->
		{
			changeOption(1);
		});

		if (options[curOption] == 'Pad-Custom' || options[curOption] == 'Pad-Extra')
		{
			if (buttonBinded)
			{
				if (__anyJustReleased() || !__anyPressed())
				{
					bindButton = null;
					buttonBinded = false;
				}
				else
					moveButton(__activePointer(), bindButton);
			}
			else if (__anyJustPressed())
			{
				control.touchPad.forEachAlive((button:TouchButton) ->
				{
					if (buttonBinded || button == null) return;
					if (__touchOverlaps(button, ui))
						moveButton(__activePointer(), button);
				});
			}
			control.touchPad.forEachAlive((button:TouchButton) ->
			{
				if (button != bindButton && buttonBinded)
				{
					bindButton.centerBounds();
					button.bounds.immovable = true;
					bindButton.bounds.immovable = false;
					button.centerBounds();
					FlxG.overlap(bindButton.bounds, button.bounds, function(a:Dynamic, b:Dynamic)
					{ // these args dosen't work fuck them :/
						bindButton.centerInBounds();
						button.centerBounds();
						bindButton.bounds.immovable = true;
						button.bounds.immovable = false;
						// trace('button${bindButton.tag} & button${button.tag} collided');
					}, function(a:Dynamic, b:Dynamic)
					{
						if (!bindButton.bounds.immovable)
						{
							/*if (bindButton.bounds.x > button.bounds.x)
								bindButton.bounds.x = button.bounds.x + button.bounds.width;
							else
								bindButton.bounds.x = button.bounds.x - button.bounds.width;

							if (bindButton.bounds.y > button.bounds.y)
								bindButton.bounds.y = button.bounds.y + button.bounds.height;
							else if (bindButton.bounds.y != button.bounds.y)
								bindButton.bounds.y = button.bounds.y - button.bounds.height;.*/
						}
						return true;
					});
					/*FlxG.collide(bindButton.bounds, button.bounds, function(a:Dynamic, b:Dynamic) { // these args dosen't work fuck them :/
						bindButton.centerInBounds();
						button.centerBounds();
						bindButton.bounds.immovable = true;
						button.bounds.immovable = false;
						trace('button${bindButton.tag} & button${button.tag} collided');
					});*/
				}
			});
		}

		tweenieShit += 180 * elapsed;

		super.update(elapsed);
	}

	function changeControls(?type:Int)
	{
		if (type == null)
			type = curOption;
		if (control != null)
			control.destroy();
		if (members.contains(control))
			remove(control);
		control = new MobileControls(type);
		add(control);
		control.cameras = [ui];
	}

	function changeOption(change:Int)
	{
		FlxG.sound.play(Paths.sound('menu/scroll'));
		curOption += change;

		if (curOption < 0)
			curOption = options.length - 1;
		if (curOption >= options.length)
			curOption = 0;

		switch (curOption)
		{
			case 0 | 1 | 3 | 4:
				reset.visible = false;
				changeControls();
			case 2:
				reset.visible = true;
				changeControls();
			case 5:
				reset.visible = true;
				changeControls(0);
				control.touchPad.forEachAlive((button:TouchButton) ->
				{
					var ignore = ['G', 'S'];
					if (!ignore.contains(button.tag.toUpperCase()))
						button.visible = button.active = false;
				});
		}
		updatePosText();
		setOptionText();
	}

	function setOptionText()
	{
		itemText.text = options[curOption].replace('-', ' ');
		itemText.updateHitbox();
		itemText.offset.set(0, 15);
		FlxTween.tween(rightArrow, {x: itemText.x + itemText.width + 10}, 0.1, {ease: FlxEase.quintOut});
	}

	function updatePosText()
	{
		var optionName = options[curOption];
		if (optionName == 'Pad-Custom' || optionName == 'Pad-Extra')
		{
			positionText.visible = positionTextBg.visible = true;
			if (optionName == 'Pad-Custom')
			{
				positionText.text = 'LEFT X: ${control.touchPad.buttonLeft.x} - Y: ${control.touchPad.buttonLeft.y}\nDOWN X: ${control.touchPad.buttonDown.x} - Y: ${control.touchPad.buttonDown.y}\n\nUP X: ${control.touchPad.buttonUp.x} - Y: ${control.touchPad.buttonUp.y}\nRIGHT X: ${control.touchPad.buttonRight.x} - Y: ${control.touchPad.buttonRight.y}';
			}
			else
			{
				positionText.text = 'S X: ${control.touchPad.buttonExtra.x} - Y: ${control.touchPad.buttonExtra.y}\n\n\n\nG X: ${control.touchPad.buttonExtra2.x} - Y: ${control.touchPad.buttonExtra2.y}';
			}
			positionText.setPosition(0, (((positionTextBg.height - positionText.height) / 2) + positionTextBg.y));
		}
		else
			positionText.visible = positionTextBg.visible = false;
	}

	/** Edit 里 FlxG.touches 可能为空，退回 FlxG.mouse（Android 上触摸会同步到它） **/
	function __activePointer():flixel.input.FlxPointer
	{
		final t = __firstTouch();
		if (t != null) return t;
		return FlxG.mouse;
	}

	/** 直连 FlxG.touches 的判定（编辑器 UI 一直这么用，手机上可用） **/
	/** FlxTouch 与 mouse 双通道并集：哪条通就用哪条，不再赌单一通道 **/
	function __touchOverlaps(obj:FlxSprite, cam:FlxCamera):Bool
	{
		if (obj == null) return false;
		for (t in FlxG.touches.list) {
			if (t == null) continue;
			if (obj.overlapsPoint(t.getWorldPosition(cam, FlxPoint.weak()), true, cam)) return true;
		}
		return FlxG.mouse.overlaps(obj, cam);
	}

	function __anyPressed():Bool {
		for (t in FlxG.touches.list) if (t != null && t.pressed) return true;
		return FlxG.mouse.pressed;
	}

	function __anyJustPressed():Bool {
		for (t in FlxG.touches.list) if (t != null && t.justPressed) return true;
		return FlxG.mouse.justPressed;
	}

	function __anyJustReleased():Bool {
		for (t in FlxG.touches.list) if (t != null && t.justReleased) return true;
		return FlxG.mouse.justReleased;
	}

	function __firstTouch():FlxTouch {
		for (t in FlxG.touches.list) if (t != null) return t;
		return null;
	}

	function checkArrowButton(button:FlxSprite, func:Void->Void)
	{
		// 用 FlxTouch 判定（Exit&Save 能点证明触摸数据是通的），坐标走 ui 相机
		final over = (button != null) && __touchOverlaps(button, ui);
		if (over)
		{
			if (__anyPressed())
				button.animation.play('press');
			if (__anyJustPressed())
			{
				if (options[curOption] == "Pad-Extra" && control.touchPad != null)
					control.touchPad.setExtrasDefaultPos();
				func();
			}
		}
		if (__anyJustReleased() && button.animation.curAnim != null && button.animation.curAnim.name == 'press')
			button.animation.play('idle');
		if (FlxG.keys.justPressed.LEFT && button == leftArrow || FlxG.keys.justPressed.RIGHT && button == rightArrow)
			func();
	}

	function moveButton(touch:flixel.input.FlxPointer, button:TouchButton):Void
	{
		if (touch == null || button == null) return;
		bindButton = button;
		buttonBinded = true;
		// 按钮挂在 ui 相机下，必须用同一相机的坐标换算，否则拖到一半就飞出屏幕
		final p = touch.getScreenPosition(ui, FlxPoint.get());
		bindButton.x = Math.max(0, Math.min(p.x - bindButton.width / 2, ui.width - bindButton.width));
		bindButton.y = Math.max(0, Math.min(p.y - bindButton.height / 2, ui.height - bindButton.height));
		updatePosText();
	}
}
#end