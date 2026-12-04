extends AudioStreamPlayer
const R = preload("res://data/case0/record.gd")
const RATE := 8000
const SPEED := 10
var cache := {}

func audition(source: String) -> void:
	if not cache.has(source):
		var samples := PackedByteArray()
		samples.resize(6*RATE*2)
		var rng := RandomNumberGenerator.new()
		rng.seed = 2217
		for i in 6*RATE:
			var t := float(i)/RATE
			var amp := 0.0
			if source == "cam":
				var clock := R.KEYS[0]+t*SPEED
				if clock < R.GAP.x or clock >= R.GAP.y:
					amp = 0.16*sin(TAU*94*t)+rng.randf_range(-0.15,0.15)
			else:
				# Regular samples of the relay; the return contact bounces twice.
				var phase := fmod(t,1.0)
				amp = 0.4*exp(-phase*44)*sin(TAU*280*t)
				if t >= 1.18 and t < 1.37:
					amp += 0.5*exp(-(t-1.18)*36)*sin(TAU*340*t)
			samples.encode_s16(i*2,roundi(clampf(amp,-1,1)*20000))
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = RATE
		wav.data = samples
		cache[source] = wav
	stream = cache[source]
	play()
