package funkin.menus.credits;

import funkin.options.TreeMenuScreen;
import funkin.options.type.TextOption;

/**
 * [Y-E] Codename Edit 自己的制作人员页。
 *
 * 放在 Credits 里 Codename Engine 那条上面，只列和这份改版直接相关的人与项目。
 * 文案一律用英文 —— 默认字体没有中文字形，中文会整段消失。
 */
class CreditsEdit extends TreeMenuScreen {
	public function new() {
		super('Codename Edit', 'A personal mobile build of Codename Engine.', '', ['UP_DOWN', 'A_B']);

		add(new TextOption('YLuzew', 'Maintainer of Codename Edit  (Bilibili)', ' >',
			() -> CoolUtil.openURL('https://b23.tv/QMLskcX')));
		add(new TextOption('azmlpoh', 'Mobile port this build is based on', ' >',
			() -> CoolUtil.openURL('https://github.com/azmlpoh/CodenameEngine-Mobile')));
		add(new TextOption('Codename Crew', 'Original Codename Engine', ' >',
			() -> CoolUtil.openURL('https://github.com/CodenameCrew/CodenameEngine')));
		add(new TextOption('FunkinCrew', 'Official mobile arrow layout reference', ' >',
			() -> CoolUtil.openURL('https://github.com/FunkinCrew/Funkin')));
		add(new TextOption('QQQEB159', 'Mobile control assets & port reference', ' >',
			() -> CoolUtil.openURL('https://github.com/QQQEB159/CodenameEngine-Mobile')));
	}
}
