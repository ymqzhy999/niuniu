extends RefCounted
## 程序化音效合成：全部波形当场算出来，不依赖任何外部音频素材。
## 纯静态函数，不碰节点、不碰主场景；主控只负责把结果塞进 sfx 字典并播放。

## 一次合成全部音效，写进调用方传进来的字典
static func build(sfx: Dictionary) -> void:
	sfx["moo"] = moo()
	sfx["pop"] = pop()
	sfx["chew"] = chew()
	sfx["step"] = step()
	sfx["happy"] = arp([523.25, 659.25, 783.99], 0.1)
	sfx["sing"] = arp([523.25, 587.33, 659.25, 783.99], 0.16)
	sfx["yawn"] = yawn()
	sfx["nope"] = arp([392.0, 311.13], 0.12)
	sfx["kiss"] = kiss()
	sfx["purr"] = purr()
	sfx["boing"] = boing()
	print("[音效] 程序合成完成：", sfx.keys())

static func make_wav(samples: PackedFloat32Array, rate := 22050) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = bytes
	return w

## 亲嘴：短促的气声 + 上扬的“啵”
static func kiss() -> AudioStreamWAV:
	var rate := 22050
	var dur := 0.26
	var n := int(rate * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := 0.0
	for i in n:
		var tt := float(i) / rate
		var k := tt / dur
		var env := exp(-k * 7.0)
		var f := 900.0 + 700.0 * exp(-k * 12.0)
		ph += TAU * f / rate
		var v := sin(ph) * 0.35 + (randf() - 0.5) * 0.5 * exp(-k * 26.0)
		s[i] = v * env * 0.7
	return make_wav(s, rate)

## 呼噜：低频颤动（被摸舒服）
static func purr() -> AudioStreamWAV:
	var rate := 16000
	var dur := 0.9
	var n := int(rate * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := 0.0
	for i in n:
		var tt := float(i) / rate
		var k := tt / dur
		var env := sin(PI * k) * 0.8
		var trem := 0.55 + 0.45 * sin(tt * TAU * 24.0)
		ph += TAU * 96.0 / rate
		var v := sin(ph) * 0.5 + sin(ph * 2.0) * 0.18 + (randf() - 0.5) * 0.06
		s[i] = v * env * trem * 0.6
	return make_wav(s, rate)

## 弹一下：快速上扬的“boing”
static func boing() -> AudioStreamWAV:
	var rate := 22050
	var dur := 0.3
	var n := int(rate * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := 0.0
	for i in n:
		var tt := float(i) / rate
		var k := tt / dur
		var env := exp(-k * 5.5) * (1.0 - exp(-k * 40.0))
		var f := 180.0 + 320.0 * exp(-k * 4.0) + sin(tt * TAU * 34.0) * 22.0
		ph += TAU * f / rate
		s[i] = sin(ph) * env * 0.6
	return make_wav(s, rate)

static func moo() -> AudioStreamWAV:
	var rate := 22050
	var dur := 0.6
	var n := int(rate * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := 0.0
	for i in n:
		var tt := float(i) / rate
		var k := tt / dur
		var env := sin(PI * clampf(k, 0.0, 1.0))
		env = pow(env, 0.6)
		var f := lerpf(210.0, 138.0, k) + sin(tt * TAU * 5.0) * 5.0
		ph += TAU * f / rate
		var v := sin(ph) * 0.55 + sin(ph * 2.0) * 0.2 + sin(ph * 3.0) * 0.07
		v += (randf() - 0.5) * 0.03
		s[i] = v * env * 0.55
	return make_wav(s, rate)

static func pop() -> AudioStreamWAV:
	var rate := 22050
	var dur := 0.11
	var n := int(rate * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := 0.0
	for i in n:
		var tt := float(i) / rate
		var k := tt / dur
		var f := lerpf(760.0, 1500.0, k)
		ph += TAU * f / rate
		s[i] = sin(ph) * pow(1.0 - k, 2.4) * 0.5
	return make_wav(s, rate)

static func chew() -> AudioStreamWAV:
	var rate := 22050
	var dur := 0.5
	var n := int(rate * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	for i in n:
		var tt := float(i) / rate
		var beat := fmod(tt, 0.17)
		var env := exp(-beat * 26.0)
		s[i] = (randf() - 0.5) * env * 0.5 + sin(tt * TAU * 90.0) * env * 0.12
	return make_wav(s, rate)

static func step() -> AudioStreamWAV:
	var rate := 22050
	var dur := 0.06
	var n := int(rate * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var lp := 0.0
	for i in n:
		var k := float(i) / n
		lp = lerpf(lp, randf() - 0.5, 0.18)
		s[i] = lp * (1.0 - k) * 1.6
	return make_wav(s, rate)

static func arp(freqs: Array, note: float) -> AudioStreamWAV:
	var rate := 22050
	var n := int(rate * note * freqs.size())
	var s := PackedFloat32Array()
	s.resize(n)
	for j in freqs.size():
		var f: float = freqs[j]
		var start := int(rate * note * j)
		var ln := int(rate * note * 2.2)
		for i in ln:
			var idx := start + i
			if idx >= n:
				break
			var tt := float(i) / rate
			var env := exp(-tt * 7.0)
			s[idx] += (sin(tt * TAU * f) * 0.4 + sin(tt * TAU * f * 2.0) * 0.1) * env
	return make_wav(s, rate)

static func yawn() -> AudioStreamWAV:
	var rate := 22050
	var dur := 1.0
	var n := int(rate * dur)
	var s := PackedFloat32Array()
	s.resize(n)
	var ph := 0.0
	for i in n:
		var tt := float(i) / rate
		var k := tt / dur
		var env := sin(PI * k)
		var f := lerpf(300.0, 120.0, k)
		ph += TAU * f / rate
		s[i] = (sin(ph) * 0.4 + (randf() - 0.5) * 0.06) * env * 0.5
	return make_wav(s, rate)
