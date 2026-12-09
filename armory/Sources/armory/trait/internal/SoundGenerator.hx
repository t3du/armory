package armory.trait.internal;

import haxe.io.Bytes;
import haxe.io.BytesOutput;
import iron.format.wav.Writer;
import iron.format.wav.Data;
import kha.Sound;
import kha.arrays.Float32Array;
import iron.system.Audio;

class SoundGenerator {

	var samplingRate: Int;
	var channels: Int;
	var bitsPerSample: Int;
	var byteData: BytesOutput;
	
	public var sound: Sound;
	public var channel: kha.audio1.AudioChannel = null;

	public static inline var SOLF_174: Float = 174.0;
	public static inline var SOLF_285: Float = 285.0;
	public static inline var SOLF_396: Float = 396.0;
	public static inline var SOLF_417: Float = 417.0;
	public static inline var SOLF_528: Float = 528.0;
	public static inline var SOLF_639: Float = 639.0;
	public static inline var SOLF_741: Float = 741.0;
	public static inline var SOLF_852: Float = 852.0;
	public static inline var SOLF_963: Float = 963.0;

	public static inline var DO3: Float = 130.81;
	public static inline var DO_S3: Float = 138.59;
	public static inline var RE3: Float = 146.83;
	public static inline var RE_S3: Float = 155.56;
	public static inline var MI3: Float = 164.81;
	public static inline var FA3: Float = 174.61;
	public static inline var FA_S3: Float = 185.00;
	public static inline var SOL3: Float = 196.00;
	public static inline var SOL_S3: Float = 207.65;
	public static inline var LA3: Float = 220.00;
	public static inline var LA_S3: Float = 233.08;
	public static inline var SI3: Float = 246.94;

	public static inline var DO4: Float = 261.63;
	public static inline var DO_S4: Float = 277.18;
	public static inline var RE4: Float = 293.66;
	public static inline var RE_S4: Float = 311.13;
	public static inline var MI4: Float = 329.63;
	public static inline var FA4: Float = 349.23;
	public static inline var FA_S4: Float = 369.99;
	public static inline var SOL4: Float = 392.00;
	public static inline var SOL_S4: Float = 415.30;
	public static inline var LA4: Float = 440.00;
	public static inline var LA_S4: Float = 466.16;
	public static inline var SI4: Float = 493.88;

	public static inline var DO5: Float = 523.25;
	public static inline var DO_S5: Float = 554.37;
	public static inline var RE5: Float = 587.33;
	public static inline var RE_S5: Float = 622.25;
	public static inline var MI5: Float = 659.25;
	public static inline var FA5: Float = 698.46;
	public static inline var FA_S5: Float = 739.99;
	public static inline var SOL5: Float = 783.99;
	public static inline var SOL_S5: Float = 830.61;
	public static inline var LA5: Float = 880.00;
	public static inline var LA_S5: Float = 932.33;
	public static inline var SI5: Float = 987.77;

	public static function noteToFreq(midiNote: Int, baseA4: Float = 440.0): Float {
		return baseA4 * Math.pow(2.0, (midiNote - 69) / 12.0);
	}

	public static function semitonesToFreq(semitones: Int, baseA4: Float = 440.0): Float {
		return baseA4 * Math.pow(2.0, semitones / 12.0);
	}

	public function new(samplingRate: Int = 44100, channels: Int = 1, bitsPerSample: Int = 16) {
		this.samplingRate = samplingRate;
		this.channels = channels;
		this.bitsPerSample = bitsPerSample;
		byteData = new BytesOutput();
	}

	public function generate(): Void {
		if (byteData == null) return;

		var rawBytes = byteData.getBytes();
		var bytesPerSample: Int = Std.int(bitsPerSample / 8);
		var sourceSamples: Int = Std.int(rawBytes.length / bytesPerSample);
		var frames: Int = Std.int(sourceSamples / channels);

		sound = new Sound();
		sound.uncompressedData = new Float32Array(frames * 2);
		sound.sampleRate = samplingRate;
		sound.channels = 2;
		sound.length = frames / samplingRate;

		for (i in 0...frames) {
			for (c in 0...2) {
				var sourceChannel: Int = channels == 1 ? 0 : c;
				var index: Int = (i * channels + sourceChannel) * bytesPerSample;
				var value: Float = 0.0;

				if (bitsPerSample == 16) {
					var val: Int = rawBytes.get(index) | (rawBytes.get(index + 1) << 8);
					if ((val & 0x8000) != 0) val -= 0x10000;
					value = val / 32768.0;
				}
				else if (bitsPerSample == 8) {
					value = (rawBytes.get(index) - 128) / 128.0;
				}

				sound.uncompressedData[i * 2 + c] = value;
			}
		}
	}

	public function play(loop: Bool = false, stream = false, volume: Float = 1.0): Void {
		if (sound != null){
			channel = Audio.play(sound, loop, stream);
			channel.volume = volume;
		}
	}

	public function stop(): Void {
		if (channel != null) channel.stop();
	}

	public function pause(): Void {
		if (channel != null) channel.pause();
	}

	public function setVolume(volume: Float): Void {
		if (channel != null) channel.volume = volume;
	}

	public function setPitch(pitch: Float): Void {
		if (sound != null) sound.sampleRate = Std.int(samplingRate * pitch);
	}

	public function setPosition(position: Float): Void {
		if (channel != null && position < channel.length){ channel.position = position; }
	}

	public function write(file: String): Void {
		if (byteData == null) return;

		var rawBytes = byteData.getBytes();
		var output = new BytesOutput();
		var writer = new Writer(output);

		var wavData: WAVE = {
			header: {
				format: WAVEFormat.WF_PCM,
				channels: channels,
				samplingRate: samplingRate,
				bitsPerSample: bitsPerSample,
				byteRate: Std.int(samplingRate * channels * bitsPerSample / 8),
				blockAlign: Std.int(channels * bitsPerSample / 8)
			},
			data: rawBytes,
			cuePoints: []
		};

		writer.write(wavData);

		#if kha_krom
		Krom.fileSaveBytes(Krom.getFilesLocation() + "/" + file, output.getBytes().getData());
		
		#elseif kha_html5
		var blob = new js.html.Blob([output.getBytes().getData()], {type: "application"});
		var url = js.html.URL.createObjectURL(blob);
		var a = cast(js.Browser.document.createElement("a"), js.html.AnchorElement);
		a.href = url;
		a.download = file;
		a.click();
		js.html.URL.revokeObjectURL(url);
		#end
	}

	private function writeSample(value: Float): Void {
		if (bitsPerSample == 16) {
			var sampleVal = Std.int(value);
			byteData.writeInt16(sampleVal);
			if (channels > 1) byteData.writeInt16(sampleVal);
		} else if (bitsPerSample == 8) {
			var sampleVal = Std.int(value) + 128;
			byteData.writeByte(sampleVal);
			if (channels > 1) byteData.writeByte(sampleVal);
		}
	}

	public function addTone(frequency: Float, duration: Float): Void {
		if (byteData == null) return;

		var numSamples = Std.int(samplingRate * duration);
		var amplitude = (bitsPerSample == 8) ? 127.0 : 16384.0;

		for (i in 0...numSamples) {
			var t = i / samplingRate;
			var value = Math.sin(2 * Math.PI * frequency * t) * amplitude;
			writeSample(value);
		}
	}

	public function addSilence(duration: Float): Void {
		if (byteData == null) return;

		var numSamples = Std.int(samplingRate * duration);

		for (i in 0...numSamples) {
			writeSample(0.0);
		}
	}

	public function addBridge(startFreq: Float, endFreq: Float, duration: Float): Void {
		if (byteData == null) return;

		var numSamples = Std.int(samplingRate * duration);
		var amplitude = (bitsPerSample == 8) ? 127.0 : 16384.0;

		for (i in 0...numSamples) {
			var progress = i / numSamples;
			var currentFreq = startFreq + (endFreq - startFreq) * progress;
			var t = i / samplingRate;
			var value = Math.sin(2 * Math.PI * currentFreq * t) * amplitude;
			writeSample(value);
		}
	}

	public function addWave(waveType: String, frequency: Float, duration: Float): Void {
		if (byteData == null) return;

		var numSamples = Std.int(samplingRate * duration);
		var amplitude = (bitsPerSample == 8) ? 127.0 : 16384.0;

		for (i in 0...numSamples) {
			var t = i / samplingRate;
			var phase = (t * frequency) - Math.floor(t * frequency);
			var sampleVal: Float = 0.0;

			switch (waveType) {
				case "square":
					sampleVal = (phase < 0.5) ? amplitude : -amplitude;
				case "sawtooth":
					sampleVal = (2.0 * phase - 1.0) * amplitude;
				case "triangle":
					sampleVal = (Math.abs(4.0 * phase - 2.0) - 1.0) * amplitude;
				default:
					sampleVal = Math.sin(2 * Math.PI * frequency * t) * amplitude;
			}

			writeSample(sampleVal);
		}
	}

	public function addChord(frequencies: Array<Float>, duration: Float): Void {
		if (byteData == null) return;

		var numSamples = Std.int(samplingRate * duration);
		var amplitude = (bitsPerSample == 8) ? 127.0 : 16384.0;
		var numFreqs = frequencies.length;
		if (numFreqs == 0) return;

		for (i in 0...numSamples) {
			var t = i / samplingRate;
			var sampleVal: Float = 0.0;
			for (f in frequencies) {
				sampleVal += Math.sin(2 * Math.PI * f * t);
			}
			sampleVal = (sampleVal / numFreqs) * amplitude;
			writeSample(sampleVal);
		}
	}

	public function addNoise(duration: Float): Void {
		if (byteData == null) return;

		var numSamples = Std.int(samplingRate * duration);
		var amplitude = (bitsPerSample == 8) ? 127.0 : 16384.0;

		for (i in 0...numSamples) {
			var sampleVal = (Math.random() * 2.0 - 1.0) * amplitude;
			writeSample(sampleVal);
		}
	}

	public function addEnvelope(frequency: Float, duration: Float, attack: Float, decay: Float, sustain: Float, release: Float): Void {
		if (byteData == null) return;

		var numSamples = Std.int(samplingRate * duration);
		var amplitude = (bitsPerSample == 8) ? 127.0 : 16384.0;

		var attackSamples = Std.int(attack * samplingRate);
		var decaySamples = Std.int(decay * samplingRate);
		var releaseSamples = Std.int(release * samplingRate);
		var sustainSamples = numSamples - attackSamples - decaySamples - releaseSamples;
		if (sustainSamples < 0) sustainSamples = 0;

		for (i in 0...numSamples) {
			var t = i / samplingRate;
			var env: Float = 0.0;

			if (i < attackSamples) {
				env = i / attackSamples;
			} else if (i < attackSamples + decaySamples) {
				var progress = (i - attackSamples) / decaySamples;
				env = 1.0 - progress * (1.0 - sustain);
			} else if (i < attackSamples + decaySamples + sustainSamples) {
				env = sustain;
			} else {
				var progress = (i - attackSamples - decaySamples - sustainSamples) / releaseSamples;
				env = sustain * (1.0 - progress);
				if (env < 0.0) env = 0.0;
			}

			var sampleVal = Math.sin(2 * Math.PI * frequency * t) * amplitude * env;
			writeSample(sampleVal);
		}
	}

	public function addVibrato(frequency: Float, duration: Float, lfoRate: Float, lfoDepth: Float): Void {
		if (byteData == null) return;

		var numSamples = Std.int(samplingRate * duration);
		var amplitude = (bitsPerSample == 8) ? 127.0 : 16384.0;
		var currentPhase: Float = 0.0;

		for (i in 0...numSamples) {
			var t = i / samplingRate;
			var freqOffset = Math.sin(2 * Math.PI * lfoRate * t) * lfoDepth;
			var currentFreq = frequency + freqOffset;

			currentPhase += (2 * Math.PI * currentFreq) / samplingRate;
			var sampleVal = Math.sin(currentPhase) * amplitude;
			writeSample(sampleVal);
		}
	}

	public function addSweep(startFreq: Float, endFreq: Float, duration: Float): Void {
		if (byteData == null) return;

		var numSamples = Std.int(samplingRate * duration);
		var amplitude = (bitsPerSample == 8) ? 127.0 : 16384.0;
		var currentPhase: Float = 0.0;

		for (i in 0...numSamples) {
			var progress = i / numSamples;
			var currentFreq = startFreq * Math.pow(endFreq / startFreq, progress);

			currentPhase += (2 * Math.PI * currentFreq) / samplingRate;
			var sampleVal = Math.sin(currentPhase) * amplitude;
			writeSample(sampleVal);
		}
	}

	public function addHarmonics(frequency:Float, duration:Float, count):Void {
		var amplitude = Math.pow(2, bitsPerSample - 1) - 1;
		for (i in 0...Std.int(samplingRate * duration)) {
			var t = i / samplingRate, sampleVal:Float = 0.0;
			for (h in 1...count + 1)
				sampleVal += Math.sin(2 * Math.PI * frequency * h * t) / h;
			writeSample(sampleVal / count * amplitude);
		}
	}

	public function addKarplusStrong(frequency:Float, duration:Float):Void {
		var size = Std.int(samplingRate / frequency);
		if (size < 2) return;
		var amplitude = Math.pow(2, bitsPerSample - 1) - 1;
		var buffer = [for (_ in 0...size) Math.random() * 2 - 1];
		var index = 0;
		for (i in 0...Std.int(samplingRate * duration)) {
			var next = (index + 1) % size;
			var sampleVal:Float = buffer[index];
			buffer[index] = (buffer[index] + buffer[next]) * 0.497;
			writeSample(sampleVal * amplitude);
			index = next;
		}
	}

	public function addTibetanBowl(frequency: Float, duration: Float, brightness: Float, strike: Bool): Void {
		if (byteData == null) return;

		var numSamples = Std.int(samplingRate * duration);
		var amplitude = (bitsPerSample == 8) ? 127.0 : 16384.0;

		var ratios: Array<Float> = [1.0, 2.75, 5.15, 8.10, 11.55];
		var baseAmps: Array<Float> = [1.00, 0.72, 0.48, 0.28, 0.15];
		var decayMult: Array<Float> = [1.00, 0.82, 0.65, 0.48, 0.32];

		var numPartials = ratios.length;

		var phases: Array<Float> = [];
		var phaseIncs: Array<Float> = [];
		var beatPhases: Array<Float> = [];
		var beatIncs: Array<Float> = [];
		var amps: Array<Float> = [];
		var decayPerSample: Array<Float> = [];

		var twoPi = 2 * Math.PI;
		var mainTau = duration * (strike ? 0.42 : 0.55);
		var invMainTau = 1.0 / mainTau;

		var totalAmp = 0.0;
		for (a in baseAmps) totalAmp += a;
		var norm = 1.0 / totalAmp;

		for (p in 0...numPartials) {
			var freq = frequency * ratios[p];
			var beatHz = 0.55 + p * 0.28;
			var detune = 1.0 + (beatHz / freq) * 0.45;

			phases.push(Math.random() * twoPi);
			beatPhases.push(Math.random() * twoPi);

			phaseIncs.push(twoPi * freq / samplingRate);
			beatIncs.push(twoPi * freq * detune / samplingRate);

			var amp = baseAmps[p] * Math.pow(brightness, p * 0.4) * norm;
			amps.push(amp);

			var tau = mainTau * decayMult[p];
			decayPerSample.push(Math.exp(-1.0 / (tau * samplingRate)));
		}

		var attackTime = strike ? 0.014 : 0.32;
		var attackSamples = Std.int(attackTime * samplingRate);
		var invAttack = 1.0 / attackSamples;

		var currentAmps: Array<Float> = amps.copy();

		for (i in 0...numSamples) {
			var sampleVal: Float = 0.0;

			var envAttack: Float = 1.0;
			if (i < attackSamples) {
				var p = i * invAttack;
				envAttack = strike ? (p * p) : (p * p * (3 - 2 * p));
			}

			for (p in 0...numPartials) {
				phases[p] += phaseIncs[p];
				beatPhases[p] += beatIncs[p];

				if (phases[p] > twoPi) phases[p] -= twoPi;
				if (beatPhases[p] > twoPi) beatPhases[p] -= twoPi;

				var osc = Math.sin(phases[p]) * 0.72 + Math.sin(beatPhases[p]) * 0.28;
				sampleVal += osc * currentAmps[p];

				currentAmps[p] *= decayPerSample[p];
			}

			sampleVal *= amplitude * envAttack;
			writeSample(sampleVal);
		}
	}

	public function playDSPFilter(mode: String, freq1: Float, freq2: Float = 0.0, ?onComplete: Void->Void): Void {
		if (sound == null || sound.uncompressedData == null) return;

		// Cutoff factor: freq / Nyquist
		var maxFreq = samplingRate / 2.0;
		var cutoff1 = Math.min(1.0, freq1 / maxFreq);
		var cutoff2 = if (freq2 > 0.0) Math.min(1.0, freq2 / maxFreq) else 0.0;

		// 2nd order IIR state
		var buf0: Float = 0.0;
		var buf1: Float = 0.0;
		// Extra buffers for two-frequency band-pass
		var buf2: Float = 0.0;
		var buf3: Float = 0.0;
		var sampleIndex = 0;
		var data = sound.uncompressedData;
		var completed = false;

		kha.audio2.Audio.audioCallback = function(samplesRequested: kha.internal.IntBox, buffer: kha.audio2.Buffer): Void {
			var samples = buffer.data;
			var frames = Std.int(samplesRequested.value / 2);
			for (i in 0...frames) {
				if (sampleIndex < data.length) {
					var input = data[sampleIndex++];
					var output: Float = 0.0;

					// Two-stage IIR cascade (12 dB/oct)
					buf0 += cutoff1 * (input - buf0);
					buf1 += cutoff1 * (buf0 - buf1);

					if (mode == "Low") {
						output = buf1;
					} else if (mode == "High") {
						output = input - buf0;
					} else if (mode == "Band") {
						if (freq2 > 0.0) {
							// Two-frequency band: HP at freq1, then LP at freq2
							var hp = input - buf0;
							buf2 += cutoff2 * (hp - buf2);
							buf3 += cutoff2 * (buf2 - buf3);
							output = buf3;
						} else {
							// Single-frequency resonant band-pass
							output = buf0 - buf1;
						}
					}

					if (output > 1.0) output = 1.0;
					else if (output < -1.0) output = -1.0;

					samples[i * 2] = output;
					samples[i * 2 + 1] = output;
				} else {
					samples[i * 2] = 0.0;
					samples[i * 2 + 1] = 0.0;
					if (!completed) {
						completed = true;
						if (onComplete != null) onComplete();
					}
				}
			}
		};
	}

	public function playHaasDSP(delayMs: Float, ?onComplete: Void->Void): Void {
		if (sound == null || sound.uncompressedData == null) return;

		// Negative delay → delays left channel (sound to the left)
		// Positive delay → delays right channel (sound to the right)
		var delayRight = delayMs >= 0;
		var absDelayMs = Math.abs(delayMs);
		var delaySamples = Std.int((absDelayMs / 1000.0) * samplingRate);
		if (delaySamples < 1) delaySamples = 1;
		var delayBuffer = [for (i in 0...delaySamples) 0.0];
		var bufferIndex = 0;
		var sampleIndex = 0;
		var data = sound.uncompressedData;
		var completed = false;

		kha.audio2.Audio.audioCallback = function(samplesRequested: kha.internal.IntBox, buffer: kha.audio2.Buffer): Void {
			var samples = buffer.data;
			var frames = Std.int(samplesRequested.value / 2);
			for (i in 0...frames) {
				if (sampleIndex < data.length) {
					var input = data[sampleIndex++];
					var delayedSample = delayBuffer[bufferIndex];
					delayBuffer[bufferIndex] = input;
					bufferIndex = (bufferIndex + 1) % delaySamples;

					if (delayRight) {
						samples[i * 2] = input;
						samples[i * 2 + 1] = delayedSample;
					} else {
						samples[i * 2] = delayedSample;
						samples[i * 2 + 1] = input;
					}
				} else {
					samples[i * 2] = 0.0;
					samples[i * 2 + 1] = 0.0;
					if (!completed) {
						completed = true;
						if (onComplete != null) onComplete();
					}
				}
			}
		};
	}

	public function playHRTFPanner(camera: iron.object.CameraObject, soundPos: iron.math.Vec4, ?onComplete: Void->Void): Void {
		if (sound == null || sound.uncompressedData == null) return;

		var camTransform = camera.transform;
		var relPos = soundPos.sub(camTransform.loc);
		var rightVector = camTransform.right();
		var dotRight = relPos.x * rightVector.x + relPos.y * rightVector.y + relPos.z * rightVector.z;
		var dist = relPos.length();
		var pan = dist > 0 ? dotRight / dist : 0.0;

		var balanceNorm = (pan + 1.0) / 2.0;
		if (balanceNorm < 0.0) balanceNorm = 0.0;
		if (balanceNorm > 1.0) balanceNorm = 1.0;
		var leftGain = Math.sqrt(1.0 - balanceNorm);
		var rightGain = Math.sqrt(balanceNorm);

		// Distance attenuation — inverse model
		var refDist = 1.0;
		var maxDist = 50.0;
		var attenuationFactor = 1.0;
		var clampedDist = Math.max(refDist, Math.min(dist, maxDist));
		var distAttenuation = refDist / (refDist + attenuationFactor * (clampedDist - refDist));
		leftGain *= distAttenuation;
		rightGain *= distAttenuation;

		// ITD (Interaural Time Difference)
		var maxDelayMs = 0.65;
		var maxDelaySamples = Std.int((maxDelayMs / 1000.0) * samplingRate);
		if (maxDelaySamples < 1) maxDelaySamples = 1;
		var delaySamples = Std.int(Math.abs(pan) * maxDelaySamples);

		var delayBuffer = [for (i in 0...maxDelaySamples + 1) 0.0];
		var bufferIndex = 0;
		var sampleIndex = 0;
		var data = sound.uncompressedData;
		var completed = false;

		kha.audio2.Audio.audioCallback = function(samplesRequested: kha.internal.IntBox, buffer: kha.audio2.Buffer): Void {
			var samples = buffer.data;
			var frames = Std.int(samplesRequested.value / 2);
			for (i in 0...frames) {
				if (sampleIndex < data.length) {
					var input = data[sampleIndex++];

					delayBuffer[bufferIndex] = input;
					var delayedIndex = (bufferIndex - delaySamples + delayBuffer.length) % delayBuffer.length;
					var delayedInput = delayBuffer[delayedIndex];
					bufferIndex = (bufferIndex + 1) % delayBuffer.length;

					var left = (pan > 0) ? delayedInput * leftGain : input * leftGain;
					var right = (pan < 0) ? delayedInput * rightGain : input * rightGain;

					if (left > 1.0) left = 1.0;
					else if (left < -1.0) left = -1.0;
					if (right > 1.0) right = 1.0;
					else if (right < -1.0) right = -1.0;

					samples[i * 2] = left;
					samples[i * 2 + 1] = right;
				} else {
					samples[i * 2] = 0.0;
					samples[i * 2 + 1] = 0.0;
					if (!completed) {
						completed = true;
						if (onComplete != null) onComplete();
					}
				}
			}
		};
	}

	public function buildWaveform(width: Int): Array<Float> {
		var peaks: Array<Float> = [];

		if (sound == null || sound.uncompressedData == null || width <= 0)
			return peaks;

		var data = sound.uncompressedData;
		var sampleCount = data.length;
		var samplesPerPixel = Std.int(sampleCount / width);

		for (i in 0...width) {
			var max = 0.0;
			var start = i * samplesPerPixel;
			var end = start + samplesPerPixel;
			var mid = Std.int(start + (samplesPerPixel / 2));

			for (j in start...end) {
				if (j >= sampleCount) break;

				var val = Math.abs(data.get(j));
				if (val > max) max = val;
			}

			var sample = mid < sampleCount
				? Math.abs(data.get(mid))
				: 0.0;

			peaks.push((max + sample) / 2);
		}

		return peaks;
	}

}