extends Control
## The HUD only receives a snapshot. No game objects are mutated here.

signal change_language
signal change_graphics
signal submitted(id: String, text: String)
signal trade_requested(item_id: String, buying: bool)
signal music_requested

const Language := preload("res://game/core/language.gd")
const DISPLAY := preload("res://assets/fonts/BarlowCondensed-BoldItalic.ttf")
const NAVY := Color("0b202dec")
const SNOW := Color("f9f7ef")
const SEA := Color("6befe2")
const GOLD := Color("ffcc50")
const RED := Color("ff785a")
const FAINT := Color("aecad1")
const SHADOW := Color("00172366")
const SHOP := Color("ffc39a")
const TRADE_WIDTH := 616.0
const ROW_HEIGHT := 60.0

var language: Language
var _font: Font
var state := {}
var axes: Array
var ramp: Vector2
var show_map := false
var help := false
var paused := false
var trading := false
var _selection := 0
var chat := LineEdit.new()
var _talk_to := ""
var _line := ""
var _remaining := 0.0
var _tone := SEA

func setup(district: Dictionary, locale: Language) -> void:
	language = locale
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	axes = district.axes
	ramp = Vector2(district.ramp.x, district.ramp.z)
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(chat)
	chat.visible = false
	chat.max_length = 240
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

func set_language(face: Font) -> void:
	_font = face
	chat.add_theme_font_override("font", _font)
	_remaining = 0
	_line = ""
	queue_redraw()

func start_chat(person: Dictionary) -> void:
	visible = true
	_talk_to = person.id
	chat.placeholder_text = language.line("chat.placeholder") % language.localize(person.name)
	chat.text = ""
	chat.visible = true
	chat.grab_focus()

func _send(message: String) -> void:
	end_chat()
	submitted.emit(_talk_to, message.strip_edges())

func speaker() -> String:
	return _talk_to if chat.visible else ""

func end_chat() -> void:
	chat.release_focus()
	chat.visible = false

func set_trading(value: bool) -> void:
	trading = value
	if value:
		visible = true
		_selection = 0
	queue_redraw()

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

func _text(at: Vector2, message: String, px := 18, ink := SNOW, face: Font = null, width := -1.0) -> void:
	if not face:
		face = _font
	draw_string(face, at, message, HORIZONTAL_ALIGNMENT_LEFT, width, px, ink)

func _center(at: Vector2, message: String, px := 18, ink := SNOW, face: Font = null) -> void:
	if not face:
		face = _font
	var extent := face.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	_text(at - Vector2(extent.x * .5, 0), message, px, ink, face)

func _diamond(at: Vector2, r: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		at+Vector2(0,-r), at+Vector2(r,0), at+Vector2(0,r), at-Vector2(r,0)
	]), color)

func _draw() -> void:
	if state.is_empty() or chat.visible:
		return
	if trading and not state.shop.is_empty():
		_trade_panel(state.shop)
		_language_button()
		return
	var w := size.x
	var h := size.y
	# Compass mark and district identifier.
	_panel(34, 32, 225, 73)
	var center := Vector2(74, 68)
	draw_circle(center, 23, SEA)
	draw_circle(center, 12, NAVY)
	draw_line(center + Vector2(-22, 17), center + Vector2(19,-16), NAVY, 6, true)
	_text(Vector2(111, 65), "OPENPOLIS", 32, SNOW, DISPLAY)
	_text(Vector2(112, 90), state.district, 16, SEA)
	_language_button()
	_panel(w-255, 32, 221, 52)
	draw_circle(Vector2(w-231, 58), 5, SEA if state.online else FAINT)
	_text(Vector2(w-218, 64), state.ai, 16, FAINT)
	_text(Vector2(w-128, 66), "$ %04d" % state.money, 25, GOLD, DISPLAY)
	if state.completed > 0:
		_panel(w-551,32,134,52)
		_center(Vector2(w-484,65),language.line("hud.jobs") % [state.completed,state.total],17,SEA)
	if state.alert > 0:
		_panel(w-255, 92, 221, 46, Color("8e3233f0"))
		_center(Vector2(w-144, 121), language.line("hud.alert") % ceili(state.alert), 18)
	if state.companion != "":
		_panel(w-255, 146, 221, 42)
		_center(Vector2(w-144, 173), state.companion, 17, SEA)
	if state.job != "":
		var brief_size := _font.get_multiline_string_size(state.brief, HORIZONTAL_ALIGNMENT_LEFT, 372, 16)
		_panel(34, 116, 408, 58 + brief_size.y)
		_diamond(Vector2(59, 142), 10, GOLD)
		_text(Vector2(78,149), state.job, 20, GOLD, _font, 262)
		_text(Vector2(359,149), "%d m" % state.distance, 22, SNOW, DISPLAY)
		draw_multiline_string(_font, Vector2(52,180), state.brief, HORIZONTAL_ALIGNMENT_LEFT, 372, 16, -1, SNOW)
	_markers()
	if not state.get("shop", {}).is_empty():
		_shop_notice(state.shop)
	_map(Vector2(138, h-149), 104, false)
	_panel(34, h-48, 208, 27, NAVY, 8)
	_center(Vector2(138,h-28), language.line("hud.shortcuts"), 14, FAINT)
	if state.driving:
		_speed(Vector2(w-146, h-139))
	else:
		_panel(w-218, h-84, 184, 50)
		_center(Vector2(w-126,h-52), language.line("hud.sprint"), 19)
	_hints(w/2, h-78)
	if _remaining > 0:
		var length := clampf(_font.get_string_size(_line, 0, -1, 19).x + 60, 248, 660)
		var area := _font.get_multiline_string_size(_line, HORIZONTAL_ALIGNMENT_CENTER, length - 48, 19)
		var top := h - 151 - area.y
		_panel((w-length)/2, top, length, area.y + 24)
		draw_multiline_string(_font, Vector2((w-length)/2+24, top+12+_font.get_ascent(19)),
			_line, HORIZONTAL_ALIGNMENT_CENTER, length - 48, 19, -1, _tone)
	if show_map:
		draw_rect(Rect2(Vector2.ZERO,size), Color("061322aa"))
		_map(size / 2.0, 326, true)
		_legend(Vector2(w/2,h/2+365))
	if help or paused:
		_guide()

func _language_rect() -> Rect2:
	return Rect2(size.x - 407, 32, 142, 52)

func _language_button() -> void:
	var x := _language_rect().position.x
	_panel(x,32,142,52)
	_panel(x+13,44,28,28,SEA,6)
	_center(Vector2(x+27,64),"L",17,NAVY)
	_center(Vector2(x+90,64),Language.NAMES[language.code],16)

func _shop_color(id: String, open: bool) -> Color:
	if not open:
		return RED
	match id:
		"garage": return SEA
		"bar": return Color("ed9cff")
		_: return SHOP

func _shop_icon(at: Vector2, r: float, ink: Color, id := "") -> void:
	var base := at - Vector2.ONE * r
	_panel(base.x - 2, base.y - 2, 2*r + 4, 2*r + 4, NAVY, 4)
	if id == "garage":
		draw_circle(at, r, ink, false, .29*r, true)
		draw_circle(at, .29*r, ink, true, -1, true)
		for i in 3:
			draw_line(at, at + Vector2.DOWN.rotated(TAU*i/3.)*r, ink, .18*r, true)
		return
	if id == "bar":
		draw_colored_polygon(PackedVector2Array([at+Vector2(-1,-.85)*r, at+Vector2(1,-.85)*r, at+Vector2(0,.22)*r]), ink)
		draw_line(at, at+Vector2.DOWN*.85*r, ink, .23*r, true)
		draw_line(at+Vector2(-.58,.85)*r, at+Vector2(.58,.85)*r, ink, .23*r, true)
		return
	draw_rect(Rect2(base + Vector2(.2,.8)*r, Vector2(1.6,1.1)*r), ink)
	draw_rect(Rect2(base + Vector2(.55,1)*r, Vector2(.9,.9)*r), NAVY)
	for i in 3:
		draw_rect(Rect2(base + Vector2(i*.7,.1)*r, Vector2(.6,.6)*r), ink)

func _shop_title(at: Vector2, shop: Dictionary) -> void:
	var ink := SEA if shop.stage == 0 else (RED if shop.stage >= 4 else GOLD)
	_shop_icon(at + Vector2(15,21), 14, _shop_color(shop.id, shop.open), shop.id)
	_text(at + Vector2(44,17), shop.name, 21)
	var caption := language.line("shop.stage%d" % shop.stage)
	if shop.stage > 0:
		caption += "   %d / 5" % shop.stage
	_text(at + Vector2(44,41), caption, 15, ink)

func _shop_notice(shop: Dictionary) -> void:
	var hint := ""
	if shop.open:
		if state.driving and shop.id == "garage":
			hint = language.line("shop.stop" if shop.inside else "shop.bay")
		elif state.driving:
			hint = language.line("shop.park")
		elif not shop.inside:
			hint = language.line("shop.enter")
		elif shop.id == "bar":
			hint = language.line("shop.track%d" % shop.track)
	var height := 72 if hint.is_empty() else 101
	var top := size.y - 266 - height
	_panel(34, top, 291, height)
	_shop_title(Vector2(52,top+15), shop)
	if not hint.is_empty():
		_text(Vector2(52,top+84), hint, 16, FAINT)

func _trade_origin() -> Vector2:
	# Leave the counter and the player's view of the room visible on the left.
	var height: float = 265 + state.shop.items.size() * ROW_HEIGHT
	return Vector2(size.x - TRADE_WIDTH - 34, (size.y - height) * .5)

func _trade_row(i: int) -> Rect2:
	return Rect2(_trade_origin() + Vector2(16,140+i*ROW_HEIGHT), Vector2(TRADE_WIDTH-32, ROW_HEIGHT-4))

func _price_rect(row: Rect2, buying: bool) -> Rect2:
	return Rect2(row.position + Vector2(358 if buying else 468, 6), Vector2(102,44))

func _close_rect() -> Rect2:
	return Rect2(_trade_row(state.shop.items.size()).position + Vector2(448,58), Vector2(132,44))

func _music_rect() -> Rect2:
	return Rect2(_close_rect().position - Vector2(184,0), Vector2(168,44))

func _trade_panel(shop: Dictionary) -> void:
	var o := _trade_origin()
	var end := _close_rect()
	var mouse := get_local_mouse_position()
	var garage: bool = shop.id == "garage"
	draw_rect(Rect2(Vector2.ZERO, size), Color("06132255"))
	_panel(o.x,o.y,TRADE_WIDTH, end.end.y-o.y+23, Color("09212bf8"), 20)
	_shop_title(o+Vector2(30,25),shop)
	_panel(o.x+452,o.y+23,134,50, Color("183646"))
	_center(o+Vector2(519,58), "$ %04d" % state.money, 30, GOLD, DISPLAY)
	draw_line(o+Vector2(30,91), o+Vector2(586,91), Color("335362"))
	_text(o+Vector2(32,123), language.line("shop.parts" if garage else "shop.goods"), 16, FAINT)
	_center(o+Vector2(255,123), language.line("shop.stock"), 16, FAINT)
	_center(o+Vector2(330,123), language.line("shop.fitted" if garage else "shop.bag"), 16, FAINT)
	for buying in [true,false]:
		var key := "A" if buying else "D"
		var x := _price_rect(_trade_row(0),buying).get_center().x
		_panel(x-40,o.y+104,25,25, SEA if buying else GOLD,5)
		_center(Vector2(x-28,o.y+123), key,16,NAVY)
		var label := "shop.buy" if buying else "shop.sell"
		if garage:
			label = "shop.install" if buying else "shop.remove"
		_center(Vector2(x+15,o.y+123),language.line(label),16)
	for i in shop.items.size():
		var item: Dictionary = shop.items[i]
		var row := _trade_row(i)
		var y := row.get_center().y + 7
		var active: bool = i == _selection
		if active:
			_panel(row.position.x,row.position.y,row.size.x,row.size.y,Color("1a4250"),9)
			_panel(row.position.x,row.position.y+8,4,row.size.y-16, SEA,2)
		_text(Vector2(o.x+32,y),item.name,19, SEA if active else SNOW, _font, 184)
		_center(Vector2(o.x+255,y),"%d" % item.stock,19, SNOW if item.stock else FAINT)
		if garage:
			var fitted := Vector2(o.x+330,y-7)
			draw_circle(fitted, 8., SEA if item.owned else FAINT, false, 2., true)
			if item.owned:
				draw_circle(fitted, 4.5, SEA, true, -1, true)
		else:
			_center(Vector2(o.x+330,y),"%d" % item.owned,19, SEA if item.owned else FAINT)
		for buying in [true,false]:
			var button := _price_rect(row,buying)
			var price: int = item.buy if buying else item.sell
			var ready: bool = (item.stock > 0 and state.money >= price) if buying else item.owned > 0
			var ink := SEA if buying else GOLD
			var fill := Color(ink, .24) if ready else Color("233a45")
			if ready and (active or button.has_point(mouse)):
				fill = ink
				ink = NAVY
			_panel(button.position.x,button.position.y,button.size.x,button.size.y,fill, 8)
			_center(button.get_center()+Vector2(0,8),"$ %d" % price,23,ink if ready else FAINT,DISPLAY)
	var selected: String = shop.items[_selection].id
	var note: String = shop.feedback if shop.feedback_item == selected else ""
	if garage:
		if not note.is_empty():
			_text(o+Vector2(265,66), note, 16, GOLD)
		note = language.line("shop." + selected)
	elif note.is_empty() and selected == "vinyl":
		note = language.line("shop.vinyl")
	elif note.is_empty():
		var starter: bool = state.money == 0 and shop.items.any(func(item: Dictionary): return item.owned > 0)
		note = language.line("shop.start" if starter else "shop.tip")
	_text(Vector2(o.x+32,end.position.y-26), note, 17, FAINT if shop.feedback.is_empty() else SNOW)
	_text(Vector2(o.x+32,end.position.y+28), "W / S", 17, SEA)
	_text(Vector2(o.x+95,end.position.y+28), language.line("shop.select"),17)
	if shop.id == "bar":
		var music := _music_rect()
		var pink := _shop_color(shop.id, true)
		_text(o+Vector2(250,66), language.line("shop.track%d" % shop.track), 16, pink)
		_panel(music.position.x, music.position.y, music.size.x, music.size.y, Color(pink, .3 if music.has_point(mouse) else .15),8)
		_center(music.get_center()+Vector2(0,6), "J   " + language.line("shop.jukebox%d" % shop.track),16,pink)
	_panel(end.position.x, end.position.y, end.size.x, end.size.y, Color("305665") if end.has_point(mouse) else Color("193846"),8)
	_center(end.get_center()+Vector2(0,6), "Esc   " + language.line("shop.close"),16)

func _trade_input(event: InputEvent, clicked: bool) -> void:
	if state.shop.is_empty() or not state.shop.open or state.shop.items.is_empty():
		return
	var items: Array = state.shop.items
	if state.shop.id == "bar" and (event.is_action_pressed("jukebox") or (clicked and _music_rect().has_point(event.position))):
		music_requested.emit()
		return
	if clicked:
		if _close_rect().has_point(event.position):
			set_trading(false)
			return
		for i in items.size():
			var row := _trade_row(i)
			if row.has_point(event.position):
				_selection = i
				for buying in [true,false]:
					if _price_rect(row,buying).has_point(event.position):
						trade_requested.emit(items[i].id, buying)
				return
	elif event.is_action_pressed("forward") or event.is_action_pressed("back"):
		var step := -1 if event.is_action_pressed("forward") else 1
		_selection = wrapi(_selection+step, 0, items.size())
	elif event.is_action_pressed("left") or event.is_action_pressed("right"):
		trade_requested.emit(items[_selection].id, event.is_action_pressed("left"))

func _legend(c: Vector2) -> void:
	var keys := ["map.player", "map.locals", "map.goal", "map.ramp", "map.car", "shop.map"]
	_panel(c.x-381, c.y-28, 762, 48)
	var origin := c - Vector2(354,5)
	for i in keys.size():
		var point := origin + Vector2([0, 107, 224, 385, 534, 641][i], 0)
		match i:
			0:
				draw_colored_polygon(PackedVector2Array([point+Vector2(0,-9),point+Vector2(7,7),point+Vector2(0,4),point+Vector2(-7,7)]), SEA)
			1:
				draw_circle(point, 6, Color("e476ab"))
			2:
				_diamond(point, 9, GOLD)
			3:
				draw_polyline(PackedVector2Array([point+Vector2(-6,4),point+Vector2(0,-4),point+Vector2(6,4)]),RED,3,true)
			4:
				_diamond(point, 8, RED)
			5:
				_shop_icon(point, 9, SHOP)
		_text(point+Vector2(16,6),language.line(keys[i]),17)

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
	var labels := []
	for person in state.dots:
		var p: Vector2 = c + person.position*scale_map
		draw_circle(p, 7 if full else 5, NAVY)
		draw_circle(p, 5 if full else 3.6, person.color)
		if full:
			labels.append([p, person.label, SNOW])
	for shop in state.get("shops", []):
		var p: Vector2 = c + shop.position * scale_map
		var ink := _shop_color(shop.id, shop.stage < 5)
		_shop_icon(p, 10 if full else 5, ink, shop.id)
		if full:
			labels.push_front([p, shop.label, ink])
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
	if full:
		var occupied := [_pin_bounds(focus), _pin_bounds(jump)]
		if not state.driving:
			occupied.append(_pin_bounds(c + state.car_pos * scale_map))
		if state.job != "":
			occupied.append(_pin_bounds(c + state.target * scale_map))
		for pin in labels:
			occupied.append(_pin_bounds(pin[0]))
		for pin in labels:
			_map_label(pin[0], pin[1], pin[2], Rect2(corner, Vector2.ONE*r*2.).grow(-5.), occupied)
	draw_circle(c-Vector2(0,r-10), 12, NAVY)
	_center(c-Vector2(0,r-16),"N",16,SNOW,DISPLAY)

func _pin_bounds(point: Vector2) -> Rect2:
	return Rect2(point - Vector2(12,12), Vector2(24,24))

# On the same corner the resident, storefront and car can all share a map tile.
func _map_label(point: Vector2, caption: String, ink: Color, bounds: Rect2, occupied: Array) -> void:
	var c := bounds.get_center()
	var width := _font.get_string_size(caption, 0, -1, 16).x + 12
	var side := 1 if point.x >= c.x else -1
	var step := 25 if point.y >= c.y else -25
	for dy: float in [0, step, -step, 2*step, -2*step, 3*step, -3*step]:
		for direction in [side, -side]:
			var x := point.x + 13 if direction > 0 else point.x - 13 - width
			var rect := Rect2(x, point.y + dy - 12, width, 24)
			if not bounds.encloses(rect) or occupied.any(func(other: Rect2): return rect.intersects(other)):
				continue
			occupied.append(rect)
			if dy != 0:
				draw_line(point, rect.get_center(), Color(ink,.5), 1, true)
			_panel(x, rect.position.y, width, 24, NAVY, 5)
			_text(rect.position + Vector2(6,18), caption, 16, ink)
			return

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
	if state.gear.length() > 1 and language.code != "en":
		_center(c+Vector2(0,83), state.gear, 17, GOLD)
	else:
		_center(c+Vector2(0,85), state.gear, 23, GOLD, DISPLAY)

func _hints(x: float, y: float) -> void:
	var span := 14.0
	for pair in state.hints:
		span += (100 if pair[0] == "Space" else 66) + _font.get_string_size(pair[1], 0, -1, 17).x
	x -= span/2
	_panel(x, y, span, 53)
	x += 16
	for pair in state.hints:
		var key_w := 66 if pair[0] == "Space" else 32
		_panel(x,y+11,key_w,31, SEA if pair[0] == "Q" else SNOW,6)
		_center(Vector2(x+key_w/2.0,y+33),pair[0],18,NAVY)
		_text(Vector2(x+key_w+9,y+33),pair[1],17)
		x += key_w + 34 + _font.get_string_size(pair[1], 0, -1, 17).x

func _guide() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("06142199"))
	var o := size/2 - Vector2(365,323)
	_panel(o.x,o.y,730,646,Color("09212bfa"),22)
	_text(o+Vector2(41,63),"OPENPOLIS    /",40,SEA,DISPLAY)
	var title := language.line("guide.paused" if paused else "guide.controls")
	_text(o+Vector2(267,63),title,32,SEA)
	var controls := [
		[language.line("guide.arrows"),"guide.move"],
		["Space  /  Shift","guide.drift"],
		[language.line("guide.mouse"),"guide.view"],
		["E  /  R","guide.car"],
		["B","guide.horn"],
		["F  /  Q","guide.chat"],
		["F  /  J","shop.guide"],
		["G","guide.ride"],
		["Tab  /  F2","guide.map"],
		["H  /  Esc","guide.menu"],
		["L","guide.language"]
	]
	if state.can_switch:
		controls.append(["F3", "guide.graphics"])
	for i in controls.size():
		var pos := o+Vector2(43, 105+i*38)
		_text(pos, controls[i][0], 19, GOLD)
		_text(pos+Vector2(247,0), language.line(controls[i][1]), 19)
	_center(o+Vector2(611,485),Language.NAMES[language.code],18,SEA)
	if state.can_switch:
		_center(o+Vector2(611,523),state.graphics,18,SEA)
	draw_line(o+Vector2(42,559),o+Vector2(688,559),Color("335362"),1)
	_text(o+Vector2(42,594),"OpenPolis  0.1     /     © 2026 LiberaNt LLC     /     Godot Engine",16,FAINT)
	_text(o+Vector2(42,619),"godotengine.org/license    ·    Barlow Condensed  +  Noto Sans TC / JP  (OFL)",14,FAINT)

func set_paused(value: bool) -> void:
	paused = value
	get_tree().paused = value
	visible = true
	queue_redraw()

func _input(event: InputEvent) -> void:
	if chat.visible:
		return
	var clicked: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if event.is_action_pressed("language") or (visible and clicked and _language_rect().has_point(event.position)):
		get_viewport().set_input_as_handled()
		change_language.emit()
	elif trading:
		# The simulation handles F / Esc, including a shop closing due to damage.
		if not event.is_action_pressed("pause") and not event.is_action_pressed("talk"):
			_trade_input(event, clicked)
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("graphics"):
		get_viewport().set_input_as_handled()
		change_graphics.emit()
	elif paused and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		set_paused(false)
