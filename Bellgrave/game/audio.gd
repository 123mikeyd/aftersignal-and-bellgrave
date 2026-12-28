extends Node

# All oscillators and resonators are rendered once. The conductor plays the
# resulting PCM instruments at varying rates; no per-frame sample generation.
const RATE := 16000
const ROOTS := [0, -2, -5]
const CHANGES := [[0,-4,-2,-5,0,3,-4,-2], [0,1,-2,0,-5,-4,1,-2], [0,-5,-4,1,0,6,1,-5]]
const CANTUS := [[12,15,19,14,10,12,7,10], [15,13,12,7,10,8,13,12], [19,20,15,13,12,18,13,7]]
const WAR := [[0,3,6,8,11,14], [0,2,5,8,10,11,14], [0,2,3,6,8,9,12,14,15]]
const GAIN := {"step":-15,"select":-13,"roll":-9,"drink":-9,"light":-7,"open":-8,"rest":-7}
static var _bank := {}
var _hall: StringName
var _rng := RandomNumberGenerator.new()
var _chapter := -1
var _boss := false
var _tick := 0
var _wait := 0.0
var _quiet := false
var _duck := 0.0
var _pcm := PackedFloat32Array()

func _ready() -> void:
    process_mode = PROCESS_MODE_ALWAYS
    _hall = StringName("Bellgrave_" + str(get_instance_id()))
    var bus := AudioServer.bus_count
    AudioServer.add_bus()
    AudioServer.set_bus_name(bus, _hall)
    var stone := AudioEffectReverb.new()
    stone.room_size = 0.84
    stone.damping = 0.53
    stone.predelay_msec = 34
    stone.wet = 0.24
    AudioServer.add_bus_effect(bus,stone)
    var ceiling := AudioEffectHardLimiter.new()
    ceiling.ceiling_db = -1.5
    AudioServer.add_bus_effect(bus,ceiling)
    mute(_quiet)
    if _bank.is_empty():
        _rng.seed = 87331
        _instruments()
        _effects()
        _pcm.clear()
    _rng.randomize()

func _exit_tree() -> void:
    var bus := AudioServer.get_bus_index(_hall)
    if bus > 0:
        AudioServer.remove_bus(bus)

func mute(value: bool) -> void:
    _quiet = value
    if not _hall.is_empty():
        var bus := AudioServer.get_bus_index(_hall)
        if bus > 0:
            AudioServer.set_bus_mute(bus,value)

func play(id: String) -> void:
    if _quiet or not _bank.has(id):
        return
    var spread := 0.0 if id in ["victory","level","rest","death","select"] else 0.95
    if id in ["victory","death","roar","level"]:
        _duck = 2.4
    _voice(id,_rng.randf_range(-spread,spread),GAIN.get(id,-4),false)

func _voice(id: String, note: float, db: float, score := true) -> void:
    if get_child_count() >= 40:
        return
    var v := AudioStreamPlayer.new()
    v.stream = _bank[id]
    v.pitch_scale = pow(2.0,note/12.0)
    v.volume_db = db - (9.0 if score and _duck > 0.0 else 0.0)
    v.bus = _hall
    v.set_meta(&"score",score)
    add_child(v)
    v.finished.connect(v.queue_free)
    v.play()

# Chapters use zero-based game indices. Repeating scene() must not reset time.
func scene(chapter: int, boss: bool) -> void:
    chapter = clampi(chapter,0,2)
    if chapter == _chapter and boss == _boss:
        return
    _chapter = chapter
    _boss = boss
    _tick = 0
    _wait = 0.0
    for v in get_children():
        if v.get_meta(&"score",false):
            var fade := v.create_tween()
            fade.tween_property(v,"volume_db",-65.0,0.95)
            fade.tween_callback(v.queue_free)

func _process(delta: float) -> void:
    if _chapter < 0 or _bank.is_empty():
        return
    _duck = maxf(0.0,_duck-delta)
    _wait -= minf(delta,0.15)
    if _wait > 0.0:
        return
    var bpm: float = [68,76,84][_chapter] + (38 if _boss else 0)
    _wait += 15.0/bpm
    var bar := (_tick >> 4) % 8
    var n := _tick % 16
    var key: int = ROOTS[_chapter]
    var root: int = key + CHANGES[_chapter][bar]
    var chant: int = key + CANTUS[_chapter][bar]
    if n == 0:
        _voice("bow",root,-16)
        _voice("choir",chant-12,-18 if _boss else -21)
        if bar % 2 == 0:
            _voice("choir",key-5,-22)
        if bar % 4 == 0:
            _voice("bell",key-12,-18)
    if n == 8 and (bar % 2 or _boss):
        _voice("choir",root+3,-23)
    if _boss:
        if n in WAR[_chapter]:
            _voice("drum",key + (0 if n % 4 == 0 else 6),-7 if n % 4 == 0 else -12)
        if n % 2 == 0:
            _voice("stab",root + (7 if n in [6,10,14] else 0),-16 if n % 4 == 0 else -20)
        if bar % 2 and n == 12:
            _voice("bell",chant,-20)
    else:
        if n == 0 or (n == 10 and bar % 2) or (n == 14 and bar == 7):
            _voice("drum",key-3 if n == 0 else key+3,-14 if n == 0 else -20)
        if n == 6 and bar in [1,4,7]:
            _voice("bell",chant,-24)

func _start(seconds: float) -> void:
    _pcm.resize(int(RATE*seconds))
    _pcm.fill(0.0)

# Exponential pitch bend, independent transient, optional bowed vibrato.
func _tone(hz: float, amp: float, decay: float, at := 0.0, attack := 0.002, bend := 0.0, vibrato := 0.0) -> void:
    var phase := 0.0
    var speed := TAU*hz/RATE
    var drift := TAU*bend/RATE
    var fall := exp(-1.0/(RATE*decay))
    var glide := exp(-1.0/(RATE*0.038))
    var rise := 1.0/(RATE*attack)
    var env := 0.0
    var rate := TAU*_rng.randf_range(4.1,5.3)/RATE
    for i in range(int(at*RATE),_pcm.size()):
        phase += speed + drift
        if vibrato != 0.0:
            phase += speed*vibrato*sin(i*rate)
        drift *= glide
        env = minf(1.0,env+rise)
        _pcm[i] += amp*env*sin(phase)
        amp *= fall
        if amp < 0.0001:
            break

# A moving band of friction noise for leather, grit, breath and blade air.
func _air(at: float, duration: float, amp: float, low: float, high: float, peak := 0.08) -> void:
    var a := 0.0
    var b := 0.0
    var first := int(at*RATE)
    for i in range(first,mini(_pcm.size(),first+int(duration*RATE))):
        var x := (i-first)/(duration*RATE)
        var k := lerpf(low,high,x)
        a += k*(_rng.randf_range(-1,1)-a)
        b += 0.24*k*(a-b)
        var e := minf(x/peak,(1.0-x)/(1.0-peak))
        _pcm[i] += (a-b)*amp*e*e

func _save(id: String) -> void:
    var data := PackedByteArray()
    data.resize(_pcm.size()*2)
    var peak := 0.01
    for sample in _pcm:
        peak = maxf(peak,absf(sample))
    var gain := 26000.0/peak
    var fade := minf(_pcm.size()*0.23,0.65*RATE)
    for i in _pcm.size():
        data.encode_s16(i*2,int(_pcm[i]*gain*minf(1.0,(_pcm.size()-i-1)/fade)))
    var wav := AudioStreamWAV.new()
    wav.format = AudioStreamWAV.FORMAT_16_BITS
    wav.mix_rate = RATE
    wav.data = data
    _bank[id] = wav

func _instruments() -> void:
    _start(4.9)
    # Three slightly detuned ranks; emphasis near the open vowel formants.
    for f in [145.9,146.83,147.6]:
        var h := 0
        for strength in [0.62,0.34,0.42,0.56,0.29,0.11,0.21,0.25,0.08]:
            h += 1
            _tone(f*h,strength,2.1,_rng.randf_range(0.0,0.045),0.74,0,0.004)
    _air(0,4.7,0.28,0.24,0.12,0.27)
    _save("choir")
    for short in [false,true]:
        _start(0.47 if short else 4.5)
        for f in [73.17,73.66]:
            for h in range(1,8):
                _tone(f*h,1.0/h,0.108 if short else 1.95,0,0.024 if short else 0.34,0,0.002)
        _air(0,0.28,0.44,0.48,0.08)
        _save("stab" if short else "bow")
    _start(1.9)
    _tone(54,1,0.41,0,0.003,83)
    _tone(87,0.62,0.29,0.012,0.005,35)
    _tone(134,0.38,0.18)
    _air(0,0.18,1.8,0.65,0.08)
    _air(0.014,1.6,1.1,0.045,0.015)
    _save("drum")
    _start(3.8)
    _metal(293.66,0,1.2)
    _save("bell")

func _metal(f: float, at: float, tail: float) -> void:
    for r in [1.0,1.007,1.51,2.39,3.17,4.26,5.43]:
        _tone(f*r,0.52/sqrt(r),tail/sqrt(r),at,0.004)

func _effects() -> void:
    for id in ["light","heavy","roll","step"]:
        var dur: float = {"light":0.31,"heavy":0.54,"roll":0.61,"step":0.21}[id]
        _start(dur)
        _air(0,dur,2.2,0.47 if id == "light" else 0.19,0.036,0.36)
        if id in ["step","roll"]:
            _tone(97,0.58,0.039,dur*0.17,0.002,95)
            for j in 7:
                _air(dur*_rng.randf_range(0.12,0.68),0.063,0.41,0.71,0.12)
        else:
            _tone(63 if id == "heavy" else 134,0.32,0.095,dur*0.16,0.05,232)
            _metal(531 if id == "heavy" else 831,dur*0.36,0.045)
        _save(id)
    for id in ["hit","hurt","kill","block","parry","open","select"]:
        var f: float = {"hit":94,"hurt":66,"kill":49,"block":162,"parry":203,"open":119,"select":305}[id]
        _start(1.65 if id in ["kill","parry"] else 0.68)
        _tone(f,1,0.135,0,0.002,185)
        _tone(f*1.46,0.54,0.084,0.012,0.001,79)
        _air(0,0.125,2.3,0.91,0.22)
        if id in ["block","parry","open","select"]:
            _metal(f*3.2,0.007,0.52 if id == "parry" else 0.12)
            if id == "open":
                _metal(264,0.137,0.19)
        else:
            for j in 6:
                _air(0.009+j*0.019,0.082,1.4,0.58,0.04)
            if id == "kill":
                _metal(135,0.12,0.43)
            if id == "hurt":
                _tone(123,0.62,0.14,0.032,0.04,108,0.06)
        _save(id)
    _start(0.89)
    for j in 9:
        _tone(_rng.randf_range(350,930),0.46,0.028,0.036+j*0.063,0.008,-240)
    _air(0,0.81,0.98,0.27,0.08,0.4)
    _save("drink")
    for id in ["cast","bolt"]:
        _start(0.94)
        _air(0,0.56,2.0,0.09,0.88,0.62 if id == "cast" else 0.14)
        for j in 5:
            _tone(440+j*111,0.26,0.171,j*0.039,0.015,-360 if id == "cast" else 932)
        _tone(87,0.9,0.12,0.34 if id == "cast" else 0.02,0.004,192)
        _save(id)
    for id in ["roar","death"]:
        _start(2.7)
        for f in [44.2,47.0,71.3]:
            for h in range(1,9):
                _tone(f*h,1.0/sqrt(h),0.73,0,0.23,19*h,0.17 if id == "roar" else 0.012)
        _air(0,2.31,6.4,0.24,0.016,0.19)
        if id == "death":
            _metal(105,0.23,0.92)
        _save(id)
    for id in ["rest","victory","level"]:
        var notes: Array = {"rest":[0,7,14,15],"victory":[0,7,12,16,19],"level":[12,15,19,24]}[id]
        _start(3.1)
        for j in notes.size():
            var hz := 146.83*pow(2.0,notes[j]/12.0)
            var onset := j*(0.24 if id == "rest" else 0.13)
            _metal(hz,onset,0.54)
            _tone(hz*0.5,0.91,0.94,onset,0.17,0,0.003)
        _save(id)
