package funkin.backend.scripting;

import hscript.*;
import hscript.Expr.Error;
import hscript.Parser;
import hscript.utils.UnsafeReflect;
import openfl.Assets;

class HScript extends Script {
	public var interp:Interp;
	public var parser:Parser;
	public var expr:Expr;
	public var code:String = null;
	//public var folderlessPath:String;
	var __importedPaths:Map<String, Bool>;

	public static function initParser() {
		var parser = new Parser();
		parser.allowJSON = parser.allowMetadata = parser.allowTypes = true;
		parser.preprocessorValues = Script.getDefaultPreprocessors();
		return parser;
	}

	/** Pool of idle parsers, reused across script instances to avoid repeated Parser construction. **/
	private static var __parserPool:Array<Parser> = [];

	private static function getParser():Parser {
		var parser = __parserPool.pop();
		if (parser == null)
			return initParser();
		parser.line = 1; // reusing a parser only requires resetting `line`; all other vars get reset on parse
		return parser;
	}

	private static function returnParser(parser:Parser) {
		if (parser != null)
			__parserPool.push(parser);
	}

	public override function onCreate(path:String) {
		super.onCreate(path);

		interp = new Interp();

		try {
			if(Assets.exists(rawPath)) code = Assets.getText(rawPath);
		} catch(e) Logs.error('Error while reading $path: ${Std.string(e)}');

		parser = getParser();
		//folderlessPath = Path.directory(path);
		__importedPaths = [path => true];

		interp.errorHandler = _errorHandler;
		interp.warnHandler = _warnHandler;
		interp.importFailedCallback = importFailedCallback;
		interp.staticVariables = Script.staticVariables;
		interp.allowStaticVariables = interp.allowPublicVariables = true;

		interp.variables.set("trace", Reflect.makeVarArgs((args) -> {
			var v:String = Std.string(args.shift());
			for (a in args) v += ", " + Std.string(a);
			this.trace(v);
		}));

		#if GLOBAL_SCRIPT
		funkin.backend.scripting.GlobalScript.call("onScriptCreated", [this, "hscript"]);
		#end
		loadFromString(code);
	}

	public override function loadFromString(code:String) {
		code = __sanitizeMetadata(code);
		try {
			if (code != null && code.length > 0)
				expr = parser.parseString(code, fileName);
		} catch(e:Error) {
			_errorHandler(e);
		} catch(e) {
			_errorHandler(new Error(ECustom(e.toString()), 0, 0, fileName, 0));
		}

		return this;
	}

<<<<<<< HEAD
	private function importFailedCallback(cl:Array<String>, ?asName:String, ?isWildcard:Bool):Bool {
		if(_importFailedCallback(cl, "source/") || _importFailedCallback(cl, "")) {
=======
	//region custom class import
	private function importFailedCallback(cl:Array<String>, ?asName:String, ?isWildcard:Bool):Bool {
		if(_importFailedCallback(cl, "source/", isWildcard) || _importFailedCallback(cl, "", isWildcard)) {
>>>>>>> v1.1.0
			return true;
		}
		// [Y-E] 模组 source/ 里的类 import 不到时，把试过的完整路径打出来，
		// 一眼能看出是「路径不对」还是「Assets 层没登记这个文件」。
		trace('[Y-E] import fail: ${cl.join(".")} | tried assets/source/${cl.join("/")}.hx');
		return false;
	}
<<<<<<< HEAD
	private function _importFailedCallback(cl:Array<String>, prefix:String):Bool {
		var assetsPath = 'assets/$prefix${cl.join("/")}';
		for(hxExt in ["hx", "hscript", "hsc", "hxs"]) {
			var p = '$assetsPath.$hxExt';
			if (__importedPaths.exists(p))
				return true; // no need to reimport again
			var code:String = Assets.exists(p) ? Assets.getText(p) : null;
			if (code == null || code.length == 0) code = __readModHx('$prefix${cl.join("/")}.$hxExt');
			code = __sanitizeMetadata(code);
			if (code != null && code.length > 0) {
				var expr:Expr = null;
				try {
					if (code != null && code.length > 0) {
						parser.line = 1; // fun fact: this is all you need to reuse a parser without issues. all the other vars get reset on parse.
						expr = parser.parseString(code, cl.join("/") + "." + hxExt);
					}
				} catch(e:Error) {
					_errorHandler(e);
				} catch(e) {
					_errorHandler(new Error(ECustom(e.toString()), 0, 0, fileName, 0));
=======

	private function _runScriptAsset(p:String, origin:String):Bool {
		if (__importedPaths.exists(p))
			return true; // no need to reimport again
		if (Assets.exists(p)) {
			var code = Assets.getText(p);
			var expr:Expr = null;
			try {
				if (code != null && code.length > 0) {
					parser.line = 1; // fun fact: this is all you need to reuse a parser without issues. all the other vars get reset on parse.
					expr = parser.parseString(code, origin);
>>>>>>> v1.1.0
				}
			} catch(e:Error) {
				_errorHandler(e);
			} catch(e) {
				_errorHandler(new Error(ECustom(e.toString()), 0, 0, fileName, 0));
			}
			if (expr != null) {
				@:privateAccess
				interp.exprReturn(expr);
				__importedPaths.set(p, true);
			}
			return true;
		}
		return false;
	}

<<<<<<< HEAD
	/**
		[Y-E] 绕开 Assets / Paths / 路径缓存，直接到模组目录里读这个 .hx。
		modName 是小写的（loadLibraryFromFolder 造成），所以必须用 basePath 拼，
		不能拼 modsPath + modName，否则 Android 上大小写不一致直接 exists 失败。
	**/
	#if (MOD_SUPPORT && sys)
	private static function __readModHx(rel:String):String {
		if (rel == null || rel.length == 0) return null;
		var rel2 = rel;
		if (StringTools.startsWith(rel2, "assets/")) rel2 = rel2.substr("assets/".length);
		var libs = funkin.backend.assets.ModsFolder.getLoadedModsLibs();
		if (libs == null) return null;
		var i = libs.length;
		while (i-- > 0) {
			var lib = libs[i];
			if (lib == null || lib.basePath == null) continue;
			var full = lib.basePath + "/" + rel2;
			try {
				if (sys.FileSystem.exists(full) && !sys.FileSystem.isDirectory(full))
					return sys.io.File.getContent(full);
			} catch (e:Dynamic) {}
		}
		return null;
	}
	#end

	/**
		[Y-E] hscript 不认识 Haxe 4.3 之后新增的一些元数据（`@:bypassAccessor`、`@:analyzer`、
		`@:nullSafety` 等）。一旦出现，parser 在解析阶段直接抛 "Unexpected token"，
		整个脚本不加载，调用方随后报 `Unknown variable: createModifier` 之类，
		看起来像模组坏了。这些标记只对 Haxe 编译器有意义，运行时剥掉不影响行为。
	**/
	private static function __sanitizeMetadata(code:String):String {
		if (code == null || code.length == 0 || code.indexOf("@:") < 0) return code;
		for (m in ["@:bypassAccessor", "@:analyzer", "@:nullSafety(Off)", "@:nullSafety(Strict)",
				   "@:nullSafety", "@:multiType", "@:unreflectiveAccess", "@:deprecated"]) {
			if (code.indexOf(m) >= 0) code = StringTools.replace(code, m, "");
		}
		return code;
	}

=======
	static final hxExts = ["hx", "hscript", "hsc", "hxs"];

	private function _importFailedCallback(cl:Array<String>, prefix:String, ?isWildcard:Bool):Bool {
		if(isWildcard) return _importWildcard(cl, prefix);

		var assetsPath = 'assets/$prefix${cl.join("/")}';
		for (hxExt in hxExts) {
			final p = '$assetsPath.$hxExt';
			final origin = cl.join('/') + '.' + hxExt;
			if (_runScriptAsset(p, origin)) return true;
		}
		return false;
	}

	//region custom class import wildcard
	private function _importWildcard(cl:Array<String>, prefix:String):Bool {
		final p = cl.copy();
		if (p.length > 0 && p[p.length - 1] == "*") p.pop();

		final relativeDir = p.join("/");
		return _loadWildcardDirScripts(prefix + relativeDir, relativeDir);
	}

	// the uh `/`
	private static inline function formatDirectory(path:String):String {
		return (path.length > 0 && !path.endsWith("/")) ? '$path/' : path;
	}

	// TODO: optimize this since it's running the folder scan twice - Jamextreme140
	private function _loadWildcardDirScripts(dir:String, relDir:String):Bool {
		var finished = false;

		// load files
		for(f in Paths.getFolderContent(dir, false)) {
			for (i in hxExts)
				if (f.endsWith('.$i')) {
					final path = 'assets/${formatDirectory(dir)}$f';
					final origin = (relDir.length > 0 ? '$relDir/' : '') + f;

					if (_runScriptAsset(path, origin)) finished = true;
					break;
				}
		}

		// recurse directories
		for(direct in Paths.getFolderDirectories(dir, false)) {
			final nextDir = formatDirectory(dir) + direct;
			final nextRelDir = formatDirectory(relDir) + direct;

			if(_loadWildcardDirScripts(nextDir, nextRelDir)) finished = true;
		}

		return finished;
	}
	//endregion
	//endregion

>>>>>>> v1.1.0
	private function _errorHandler(error:Error) {
		var fileName = error.origin;
		var oldfn = '$fileName:${error.line}: ';
		if(remappedNames.exists(fileName))
			fileName = remappedNames.get(fileName);
		var fn = '$fileName:${error.line}: ';
		var err = error.toString();
		while(err.startsWith(oldfn) || err.startsWith(fn)) {
			if (err.startsWith(oldfn)) err = err.substr(oldfn.length);
			if (err.startsWith(fn)) err = err.substr(fn.length);
		}

		Logs.traceColored([
			Logs.logText(fn, GREEN),
			Logs.logText(err, RED)
		], ERROR);

		#if mobile
		funkin.backend.utils.NativeAPI.showMessageBox("HSCRIPT ERROR", fn + err, MSG_ERROR);
		#end
	}

	private function _warnHandler(error:Error) {
		var fileName = error.origin;
		var oldfn = '$fileName:${error.line}: ';
		if(remappedNames.exists(fileName))
			fileName = remappedNames.get(fileName);
		var fn = '$fileName:${error.line}: ';
		var err = error.toString();
		while(err.startsWith(oldfn) || err.startsWith(fn)) {
			if (err.startsWith(oldfn)) err = err.substr(oldfn.length);
			if (err.startsWith(fn)) err = err.substr(fn.length);
		}

		Logs.traceColored([
			Logs.logText(fn, GREEN),
			Logs.logText(err, YELLOW)
		], WARNING);
	}

	public override function setParent(parent:Dynamic) {
		interp.scriptObject = parent;
	}

	public override function onLoad() {
		@:privateAccess
		interp.execute(parser.mk(EBlock([]), 0, 0));
		if (expr != null) {
			interp.execute(expr);
			#if GLOBAL_SCRIPT
			funkin.backend.scripting.GlobalScript.call("onScriptSetup", [this, "hscript"]);
			#end
			call("new", []);
		}
	}

	public override function reload() {
		// save variables

		interp.allowStaticVariables = interp.allowPublicVariables = false;
		var savedVariables:Map<String, Dynamic> = [];
		var defaultVars = Script.getDefaultVariables(this);
		for(k=>e in interp.variables) {
			if (!Reflect.isFunction(e) && !defaultVars.exists(k)) {
				savedVariables[k] = e;
			}
		}
		var oldParent = interp.scriptObject;
		onCreate(path);

		for(k=>e in Script.getDefaultVariables(this))
			set(k, e);

		load();
		setParent(oldParent);

		for(k=>e in defaultVars)
			interp.variables.set(k, e);

		interp.allowStaticVariables = interp.allowPublicVariables = true;
	}

	private override function onCall(funcName:String, parameters:Array<Dynamic>):Dynamic {
		if (interp == null) return null;

		var func = interp.variables.get(funcName);
		if (func != null && Reflect.isFunction(func))
			return UnsafeReflect.callMethodSafe(null, func, parameters == null ? Script._EMPTY_ARGS : parameters);

		return null;
	}

	public override function get(val:String):Dynamic {
		return interp.variables.get(val);
	}

	public override function set(val:String, value:Dynamic) {
		interp.variables.set(val, value);
		// A runtime-injected variable may shadow a previously-cached VNotFound/type-resolve result, so drop stale cache entries.
		interp.invalidateCache();
	}

	public override function trace(v:Dynamic) {
		var posInfo = interp.posInfos();
		Logs.traceColored([
			Logs.logText('${fileName}:${posInfo.lineNumber}: ', GREEN),
			Logs.logText(Std.isOfType(v, String) ? v : Std.string(v))
		], TRACE);
	}

	public override function setPublicMap(map:Map<String, Dynamic>) {
		this.interp.publicVariables = map;
	}

	override public function destroy() {
		returnParser(parser);
		parser = null;
		interp = null; // TODO: make a proper interpreter cleanup
		super.destroy();
	}
}
