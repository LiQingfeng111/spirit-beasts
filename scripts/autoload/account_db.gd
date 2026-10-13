## 本地账号注册表（明文记录账号密码，仅自玩测试用）
## 账号/存档只写在 user://，不会打进 APK。每人设备各自独立，互不共享进度。
extends Node

const REGISTRY_PATH := "user://accounts_registry.json"
const SESSION_PATH := "user://last_session.json"
const DEV_USER := "2522098944"
const DEV_PASS := "2522098944L"

## account_id -> {password, is_dev, created}
var accounts: Dictionary = {}

func _ready() -> void:
	_load_registry()
	_ensure_dev_account()

func _load_registry() -> void:
	accounts.clear()
	if not FileAccess.file_exists(REGISTRY_PATH):
		return
	var f := FileAccess.open(REGISTRY_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var raw = parsed.get("accounts", parsed)
	if typeof(raw) == TYPE_DICTIONARY:
		accounts = raw

func _save_registry() -> void:
	var data := {"accounts": accounts}
	var f := FileAccess.open(REGISTRY_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "\t"))

func _ensure_dev_account() -> void:
	## 开发者号在任何环境都可用（含正式 APK），方便你自己测试/游玩
	if not accounts.has(DEV_USER):
		accounts[DEV_USER] = {
			"password": DEV_PASS,
			"is_dev": true,
			"created": Time.get_datetime_string_from_system(),
			"note": "开发者测试账号",
		}
		_save_registry()
	else:
		var a: Dictionary = accounts[DEV_USER]
		a["password"] = DEV_PASS
		a["is_dev"] = true
		accounts[DEV_USER] = a
		_save_registry()

func account_exists(user: String) -> bool:
	return accounts.has(user.strip_edges())

func register(user: String, password: String) -> Dictionary:
	var u := user.strip_edges()
	var p := password
	if u == "":
		return {"ok": false, "msg": "账号不能为空"}
	if p == "":
		return {"ok": false, "msg": "密码不能为空"}
	if u.length() < 3:
		return {"ok": false, "msg": "账号至少 3 个字符"}
	if p.length() < 4:
		return {"ok": false, "msg": "密码至少 4 个字符"}
	if u.find(" ") >= 0:
		return {"ok": false, "msg": "账号不能包含空格"}
	if u == DEV_USER:
		return {"ok": false, "msg": "该账号为系统保留，请直接登录"}
	if accounts.has(u):
		return {"ok": false, "msg": "账号已存在，请换一个"}
	accounts[u] = {
		"password": p,
		"is_dev": false,
		"created": Time.get_datetime_string_from_system(),
	}
	_save_registry()
	return {"ok": true, "msg": "注册成功，请登录"}

func login(user: String, password: String) -> Dictionary:
	var u := user.strip_edges()
	var p := password
	if u == "" or p == "":
		return {"ok": false, "msg": "请输入账号和密码"}
	_ensure_dev_account()
	if not accounts.has(u):
		return {"ok": false, "msg": "账号不存在，请先注册"}
	var a: Dictionary = accounts[u]
	if str(a.get("password", "")) != p:
		return {"ok": false, "msg": "密码错误"}
	return {
		"ok": true,
		"msg": "登录成功",
		"user": u,
		"is_dev": is_dev_account(u),
	}

## 记住本次登录（只存在本机 user://，不会进 APK）
func remember_login(user: String, password: String) -> void:
	var u := user.strip_edges()
	if u == "" or password == "":
		return
	var data := {
		"user": u,
		"password": password,
		"saved_at": Time.get_datetime_string_from_system(),
	}
	var f := FileAccess.open(SESSION_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "\t"))

func clear_remembered_login() -> void:
	var d := DirAccess.open("user://")
	if d and d.file_exists("last_session.json"):
		d.remove("last_session.json")

func get_remembered_login() -> Dictionary:
	if not FileAccess.file_exists(SESSION_PATH):
		return {}
	var f := FileAccess.open(SESSION_PATH, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var u := str(parsed.get("user", "")).strip_edges()
	var p := str(parsed.get("password", ""))
	if u == "" or p == "":
		return {}
	var res := login(u, p)
	if not bool(res.get("ok", false)):
		clear_remembered_login()
		return {}
	return {"user": u, "password": p, "is_dev": bool(res.get("is_dev", false))}

func list_accounts() -> PackedStringArray:
	var keys: PackedStringArray = []
	for k in accounts.keys():
		keys.append(str(k))
	keys.sort()
	return keys

func is_dev_account(user: String) -> bool:
	var u := user.strip_edges()
	if u == DEV_USER:
		return true
	if accounts.has(u):
		return bool(accounts[u].get("is_dev", false))
	return false
