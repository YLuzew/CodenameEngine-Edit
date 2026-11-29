package funkin.ui;

/**
 * 官方 Codename Engine 里 FunkinText 在 `funkin.ui`；
 * 橙子的移动端分支把它挪到了 `funkin.backend`。
 *
 * 模组（例如 Starry-Night-Revelry 的 `data/scripts/ComboZH.hx`）照官方路径写
 * `import funkin.ui.FunkinText;`，在这份引擎上会直接 Type not found。
 * 这里补一个真实子类（不能写成 typedef —— hscript 的 import 走 resolveClass，
 * typedef 在运行时被擦除，解析不到）。
 */
class FunkinText extends funkin.backend.FunkinText
{
	public function new(X:Float = 0, Y:Float = 0, FieldWidth:Float = 0, ?Text:String, ?Size:Int, Border:Bool = true)
	{
		super(X, Y, FieldWidth, Text, Size, Border);
	}
}
