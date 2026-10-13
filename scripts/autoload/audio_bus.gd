## 音频总线：BGM / 音效（来自 ClearCode 教程合法音源）
extends Node

var _bgm: AudioStreamPlayer
var _sfx: AudioStreamPlayer
var _current_bgm: String = ""

func _ready() -> void:
	_bgm = AudioStreamPlayer.new()
	_bgm.name = "BGM"
	_bgm.bus = "Master"
	_bgm.volume_db = -8.0
	add_child(_bgm)
	_sfx = AudioStreamPlayer.new()
	_sfx.name = "SFX"
	_sfx.bus = "Master"
	_sfx.volume_db = -4.0
	add_child(_sfx)

func play_bgm(name_: String) -> void:
	if name_ == "" or name_ == _current_bgm:
		return
	var path := "res://assets/audio/%s" % _bgm_file(name_)
	if not ResourceLoader.exists(path):
		return
	var stream = load(path)
	if stream is AudioStream:
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		elif stream is AudioStreamMP3:
			(stream as AudioStreamMP3).loop = true
		_bgm.stream = stream
		_bgm.play()
		_current_bgm = name_

func stop_bgm() -> void:
	_bgm.stop()
	_current_bgm = ""

func play_sfx(name_: String) -> void:
	var path := "res://assets/audio/%s" % _sfx_file(name_)
	if not ResourceLoader.exists(path):
		return
	var stream = load(path)
	if stream:
		_sfx.stream = stream
		_sfx.play()

func _bgm_file(name_: String) -> String:
	match name_:
		"battle":
			return "battle.ogg"
		"evolution":
			return "evolution.mp3"
		_:
			return "overworld.ogg"

func _sfx_file(name_: String) -> String:
	match name_:
		"fire", "ember", "flame_burst", "explosion", "spark":
			return "fire.wav" if name_ != "explosion" else "explosion.wav"
		"water", "water_gun", "bubble_beam", "splash", "ice_shard":
			return "splash.wav" if name_ != "ice_shard" else "ice.mp3"
		"grass", "vine_whip", "leaf_blade", "heal_leaf", "green":
			return "green.wav"
		"scratch", "tackle", "bite":
			return "scratch.mp3"
		"notice", "ui":
			return "notice.wav"
		_:
			return "notice.wav"
