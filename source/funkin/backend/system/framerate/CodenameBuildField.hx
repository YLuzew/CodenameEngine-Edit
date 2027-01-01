package funkin.backend.system.framerate;

import funkin.backend.system.macros.GitCommitMacro;
import openfl.text.TextField;

class CodenameBuildField extends TextField {
	public var contentDirty:Bool = true;

	public function new() {
		super();
		defaultTextFormat = Framerate.textFormat;
		autoSize = LEFT;
		multiline = wordWrap = false;
		reload();
	}

	public function reload() {
		#if COMPILE_EXPERIMENTAL
		text = '${Flags.EDIT_VERSION_MESSAGE} (Experimental Build)';   // [Y-E] 帧数处显示 Codename Edit v0.2.0
		#else
		text = '${Flags.EDIT_VERSION_MESSAGE}';   // [Y-E] 帧数处显示 Codename Edit v0.2.0
		#end

		#if (debug || COMPILE_EXPERIMENTAL)
		text += '\n${Flags.COMMIT_MESSAGE}';
		#end

		contentDirty = true;
	}
}
