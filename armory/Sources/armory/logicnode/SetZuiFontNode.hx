package armory.logicnode;

import haxe.Timer;
import iron.data.Data;
import kha.Font;

#if arm_ui
import zui.Zui;
#end

class SetZuiFontNode extends LogicNode {

	public function new(tree: LogicTree) {
		super(tree);
	}

	#if arm_ui
	override function run(from: Int) {
		var ui: Zui = inputs[1].get();

		if (ui != null){
			Data.getFont(inputs[2].get(), function(f: Font){
		    	ui.ops.font = f; });

			@:privateAccess ui.fontSize = inputs[3].get();
			ui.alwaysRedraw = true;
			Timer.delay(function() { ui.alwaysRedraw = false; }, 2);
		}

		runOutput(0);
	}
	#end
}