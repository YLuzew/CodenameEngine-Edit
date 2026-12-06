package funkin.menus.credits;

import funkin.backend.system.github.GitHubContributor.CreditsGitHubContributor;
import funkin.options.TreeMenuScreen;
import funkin.options.type.GithubIconOption;
import funkin.options.type.TextOption;

/**
 * [Y-E] Codename Edit 自己的制作人员页。
 *
 * 条目用 GithubIconOption，和 CreditsMain 里 XML 那套一致，头像从 github.com/<user>.png 拉；
 * 拉不到只是没有头像，不会影响页面。文案全英文 —— 默认字体没有中文字形。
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
		try {
			var user:CreditsGitHubContributor = {
				login: username,
				html_url: 'https://github.com/$username',
				avatar_url: 'https://github.com/$username.png'
			};
			add(new GithubIconOption(user, desc, null, null, 96, true));
		} catch (e:Dynamic) {
			// 头像这条路（HTTP / 图集）任何一步失败，就退回纯文字条目，别把整页带崩
			add(new TextOption(username, desc, ' >', () -> CoolUtil.openURL('https://github.com/$username')));
		}
	}
}
