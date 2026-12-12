extends Control
## The HUD only receives a snapshot. No game objects are mutated here.

signal submitted(id: String, text: String)

const FACE := preload("res://assets/fonts/NotoSansTC-SemiBold.ttf")
const DISPLAY := preload("res://assets/fonts/BarlowCondensed-BoldItalic.ttf")
const NAVY := Color("0b202dec")
const SNOW := Color("f9f7ef")
const SEA := Color("6befe2")
const GOLD := Color("ffcc50")
const RED := Color("ff785a")
const FAINT := Color("aecad1")
const SHADOW := Color("00172366")

var state := {}
var axes: Array
var ramp: Vector2
var show_map := false
var help := false
var paused := false
var chat := LineEdit.new()
var _talk_to := ""
var _line := ""
var _remaining := 0.0
var _tone := SEA

func setup(district: Dictionary) -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	axes = district.axes
	ramp = Vector2(district.ramp.x, district.ramp.z)
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(chat)
	chat.visible = false
	chat.max_length = 240
	chat.add_theme_font_override("font", FACE)
	chat.add_theme_font_size_override("font_size", 20)
	chat.add_theme_color_override("font_color", SNOW)
	chat.add_theme_color_override("font_placeholder_color", FAINT)
	var style := StyleBoxFlat.new()
	style.bg_color = NAVY
	style.set_corner_radius_all(12)
	style.content_margin_left = 20
	style.border_color = SEA
	style.border_width_bottom = 3
	chat.add_theme_stylebox_override("normal", style)
	chat.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	chat.text_submitted.connect(_send)

func start_chat(person: Dictionary) -> void:
	visible = true
	_talk_to = person.id
	chat.placeholder_text = "跟%s說話…    Enter 送出    Esc 取消" % person.name
	chat.text = ""
	chat.visible = true
	chat.grab_focus()

func _send(message: String) -> void:
	end_chat()
	submitted.emit(_talk_to, message.strip_edges())

func end_chat() -> void:
	chat.release_focus()
	chat.visible = false

func notify(line: String, tone := SEA, duration := 3.3) -> void:
	_line = line
	_remaining = duration
	_tone = tone

func present(snapshot: Dictionary, dt: float) -> void:
	state = snapshot
	_remaining -= dt
	if chat.visible:
		chat.position = Vector2(size.x / 2.0 - 345, size.y - 98)
		chat.size = Vector2(690, 62)
	queue_redraw()

func _panel(x: float, y: float, w: float, h: float, tint := NAVY, radius := 12) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = tint
	style.set_corner_radius_all(radius)
	draw_style_box(style, Rect2(x, y, w, h))

func _text(at: Vector2, message: String, px := 18, ink := SNOW, face: Font = FACE, width := -1.0) -> void:
	draw_string(face, at, message, HORIZONTAL_ALIGNMENT_LEFT, width, px, ink)

func _center(at: Vector2, message: String, px := 18, ink := SNOW, face: Font = FACE) -> void:
	var extent := face.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	_text(at - Vector2(extent.x * .5, 0), message, px, ink, face)

func _diamond(at: Vector2, r: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		at+Vector2(0,-r), at+Vector2(r,0), at+Vector2(0,r), at-Vector2(r,0)
	]), color)

func _draw() -> void:
	if state.is_empty():
		return
	var w := size.x
	var h := size.y
	# Compass mark and district identifier.
	_panel(34, 32, 268, 73)
	var center := Vector2(74, 68)
	draw_circle(center, 23, SEA)
	draw_circle(center, 12, NAVY)
	draw_line(center + Vector2(-22, 17), center + Vector2(19,-16), NAVY, 6, true)
	_text(Vector2(111, 65), "OPENPOLIS", 32, SNOW, DISPLAY)
	_text(Vector2(112, 90), state.district, 16, SEA)
	_text(Vector2(173, 90), state.district_en, 18, FAINT, DISPLAY)
	_panel(w-242, 32, 208, 52)
	draw_circle(Vector2(w-215, 58), 5, SEA if state.ai == "連線 AI" else FAINT)
	_text(Vector2(w-201, 64), state.ai, 16, FAINT)
	_text(Vector2(w-128, 66), "$ %04d" % state.money, 25, GOLD, DISPLAY)
	if state.completed > 0:
		_panel(w-381,32,130,52)
		_center(Vector2(w-316,65),"委託  %d / %d" % [state.completed,state.total],17,SEA)
	if state.alert > 0:
		_panel(w-242, 92, 208, 46, Color("8e3233f0"))
		_center(Vector2(w-138, 121), "已通報  /  %02d s" % ceili(state.alert), 18)
	if state.companion != "":
		_panel(w-242, 146, 208, 42)
		_center(Vector2(w-138, 173), state.companion, 17, SEA)
	if state.job != "":
		_panel(34, 116, 350, 82)
		_diamond(Vector2(59, 142), 10, GOLD)
		_text(Vector2(78,149), state.job, 20, GOLD, FACE, 188)
		_text(Vector2(292,149), "%d m" % state.distance, 22, SNOW, DISPLAY)
		_text(Vector2(52,180), state.brief, 16, SNOW, FACE, 314)
	_markers()
	_map(Vector2(138, h-149), 104, false)
	_panel(34, h-48, 208, 27, NAVY, 8)
	_center(Vector2(138,h-28), "TAB  地圖     H  操作說明", 14, FAINT)
	if state.driving:
		_speed(Vector2(w-146, h-139))
	else:
		_panel(w-218, h-84, 184, 50)
		_center(Vector2(w-126,h-52), "SHIFT   奔跑", 19)
	if not chat.visible:
		_hints(w/2, h-78)
	if _remaining > 0:
		var length := clampf(FACE.get_string_size(_line, 0, -1, 19).x+60, 248, 624)
		var lines := ceili(FACE.get_string_size(_line, 0, -1, 19).x / (length-48))
		var bottom := h-127
		_panel((w-length)/2, bottom - lines*31-24, length, lines*31+24)
		draw_multiline_string(FACE, Vector2((w-length)/2+24, bottom - (lines-1)*31-19),
			_line, HORIZONTAL_ALIGNMENT_CENTER, length - 48, 19, -1, _tone)
	if show_map:
		draw_rect(Rect2(Vector2.ZERO,size), Color("061322aa"))
		_map(size / 2.0, 326, true)
		_center(Vector2(w/2,h/2+366), "青色箭頭  自己     彩色圓點  居民     黃色菱形  目的地     橘色  跳台", 18)
	if help or paused:
		_guide()

func _markers() -> void:
	for pin in state.markers:
		var p: Vector2 = pin.screen
		if pin.job:
			p = p.clamp(Vector2(45,214), size - Vector2(45,260))
			_diamond(p, 17, NAVY)
			_diamond(p, 12, GOLD)
			_diamond(p, 5, NAVY)
		elif p.x > 47 and p.x < size.x-47 and p.y > 116:
			_panel(p.x-38,p.y-27,76,32,NAVY,8)
			_center(p+Vector2(0,-5), pin.label, 16, pin.color)
			_diamond(p+Vector2(0,9),6,pin.color)

func _map(c: Vector2, r: float, full: bool) -> void:
	var corner := c - Vector2(r,r)
	_panel(corner.x, corner.y, r*2, r*2, NAVY, 15)
	var limit := float(axes.back())
	var scale_map := (r-15)/limit
	var road := 15*scale_map
	var edge := limit*scale_map
	for axis: float in axes:
		var v := axis*scale_map
		draw_line(c+Vector2(-edge,v), c+Vector2(edge,v), Color("527383"), road, true)
		draw_line(c+Vector2(v,-edge), c+Vector2(v,edge), Color("527383"), road, true)
	for person in state.dots:
		var p: Vector2 = c + person.position*scale_map
		draw_circle(p, 7 if full else 5, NAVY)
		draw_circle(p, 5 if full else 3.6, person.color)
		if full:
			_text(p+Vector2(10,6),person.label,16)
	var jump := c + ramp*scale_map
	draw_line(jump+Vector2(-4,3),jump+Vector2(0,-3),RED,3,true)
	draw_line(jump+Vector2(0,-3),jump+Vector2(4,3),RED,3,true)
	if not state.driving:
		_diamond(c + state.car_pos * scale_map, 7, RED)
	if state.job != "":
		_diamond(c + state.target * scale_map, 10 if full else 7, GOLD)
	var focus: Vector2 = c + state.pos * scale_map
	var points := PackedVector2Array()
	for point in [Vector2(0,-12),Vector2(8,8),Vector2(0,5),Vector2(-8,8)]:
		points.append(focus+point.rotated(-state.yaw))
	draw_circle(focus, 11, Color("102734bd"))
	draw_colored_polygon(points, SEA)
	draw_circle(c-Vector2(0,r-10), 12, NAVY)
	_center(c-Vector2(0,r-16),"N",16,SNOW,DISPLAY)

func _speed(c: Vector2) -> void:
	draw_circle(c, 109, NAVY, true, -1, true)
	var start := PI*.78
	var span := PI*1.44
	var pace := clampf(state.speed / state.limit, 0.0, 1.0)
	draw_arc(c, 95, start, start+span, 96, Color("335362"), 7, true)
	draw_arc(c, 95, start, start+span*maxf(.012,pace), 96, SEA if pace < .86 else RED, 7, true)
	for i in 31:
		var ray := Vector2.RIGHT.rotated(start+span*float(i)/30)
		draw_line(c+ray*85,c+ray*(77 if i%5==0 else 81), RED if i > 25 else FAINT, 2, true)
	_center(c+Vector2(0,-40), state.model.to_upper(), 20, SEA, DISPLAY)
	_center(c+Vector2(-3,28), "%03d" % roundi(state.speed), 80, SNOW, DISPLAY)
	_center(c+Vector2(0,55), "KM/H", 19, FAINT, DISPLAY)
	_center(c+Vector2(0,85), state.gear, 23, GOLD, DISPLAY)

func _hints(x: float, y: float) -> void:
	var span := 14.0
	for pair in state.hints:
		span += (100 if pair[0] == "Space" else 66) + FACE.get_string_size(pair[1], 0, -1, 17).x
	x -= span/2
	_panel(x, y, span, 53)
	x += 16
	for pair in state.hints:
		var key_w := 66 if pair[0] == "Space" else 32
		_panel(x,y+11,key_w,31, SEA if pair[0] == "Q" else SNOW,6)
		_center(Vector2(x+key_w/2.0,y+33),pair[0],18,NAVY)
		_text(Vector2(x+key_w+9,y+33),pair[1],17)
		x += key_w + 34 + FACE.get_string_size(pair[1], 0, -1, 17).x

func _guide() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("06142199"))
	var o := size/2 - Vector2(313,282)
	_panel(o.x,o.y,626,564,Color("09212bfa"),22)
	_text(o+Vector2(41,63),"OPENPOLIS    /    " + ("PAUSED" if paused else "CONTROLS"),40,SEA,DISPLAY)
	var controls := [
		["W A S D  /  方向鍵","移動、加速、煞車與倒車"],
		["Space  /  Shift","手煞車甩尾  /  徒步奔跑"],
		["滑鼠右鍵拖曳  /  C","環顧  /  向後看"],
		["E  /  R","停穩後上下車  /  回到起點"],
		["F  /  Q","與附近居民交談  /  接委託"],
		["G","邀請同行或讓乘客下車"],
		["Tab  /  F2","切換地圖  /  隱藏儀表"],
		["H  /  Esc","操作說明  /  暫停與繼續"],
	]
	for i in controls.size():
		var pos := o+Vector2(43, 123+i*46)
		_text(pos, controls[i][0], 19, GOLD)
		_text(pos+Vector2(227,0), controls[i][1], 19)
	draw_line(o+Vector2(42,478),o+Vector2(584,478),Color("335362"),1)
	_text(o+Vector2(42,514),"OpenPolis  0.1     /     MIT  +  CC0     /     Godot Engine",16,FAINT)
	_text(o+Vector2(42,539),"godotengine.org/license    ·    Barlow Condensed  +  Noto Sans TC  (OFL)",14,FAINT)

func set_paused(value: bool) -> void:
	paused = value
	get_tree().paused = value
	visible = true
	queue_redraw()

func _input(event: InputEvent) -> void:
	if paused and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		set_paused(false)
