package funkin.menus.credits;

import funkin.options.TreeMenuScreen;
import funkin.options.type.TextOption;

/**
 * [Y-E] Codename Edit 自己的制作人员页。
 *
 * 用纯 TextOption：GithubIconOption 那套要联网拉 github.com/<user>.png，
 * 在 TreeMenuScreen 刚构造、还没挂进菜单树的时候起请求，手机端会直接把游戏带崩
 * （橙子端没有这个页面，所以它不会遇到）。
 */
class CreditsEdit extends TreeMenuScreen {
	public function new() {
		super('Codename Edit', 'A personal mobile build of Codename Engine.', '', ['UP_DOWN', 'A_B']);

		addUser('YLuzew', 'Maintainer of Codename Edit');
		addUser('azmlpoh', 'Mobile port this build is based on');
		addUser('CodenameCrew', 'Original Codename Engine');
		addUser('FunkinCrew', 'Official mobile arrow layout reference');
		addUser('QQQEB159', 'Mobile control assets & port reference');
	}

	function addUser(username:String, desc:String) {
		add(new TextOption(username, desc, ' >', () -> CoolUtil.openURL('https://github.com/$username')));
	}
}
