## 标题画面：登录 / 注册 / 开始游戏
extends Control

var _user: LineEdit
var _pass: LineEdit
var _status: Label
var _auth_box: VBoxContainer
var _play_box: VBoxContainer
var _account_l: Label
var _continue_btn: Button

func _ready() -> void:
	_build_ui()
	AudioBus.play_bgm("overworld")
	_try_auto_login()

func _clear_center() -> void:
	var center := $Center/VBox
	# free immediately so old title buttons do not stack
	for c in center.get_children():
		center.remove_child(c)
		c.free()

func _build_ui() -> void:
	_clear_center()
	var root: VBoxContainer = $Center/VBox
	root.add_theme_constant_override("separation", 10)

	var title := Label.new()
	title.text = "宠物小精灵(草莓熊版)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color(1, 0.92, 0.55))
	root.add_child(title)

	var sub := Label.new()
	sub.text = "草莓熊独家赞助 · 账号存档"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", Color(0.8, 0.85, 1))
	root.add_child(sub)

	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(320, 0)
	_status.add_theme_font_size_override("font_size", 12)
	_status.add_theme_color_override("font_color", Color(1.0, 0.85, 0.55))
	root.add_child(_status)

	# ---- 登录区 ----
	_auth_box = VBoxContainer.new()
	_auth_box.add_theme_constant_override("separation", 8)
	root.add_child(_auth_box)

	var ug := HBoxContainer.new()
	_auth_box.add_child(ug)
	var ul := Label.new()
	ul.text = "账号"
	ul.custom_minimum_size = Vector2(48, 0)
	ug.add_child(ul)
	_user = LineEdit.new()
	_user.placeholder_text = "输入账号"
	_user.custom_minimum_size = Vector2(220, 32)
	_user.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ug.add_child(_user)

	var pg := HBoxContainer.new()
	_auth_box.add_child(pg)
	var pl := Label.new()
	pl.text = "密码"
	pl.custom_minimum_size = Vector2(48, 0)
	pg.add_child(pl)
	_pass = LineEdit.new()
	_pass.placeholder_text = "输入密码"
	_pass.secret = true
	_pass.custom_minimum_size = Vector2(220, 32)
	_pass.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pass.text_submitted.connect(func(_t): _on_login())
	pg.add_child(_pass)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_auth_box.add_child(row)
	var login_b := Button.new()
	login_b.text = "登录"
	login_b.custom_minimum_size = Vector2(120, 36)
	login_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	login_b.pressed.connect(_on_login)
	row.add_child(login_b)
	var reg_b := Button.new()
	reg_b.text = "注册"
	reg_b.custom_minimum_size = Vector2(120, 36)
	reg_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reg_b.pressed.connect(_on_register)
	row.add_child(reg_b)

	var tip := Label.new()
	tip.text = "新用户请先注册。账号不可重复。\n每个账号独立存档。"
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_theme_font_size_override("font_size", 11)
	tip.add_theme_color_override("font_color", Color(0.7, 0.78, 0.9))
	_auth_box.add_child(tip)

	# ---- 已登录区 ----
	_play_box = VBoxContainer.new()
	_play_box.add_theme_constant_override("separation", 8)
	_play_box.visible = false
	root.add_child(_play_box)

	_account_l = Label.new()
	_account_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_account_l.add_theme_font_size_override("font_size", 14)
	_account_l.add_theme_color_override("font_color", Color(0.85, 1.0, 0.85))
	_play_box.add_child(_account_l)

	var new_b := Button.new()
	new_b.text = "开始新游戏"
	new_b.custom_minimum_size = Vector2(240, 36)
	new_b.pressed.connect(_new_game)
	_play_box.add_child(new_b)

	_continue_btn = Button.new()
	_continue_btn.text = "继续游戏"
	_continue_btn.custom_minimum_size = Vector2(240, 36)
	_continue_btn.pressed.connect(_continue)
	_play_box.add_child(_continue_btn)

	var logout_b := Button.new()
	logout_b.text = "退出登录"
	logout_b.custom_minimum_size = Vector2(240, 32)
	logout_b.pressed.connect(_logout)
	_play_box.add_child(logout_b)

	var quit_b := Button.new()
	quit_b.text = "退出游戏"
	quit_b.custom_minimum_size = Vector2(240, 32)
	quit_b.pressed.connect(func(): get_tree().quit())
	root.add_child(quit_b)

	# 去掉底部挡按钮的提示条
	if has_node("Help"):
		$Help.visible = false


func _set_status(msg: String, ok: bool = true) -> void:
	_status.text = msg
	_status.add_theme_color_override("font_color", Color(0.6, 1.0, 0.7) if ok else Color(1.0, 0.55, 0.55))

func _show_auth(clear_remember: bool = false) -> void:
	GameState.clear_account_session()
	if clear_remember:
		AccountDB.clear_remembered_login()
	_auth_box.visible = true
	_play_box.visible = false
	_set_status("请登录或注册账号", true)


func _show_play(user: String, is_dev: bool) -> void:
	_auth_box.visible = false
	_play_box.visible = true
	var tag := "【开发者】" if is_dev else ""
	_account_l.text = "当前账号：%s %s" % [user, tag]
	_continue_btn.disabled = not GameState.has_account_save(user)
	_continue_btn.text = "继续游戏" if not _continue_btn.disabled else "继续游戏（无存档）"
	_set_status("登录成功，可以开始或继续游戏", true)

func _try_auto_login() -> void:
	var mem: Dictionary = AccountDB.get_remembered_login()
	if mem.is_empty():
		_show_auth(false)
		return
	var u := str(mem.get("user", ""))
	var p := str(mem.get("password", ""))
	var is_dev := bool(mem.get("is_dev", false))
	if _user:
		_user.text = u
	if _pass:
		_pass.text = p
	GameState.set_account_session(u, is_dev)
	_show_play(u, is_dev)
	_set_status("已自动登录：%s" % u, true)

func _on_login() -> void:
	var u := _user.text.strip_edges()
	var p := _pass.text
	var res: Dictionary = AccountDB.login(u, p)
	if not bool(res.get("ok", false)):
		_set_status(str(res.get("msg", "登录失败")), false)
		return
	var is_dev := bool(res.get("is_dev", false))
	AccountDB.remember_login(u, p)
	GameState.set_account_session(u, is_dev)
	_show_play(u, is_dev)
	if is_dev:
		_set_status("开发者账号已登录：全图鉴/海量道具（开新局生效）", true)


func _on_register() -> void:
	var u := _user.text.strip_edges()
	var p := _pass.text
	var res: Dictionary = AccountDB.register(u, p)
	_set_status(str(res.get("msg", "")), bool(res.get("ok", false)))
	if bool(res.get("ok", false)):
		# 注册成功后自动登录
		_on_login()

func _logout() -> void:
	_pass.text = ""
	_user.text = ""
	_show_auth(true)


func _new_game() -> void:
	if GameState.current_account == "":
		_set_status("请先登录账号", false)
		_show_auth()
		return
	GameState.new_game()
	# new_game 内部会对开发者 apply_developer_kit
	GameState.save_game()
	get_tree().change_scene_to_file(GameState.MAP_HOST)

func _continue() -> void:
	if GameState.current_account == "":
		_set_status("请先登录账号", false)
		_show_auth()
		return
	if GameState.load_game():
		get_tree().change_scene_to_file(GameState.MAP_HOST)
	else:
		_set_status("没有存档，已为你开始新游戏", true)
		_new_game()
