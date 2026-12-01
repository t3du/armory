package armory.logicnode;

import iron.object.Object;
import iron.object.MeshObject;
import iron.system.Time;

class ObjectBuildNode extends LogicNode {

	var mesh: MeshObject;
	var origIndices: Array<Array<Int>> = [];
	var faceOrder: Array<Array<Int>> = [];

	var running: Bool;
	var elapsed: Float;
	var duration: Float;
	var reversed: Bool;
	var rngState: Int;

	static var originalCache: Map<Int, Array<Array<Int>>> = new Map();

	public function new(tree: LogicTree) {
		super(tree);
	}

	override function run(from: Int) {
		if (running) {
			running = false;
			tree.removeUpdate(update);
		}

		var object: Object = inputs[1].get();
		duration = inputs[2].get();
		reversed = inputs[3].get();
		var randomize: Bool = inputs[4].get();
		var seed: Int = inputs[5].get();

		var key = object.uid;

		mesh = cast object;

		if (mesh == null || mesh.data == null || mesh.data.geom == null) {
			runOutput(0);
			return;
		}

		getOriginalIndices(key);

		var geom = mesh.data.geom;

		rngState = seed != 0
			? Std.int(Math.abs(seed))
			: Std.int(Math.random() * 1000000) + 1;

		if (reversed) {
			restore();
		}
		else {
			restore();
			hideAll();
		}

		faceOrder = [];

		for (b in 0...geom.indexBuffers.length) {
			var tris = Std.int(origIndices[b].length / 3);
			var faces = Std.int(Math.ceil(tris / 2));

			var order:Array<Int> = [];

			for (i in 0...faces) {
				order.push(i);
			}

			if (randomize && faces > 1) {
				for (i in 0...faces) {
					var r = nextRandom(faces);
					var temp = order[i];
					order[i] = order[r];
					order[r] = temp;
				}
			}

			faceOrder.push(order);
		}

		elapsed = 0.0;
		running = true;

		if (duration <= 0.0) {
			elapsed = duration;
			update();
			return;
		}

		tree.notifyOnUpdate(update);
		runOutput(0);
	}

	function update() {
		if (!running) return;

		elapsed += Time.delta;

		var progress = duration > 0.0
			? Math.min(elapsed / duration, 1.0)
			: 1.0;

		var visibleProgress = reversed ? 1.0 - progress : progress;

		var geom = mesh.data.geom;

		for (b in 0...geom.indexBuffers.length) {
			var ib = geom.indexBuffers[b];
			var indicesA = ib.lock();

			var targetFaces = Std.int(visibleProgress * faceOrder[b].length);

			for (f in 0...faceOrder[b].length) {
				var faceIdx = faceOrder[b][f];
				var visible = f < targetFaces;

				var startTri = faceIdx * 2;

				for (t in 0...2) {
					var tri = startTri + t;
					var idx = tri * 3;

					if (idx + 2 >= origIndices[b].length) continue;

					if (visible) {
						indicesA[idx] = origIndices[b][idx];
						indicesA[idx + 1] = origIndices[b][idx + 1];
						indicesA[idx + 2] = origIndices[b][idx + 2];
					}
					else {
						indicesA[idx] = origIndices[b][idx];
						indicesA[idx + 1] = origIndices[b][idx];
						indicesA[idx + 2] = origIndices[b][idx];
					}
				}
			}

			ib.unlock();
		}

		if (progress >= 1.0) {
			running = false;
			tree.removeUpdate(update);
			runOutput(1);
		}
	}

		function nextRandom(max: Int): Int {
		rngState = rngState ^ (rngState << 13);
		rngState = rngState ^ (rngState >>> 17);
		rngState = rngState ^ (rngState << 5);

		return Std.int((rngState >>> 1) % max);
	}

	function getOriginalIndices(key: Int) {
		if (originalCache.exists(key)) {
			origIndices = originalCache.get(key);
			return;
		}

		var geom = mesh.data.geom;
		var indices:Array<Array<Int>> = [];

		for (b in 0...geom.indexBuffers.length) {
			var ib = geom.indexBuffers[b];
			var locked = ib.lock();

			var buffer:Array<Int> = [];

			for (i in 0...locked.length) {
				buffer.push(locked[i]);
			}

			indices.push(buffer);
			ib.unlock();
		}

		originalCache.set(key, indices);
		origIndices = indices;
	}

	function restore() {
		if (mesh == null || mesh.data == null || mesh.data.geom == null) return;

		var geom = mesh.data.geom;

		for (b in 0...geom.indexBuffers.length) {
			if (b >= origIndices.length) break;

			var ib = geom.indexBuffers[b];
			var indicesA = ib.lock();

			for (i in 0...origIndices[b].length) {
				indicesA[i] = origIndices[b][i];
			}

			ib.unlock();
		}
	}

	function hideAll() {
		if (mesh == null || mesh.data == null || mesh.data.geom == null) return;

		var geom = mesh.data.geom;

		for (b in 0...geom.indexBuffers.length) {
			var ib = geom.indexBuffers[b];
			var indicesA = ib.lock();

			for (i in 0...origIndices[b].length) {
				if (i % 3 == 0 && i + 2 < origIndices[b].length) {
					indicesA[i + 1] = indicesA[i];
					indicesA[i + 2] = indicesA[i];
				}
			}

			ib.unlock();
		}
	}
}