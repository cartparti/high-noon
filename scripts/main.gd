extends Node2D
## HIGH NOON: ANATOMY OF A DUEL
## Wait for the bell, draw, and shoot before the outlaw does. Hits trigger a
## slow-motion anatomical cutaway of the wound.

enum S { TITLE, INTRO, WAIT, DRAW, HITCAM, RESULT, GAMEOVER, VICTORY }

const VERSION := "0.2"
const CENTER := Vector2(240, 135)
const MED_FEET := Vector2(240, 312)
const MED_S := 2.6
const TY := 82.0  # top of tissue in the cutaway
const INTRO_SHOTS := [0.0, 3.2, 5.4, 7.6]
const PHASE_A := 1.1

const PLAYER := {
	"skin": Color("e0a47c"), "hat": Color("5a3a26"), "band": Color("c98d3a"), "shirt": Color("7a8a6a"),
	"vest": Color("4a3426"), "pants": Color("4a5868"), "boots": Color("3a2418"), "bandana": Color("3a5a7a"),
	"hair": Color("4a2a1a"),
}

var OUTLAWS := [
	{"name": "DUSTY PETE", "bounty": 50, "t_ai": 0.80, "sway": 2.0, "fakes": 0, "o": {
		"skin": Color("e0a47c"), "hat": Color("8a6a4a"), "band": Color("3b2a20"), "shirt": Color("b9a27a"),
		"vest": Color("5a4a3a"), "pants": Color("6a5a48"), "boots": Color("4a3020"), "bandana": Color("a8323a"),
		"hair": Color("6a4a2a"), "mustache": true}},
	{"name": "WIDOW MARLOW", "bounty": 100, "t_ai": 0.68, "sway": 3.0, "fakes": 1, "o": {
		"skin": Color("f0c09c"), "hat": Color("2a262e"), "band": Color("8a1a2a"), "shirt": Color("4a4050"),
		"vest": Color("2a262e"), "pants": Color("2e2a32"), "boots": Color("1a1418"), "bandana": Color("7a2a3a"),
		"hair": Color("2a1a14"), "long_hair": true, "duster": Color("3a3440")}},
	{"name": "TWO-BIT TOBIAS", "bounty": 200, "t_ai": 0.58, "sway": 3.5, "fakes": 1, "o": {
		"skin": Color("c98a62"), "hat": Color("b0884e"), "band": Color("5a3a20"), "shirt": Color("6a8a9a"),
		"vest": Color("7a5a3a"), "pants": Color("4a5868"), "boots": Color("5a3a24"), "bandana": Color("d9b443"),
		"hair": Color("3a2a1a"), "beard": true, "scar": true}},
	{"name": "SILAS CRANE", "bounty": 400, "t_ai": 0.50, "sway": 4.0, "fakes": 2, "o": {
		"skin": Color("e8b896"), "hat": Color("4a4a52"), "band": Color("c0c0c8"), "shirt": Color("d8d0c0"),
		"vest": Color("3a3a44"), "pants": Color("3a3a40"), "boots": Color("222024"), "bandana": Color("2a3a5a"),
		"hair": Color("9a9aa0"), "mustache": true, "duster": Color("6a6058")}},
	{"name": "THE UNDERTAKER", "bounty": 1000, "t_ai": 0.43, "sway": 5.0, "fakes": 2, "o": {
		"skin": Color("d8b8a0"), "hat": Color("1a181e"), "band": Color("6a1a1a"), "shirt": Color("2a2630"),
		"vest": Color("1a181e"), "pants": Color("1a181e"), "boots": Color("0e0c10"), "bandana": Color("e8e0d0"),
		"hair": Color("1a181e"), "mustache": true, "scar": true, "duster": Color("24202a")}},
]

var state := S.TITLE
var st := 0.0
var gt := 0.0
var rng := RandomNumberGenerator.new()
var sfx: Sfx

var level := 0
var lives := 3
var bounty := 0
var best_ms := 0

# round state
var wait_delay := 0.0
var fakes: Array = []
var fx: Array = []
var next_beat := 0.0
var draw_t := 0.0
var last_shot_t := -1.0
var opp_draw_p := 0.0
var wounds: Array = []
var hat_off := false
var hat_fly := {}
var hit := {}
var result := {}
var med_particles: Array = []
var particles: Array = []
var flash := 0.0
var flash_col := Color.WHITE
var shake := 0.0
var aim := CENTER
var opp_muzzle := -10.0
var player_muzzle := -10.0
var layer_reveal := {}
var cut_started := false
var typing := false
var last_blip := 0.0
var hit_screen := CENTER
var result_pose := {}


func _ready() -> void:
	rng.randomize()
	sfx = Sfx.new()
	add_child(sfx)
	Art.ground_tex()
	Art.tissue_tex()


func opp() -> Dictionary:
	return OUTLAWS[mini(level, OUTLAWS.size() - 1)]


# ------------------------------------------------------------------ flow

func set_state(s: S) -> void:
	state = s
	st = 0.0


func start_game() -> void:
	level = 0
	lives = 3
	bounty = 0
	best_ms = 0
	start_round()


func start_round() -> void:
	wounds.clear()
	fx.clear()
	med_particles.clear()
	particles.clear()
	layer_reveal.clear()
	hat_off = false
	hat_fly = {}
	hit = {}
	opp_draw_p = 0.0
	draw_t = 0.0
	last_shot_t = -1.0
	cut_started = false
	wait_delay = rng.randf_range(1.8, 4.2)
	fakes.clear()
	var n: int = opp()["fakes"]
	if n > 0:
		wait_delay += 1.2
	for i in n:
		fakes.append({"t": rng.randf_range(0.8, wait_delay - 0.6), "kind": "crow" if rng.randf() < 0.6 else "tumble", "done": false})
	set_state(S.INTRO)


func begin_wait() -> void:
	set_state(S.WAIT)
	next_beat = 0.3


func press() -> void:
	match state:
		S.TITLE:
			sfx.start_wind()
			start_game()
		S.INTRO:
			for b in INTRO_SHOTS:
				if b > st + 0.01:
					st = b
					break
			if st >= INTRO_SHOTS[-1]:
				begin_wait()
		S.WAIT:
			if st > 0.35:
				foul()
		S.DRAW:
			fire()
		S.HITCAM:
			if st > 1.8:
				to_result()
		S.RESULT:
			if st > 0.7:
				after_result()
		S.GAMEOVER, S.VICTORY:
			if st > 1.2:
				set_state(S.TITLE)


func foul() -> void:
	sfx.play("gun", -2.0, 1.1)
	sfx.play("caw", -6.0, 0.8)
	shake = 3.0
	lives -= 1
	result = {"win": false, "title": "FOUL!", "lines": ["YOU DREW BEFORE THE BELL.", "THE TOWN RUNS YOU OUT OF MAIN ST.", "LIVES LEFT: %d" % lives]}
	result_pose = {"draw_p": 0.0, "squint": 0.0}
	set_state(S.RESULT)


func fire() -> void:
	if draw_t - last_shot_t < 0.2 and last_shot_t >= 0.0:
		return
	last_shot_t = draw_t
	sfx.play("gun")
	player_muzzle = gt
	shake = 4.0
	var p := aim_point()
	var lp := (p - MED_FEET) / MED_S
	var z := Art.hit_zone(lp, opp_draw_p, hat_off)
	if z.is_empty():
		sfx.play("ricochet", -4.0, rng.randf_range(0.9, 1.2))
		for i in 10:
			med_particles.append({"p": p, "v": Vector2(rng.randf_range(-40, 40), rng.randf_range(-60, -10)), "c": Color("e6caa0"), "age": 0.0, "life": 0.6, "g": 90.0, "r": 2.0})
		return
	var ms := int(draw_t * 1000.0)
	hit = {"who": "opp", "id": z["id"], "name": z["name"], "local": lp, "ms": ms}
	hit_screen = p
	if best_ms == 0 or ms < best_ms:
		best_ms = ms
	if z["id"] == "hat":
		hat_off = true
		hat_fly = {"p": Vector2(0, -87), "v": Vector2(rng.randf_range(-8, 8), -55), "rot": 0.0, "vr": rng.randf_range(-6, 6)}
	else:
		wounds.append({"p": lp, "t0": gt})
		for i in 26:
			var a := rng.randf_range(0, TAU)
			med_particles.append({"p": p, "v": Vector2(cos(a), sin(a) - 0.4) * rng.randf_range(20, 80), "c": Art.BLOOD if i % 3 else Art.BLOOD_D, "age": 0.0, "life": 3.0, "g": 70.0, "r": 1.5})
	set_state(S.HITCAM)


func opponent_fires() -> void:
	opp_muzzle = gt
	sfx.play("gun", 0.0, 0.92)
	flash = 0.7
	flash_col = Color("e0484a")
	shake = 8.0
	var spots := ["LEFT SHOULDER", "RIGHT ARM", "LEFT LEG", "RIGHT SHOULDER"]
	hit = {"who": "you", "id": "you", "name": spots[rng.randi_range(0, spots.size() - 1)], "ms": int(float(opp()["t_ai"]) * 1000.0)}
	set_state(S.HITCAM)


func to_result() -> void:
	var o := opp()
	var b: int = o["bounty"]
	if hit.get("who", "") == "opp":
		var id: String = hit["id"]
		var gain := b
		var title := "OUTLAW DOWN"
		var line1 := "HIT: %s" % hit["name"]
		result_pose = {"slump": 1.0, "wounds": true}
		if id == "hand":
			gain = b * 2
			title = "DISARMED!"
			line1 = "CLEAN SHOT TO THE GUN HAND. X2 BOUNTY"
			result_pose = {"hands_up": 1.0, "wounds": true}
		elif id == "hat":
			gain = int(b * 1.5)
			title = "HAT TRICK!"
			line1 = "HAT SHOT CLEAN OFF. HE YIELDS."
			result_pose = {"hands_up": 1.0, "hat_off": true}
		bounty += gain
		result = {"win": true, "title": title, "lines": [line1, "YOUR DRAW: %d MS" % hit["ms"], "BOUNTY +$%d" % gain]}
	else:
		lives -= 1
		result = {"win": false, "title": "YOU'RE HIT", "lines": ["%s DREW IN %d MS." % [o["name"], hit["ms"]], "WOUND: %s" % hit["name"], "LIVES LEFT: %d" % lives]}
		result_pose = {"draw_p": 1.0}
	set_state(S.RESULT)


func after_result() -> void:
	if result.get("win", false):
		level += 1
		if level >= OUTLAWS.size():
			set_state(S.VICTORY)
			sfx.play("bell", -4.0, 0.8)
			return
		start_round()
	else:
		if lives <= 0:
			set_state(S.GAMEOVER)
			sfx.play("thud")
			return
		start_round()


# ------------------------------------------------------------- per frame

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		aim = get_global_mouse_position()
		press()
	elif event is InputEventScreenTouch and event.pressed:
		pass  # touch is emulated as mouse by default
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_ENTER]:
			press()


func sway() -> Vector2:
	var a: float = opp()["sway"]
	return Vector2(sin(gt * 2.3) + 0.4 * sin(gt * 5.3), 0.8 * cos(gt * 1.7) + 0.35 * sin(gt * 4.1)) * a


func aim_point() -> Vector2:
	return (aim + sway()).round()


func _process(delta: float) -> void:
	gt += delta
	st += delta
	if state in [S.WAIT, S.DRAW, S.TITLE, S.INTRO]:
		aim = get_global_mouse_position()
	flash = maxf(0.0, flash - delta * 3.0)
	shake = maxf(0.0, shake - delta * 18.0)
	if typing and gt - last_blip > 0.07:
		last_blip = gt
		sfx.play("blip", -14.0, rng.randf_range(0.9, 1.1))
	typing = false

	match state:
		S.INTRO:
			if st >= INTRO_SHOTS[-1]:
				begin_wait()
		S.WAIT:
			if st >= next_beat:
				sfx.play("heart", -3.0)
				next_beat += lerpf(0.9, 0.55, clampf(st / wait_delay, 0.0, 1.0))
			for f in fakes:
				if not f["done"] and st >= f["t"]:
					f["done"] = true
					var dir := -1.0 if rng.randf() < 0.5 else 1.0
					fx.append({"kind": f["kind"], "t0": gt, "dir": dir, "y": rng.randf_range(30, 70)})
					if f["kind"] == "crow":
						sfx.play("caw", -2.0)
					else:
						sfx.play("thud", -10.0, 1.6)
			if st >= wait_delay:
				sfx.play("bell")
				flash = 0.35
				flash_col = Color("fff6da")
				set_state(S.DRAW)
				draw_t = 0.0
		S.DRAW:
			draw_t += delta
			opp_draw_p = clampf(draw_t / float(opp()["t_ai"]), 0.0, 1.0)
			if draw_t >= float(opp()["t_ai"]):
				opponent_fires()
		S.HITCAM:
			_process_hitcam(delta)
			var limit := 2.6 if hit.get("id", "") == "hat" else 6.4
			if st >= limit:
				to_result()

	# particles
	var slow := 0.3 if state == S.HITCAM and st < PHASE_A else 1.0
	for arr in [med_particles, particles]:
		for i in range(arr.size() - 1, -1, -1):
			var p: Dictionary = arr[i]
			var d := delta * slow
			p["age"] += d
			p["v"].y += p["g"] * d
			p["p"] += p["v"] * d
			if p["age"] > p["life"]:
				arr.remove_at(i)
	for i in range(fx.size() - 1, -1, -1):
		if gt - fx[i]["t0"] > 6.0:
			fx.remove_at(i)
	if not hat_fly.is_empty():
		var hd := delta * (0.5 if state == S.HITCAM else 1.0)
		hat_fly["v"].y += 70.0 * hd
		hat_fly["p"] += hat_fly["v"] * hd
		hat_fly["rot"] += hat_fly["vr"] * hd
	queue_redraw()


func cut_depth(ct: float) -> float:
	var k := clampf(ct / 2.4, 0.0, 1.0)
	return -60.0 + 225.0 * (1.0 - pow(1.0 - k, 2.2))


func cut_open(y: float, depth: float) -> float:
	if y < 0.0:
		return 0.0
	var o := clampf((depth - y) / 22.0, 0.0, 1.0) * (12.0 + 10.0 * (1.0 - y / 190.0))
	o += float((int(y) * 7919) % 3) * clampf((depth - y) / 30.0, 0.0, 1.0)
	if y > depth - 58.0 and y < depth:
		o = maxf(o, 12.0)
	return o


func _process_hitcam(delta: float) -> void:
	if hit.get("id", "") == "hat":
		return
	var ct := st - PHASE_A
	if ct < 0.0:
		return
	if not cut_started:
		cut_started = true
		flash = 1.0
		flash_col = Color.WHITE
		sfx.play("thud", 0.0, 0.8)
	var depth := cut_depth(ct)
	if depth > 0.0 and not layer_reveal.has("_impact"):
		layer_reveal["_impact"] = gt
		sfx.play("squelch", 2.0)
		for i in 40:
			particles.append(_rbc(Vector2(240 + rng.randf_range(-8, 8), TY), Vector2(rng.randf_range(-90, 90), rng.randf_range(-200, -60))))
	for L in Art.LAYERS:
		if depth > float(L["y"]) and not layer_reveal.has(L["name"]):
			layer_reveal[L["name"]] = gt
	if depth > 0.0 and ct < 4.5:
		var rate := 90.0 * clampf(1.0 - ct / 4.5, 0.15, 1.0)
		var n := int(rate * delta + rng.randf())
		for i in n:
			var y := rng.randf_range(0, minf(depth, 60.0))
			var o := cut_open(y, depth)
			particles.append(_rbc(Vector2(240 + rng.randf_range(-o, o), TY + y), Vector2(rng.randf_range(-60, 60), rng.randf_range(-170, -50))))
	if depth > 90.0 and depth < 125.0 and rng.randf() < 0.5:
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		particles.append({"p": Vector2(240 + side * 13, TY + depth - 16), "v": Vector2(side * rng.randf_range(20, 60), rng.randf_range(-50, 0)), "c": Color("e3b748"), "age": 0.0, "life": 2.0, "g": 40.0, "r": 3.0, "fat": true})


func _rbc(p: Vector2, v: Vector2) -> Dictionary:
	var pale := rng.randf() < 0.12
	return {"p": p, "v": v, "c": Color("f0b0b8") if pale else Art.BLOOD, "age": 0.0, "life": 2.6, "g": 150.0, "r": 1.5 if pale else 2.6, "rbc": not pale}


# ----------------------------------------------------------------- drawing

func _draw() -> void:
	var sh := Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)).round() * shake * 0.5
	var shake_xf := Transform2D(0.0, sh.round())
	Art.base = shake_xf
	draw_set_transform_matrix(shake_xf)
	match state:
		S.TITLE:
			draw_wide()
			draw_title()
		S.INTRO:
			draw_intro()
		S.WAIT, S.DRAW:
			draw_medium(Transform2D.IDENTITY, shake_xf, {"draw_p": opp_draw_p, "squint": 0.6})
			draw_duel_ui()
		S.HITCAM:
			draw_hitcam(shake_xf)
		S.RESULT:
			draw_result(shake_xf)
		S.GAMEOVER, S.VICTORY:
			draw_end()
	Art.base = Transform2D.IDENTITY
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if flash > 0.0:
		draw_rect(Rect2(0, 0, 480, 270), Color(flash_col, minf(flash, 1.0) * 0.8))


func draw_wide(tint: Color = Color.WHITE) -> void:
	Art.draw_backdrop(self, 150, gt, tint)
	Art.draw_side(self, Vector2(110, 226), 0.5, 1.0, PLAYER)
	Art.draw_side(self, Vector2(370, 226), 0.5, -1.0, opp()["o"])
	var tw := fmod(gt * 40.0, 700.0) - 100.0
	Art.draw_tumbleweed(self, Vector2(tw, 244 - absf(sin(gt * 5.0)) * 6.0), gt * 5.0)


func build_pose(extra: Dictionary) -> Dictionary:
	var ws: Array = []
	var slow := 0.25 if state == S.HITCAM else 1.0
	for w in wounds:
		ws.append({"p": w["p"], "age": (gt - float(w["t0"])) * slow})
	var pose := {"draw_p": opp_draw_p, "hat_off": hat_off, "wounds": ws}
	for k in extra:
		if k != "wounds":
			pose[k] = extra[k]
	return pose


func draw_medium(cam: Transform2D, shake_xf: Transform2D, extra: Dictionary) -> void:
	Art.base = shake_xf * cam
	draw_set_transform_matrix(Art.base)
	Art.draw_sky(self, 150)
	Art.draw_cloud(self, Vector2(fmod(100 + gt * 3.0, 560) - 40, 30), 56)
	Art.draw_cloud(self, Vector2(fmod(330 + gt * 2.0, 560) - 40, 52), 40)
	Art.draw_mesas(self, 150)
	Art.draw_town(self, 150, 0.8, 48)
	Art.draw_town(self, 150, 0.8, 48 - 384)
	Art.draw_town(self, 150, 0.8, 48 + 384)
	Art.draw_ground(self, 150)
	draw_colored_polygon(Art.ell(Vector2(240, 268), 60, 8, 20), Color("9c7a52"))
	var o: Dictionary = opp()["o"]
	Art.draw_front(self, MED_FEET, MED_S, o, build_pose(extra))
	if not hat_fly.is_empty():
		Art.set_xf(self, MED_FEET + hat_fly["p"] * MED_S, MED_S, 1.0, hat_fly["rot"])
		Art.draw_hat(self, Vector2.ZERO, o["hat"], o["band"], true)
		Art.reset_xf(self)
	for f in fx:
		var age := gt - float(f["t0"])
		var dir: float = f["dir"]
		if f["kind"] == "crow":
			var x := -20.0 + age * 150.0 if dir > 0 else 500.0 - age * 150.0
			Art.draw_crow(self, Vector2(x, float(f["y"]) + sin(age * 3.0) * 6.0), gt, dir)
		else:
			var x2 := -20.0 + age * 110.0 if dir > 0 else 500.0 - age * 110.0
			Art.draw_tumbleweed(self, Vector2(x2, 236 - absf(sin(age * 6.0)) * 10.0), age * 6.0 * dir)
	for p in med_particles:
		draw_rect(Rect2((p["p"] as Vector2).round(), Vector2(p["r"], p["r"])), p["c"])
	if gt - opp_muzzle < 0.09:
		var a := Art.arm_points(1.0, 0.0)
		Art.draw_flash_star(self, MED_FEET + (a["hr"] as Vector2) * MED_S, 34, gt * 10.0)
	Art.base = shake_xf
	draw_set_transform_matrix(shake_xf)


func draw_label(text: String, pos: Vector2, point, t0: float, col: Color = Art.LABEL, backing: bool = false) -> void:
	var n := int((gt - t0) / 0.035)
	if n <= 0:
		return
	if n < text.length():
		typing = true
	var shown := text.substr(0, n)
	var w := PixFont.width(text)
	if backing:
		draw_rect(Rect2(pos.x - 3, pos.y - 3, w + 6, 13), Color(Art.NAVY, 0.85))
	PixFont.draw(self, shown, pos, col, 1, Color(0, 0, 0, 0.7))
	if point != null:
		var pt: Vector2 = point
		var anchor := Vector2(pos.x + w + 3, pos.y + 9) if pt.x > pos.x + w else Vector2(pos.x - 3, pos.y + 9)
		var start := Vector2(pos.x - 2, pos.y + 9)
		draw_line(start, Vector2(pos.x + w + 2, pos.y + 9), col, -1.0)
		draw_line(anchor, pt, col, -1.0)
		draw_rect(Rect2(pt - Vector2(1.5, 1.5), Vector2(3, 3)), col)


func letterbox() -> void:
	draw_rect(Rect2(0, 0, 480, 18), Art.INK)
	draw_rect(Rect2(0, 252, 480, 18), Art.INK)


func draw_title() -> void:
	draw_rect(Rect2(0, 58, 480, 74), Color(Art.NAVY, 0.55))
	PixFont.draw_centered(self, "HIGH NOON", 240, 66, Art.GOLD, 6, Color("3b1a10"))
	PixFont.draw_centered(self, "ANATOMY OF A DUEL", 240, 116, Art.LABEL, 1, Art.INK)
	if fmod(gt, 1.0) < 0.65:
		PixFont.draw_centered(self, "CLICK OR TAP TO BEGIN", 240, 252, Art.LABEL, 1, Art.INK)
	PixFont.draw(self, "V" + VERSION, Vector2(4, 260), Color(Art.LABEL, 0.5))
	draw_label("SUN: DIRECTLY OVERHEAD", Vector2(274, 16), Vector2(384, 34), 0.5)
	draw_label("WAIT FOR THE BELL. THEN DRAW.", Vector2(12, 160), null, 1.2, Art.LABEL, true)
	draw_label("SHOOT THE GUN HAND FOR X2 BOUNTY.", Vector2(12, 176), null, 2.4, Art.LABEL, true)


func draw_intro() -> void:
	var o: Dictionary = opp()
	var shot := 0
	for i in range(1, INTRO_SHOTS.size()):
		if st >= INTRO_SHOTS[i]:
			shot = i
	var t0: float = gt - (st - float(INTRO_SHOTS[shot]))
	match shot:
		0:
			draw_wide()
			letterbox()
			PixFont.draw_centered(self, "OUTLAW %d / %d" % [level + 1, OUTLAWS.size()], 240, 6, Art.LABEL)
			draw_label(o["name"], Vector2(300, 112), Vector2(372, 178), t0 + 0.3, Art.GOLD, true)
			draw_label("BOUNTY $%d" % o["bounty"], Vector2(300, 128), null, t0 + 0.9, Art.LABEL, true)
			draw_label("DRAWS IN %d MS" % int(float(o["t_ai"]) * 1000.0), Vector2(300, 142), null, t0 + 1.4, Art.LABEL, true)
			draw_label("YOU", Vector2(40, 140), Vector2(108, 180), t0 + 0.6, Art.LABEL, true)
			PixFont.draw_centered(self, "HIGH NOON. MAIN STREET. TWENTY PACES.", 240, 258, Color(Art.LABEL, 0.9))
		1:
			Art.draw_sky(self, 270)
			draw_rect(Rect2(0, 180, 480, 90), Color("8a6a4c"))
			var s := 11.0
			var feet := Vector2(240, 128 + 82.6 * s)
			var squint := clampf((st - INTRO_SHOTS[1]) * 0.5, 0.0, 0.9)
			Art.draw_front(self, feet, s, o["o"], {"squint": squint})
			var dt := st - float(INTRO_SHOTS[1])
			var drop := feet + Vector2(5.4, -85.0 + dt * 1.6) * s
			draw_circle(drop, 4, Color("dff3f5"))
			draw_colored_polygon(PackedVector2Array([drop + Vector2(-4, 0), drop + Vector2(4, 0), drop + Vector2(0, -9)]), Color("dff3f5"))
			draw_rect(Rect2(drop + Vector2(-2, -2), Vector2(2, 2)), Color.WHITE)
			letterbox()
			draw_label("PUPILS: DILATED", Vector2(20, 40), feet + Vector2(-2.4, -82.6) * s, t0 + 0.2, Art.LABEL, true)
			draw_label("HEART RATE: 148 BPM", Vector2(330, 214), null, t0 + 0.8, Art.LABEL, true)
		2:
			Art.draw_hand_closeup(self, gt, PLAYER)
			letterbox()
			draw_label("TRIGGER FINGER", Vector2(40, 150), Vector2(262, 96), t0 + 0.2, Art.LABEL, true)
			draw_label("ADRENALINE: SPIKING", Vector2(40, 166), null, t0 + 0.8, Art.LABEL, true)
	draw_hud()
	if fmod(gt, 1.0) < 0.6:
		PixFont.draw(self, "TAP: SKIP", Vector2(424, 6), Color(Art.LABEL, 0.5))


func draw_hud() -> void:
	for i in 3:
		Art.set_xf(self, Vector2(20 + i * 26, 12), 0.75)
		var c := Color("c98d3a") if i < lives else Color("3a3440")
		Art.draw_hat(self, Vector2.ZERO, c, c.darkened(0.4))
		Art.reset_xf(self)
	PixFont.draw(self, "$%d" % bounty, Vector2(476 - PixFont.width("$%d" % bounty, 1) - 4, 6 if state != S.INTRO else 20), Art.GOLD, 1, Art.INK)


func draw_duel_ui() -> void:
	draw_hud()
	var o: Dictionary = opp()
	PixFont.draw_centered(self, o["name"], 240, 258, Art.LABEL, 1, Art.INK)
	var p := aim_point()
	if state == S.WAIT:
		var dots := ".".repeat(int(gt * 2.0) % 4)
		PixFont.draw_centered(self, "WAIT FOR THE BELL" + dots, 240, 24, Art.LABEL, 1, Art.INK)
		if level == 0:
			PixFont.draw_centered(self, "AIM NOW - BUT DON'T SHOOT YET", 240, 36, Color(Art.LABEL, 0.7), 1, Art.INK)
		Art.draw_brackets(self, p, 7, Color(Art.BRACKET, 0.45), 3, 1)
	else:
		Art.draw_bell(self, Vector2(240, 6), sin(gt * 30.0) * 0.5)
		if fmod(gt, 0.2) < 0.14:
			PixFont.draw_centered(self, "DRAW!", 240, 32, Color("fff6da"), 4, Color("8a1a2a"))
		Art.draw_brackets(self, p, 7, Art.BRACKET, 3, 1)
		draw_rect(Rect2(p - Vector2(0.5, 0.5), Vector2(1, 1)), Color.WHITE)
		draw_line(p + Vector2(-12, 0), p + Vector2(-9, 0), Art.BRACKET, 1.0)
		draw_line(p + Vector2(9, 0), p + Vector2(12, 0), Art.BRACKET, 1.0)
		draw_line(p + Vector2(0, -12), p + Vector2(0, -9), Art.BRACKET, 1.0)
		draw_line(p + Vector2(0, 9), p + Vector2(0, 12), Art.BRACKET, 1.0)
		PixFont.draw(self, "%d MS" % int(draw_t * 1000.0), p + Vector2(12, 6), Art.BRACKET, 1, Art.INK)
	if gt - player_muzzle < 0.06:
		Art.draw_flash_star(self, Vector2(300, 272), 40, gt * 13.0)


func draw_hitcam(shake_xf: Transform2D) -> void:
	var who: String = hit.get("who", "")
	var id: String = hit.get("id", "")
	if who == "opp" and id == "hat":
		var e := ease(clampf(st / 1.2, 0.0, 1.0), -2.0)
		var head := MED_FEET + Vector2(0, -88) * MED_S
		var k := lerpf(1.0, 1.7, e)
		var c := head.lerp(CENTER + Vector2(0, -20), e)
		var cam := Transform2D(0.0, Vector2(k, k), 0.0, c - head * k)
		var hu := clampf((st - 0.8) / 0.6, 0.0, 1.0)
		draw_medium(cam, shake_xf, {"draw_p": opp_draw_p, "hands_up": hu, "squint": 0.0})
		draw_label("HAT SHOT!", Vector2(30, 40), null, gt - st + 0.2, Art.GOLD, true)
		draw_label("NO BLOOD SPILLED", Vector2(30, 56), null, gt - st + 0.7, Art.LABEL, true)
		draw_label("YOUR DRAW: %d MS" % hit["ms"], Vector2(30, 72), null, gt - st + 1.1, Art.LABEL, true)
		return
	if st < PHASE_A:
		if who == "opp":
			var e2 := ease(clampf(st / 0.9, 0.0, 1.0), -2.2)
			var k2 := lerpf(1.0, 2.8, e2)
			var c2 := hit_screen.lerp(CENTER, e2)
			var cam2 := Transform2D(0.0, Vector2(k2, k2), 0.0, c2 - hit_screen * k2)
			draw_medium(cam2, shake_xf, {"draw_p": opp_draw_p, "squint": 0.0})
			var half := lerpf(80.0, 16.0, e2)
			Art.draw_brackets(self, c2, half, Art.BRACKET, 8, 2)
			draw_rect(Rect2(c2 - Vector2(1, 1), Vector2(2, 2)), Color.WHITE)
			draw_label("IMPACT: " + hit["name"], Vector2(20, 22), null, gt - st + 0.1, Art.LABEL, true)
		else:
			draw_medium(Transform2D.IDENTITY, shake_xf, {"draw_p": 1.0, "squint": 0.3})
			draw_rect(Rect2(0, 0, 480, 270), Color(0.6, 0.0, 0.05, 0.25 + 0.15 * sin(st * 20.0)))
			PixFont.draw_centered(self, "YOU'RE HIT", 240, 100, Art.BLOOD_L, 5, Art.INK)
		return
	draw_cutaway(st - PHASE_A)


func draw_cutaway(ct: float) -> void:
	draw_rect(Rect2(-10, -10, 500, 290), Art.NAVY)
	var tex := Art.tissue_tex()
	var depth := cut_depth(ct)
	for y in Art.TISSUE_H:
		var o := cut_open(float(y), depth)
		var yy := TY + y
		if o > 0.0:
			draw_rect(Rect2(240 - o, yy, o * 2.0, 1), Color("3a0810") if (y / 3) % 2 else Color("4a0c16"))
		draw_texture_rect_region(tex, Rect2(-o, yy, 240, 1), Rect2(0, y, 240, 1))
		draw_texture_rect_region(tex, Rect2(240 + o, yy, 240, 1), Rect2(240, y, 240, 1))
		if o > 0.0:
			draw_rect(Rect2(240 - o - 1, yy, 1, 1), Art.BLOOD_D)
			draw_rect(Rect2(240 + o, yy, 1, 1), Art.BLOOD_D)
	Art.draw_bullet(self, Vector2(240, TY + depth), clampf(depth / 60.0, 0.0, 1.0))
	for p in particles:
		var pos: Vector2 = (p["p"] as Vector2).round()
		var r: float = p["r"]
		if p.get("fat", false):
			draw_circle(pos, r, Color("e3b748"))
			draw_rect(Rect2(pos - Vector2(1, 1), Vector2(1, 1)), Color("f2d885"))
		elif p.get("rbc", false):
			draw_circle(pos, r, Art.BLOOD)
			draw_rect(Rect2(pos - Vector2(0.5, 0.5), Vector2(1, 1)), Art.BLOOD_D)
			draw_rect(Rect2(pos - Vector2(2, 2), Vector2(1, 1)), Art.BLOOD_L)
		else:
			draw_rect(Rect2(pos, Vector2(2, 2)), p["c"])
	# layer labels
	var i := 0
	for L in Art.LAYERS:
		var nm: String = L["name"]
		if layer_reveal.has(nm):
			var ly: float = L["y"]
			var side := -1.0 if i % 2 == 0 else 1.0
			var o2 := cut_open(ly, depth)
			var pt := Vector2(240 + side * (o2 + 4), TY + ly)
			var w := PixFont.width(nm)
			var tp := Vector2(28, TY + ly - 22) if side < 0 else Vector2(452 - w, TY + ly - 22)
			draw_label(nm, tp, pt, layer_reveal[nm], Art.LABEL, true)
		i += 1
	# header
	var t0 := gt - ct
	var who: String = hit.get("who", "")
	if who == "you":
		draw_label("YOU'RE HIT: " + hit["name"], Vector2(12, 10), null, t0 + 0.2, Art.BLOOD_L, true)
	else:
		var head: String = hit["name"]
		if hit["id"] == "hand":
			head += " - DISARMED"
		draw_label(head, Vector2(12, 10), null, t0 + 0.2, Art.GOLD, true)
		draw_label("YOUR DRAW: %d MS" % hit["ms"], Vector2(12, 26), null, t0 + 0.8, Art.LABEL, true)
	var tt := "SLOW-MO  T+%.3fS" % (maxf(ct, 0.0) * 0.004)
	PixFont.draw(self, tt, Vector2(470 - PixFont.width(tt), 10), Color(Art.LABEL, 0.6))
	if st > 1.8 and fmod(gt, 1.0) < 0.6:
		PixFont.draw(self, "TAP: SKIP", Vector2(470 - PixFont.width("TAP: SKIP"), 24), Color(Art.LABEL, 0.4))


func draw_result(shake_xf: Transform2D) -> void:
	var e := clampf(st / 0.6, 0.0, 1.0)
	var pose := result_pose.duplicate()
	if pose.has("slump"):
		pose["slump"] = e
	if pose.has("hands_up"):
		pose["hands_up"] = e
	if not pose.has("draw_p"):
		pose["draw_p"] = 0.0
		pose["gun_out"] = false
	draw_medium(Transform2D.IDENTITY, shake_xf, pose)
	draw_rect(Rect2(0, 0, 480, 270), Color(Art.NAVY, 0.55 * e))
	var win: bool = result.get("win", false)
	draw_panel(Rect2(70, 56, 340, 160))
	PixFont.draw_centered(self, result["title"], 240, 72, Art.GOLD if win else Art.BLOOD_L, 3, Art.INK)
	var lines: Array = result["lines"]
	for j in lines.size():
		draw_label(lines[j], Vector2(240 - PixFont.width(lines[j]) / 2.0, 112 + j * 16), null, gt - st + 0.3 + j * 0.4, Art.LABEL)
	if st > 0.7 and fmod(gt, 1.0) < 0.65:
		PixFont.draw_centered(self, "TAP TO CONTINUE", 240, 196, Color(Art.LABEL, 0.7))
	draw_hud()


func draw_panel(r: Rect2) -> void:
	draw_rect(r, Color(Art.NAVY, 0.92))
	draw_rect(r, Color(Art.BRACKET, 0.35), false, 1.0)
	for c in [r.position, Vector2(r.end.x - 8, r.position.y), Vector2(r.position.x, r.end.y - 8), r.end - Vector2(8, 8)]:
		draw_rect(Rect2(c, Vector2(8, 2)), Art.BRACKET)
	draw_rect(Rect2(r.position, Vector2(2, 8)), Art.BRACKET)
	draw_rect(Rect2(Vector2(r.end.x - 2, r.position.y), Vector2(2, 8)), Art.BRACKET)
	draw_rect(Rect2(Vector2(r.position.x, r.end.y - 8), Vector2(2, 8)), Art.BRACKET)
	draw_rect(Rect2(r.end - Vector2(2, 8), Vector2(2, 8)), Art.BRACKET)
	draw_rect(Rect2(Vector2(r.position.x, r.end.y - 2), Vector2(8, 2)), Art.BRACKET)
	draw_rect(Rect2(r.end - Vector2(8, 2), Vector2(8, 2)), Art.BRACKET)


func draw_end() -> void:
	var win := state == S.VICTORY
	draw_wide(Color(1.0, 0.85, 0.75) if win else Color(0.75, 0.6, 0.65))
	draw_rect(Rect2(0, 0, 480, 270), Color(Art.NAVY, 0.4))
	draw_panel(Rect2(60, 40, 360, 190))
	if win:
		PixFont.draw_centered(self, "FASTEST GUN", 240, 56, Art.GOLD, 3, Art.INK)
		PixFont.draw_centered(self, "IN THE TERRITORY", 240, 82, Art.GOLD, 2, Art.INK)
	else:
		PixFont.draw_centered(self, "BOOT HILL", 240, 60, Art.BLOOD_L, 4, Art.INK)
	var lines := [
		"OUTLAWS BEATEN: %d / %d" % [level, OUTLAWS.size()],
		"BOUNTY COLLECTED: $%d" % bounty,
		"FASTEST DRAW: %s" % ("%d MS" % best_ms if best_ms > 0 else "-"),
	]
	for j in lines.size():
		draw_label(lines[j], Vector2(240 - PixFont.width(lines[j]) / 2.0, 120 + j * 18), null, gt - st + 0.4 + j * 0.4, Art.LABEL)
	if st > 1.2 and fmod(gt, 1.0) < 0.65:
		PixFont.draw_centered(self, "TAP TO PLAY AGAIN", 240, 208, Color(Art.LABEL, 0.7))
