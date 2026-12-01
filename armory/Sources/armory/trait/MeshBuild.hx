package armory.trait;

import iron.Trait;
import iron.object.MeshObject;
import iron.system.Time;

class MeshBuild extends Trait {

	@prop
	public var startFrame: Float = 1.0;

	@prop
	public var length: Float = 100.0;

	@prop
	public var reversed: Bool = false;

	@prop
	public var randomize: Bool = false;

	var mesh: MeshObject;
	var totalTris: Int = 0;
	var totalFaces: Int = 0;
	var totalIndices: Int = 0;
	var elapsedFrames: Float = 0.0;
	var isRunning: Bool = true;

	var origIndices: Array<Array<Int>> = [];
	var faceOrder: Array<Array<Int>> = [];

	public function new() {
		super();
		notifyOnAdd(init);
	}

	function init() {
		mesh = cast(object, MeshObject);
		if (mesh == null || mesh.data == null || mesh.data.geom == null) return;

		for (b in 0...mesh.data.geom.indexBuffers.length) {
			var ib = mesh.data.geom.indexBuffers[b];
			var locked = ib.lock();

			var tris = Std.int(locked.length / 3);
			var faces = Std.int(Math.ceil(tris / 2));

			totalTris += tris;
			totalIndices += locked.length;
			totalFaces += faces;

			var indices:Array<Int> = [];
			var order:Array<Int> = [];

			for (i in 0...locked.length) {
				indices.push(locked[i]);
			}

			for (i in 0...faces) {
				order.push(i);
			}

			if (randomize) {
				for (i in 0...faces) {
					var r = Std.int(Math.random() * faces);
					var temp = order[i];
					order[i] = order[r];
					order[r] = temp;
				}
			}

			origIndices.push(indices);
			faceOrder.push(order);

			if (!reversed) {
				for (i in 0...tris) {
					var idx = i * 3;
					locked[idx + 1] = locked[idx];
					locked[idx + 2] = locked[idx];
				}
			}

			ib.unlock();
		}

		mesh.data.geom.count = -1;
		notifyOnUpdate(update);
	}

	function update() {
		if (!isRunning) return;

		elapsedFrames += Time.delta * 60.0;

		if (elapsedFrames < startFrame) return;

		var rawProgress = (elapsedFrames - startFrame) / length;
		var finished = false;

		if (rawProgress >= 1.0) {
			rawProgress = 1.0;
			finished = true;
			isRunning = false;
		}

		var progress = reversed ? (1.0 - rawProgress) : rawProgress;

		for (b in 0...mesh.data.geom.indexBuffers.length) {
			var ib = mesh.data.geom.indexBuffers[b];
			var indicesA = ib.lock();

			var targetFaces = Std.int(progress * faceOrder[b].length);

			var writeIdx = 0;

			for (f in 0...targetFaces) {
				var faceIdx = faceOrder[b][f];
				var startTri = faceIdx * 2;

				if (startTri * 3 < origIndices[b].length) {
					indicesA[writeIdx] = origIndices[b][startTri * 3];
					indicesA[writeIdx + 1] = origIndices[b][startTri * 3 + 1];
					indicesA[writeIdx + 2] = origIndices[b][startTri * 3 + 2];
					writeIdx += 3;
				}

				if ((startTri + 1) * 3 < origIndices[b].length) {
					indicesA[writeIdx] = origIndices[b][(startTri + 1) * 3];
					indicesA[writeIdx + 1] = origIndices[b][(startTri + 1) * 3 + 1];
					indicesA[writeIdx + 2] = origIndices[b][(startTri + 1) * 3 + 2];
					writeIdx += 3;
				}
			}

			for (i in Std.int(writeIdx / 3)...Std.int(origIndices[b].length / 3)) {
				var idx = i * 3;
				indicesA[idx + 1] = indicesA[idx];
				indicesA[idx + 2] = indicesA[idx];
			}

			ib.unlock();
		}

		if (finished && !reversed) {
			for (b in 0...mesh.data.geom.indexBuffers.length) {
				var ib = mesh.data.geom.indexBuffers[b];
				var indicesA = ib.lock();

				for (i in 0...origIndices[b].length) {
					indicesA[i] = origIndices[b][i];
				}

				ib.unlock();
			}
		}
	}
}