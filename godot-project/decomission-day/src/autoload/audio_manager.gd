extends Node

## Manajer Audio: 4 track musik (menu, battle 1/2, boss), 93 efek suara prosedural orisinal,
## pool SFX polifonik, variasi pitch alami, loop mesin/lingkungan tanpa jeda, pause-aware,
## serta ducking saat slow-mo kematian.

const SFX_FILES := {
	# 1. Senjata Pemain (termasuk tier upgrade Lv0..4 & model Lv3+)
	"pistol": "res://assets/sounds/sfx/wpn_pistol.wav",
	"pistol_t2": "res://assets/sounds/sfx/wpn_pistol_t2.wav",
	"pistol_t3": "res://assets/sounds/sfx/wpn_pistol_t3.wav",
	"shoot": "res://assets/sounds/sfx/wpn_rifle.wav",
	"rifle_t2": "res://assets/sounds/sfx/wpn_rifle_t2.wav",
	"rifle_t3": "res://assets/sounds/sfx/wpn_rifle_t3.wav",
	"shotgun": "res://assets/sounds/sfx/wpn_shotgun.wav",
	"shotgun_t2": "res://assets/sounds/sfx/wpn_shotgun_t2.wav",
	"shotgun_t3": "res://assets/sounds/sfx/wpn_shotgun_t3.wav",
	"launcher_shot": "res://assets/sounds/sfx/wpn_grenade_launcher.wav",
	"launcher_t2": "res://assets/sounds/sfx/wpn_grenade_launcher_t2.wav",
	"rocket_shot": "res://assets/sounds/sfx/wpn_rocket_launcher.wav",
	"rocket_t2": "res://assets/sounds/sfx/wpn_rocket_launcher_t2.wav",
	"empty": "res://assets/sounds/sfx/wpn_empty.wav",
	"switch": "res://assets/sounds/sfx/wpn_switch.wav",
	"melee_swing": "res://assets/sounds/sfx/wpn_melee_swing.wav",
	"melee_hit": "res://assets/sounds/sfx/wpn_melee_hit.wav",
	"throw": "res://assets/sounds/sfx/wpn_grenade_throw.wav",
	"nade_roll": "res://assets/sounds/sfx/wpn_grenade_roll.wav",
	# 2. Senjata Musuh, Kendaraan & Udara
	"robot_shot": "res://assets/sounds/sfx/enemy_robot_shot.wav",
	"robot_shot_heavy": "res://assets/sounds/sfx/enemy_robot_shot_heavy.wav",
	"turret_shot": "res://assets/sounds/sfx/enemy_turret_shot.wav",
	"loco_grenade": "res://assets/sounds/sfx/enemy_loco_grenade.wav",
	"tank_mg": "res://assets/sounds/sfx/enemy_tank_mg.wav",
	"tank_cannon": "res://assets/sounds/sfx/enemy_tank_cannon.wav",
	"tank_mortar": "res://assets/sounds/sfx/enemy_tank_mortar.wav",
	"tank_incoming": "res://assets/sounds/sfx/enemy_mortar_incoming.wav",
	"gunship_mg": "res://assets/sounds/sfx/enemy_gunship_mg.wav",
	"gunship_cannon": "res://assets/sounds/sfx/enemy_gunship_cannon.wav",
	"missile_launch": "res://assets/sounds/sfx/enemy_missile_launch.wav",
	"aircraft_mg": "res://assets/sounds/sfx/enemy_aircraft_mg.wav",
	"fighter_shot": "res://assets/sounds/sfx/enemy_fighter_shot.wav",
	"bomber_cannon": "res://assets/sounds/sfx/enemy_bomber_cannon.wav",
	"robot_bite": "res://assets/sounds/sfx/enemy_robot_bite.wav",
	# 3. Serangan Khusus Boss (Warden & Mahapatih)
	"warden_rail": "res://assets/sounds/sfx/boss_warden_rail.wav",
	"warden_stomp": "res://assets/sounds/sfx/boss_warden_stomp.wav",
	"warden_burst": "res://assets/sounds/sfx/boss_warden_burst.wav",
	"warden_sector": "res://assets/sounds/sfx/boss_warden_sector.wav",
	"warden_whirlwind": "res://assets/sounds/sfx/boss_warden_whirlwind.wav",
	"warden_weakpoint": "res://assets/sounds/sfx/boss_warden_weakpoint.wav",
	"mahapatih_blade": "res://assets/sounds/sfx/boss_mahapatih_blade.wav",
	"mahapatih_wave": "res://assets/sounds/sfx/boss_mahapatih_wave.wav",
	"mahapatih_cannon": "res://assets/sounds/sfx/boss_mahapatih_cannon.wav",
	"mahapatih_electric": "res://assets/sounds/sfx/boss_mahapatih_electric.wav",
	"mahapatih_shutter": "res://assets/sounds/sfx/boss_mahapatih_shutter.wav",
	"boss_charge": "res://assets/sounds/sfx/boss_charge_dash.wav",
	# 4. Ledakan & Kehancuran
	"explode": "res://assets/sounds/sfx/exp_grenade.wav",
	"rocket_explode": "res://assets/sounds/sfx/exp_rocket.wav",
	"tank_blast": "res://assets/sounds/sfx/exp_tank_blast.wav",
	"tank_explode": "res://assets/sounds/sfx/exp_tank_explode.wav",
	"air_bomb": "res://assets/sounds/sfx/exp_air_bomb.wav",
	"melee_break": "res://assets/sounds/sfx/exp_crate_break.wav",
	"building_smash": "res://assets/sounds/sfx/exp_building_smash.wav",
	# 5. Langkah Kaki & Pergerakan
	"footstep": "res://assets/sounds/sfx/move_footstep.wav",
	"footstep_land": "res://assets/sounds/sfx/move_footstep_land.wav",
	"dodge": "res://assets/sounds/sfx/move_dodge.wav",
	"robot_step": "res://assets/sounds/sfx/move_robot_step.wav",
	# 6. Mesin & Kendaraan (Setiap mesin bersuara unik)
	"heli": "res://assets/sounds/sfx/mach_helicopter.wav",
	"gunship_rotor": "res://assets/sounds/sfx/mach_gunship_rotor.wav",
	"tank_move": "res://assets/sounds/sfx/mach_tank_engine.wav",
	"tank_turret": "res://assets/sounds/sfx/mach_tank_turret.wav",
	"tactical_vehicle": "res://assets/sounds/sfx/mach_tactical_vehicle.wav",
	"train": "res://assets/sounds/sfx/mach_train.wav",
	"loco_engine": "res://assets/sounds/sfx/mach_locomotive.wav",
	"aircraft_engine": "res://assets/sounds/sfx/mach_aircraft_flight.wav",
	"aircraft_takeoff": "res://assets/sounds/sfx/mach_aircraft_takeoff.wav",
	"fuel_pump": "res://assets/sounds/sfx/mach_fuel_pump.wav",
	"generator_hum": "res://assets/sounds/sfx/mach_generator_hum.wav",
	"generator_start": "res://assets/sounds/sfx/mach_generator_start.wav",
	"fabricator_hum": "res://assets/sounds/sfx/mach_fabricator_hum.wav",
	"fabricator_deploy": "res://assets/sounds/sfx/mach_fabricator_deploy.wav",
	"robot_spawn": "res://assets/sounds/sfx/mach_fabricator_spawn.wav",
	"server_hum": "res://assets/sounds/sfx/mach_server_hum.wav",
	"door_open": "res://assets/sounds/sfx/mach_door_open.wav",
	"door_close": "res://assets/sounds/sfx/mach_door_close.wav",
	"lift_power": "res://assets/sounds/sfx/mach_lift_power.wav",
	# 7. Damage Pemain, Item, Minigame, UI & Epilog
	"hit": "res://assets/sounds/sfx/plr_hit.wav",
	"hit_electric": "res://assets/sounds/sfx/plr_hit_electric.wav",
	"armor_break": "res://assets/sounds/sfx/plr_armor_break.wav",
	"heal": "res://assets/sounds/sfx/plr_heal.wav",
	"pickup": "res://assets/sounds/sfx/item_pickup.wav",
	"purchase": "res://assets/sounds/sfx/shop_purchase.wav",
	"ui_click": "res://assets/sounds/sfx/ui_click.wav",
	"alarm": "res://assets/sounds/sfx/ui_alarm.wav",
	"hack_rotate": "res://assets/sounds/sfx/ui_hack_rotate.wav",
	"signal_lock": "res://assets/sounds/sfx/ui_hack_lock.wav",
	"hack_error": "res://assets/sounds/sfx/ui_hack_error.wav",
	"repair_wire": "res://assets/sounds/sfx/ui_repair_wire.wav",
	"repair_valve": "res://assets/sounds/sfx/ui_repair_valve.wav",
	"repair_crank": "res://assets/sounds/sfx/ui_repair_crank.wav",
	"achievement": "res://assets/sounds/sfx/ui_achievement.wav",
	"epilogue_wind": "res://assets/sounds/sfx/env_wind.wav",
	"carrier_beep": "res://assets/sounds/sfx/env_carrier_beep.wav",
}

const LOOP_SFX := {
	"heli": true,
	"gunship_rotor": true,
	"tank_move": true,
	"tank_turret": true,
	"tactical_vehicle": true,
	"train": true,
	"loco_engine": true,
	"aircraft_engine": true,
	"fuel_pump": true,
	"generator_hum": true,
	"fabricator_hum": true,
	"server_hum": true,
	"warden_whirlwind": true,
	"epilogue_wind": true,
}

## Variasi pitch halus agar suara berulang (langkah kaki, tembakan, ledakan) terasa organik.
const PITCH_JITTER := {
	"footstep": 0.08,
	"footstep_land": 0.05,
	"robot_step": 0.07,
	"pistol": 0.04,
	"pistol_t2": 0.038,
	"pistol_t3": 0.035,
	"shoot": 0.045,
	"rifle_t2": 0.04,
	"rifle_t3": 0.035,
	"shotgun": 0.04,
	"shotgun_t2": 0.038,
	"shotgun_t3": 0.038,
	"launcher_shot": 0.035,
	"launcher_t2": 0.035,
	"rocket_shot": 0.03,
	"rocket_t2": 0.03,
	"robot_shot": 0.055,
	"robot_shot_heavy": 0.045,
	"turret_shot": 0.05,
	"loco_grenade": 0.035,
	"tank_mg": 0.045,
	"tank_cannon": 0.025,
	"tank_mortar": 0.03,
	"gunship_mg": 0.045,
	"gunship_cannon": 0.03,
	"missile_launch": 0.04,
	"aircraft_mg": 0.045,
	"fighter_shot": 0.055,
	"bomber_cannon": 0.035,
	"warden_burst": 0.05,
	"mahapatih_cannon": 0.028,
	"explode": 0.06,
	"rocket_explode": 0.05,
	"tank_blast": 0.05,
	"hit": 0.06,
	"melee_swing": 0.06,
	"melee_hit": 0.05,
	"repair_valve": 0.06,
	"repair_crank": 0.06,
}

const MUSIC_FILES := {
	"menu": "res://assets/sounds/bg-music-main-menu.mp3",
	"battle1": "res://assets/sounds/bg-music-in-game.mp3",
	"battle2": "res://assets/sounds/bg-music-in-game-2.mp3",
	"boss": "res://assets/sounds/bg-music-boss-fight.mp3",
}

const SFX_BASE := 0.7
const POOL_SIZE := 32

var _streams: Dictionary = {}
var _music_streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_idx := 0
var _loops: Dictionary = {}
var _loop_vols: Dictionary = {}
var _loop_streams: Dictionary = {}
var _own_loops: Array = []
var _ambient_loops: Dictionary = {}
var _ambient_vols: Dictionary = {}
var _ambient_spare: Array[AudioStreamPlayer] = []
var _wind: AudioStreamPlayer = null
var _wind_k := 1.0

var _music_player: AudioStreamPlayer = null
var _current_context := ""
var _allow_battle_music := true
var _was_paused := false
var _rng := RandomNumberGenerator.new()

var music_vol := 0.8
var sfx_vol := 1.0
var _duck := 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 204509
	music_vol = SaveSystem.get_music_vol()
	sfx_vol = SaveSystem.get_sfx_vol()

	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	add_child(_music_player)

	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.name = "SFX_%d" % i
		add_child(p)
		_pool.append(p)

	_preload_streams()
	_apply_music_volume()


func _process(_dt: float) -> void:
	var paused := GameState.is_paused
	if paused != _was_paused:
		_was_paused = paused
		_set_loops_paused(paused)


func _set_loops_paused(paused: bool) -> void:
	for tag in _loops.keys():
		var p: AudioStreamPlayer = _loops[tag]
		if is_instance_valid(p):
			p.stream_paused = paused
	for tag in _ambient_loops.keys():
		var p: AudioStreamPlayer = _ambient_loops[tag]
		if is_instance_valid(p):
			p.stream_paused = paused
	for p in _own_loops:
		if is_instance_valid(p):
			(p as AudioStreamPlayer).stream_paused = paused
	if is_instance_valid(_wind):
		_wind.stream_paused = paused


func _configure_wav_loop(s: AudioStream, enable: bool) -> void:
	if s is AudioStreamWAV:
		var w := s as AudioStreamWAV
		if enable:
			var bps := 2 if w.format == AudioStreamWAV.FORMAT_16_BITS else 1
			var ch := 2 if w.stereo else 1
			var samples := w.data.size() / maxi(1, bps * ch)
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = samples
		else:
			w.loop_mode = AudioStreamWAV.LOOP_DISABLED
	elif s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = enable


func _preload_streams() -> void:
	for key in SFX_FILES.keys():
		var path: String = SFX_FILES[key]
		if ResourceLoader.exists(path):
			var s := load(path)
			if s is AudioStream:
				_configure_wav_loop(s, LOOP_SFX.has(key))
				_streams[key] = s
	for key in MUSIC_FILES.keys():
		var path: String = MUSIC_FILES[key]
		if ResourceLoader.exists(path):
			var s := load(path)
			if s is AudioStreamMP3:
				s.loop = true
			_music_streams[key] = s


func _get_loop_stream(key: String) -> AudioStream:
	if _loop_streams.has(key):
		return _loop_streams[key]
	var s: AudioStream = _streams.get(key)
	if not s:
		return null
	var c := s.duplicate() as AudioStream
	_configure_wav_loop(c, true)
	_loop_streams[key] = c
	return c


func _sfx_db(vol: float) -> float:
	var scaled := clampf(vol * (sfx_vol / SFX_BASE), 0.0, 1.5)
	return -80.0 if scaled <= 0.001 else linear_to_db(scaled)


func set_allow_battle_music(allow: bool) -> void:
	_allow_battle_music = allow


func set_music_volume(v: float) -> void:
	music_vol = clampf(v, 0.0, 1.0)
	SaveSystem.set_music_vol(music_vol)
	_apply_music_volume()


func set_sfx_volume(v: float) -> void:
	sfx_vol = clampf(v, 0.0, 1.0)
	SaveSystem.set_sfx_vol(sfx_vol)
	for tag in _loops.keys():
		var p: AudioStreamPlayer = _loops[tag]
		if is_instance_valid(p):
			p.volume_db = _sfx_db(float(_loop_vols.get(tag, 0.7)))
	for tag in _ambient_loops.keys():
		var p: AudioStreamPlayer = _ambient_loops[tag]
		if is_instance_valid(p):
			p.volume_db = _sfx_db(float(_ambient_vols.get(tag, 0.35)))
	set_wind(_wind_k)


func duck_music(k: float) -> void:
	_duck = clampf(k, 0.0, 1.0)
	_apply_music_volume()


func _apply_music_volume() -> void:
	if not _music_player:
		return
	var effective := music_vol * _duck
	_music_player.volume_db = -80.0 if effective <= 0.001 else linear_to_db(effective)


func start_menu_music() -> void:
	if _current_context == "menu" and _music_player.playing:
		return
	_play_track("menu", "menu")


func start_battle_music() -> void:
	if not _allow_battle_music:
		return
	if _current_context == "battle" or _current_context == "boss":
		return
	var track := "battle1" if _rng.randf() < 0.5 else "battle2"
	_play_track("battle", track)


func start_boss_music() -> void:
	if _current_context == "boss" and _music_player.playing:
		return
	_play_track("boss", "boss")


func stop_music() -> void:
	_current_context = ""
	_duck = 1.0
	if _music_player:
		_music_player.stop()


func _play_track(ctx: String, stream_key: String) -> void:
	_current_context = ctx
	_duck = 1.0
	_apply_music_volume()
	var s: AudioStream = _music_streams.get(stream_key)
	if not s:
		return
	_music_player.stream = s
	_music_player.play()


func play_sfx(key: String, vol: float = 0.7, pitch: float = 1.0) -> AudioStreamPlayer:
	var s: AudioStream = _streams.get(key)
	if not s or _pool.is_empty():
		return null
	# Pilih slot pool yang sedang diam lebih dulu agar ekor meriam/roket/ledakan tidak terpotong tembakan cepat.
	var p: AudioStreamPlayer = null
	var count := _pool.size()
	for offset in count:
		var cand := _pool[(_pool_idx + offset) % count]
		if not cand.playing:
			p = cand
			_pool_idx = (_pool_idx + offset + 1) % count
			break
	if p == null:
		p = _pool[_pool_idx % count]
		_pool_idx = (_pool_idx + 1) % count
		p.stop()
	p.stream = s
	var jitter: float = float(PITCH_JITTER.get(key, 0.0))
	var final_pitch := pitch * (1.0 + _rng.randf_range(-jitter, jitter)) if jitter > 0.0 else pitch
	p.pitch_scale = maxf(0.1, final_pitch)
	p.volume_db = _sfx_db(vol)
	p.play()
	return p


func start_loop(tag: String, key: String, vol: float = 0.7) -> void:
	var s := _get_loop_stream(key)
	if not s:
		return
	var p: AudioStreamPlayer = _loops.get(tag)
	if p == null or not is_instance_valid(p):
		p = AudioStreamPlayer.new()
		p.name = "Loop_%s" % tag
		add_child(p)
		_loops[tag] = p
	p.stream = s
	_loop_vols[tag] = vol
	p.volume_db = _sfx_db(vol)
	p.stream_paused = GameState.is_paused
	if not p.playing:
		p.play()


## Pemutar loop baru milik pemanggil (kereta, helikopter, tank, kendaraan taktis, gunship).
func new_loop(key: String, vol: float = 0.5) -> AudioStreamPlayer:
	var s := _get_loop_stream(key)
	if not s:
		return null
	var p := AudioStreamPlayer.new()
	p.stream = s
	add_child(p)
	_own_loops.append(p)
	p.volume_db = _sfx_db(vol)
	p.stream_paused = GameState.is_paused
	p.play()
	return p


## Loop mesin/lingkungan berbasis jarak per tag (generator, fabricator, server, pompa, pesawat).
func set_ambient_loop(tag: String, key: String, vol: float, pitch: float = 1.0) -> void:
	if vol <= 0.005:
		stop_ambient_loop(tag)
		return
	var s := _get_loop_stream(key)
	if not s:
		return
	var p: AudioStreamPlayer = _ambient_loops.get(tag)
	if p == null or not is_instance_valid(p):
		while not _ambient_spare.is_empty():
			var cand: AudioStreamPlayer = _ambient_spare.pop_back()
			if is_instance_valid(cand):
				p = cand
				break
		if p == null:
			p = AudioStreamPlayer.new()
			add_child(p)
		p.name = "Amb_%s" % tag
		_ambient_loops[tag] = p
	if p.stream != s:
		p.stream = s
	_ambient_vols[tag] = vol
	p.volume_db = _sfx_db(vol)
	p.pitch_scale = maxf(0.25, pitch)
	p.stream_paused = GameState.is_paused
	if not p.playing:
		p.play()


func stop_ambient_loop(tag: String) -> void:
	var p: AudioStreamPlayer = _ambient_loops.get(tag)
	if p != null:
		if is_instance_valid(p):
			p.stop()
			_ambient_spare.append(p)
		_ambient_loops.erase(tag)
		_ambient_vols.erase(tag)


func stop_ambient_loops() -> void:
	for tag in _ambient_loops.keys():
		var p: AudioStreamPlayer = _ambient_loops[tag]
		if is_instance_valid(p):
			p.stop()
			p.queue_free()
	_ambient_loops.clear()
	_ambient_vols.clear()
	for p in _ambient_spare:
		if is_instance_valid(p):
			p.stop()
			p.queue_free()
	_ambient_spare.clear()


## Angin sunyi epilog Stage 12.
func start_wind() -> void:
	if is_instance_valid(_wind):
		return
	var s := _get_loop_stream("epilogue_wind")
	if not s:
		return
	_wind = AudioStreamPlayer.new()
	_wind.name = "EpilogueWind"
	_wind.stream = s
	add_child(_wind)
	set_wind(1.0)
	_wind.stream_paused = GameState.is_paused
	_wind.play()


func set_wind(k: float) -> void:
	_wind_k = clampf(k, 0.0, 1.0)
	if is_instance_valid(_wind):
		_wind.volume_db = linear_to_db(maxf(0.0001, 0.22 * sfx_vol * _wind_k))


func stop_wind() -> void:
	if is_instance_valid(_wind):
		_wind.stop()
		_wind.queue_free()
	_wind = null


func set_loop_volume(tag: String, vol: float) -> void:
	var p: AudioStreamPlayer = _loops.get(tag)
	if not is_instance_valid(p):
		return
	_loop_vols[tag] = vol
	p.volume_db = _sfx_db(vol)


func stop_loop(tag: String) -> void:
	var p: AudioStreamPlayer = _loops.get(tag)
	if is_instance_valid(p) and p.playing:
		p.stop()


func stop_all_loops() -> void:
	for tag in _loops.keys():
		stop_loop(tag)
	for p in _own_loops:
		if is_instance_valid(p):
			p.stop()
			p.queue_free()
	_own_loops.clear()
	stop_ambient_loops()
	stop_wind()


func play_carrier_beep() -> void:
	play_sfx("carrier_beep", 0.55)
