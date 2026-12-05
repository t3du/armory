package armory.logicnode;

import iron.math.Vec4;
import kha.Color;

#if arm_ui
import zui.Zui;
import zui.Zui.Handle;
import armory.ui.Ext;
#end

class ZuiColorFieldNode extends LogicNode {
	#if arm_ui
	var handle: Handle;
	var color = new Vec4();
	#end

	public function new(tree: LogicTree) {
		super(tree);
	}

	#if arm_ui
	override function run(from: Int) {
		var ui = Zui.current;
		if (ui == null) return;

		if (handle == null) {
			var initial: Vec4 = inputs[1].get();
			handle = new Handle({color: Color.fromFloats(initial.x, initial.y, initial.z, initial.w)});
		}

		Ext.colorField(ui, handle, inputs[2].get());
		var r = handle.color.R;
		var g = handle.color.G;
		var b = handle.color.B;
		var a = handle.color.A;
		var changed = color.x != r || color.y != g || color.z != b || color.w != a;
		color.set(r, g, b, a);
		if (changed) runOutput(0);
		runOutput(1);
	}

	override function get(from: Int): Dynamic {
		return color;
	}
	#end
}