package funkin.options.categories;

import funkin.options.Options;
import funkin.options.TreeMenuScreen;
import funkin.options.type.Checkbox;
import funkin.options.type.Separator;

/**
 * [Y-E] Experimental 分类。
 *
 * 放还没定型的、可能改行为的开关。当前两项都跟判定有关：
 *   - PE Judgement        —— 判定窗口换成 Psych Engine 的 45 / 90 / 135 / 166.67
 *   - PE Special Notes    —— 特殊 note（Sustain / Alt Animation 这类）也按 PE 的规则判
 *
 * 文案保持英文：默认字体是 HarmonyOS Sans，中文能显示，但这些术语在英文下
 * 和 PE 设置里对得上，换语言包时也不用再翻一遍。
 */
class ExperimentalOptions extends TreeMenuScreen {
	public function new() {
		super('Experimental', 'Options that change how the engine behaves. These may break charts.', 'Experimental.', ['UP_DOWN', 'A_B']);

		add(new Checkbox('PE Judgement', 'Use Psych Engine hit windows: sick 45ms, good 90ms, bad 135ms, shit 166.67ms.', 'peJudgement'));
		add(new Checkbox('PE Special Notes', 'Judging of special notes (sustains, alt animations) follows Psych Engine rules instead of legacy Codename timing.', 'peSpecialNoteJudgement'));

		add(new Separator());
	}
}
