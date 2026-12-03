package armory.logicnode;

import armory.trait.internal.SoundGenerator;

class GetSoundGenDataNode extends LogicNode {

	override function get(from: Int): Dynamic {
		var generator: SoundGenerator = inputs[0].get();

		if (generator == null || generator.sound == null) return from == 1 ? 0 : 0.0;

		return switch (from) {
			case 0:	generator.channel != null ? generator.channel.volume : 0.0;
			case 1:
				generator.sound.uncompressedData.length /
				(generator.sound.sampleRate * generator.sound.channels);
			case 2:	generator.channel != null ? generator.channel.position : 0.0;
			default: 0.0;
		}
	}
}