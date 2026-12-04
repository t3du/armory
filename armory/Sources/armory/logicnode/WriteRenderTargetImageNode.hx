package armory.logicnode;

import kha.Image;
import armory.trait.internal.UniformsManager;

class WriteRenderTargetImageNode extends LogicNode {

	public function new(tree: LogicTree) {
		super(tree);
	}

	override function run(from: Int) {
		var object = inputs[1].get();
		var mat = inputs[2].get();
		var node = inputs[3].get();
		var file: String = inputs[4].get();
		
		var img: Image = UniformsManager.textureLink(object, mat, node);

		assert(Error, img != null, 'Image $node does not exist or is empty');

		assert(Error, img.depth != null, 'Image is not a render target. Use Create Render Target Node to create an image render target');

		var pixels = img.getPixels();

		var tx = inputs[5].get();
		var ty = inputs[6].get();
		var tw = inputs[7].get();
		var th = inputs[8].get();

		var bo = new haxe.io.BytesOutput();
		var rgb = haxe.io.Bytes.alloc(tw * th * 4);

		for (j in ty...ty + th) {
			for (i in tx...tx + tw) {
				var l = j * img.width + i;
				var m = (j - ty) * tw + i - tx;

				//ARGB 0xff
				rgb.set(m * 4 + 0, pixels.get(l * 4 + 3));
				rgb.set(m * 4 + 1, pixels.get(l * 4 + 0));
				rgb.set(m * 4 + 2, pixels.get(l * 4 + 1));
				rgb.set(m * 4 + 3, pixels.get(l * 4 + 2));
			}
		}

		var writer = new iron.format.png.Writer(bo);
		writer.write(iron.format.png.Tools.build32ARGB(tw, th, rgb, 9));

		#if kha_krom
		Krom.fileSaveBytes(Krom.getFilesLocation() + "/" + file, bo.getBytes().getData());

		#elseif kha_html5
		var blob = new js.html.Blob([bo.getBytes().getData()], {type: "application"});
		var url = js.html.URL.createObjectURL(blob);
		var a = cast(js.Browser.document.createElement("a"), js.html.AnchorElement);
		a.href = url;
		a.download = file;
		a.click();
		js.html.URL.revokeObjectURL(url);
		#end

		runOutput(0);
	}
}