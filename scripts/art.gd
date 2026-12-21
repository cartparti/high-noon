class_name Art
extends RefCounted
## Procedural pixel art. Everything is drawn as flat-colored shapes into a
## 480x270 viewport that is scaled up with nearest-neighbour filtering, which
## gives the chunky hi-res pixel look without any image files.

const NAVY := Color("121726")
const SKY := [Color("6a9aa3"), Color("78a7ab"), Color("88b2b0"), Color("9dbfb6"), Color("b5ccbc"), Color("cfd6c0"), Color("e2dcc2")]
const BLOOD := Color("b3202a")
const BLOOD_D := Color("6e1018")
const BLOOD_L := Color("e0484a")
const LABEL := Color("e8ecef")
const BRACKET := Color("bfe3e6")
const GOLD := Color("f0cf7a")
const INK := Color("0b0d14")

## Base transform (screen shake / camera zoom) applied under every local transform.
static var base := Transform2D.IDENTITY

static var _ground_tex: ImageTexture
static var _tissue_tex: ImageTexture


# ---------------------------------------------------------------- helpers

static func set_xf(ci: CanvasItem, pos: Vector2, s: float, flip: float = 1.0, rot: float = 0.0) -> void:
	ci.draw_set_transform_matrix(base * Transform2D(rot, Vector2(s * flip, s), 0.0, pos))


static func reset_xf(ci: CanvasItem) -> void:
	ci.draw_set_transform_matrix(base)


static func ell(c: Vector2, rx: float, ry: float, n: int = 20) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		p.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return p


static func poly(ci: CanvasItem, pts: Array, col: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array(pts), col)


static func limb(ci: CanvasItem, a: Vector2, b: Vector2, w: float, col: Color, shade_col: Color = Color(0, 0, 0, 0)) -> void:
	ci.draw_line(a, b, col, w)
	ci.draw_circle(a, w * 0.5, col)
	ci.draw_circle(b, w * 0.5, col)
	if shade_col.a > 0.0:
		var off := Vector2(w * 0.26, 0)
		ci.draw_line(a + off, b + off, shade_col, w * 0.44)


static func seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))


# ------------------------------------------------------------ environment

static func draw_sky(ci: CanvasItem, horizon: float, tint: Color = Color.WHITE) -> void:
	var n := SKY.size()
	var h := horizon / n
	for i in n:
		ci.draw_rect(Rect2(0, floorf(i * h), 480, ceilf(h) + 1), SKY[i] * tint)


static func draw_sun(ci: CanvasItem, c: Vector2) -> void:
	ci.draw_circle(c, 19, Color("c9d8c4"))
	ci.draw_circle(c, 14, Color("e9e6c8"))
	ci.draw_circle(c, 10, Color("fff6da"))


static func draw_cloud(ci: CanvasItem, c: Vector2, w: float) -> void:
	var col := Color("eef0e6")
	var sh := Color("cbd7d0")
	ci.draw_rect(Rect2(c.x - w * 0.5, c.y - 3, w, 6), sh)
	ci.draw_circle(c + Vector2(-w * 0.25, -2), w * 0.16, col)
	ci.draw_circle(c + Vector2(0, -5), w * 0.22, col)
	ci.draw_circle(c + Vector2(w * 0.26, -2), w * 0.15, col)
	ci.draw_rect(Rect2(c.x - w * 0.5, c.y - 3, w, 3), col)


static func draw_mesas(ci: CanvasItem, base_y: float) -> void:
	var far := Color("a98b8a")
	var near := Color("b07a68")
	var lit := Color("c79778")
	poly(ci, [Vector2(0, base_y), Vector2(0, base_y - 22), Vector2(40, base_y - 26), Vector2(70, base_y - 40), Vector2(130, base_y - 40), Vector2(150, base_y - 24), Vector2(220, base_y - 20), Vector2(220, base_y)], far)
	poly(ci, [Vector2(250, base_y), Vector2(270, base_y - 30), Vector2(300, base_y - 46), Vector2(372, base_y - 46), Vector2(392, base_y - 30), Vector2(480, base_y - 26), Vector2(480, base_y)], near)
	ci.draw_rect(Rect2(300, base_y - 46, 72, 3), lit)
	ci.draw_rect(Rect2(70, base_y - 40, 60, 2), Color("bc9e98"))
	ci.draw_rect(Rect2(250, base_y - 14, 230, 2), Color("9c6a5a"))


const BUILDINGS := [
	{"x": 0, "w": 70, "h": 58, "c": "7a5238", "sign": "BANK"},
	{"x": 76, "w": 60, "h": 46, "c": "8a6040", "sign": "FEED"},
	{"x": 150, "w": 84, "h": 66, "c": "6e4a33", "sign": "SALOON"},
	{"x": 246, "w": 64, "h": 50, "c": "94683f", "sign": "HOTEL"},
	{"x": 322, "w": 72, "h": 60, "c": "7d5a3c", "sign": "SHERIFF"},
	{"x": 404, "w": 76, "h": 48, "c": "86603e", "sign": "GENERAL"},
]


static func draw_town(ci: CanvasItem, base_y: float, s: float, ox: float) -> void:
	for b in BUILDINGS:
		var x: float = ox + b["x"] * s
		var w: float = b["w"] * s
		var h: float = b["h"] * s
		var col := Color(b["c"])
		var top := base_y - h
		# false front with a stepped crown
		ci.draw_rect(Rect2(x, top, w, h), col)
		ci.draw_rect(Rect2(x + w * 0.2, top - 6 * s, w * 0.6, 6 * s), col)
		ci.draw_rect(Rect2(x + w * 0.2, top - 6 * s, w * 0.6, maxf(1, s)), col.lightened(0.18))
		ci.draw_rect(Rect2(x, top, w, maxf(1, s)), col.lightened(0.18))
		var step := maxf(2.0, 3.0 * s)
		var yy := top + step
		while yy < base_y:
			ci.draw_rect(Rect2(x, floorf(yy), w, 1), col.darkened(0.12))
			yy += step
		ci.draw_rect(Rect2(x + w - maxf(1, 2 * s), top, maxf(1, 2 * s), h), col.darkened(0.25))
		# sign
		var sign_text: String = b["sign"]
		var sw := w * 0.8
		ci.draw_rect(Rect2(x + w * 0.1, top + 4 * s, sw, 10 * s), Color("e3d2a6"))
		ci.draw_rect(Rect2(x + w * 0.1, top + 13 * s, sw, maxf(1, s)), Color("b9a27a"))
		if s >= 0.9:
			PixFont.draw_centered(ci, sign_text, x + w * 0.5, top + 5 * s + 0.5, Color("3b2a20"))
		# upper windows
		var wy := top + 18 * s
		for k in 2:
			var wx := x + w * (0.22 + 0.4 * k)
			ci.draw_rect(Rect2(wx - 1, wy - 1, 10 * s + 2, 12 * s + 2), Color("d9c49a"))
			ci.draw_rect(Rect2(wx, wy, 10 * s, 12 * s), Color("2b2420"))
			ci.draw_rect(Rect2(wx, wy, 3 * s, 12 * s), Color("4a6a72"))
		# porch awning + posts + door
		var aw := base_y - h * 0.42
		ci.draw_rect(Rect2(x - 2, aw, w + 4, 4 * s), col.darkened(0.4))
		ci.draw_rect(Rect2(x - 2, aw, w + 4, maxf(1, s)), col.lightened(0.1))
		ci.draw_rect(Rect2(x, aw + 4 * s, w, 3 * s), col.darkened(0.3))
		ci.draw_rect(Rect2(x + 1, aw, maxf(1, 2 * s), base_y - aw), col.darkened(0.45))
		ci.draw_rect(Rect2(x + w - 3, aw, maxf(1, 2 * s), base_y - aw), col.darkened(0.45))
		ci.draw_rect(Rect2(x + w * 0.42, base_y - 17 * s, w * 0.16, 17 * s), Color("2b2420"))
		ci.draw_rect(Rect2(x, base_y - 2 * s, w, 2 * s), col.darkened(0.5))


static func ground_tex() -> ImageTexture:
	if _ground_tex:
		return _ground_tex
	var w := 480
	var h := 140
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1881
	var tones := [Color("b48f63"), Color("dcbc8c"), Color("a07a52"), Color("c9a477"), Color("e6caa0")]
	for y in h:
		var depth := float(y) / h
		var basec := Color("c29b6c").lerp(Color("cfa878"), depth)
		for x in w:
			var c := basec
			var r := rng.randf()
			if r < 0.30:
				c = tones[rng.randi_range(0, 4)]
			# wagon ruts
			var rut := absf(y - (30 + depth * 60)) < 2.0 + depth * 3.0 or absf(y - (55 + depth * 70)) < 2.0 + depth * 3.0
			if rut and rng.randf() < 0.7:
				c = c.darkened(0.12)
			img.set_pixel(x, y, c)
	# pebbles
	for i in 260:
		var px := rng.randi_range(0, w - 3)
		var py := rng.randi_range(0, h - 2)
		img.set_pixel(px, py, Color("f0dcb8"))
		img.set_pixel(px + 1, py, Color("8a6a48"))
		if py > 60:
			img.set_pixel(px, py + 1, Color("7a5a3c"))
	_ground_tex = ImageTexture.create_from_image(img)
	return _ground_tex


static func draw_ground(ci: CanvasItem, top: float) -> void:
	ci.draw_texture_rect(ground_tex(), Rect2(0, top, 480, 270 - top + 40), false)


static func draw_backdrop(ci: CanvasItem, horizon: float, t: float, tint: Color = Color.WHITE) -> void:
	draw_sky(ci, horizon, tint)
	draw_sun(ci, Vector2(400, 34))
	draw_cloud(ci, Vector2(fmod(60 + t * 3.0, 560) - 40, 40), 60)
	draw_cloud(ci, Vector2(fmod(260 + t * 2.0, 560) - 40, 22), 44)
	draw_mesas(ci, horizon)
	draw_town(ci, horizon, 1.0, 0.0)
	draw_ground(ci, horizon)


static func draw_crow(ci: CanvasItem, c: Vector2, t: float, dir: float) -> void:
	var flap := sin(t * 18.0)
	var col := Color("1b1a22")
	poly(ci, [c + Vector2(-5 * dir, 0), c + Vector2(4 * dir, -1), c + Vector2(7 * dir, 0), c + Vector2(4 * dir, 2), c + Vector2(-4 * dir, 2)], col)
	poly(ci, [c + Vector2(-1 * dir, 0), c + Vector2(3 * dir, 0), c + Vector2(-2 * dir, -8 * flap - 1)], col)
	ci.draw_rect(Rect2(c + Vector2(7 * dir - (1 if dir < 0 else 0), -1), Vector2(2, 1)), Color("d9b443"))


static func draw_tumbleweed(ci: CanvasItem, c: Vector2, rot: float) -> void:
	var col := Color("8a6a3e")
	var col2 := Color("b18c55")
	for i in 7:
		var a := rot + i * 0.9
		ci.draw_arc(c + Vector2(cos(a), sin(a)) * 3.0, 6.0 + (i % 3), a, a + 3.6, 10, col if i % 2 == 0 else col2, 1.0)
	ci.draw_arc(c, 9.0, rot, rot + TAU, 16, col, 1.0)


static func draw_bell(ci: CanvasItem, c: Vector2, swing: float) -> void:
	var tip := Vector2(sin(swing), cos(swing))
	var side := Vector2(tip.y, -tip.x)
	var top := c
	var mouth := c + tip * 18.0
	poly(ci, [top + side * 4.0, top - side * 4.0, mouth - side * 11.0, mouth + side * 11.0], Color("c8963a"))
	poly(ci, [top + side * 1.5, top - side * 3.0, mouth - side * 9.0, mouth - side * 4.0], Color("f0cf7a"))
	ci.draw_line(mouth - side * 12.0, mouth + side * 12.0, Color("8b5a22"), 3.0)
	ci.draw_circle(mouth + tip * 3.0, 2.5, Color("5a3a18"))
	ci.draw_circle(top - tip * 2.0, 2.0, Color("8b5a22"))


static func draw_brackets(ci: CanvasItem, c: Vector2, half: float, col: Color = BRACKET, arm: float = 6.0, w: float = 2.0) -> void:
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var corner := c + Vector2(sx * half, sy * half)
			ci.draw_rect(Rect2(corner.x - (w if sx > 0 else 0.0), corner.y - (w if sy > 0 else 0.0), w, w), col)
			var hx := Rect2(minf(corner.x, corner.x - sx * arm), corner.y - (w if sy > 0 else 0.0), arm, w)
			var vy := Rect2(corner.x - (w if sx > 0 else 0.0), minf(corner.y, corner.y - sy * arm), w, arm)
			ci.draw_rect(hx, col)
			ci.draw_rect(vy, col)


static func draw_flash_star(ci: CanvasItem, c: Vector2, r: float, rot: float) -> void:
	var pts: Array = []
	for i in 16:
		var a := rot + TAU * i / 16.0
		var rr := r if i % 2 == 0 else r * 0.38
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	poly(ci, pts, Color("ffcf5a"))
	ci.draw_circle(c, r * 0.4, Color("fff7d6"))


# ------------------------------------------------------------- characters

static func arm_points(draw_p: float, hands_up: float) -> Dictionary:
	var e := ease(clampf(draw_p, 0.0, 1.0), 0.6)
	var sl := Vector2(-12, -71)
	var sr := Vector2(12, -71)
	var el := Vector2(-15, -58)
	var hl := Vector2(-15, -46)
	var er := Vector2(15, -58).lerp(Vector2(15, -63), e)
	var hr := Vector2(13.5, -49).lerp(Vector2(6, -64), e)
	el = el.lerp(Vector2(-20, -78), hands_up)
	hl = hl.lerp(Vector2(-17, -93), hands_up)
	er = er.lerp(Vector2(20, -78), hands_up)
	hr = hr.lerp(Vector2(17, -93), hands_up)
	return {"sl": sl, "el": el, "hl": hl, "sr": sr, "er": er, "hr": hr}


## Draw a gunslinger facing the camera. `pose` keys: draw_p, hands_up, hat_off,
## squint, slump, wounds (Array of {p, age}), gun_out.
static func draw_front(ci: CanvasItem, feet: Vector2, s: float, o: Dictionary, pose: Dictionary) -> void:
	var draw_p: float = pose.get("draw_p", 0.0)
	var hands_up: float = pose.get("hands_up", 0.0)
	var hat_off: bool = pose.get("hat_off", false)
	var squint: float = pose.get("squint", 0.0)
	var slump: float = pose.get("slump", 0.0)
	var wounds: Array = pose.get("wounds", [])
	var gun_out: bool = pose.get("gun_out", draw_p > 0.25)
	set_xf(ci, feet + Vector2(0, slump * 16.0 * s), s, 1.0, slump * 0.1)

	var skin: Color = o["skin"]
	var skin_d := skin.darkened(0.2)
	var skin_l := skin.lightened(0.15)
	var shirt: Color = o["shirt"]
	var vest: Color = o["vest"]
	var pants: Color = o["pants"]
	var hat: Color = o["hat"]
	var leather := Color("6b4226")
	var a := arm_points(draw_p, hands_up)

	# long hair behind the head
	if o.get("long_hair", false):
		poly(ci, [Vector2(-7.5, -87), Vector2(7.5, -87), Vector2(9, -68), Vector2(-9, -68)], o["hair"])
	# duster coat tails behind legs
	if o.has("duster"):
		var du: Color = o["duster"]
		poly(ci, [Vector2(-14, -72), Vector2(14, -72), Vector2(17, -14), Vector2(-17, -14)], du.darkened(0.15))
	# legs
	poly(ci, [Vector2(-9, -46), Vector2(-1, -46), Vector2(-2, -4), Vector2(-8, -4)], pants)
	poly(ci, [Vector2(1, -46), Vector2(9, -46), Vector2(8, -4), Vector2(2, -4)], pants)
	poly(ci, [Vector2(-4, -46), Vector2(-1, -46), Vector2(-2, -4), Vector2(-4, -4)], pants.darkened(0.2))
	poly(ci, [Vector2(6, -46), Vector2(9, -46), Vector2(8, -4), Vector2(6, -4)], pants.darkened(0.2))
	ci.draw_rect(Rect2(-8.5, -26, 6, 0.8), pants.darkened(0.3))
	ci.draw_rect(Rect2(2.5, -26, 6, 0.8), pants.darkened(0.3))
	for bx in [-5.0, 5.0]:
		poly(ci, [Vector2(bx - 4.5, -10), Vector2(bx + 4.5, -10), Vector2(bx + 5, 0), Vector2(bx - 5, 0)], o["boots"])
		ci.draw_rect(Rect2(bx - 4.5, -10, 9, 1.2), Color(o["boots"]).lightened(0.2))
	# torso
	poly(ci, [Vector2(-13, -73), Vector2(13, -73), Vector2(10.5, -47), Vector2(-10.5, -47)], shirt)
	poly(ci, [Vector2(-13, -73), Vector2(-9, -73), Vector2(-7.5, -47), Vector2(-10.5, -47)], shirt.lightened(0.12))
	# vest
	poly(ci, [Vector2(-12.5, -72), Vector2(-3, -72), Vector2(-1.5, -49), Vector2(-10.3, -49)], vest)
	poly(ci, [Vector2(3, -72), Vector2(12.5, -72), Vector2(10.3, -49), Vector2(1.5, -49)], vest.darkened(0.18))
	for by in [-66.0, -61.0, -56.0]:
		ci.draw_circle(Vector2(-2.2, by), 0.6, GOLD)
	if o.has("duster"):
		var du2: Color = o["duster"]
		poly(ci, [Vector2(-14, -73), Vector2(-7, -73), Vector2(-9, -30), Vector2(-15, -30)], du2)
		poly(ci, [Vector2(7, -73), Vector2(14, -73), Vector2(15, -30), Vector2(9, -30)], du2.darkened(0.2))
	# bandana
	poly(ci, [Vector2(-6, -74), Vector2(6, -74), Vector2(0, -66)], o["bandana"])
	poly(ci, [Vector2(1, -74), Vector2(6, -74), Vector2(0, -66)], Color(o["bandana"]).darkened(0.2))
	# belt, buckle, cartridges, holster
	ci.draw_rect(Rect2(-10.6, -49, 21.2, 3.4), leather)
	ci.draw_rect(Rect2(-10.6, -49, 21.2, 0.7), leather.lightened(0.2))
	for k in 6:
		ci.draw_rect(Rect2(-9.5 + k * 1.4, -48.6, 0.8, 2.4), Color("d6a84a"))
	ci.draw_rect(Rect2(-2, -49.3, 4, 4), Color("d9b443"))
	ci.draw_rect(Rect2(-1, -48.3, 2, 2), leather)
	poly(ci, [Vector2(9, -47), Vector2(14.5, -47), Vector2(15, -35), Vector2(10.5, -35)], leather.darkened(0.1))
	ci.draw_rect(Rect2(9.6, -46, 0.6, 10), Color("c9a070"))
	if not gun_out:
		poly(ci, [Vector2(10, -52), Vector2(13.5, -51), Vector2(13.5, -47), Vector2(10.5, -47)], Color("5a3520"))
		ci.draw_rect(Rect2(10.6, -50.5, 0.8, 3), Color("8a5a38"))
	# arms
	var sleeve := o.get("duster", shirt) as Color
	limb(ci, a["sl"], a["el"], 5.0, sleeve, sleeve.darkened(0.2))
	limb(ci, a["el"], a["hl"], 4.2, sleeve, sleeve.darkened(0.2))
	ci.draw_circle(a["hl"], 2.3, skin)
	ci.draw_circle(a["hl"] + Vector2(0.7, 0.4), 1.2, skin_d)
	limb(ci, a["sr"], a["er"], 5.0, sleeve, sleeve.darkened(0.2))
	limb(ci, a["er"], a["hr"], 4.2, sleeve, sleeve.darkened(0.25))
	ci.draw_circle(a["hr"], 2.3, skin)
	ci.draw_circle(a["hr"] + Vector2(0.7, 0.4), 1.2, skin_d)
	if gun_out and hands_up < 0.5:
		var g: Vector2 = a["hr"] + Vector2(0, -1.2)
		var k2 := clampf((draw_p - 0.25) / 0.75, 0.0, 1.0)
		ci.draw_rect(Rect2(g.x - 2.4, g.y - 1.6, 4.8, 3.2), Color("4a4d55"))
		ci.draw_rect(Rect2(g.x - 2.4, g.y - 1.6, 4.8, 0.8), Color("8a8e98"))
		ci.draw_circle(g, 1.0 + k2 * 0.9, Color("2a2a2e"))
		ci.draw_circle(g, 0.5 + k2 * 0.5, INK)
	# neck + head
	ci.draw_rect(Rect2(-2.5, -78, 5, 6), skin_d)
	ci.draw_circle(Vector2(-6.2, -82), 1.5, skin_d)
	ci.draw_circle(Vector2(6.2, -82), 1.5, skin_d)
	ci.draw_colored_polygon(ell(Vector2(0, -82), 6.2, 7.2, 24), skin)
	poly(ci, [Vector2(2.5, -88), Vector2(6.2, -84), Vector2(5.4, -78), Vector2(1.5, -75), Vector2(3.5, -80)], skin_d)
	poly(ci, [Vector2(-5.2, -85), Vector2(-3.5, -86), Vector2(-4.2, -80)], skin_l)
	# eyes
	for ex in [-2.4, 2.4]:
		var lid := 0.55 * (1.0 - squint * 0.6)
		if slump > 0.5:
			lid = 0.12
		ci.draw_colored_polygon(ell(Vector2(ex, -82.6), 1.35, lid, 12), Color("efe6dc"))
		if lid > 0.2:
			ci.draw_circle(Vector2(ex + 0.15, -82.6), minf(0.5, lid), Color("2a1c16"))
		ci.draw_rect(Rect2(ex - 1.5, -83.3 - lid * 0.4, 3.0, 0.5), skin_d.darkened(0.3))
	ci.draw_line(Vector2(-4.3, -84.9), Vector2(-0.9, -84.0), o["hair"], 0.8)
	ci.draw_line(Vector2(4.3, -84.9), Vector2(0.9, -84.0), o["hair"], 0.8)
	poly(ci, [Vector2(0, -82.5), Vector2(1.2, -79.2), Vector2(-0.6, -79.2)], skin_d)
	ci.draw_rect(Rect2(-1.6, -77.4, 3.2, 0.5), Color("6a3a2c"))
	if o.get("mustache", false):
		poly(ci, [Vector2(-3.3, -78.8), Vector2(3.3, -78.8), Vector2(3.8, -76.6), Vector2(0, -77.8), Vector2(-3.8, -76.6)], o["hair"])
	if o.get("beard", false):
		poly(ci, [Vector2(-5.4, -79), Vector2(-2.5, -76.2), Vector2(2.5, -76.2), Vector2(5.4, -79), Vector2(4.0, -75.2), Vector2(0, -74.0), Vector2(-4.0, -75.2)], o["hair"])
	if o.get("scar", false):
		ci.draw_line(Vector2(-4.0, -81.5), Vector2(-2.0, -78.5), Color("c26a5a"), 0.4)
	# stubble
	var srng := RandomNumberGenerator.new()
	srng.seed = 99
	for i in 14:
		var sp := Vector2(srng.randf_range(-4.5, 4.5), srng.randf_range(-78.5, -76.0))
		ci.draw_rect(Rect2(sp, Vector2(0.3, 0.3)), skin_d.darkened(0.15))
	# hat
	if not hat_off:
		draw_hat(ci, Vector2(0, -87), hat, o["band"])
		poly(ci, [Vector2(-6, -86), Vector2(6, -86), Vector2(5.8, -84.4), Vector2(-5.8, -84.4)], skin_d)
	else:
		ci.draw_colored_polygon(ell(Vector2(0, -88), 6.0, 2.6, 16), o["hair"])
	# wounds
	for wd in wounds:
		draw_wound(ci, wd["p"], wd["age"])
	reset_xf(ci)


static func draw_hat(ci: CanvasItem, c: Vector2, hat: Color, band: Color, holed: bool = false) -> void:
	ci.draw_colored_polygon(ell(c, 13.0, 2.4, 24), hat.darkened(0.25))
	ci.draw_colored_polygon(ell(c + Vector2(0, -0.6), 12.4, 1.7, 24), hat)
	poly(ci, [c + Vector2(-6.5, 0), c + Vector2(6.5, 0), c + Vector2(5.5, -10), c + Vector2(1, -8.5), c + Vector2(-5.5, -10)], hat)
	poly(ci, [c + Vector2(2, 0), c + Vector2(6.5, 0), c + Vector2(5.5, -10), c + Vector2(1, -8.5)], hat.darkened(0.2))
	poly(ci, [c + Vector2(-5.5, -10), c + Vector2(-3.5, -9.4), c + Vector2(-4.5, 0), c + Vector2(-6.5, 0)], hat.lightened(0.15))
	ci.draw_rect(Rect2(c.x - 6.5, c.y - 2.2, 13, 2.0), band)
	if holed:
		ci.draw_circle(c + Vector2(1.5, -6), 1.1, INK)
		ci.draw_circle(c + Vector2(1.5, -6), 0.6, Color("e9e6c8"))


static func draw_wound(ci: CanvasItem, p: Vector2, age: float) -> void:
	var drip := minf(age * 5.0, 9.0)
	var drng := RandomNumberGenerator.new()
	drng.seed = int(p.x * 31 + p.y * 17)
	for i in 3:
		var dx := drng.randf_range(-1.2, 1.2)
		var ln := drip * drng.randf_range(0.4, 1.0)
		ci.draw_rect(Rect2(p.x + dx - 0.35, p.y, 0.7, ln), BLOOD)
		ci.draw_circle(Vector2(p.x + dx, p.y + ln), 0.45, BLOOD)
	ci.draw_circle(p, 1.6, BLOOD)
	ci.draw_circle(p, 1.0, BLOOD_D)
	ci.draw_circle(p + Vector2(-0.3, -0.3), 0.45, INK)
	ci.draw_rect(Rect2(p.x - 1.3, p.y - 1.5, 0.6, 0.5), BLOOD_L)


## Returns {id, name} for a shot landing at local point `lp` (front figure space).
static func hit_zone(lp: Vector2, draw_p: float, hat_off: bool) -> Dictionary:
	var a := arm_points(draw_p, 0.0)
	if lp.distance_to(a["hr"]) < 3.4:
		return {"id": "hand", "name": "GUN HAND"}
	if not hat_off and lp.x > -13.5 and lp.x < 13.5 and lp.y > -98.5 and lp.y < -84.5:
		return {"id": "hat", "name": "HAT"}
	if pow(lp.x / 6.8, 2) + pow((lp.y + 82.0) / 7.8, 2) < 1.0:
		return {"id": "hat", "name": "HAT"}
	if seg_dist(lp, a["sr"], a["er"]) < 2.8 or seg_dist(lp, a["er"], a["hr"]) < 2.5:
		return {"id": "arm", "name": "LEFT ARM"}
	if seg_dist(lp, a["sl"], a["el"]) < 2.8 or seg_dist(lp, a["el"], a["hl"]) < 2.5 or lp.distance_to(a["hl"]) < 2.6:
		return {"id": "arm", "name": "RIGHT ARM"}
	if lp.distance_to(Vector2(10, -70)) < 4.5:
		return {"id": "shoulder", "name": "LEFT SHOULDER"}
	if lp.distance_to(Vector2(-10, -70)) < 4.5:
		return {"id": "shoulder", "name": "RIGHT SHOULDER"}
	var torso := PackedVector2Array([Vector2(-13, -78), Vector2(13, -78), Vector2(10.5, -45), Vector2(-10.5, -45)])
	if Geometry2D.is_point_in_polygon(lp, torso):
		return {"id": "torso", "name": "TORSO"}
	if Geometry2D.is_point_in_polygon(lp, PackedVector2Array([Vector2(-9.5, -46), Vector2(-0.5, -46), Vector2(-1.5, 0), Vector2(-9.5, 0)])):
		return {"id": "leg", "name": "RIGHT LEG"}
	if Geometry2D.is_point_in_polygon(lp, PackedVector2Array([Vector2(0.5, -46), Vector2(9.5, -46), Vector2(9.5, 0), Vector2(1.5, 0)])):
		return {"id": "leg", "name": "LEFT LEG"}
	return {}


## Small side-view gunslinger for wide shots. dir = 1 faces right.
static func draw_side(ci: CanvasItem, feet: Vector2, s: float, dir: float, o: Dictionary, draw_p: float = 0.0) -> void:
	set_xf(ci, feet, s, dir)
	ci.draw_colored_polygon(ell(Vector2(1, 0), 15, 2.6, 16), Color("9c7a52"))
	var pants: Color = o["pants"]
	var shirt: Color = o["shirt"]
	var skin: Color = o["skin"]
	var boots: Color = o["boots"]
	poly(ci, [Vector2(-7, -44), Vector2(-1, -44), Vector2(-3, -3), Vector2(-8, -3)], pants.darkened(0.25))
	poly(ci, [Vector2(-9, -4), Vector2(-2, -4), Vector2(-1, 0), Vector2(-10, 0)], boots.darkened(0.2))
	if o.has("duster"):
		var du: Color = o["duster"]
		poly(ci, [Vector2(-8, -73), Vector2(-1, -73), Vector2(-2, -30), Vector2(-13, -26)], du.darkened(0.2))
	poly(ci, [Vector2(-1, -44), Vector2(6, -44), Vector2(5, -3), Vector2(0, -3)], pants)
	poly(ci, [Vector2(-1, -4), Vector2(7, -4), Vector2(10, 0), Vector2(-1, 0)], boots)
	poly(ci, [Vector2(-6, -73), Vector2(7, -73), Vector2(6, -46), Vector2(-5, -46)], o.get("duster", shirt))
	poly(ci, [Vector2(1, -72), Vector2(7, -72), Vector2(6, -50), Vector2(1, -50)], o["vest"])
	ci.draw_rect(Rect2(-6, -49, 13, 3), Color("6b4226"))
	poly(ci, [Vector2(3, -47), Vector2(8, -47), Vector2(8, -37), Vector2(4, -37)], Color("5a3520"))
	ci.draw_rect(Rect2(-1, -77, 4, 5), skin.darkened(0.2))
	ci.draw_circle(Vector2(2, -81), 6, skin)
	ci.draw_rect(Rect2(6.5, -82, 2.5, 2), skin)
	if o.get("mustache", false) or o.get("beard", false):
		ci.draw_rect(Rect2(4, -79, 4, 1.6), o["hair"])
	if o.get("long_hair", false):
		poly(ci, [Vector2(-5, -86), Vector2(1, -86), Vector2(0, -70), Vector2(-6, -70)], o["hair"])
	var hat: Color = o["hat"]
	poly(ci, [Vector2(-10, -86.5), Vector2(15, -86.5), Vector2(14, -84.5), Vector2(-9, -84.5)], hat.darkened(0.2))
	poly(ci, [Vector2(-4, -86), Vector2(8, -86), Vector2(7, -95), Vector2(-3, -95)], hat)
	ci.draw_rect(Rect2(-4, -88.5, 12, 2), o["band"])
	var e := ease(clampf(draw_p, 0.0, 1.0), 0.6)
	var sh := Vector2(1, -70)
	var el := Vector2(4, -58).lerp(Vector2(10, -66), e)
	var hd := Vector2(6, -50).lerp(Vector2(20, -66), e)
	var sleeve := o.get("duster", shirt) as Color
	limb(ci, sh, el, 4.5, sleeve)
	limb(ci, el, hd, 4.0, sleeve)
	ci.draw_circle(hd, 2.2, skin)
	if draw_p > 0.3:
		ci.draw_rect(Rect2(hd.x, hd.y - 2.2, 10, 2.0), Color("4a4d55"))
	reset_xf(ci)


static func draw_hand_closeup(ci: CanvasItem, t: float, o: Dictionary) -> void:
	# blurred street backdrop
	for i in 5:
		ci.draw_rect(Rect2(0, i * 14, 480, 15), SKY[i + 1])
	var blur := [Color("9a7a5c"), Color("8a6a4c"), Color("a48466"), Color("7e6048"), Color("98785a")]
	for i in 5:
		ci.draw_rect(Rect2(i * 100 - 10, 50 + (i % 2) * 8, 104, 70), blur[i])
	ci.draw_rect(Rect2(0, 112, 480, 160), Color("c9a477"))
	ci.draw_rect(Rect2(0, 112, 480, 6), Color("b4916a"))
	var brng := RandomNumberGenerator.new()
	brng.seed = 5
	for i in 40:
		ci.draw_circle(Vector2(brng.randf_range(0, 480), brng.randf_range(125, 270)), brng.randf_range(2, 6), Color("d8b88a") if i % 2 else Color("b8946a"))
	# far-away blurry opponent
	ci.draw_rect(Rect2(98, 78, 14, 36), Color("4a3a30"))
	ci.draw_circle(Vector2(105, 74), 6, Color("4a3a30"))
	ci.draw_rect(Rect2(94, 69, 22, 3), Color("3a2c24"))
	# thigh / trousers
	var pants: Color = o["pants"]
	poly(ci, [Vector2(150, 160), Vector2(480, 140), Vector2(480, 270), Vector2(180, 270)], pants)
	poly(ci, [Vector2(150, 160), Vector2(210, 156), Vector2(240, 270), Vector2(180, 270)], pants.lightened(0.1))
	poly(ci, [Vector2(420, 143), Vector2(480, 140), Vector2(480, 270), Vector2(450, 270)], pants.darkened(0.2))
	for i in 6:
		ci.draw_line(Vector2(260 + i * 30, 175), Vector2(280 + i * 30, 270), pants.darkened(0.08), 1.0)
	# gun belt
	var leather := Color("6b4226")
	poly(ci, [Vector2(140, 140), Vector2(480, 116), Vector2(480, 142), Vector2(146, 166)], leather)
	poly(ci, [Vector2(140, 140), Vector2(480, 116), Vector2(480, 120), Vector2(141, 144)], leather.lightened(0.2))
	for i in 14:
		var bx := 160.0 + i * 22.0
		if bx > 250 and bx < 350:
			continue
		var by := 139.0 - (bx - 140.0) * 0.07
		ci.draw_rect(Rect2(bx, by - 8, 9, 14), Color("d6a84a"))
		ci.draw_rect(Rect2(bx, by - 8, 3, 14), Color("f0cf7a"))
		ci.draw_rect(Rect2(bx, by - 11, 9, 4), Color("b07a3a"))
		ci.draw_rect(Rect2(bx - 2, by - 2, 13, 6), leather.darkened(0.1))
	# holster
	poly(ci, [Vector2(262, 128), Vector2(350, 122), Vector2(372, 270), Vector2(300, 270)], Color("7a4a2a"))
	poly(ci, [Vector2(262, 128), Vector2(282, 127), Vector2(316, 270), Vector2(300, 270)], Color("94603a"))
	poly(ci, [Vector2(335, 123), Vector2(350, 122), Vector2(372, 270), Vector2(356, 270)], Color("5e3820"))
	for i in 14:
		var k := i / 14.0
		ci.draw_rect(Rect2(lerpf(268, 306, k), lerpf(134, 266, k), 2, 2), Color("d9b07a"))
		ci.draw_rect(Rect2(lerpf(344, 364, k), lerpf(130, 266, k), 2, 2), Color("d9b07a"))
	# revolver grip + hammer
	poly(ci, [Vector2(282, 128), Vector2(330, 124), Vector2(336, 84), Vector2(300, 74), Vector2(284, 92)], Color("5a3520"))
	poly(ci, [Vector2(288, 120), Vector2(300, 119), Vector2(308, 82), Vector2(300, 78), Vector2(292, 92)], Color("8a5a38"))
	for i in 4:
		ci.draw_line(Vector2(300 + i * 7, 84 + i * 2), Vector2(296 + i * 8, 120), Color("4a2a18"), 1.0)
	poly(ci, [Vector2(326, 124), Vector2(356, 122), Vector2(352, 100), Vector2(334, 92)], Color("6c6f78"))
	poly(ci, [Vector2(326, 124), Vector2(334, 123), Vector2(338, 96), Vector2(334, 92)], Color("a6aab4"))
	poly(ci, [Vector2(334, 92), Vector2(346, 70), Vector2(354, 74), Vector2(350, 96)], Color("4a4d55"))
	# hovering hand, fingers twitching
	var hand_y := sin(t * 1.7) * 2.0
	var hc := Vector2(300, 40 + hand_y)
	var skin: Color = o["skin"]
	var sd := skin.darkened(0.2)
	var sl := skin.lightened(0.14)
	poly(ci, [Vector2(470, -10), Vector2(480, -10), Vector2(480, 30), Vector2(380, 40 + hand_y), Vector2(360, 10 + hand_y)], o["shirt"])
	poly(ci, [Vector2(372, 6 + hand_y), Vector2(392, 0 + hand_y), Vector2(400, 40 + hand_y), Vector2(380, 44 + hand_y)], Color(o["shirt"]).darkened(0.25))
	poly(ci, [hc + Vector2(80, -38), hc + Vector2(92, -6), hc + Vector2(46, 26), hc + Vector2(30, -4)], skin)
	poly(ci, [hc + Vector2(-24, 6), hc + Vector2(40, -14), hc + Vector2(58, 26), hc + Vector2(-6, 46)], skin)
	poly(ci, [hc + Vector2(30, 16), hc + Vector2(58, 26), hc + Vector2(-6, 46), hc + Vector2(-2, 36)], sd)
	poly(ci, [hc + Vector2(-20, 6), hc + Vector2(36, -12), hc + Vector2(36, -6), hc + Vector2(-16, 12)], sl)
	for i in 4:
		var tw := sin(t * 9.0 + i * 1.3) * (2.0 if i == 0 else 1.0)
		var root := hc + Vector2(-20 + i * 16, 14 + i * 6)
		var mid := root + Vector2(-14 + i * 2, 18 + tw)
		var tip := mid + Vector2(-2, 14 + tw)
		limb(ci, root, mid, 10.0, skin, sd)
		limb(ci, mid, tip, 8.5, skin, sd)
		ci.draw_rect(Rect2(tip.x - 3, tip.y + 1, 5, 3), sl.darkened(0.05))
		ci.draw_line(mid + Vector2(-4, 0), mid + Vector2(3, -1), sd.darkened(0.15), 1.0)
	limb(ci, hc + Vector2(-20, 4), hc + Vector2(-40, 18), 10.0, skin, sd)
	limb(ci, hc + Vector2(-40, 18), hc + Vector2(-48, 34), 8.0, skin, sd)


# ------------------------------------------------------- anatomy cutaway

const TISSUE_H := 190
const LAYERS := [
	{"name": "EPIDERMIS", "y": 18},
	{"name": "DERMIS", "y": 52},
	{"name": "BLOOD VESSELS", "y": 81},
	{"name": "FAT", "y": 104},
	{"name": "MUSCLE", "y": 150},
]


static func tissue_tex() -> ImageTexture:
	if _tissue_tex:
		return _tissue_tex
	var w := 480
	var h := TISSUE_H
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2024
	var ep := PackedFloat32Array()
	ep.resize(w)
	for x in w:
		ep[x] = 34.0 + 2.5 * sin(x * 0.13)
	# base fills by layer
	for y in h:
		for x in w:
			var c: Color
			if y < 3:
				c = Color("d8b07a") if (x + y) % 3 else Color("b98d58")
			elif y < ep[x]:
				c = Color("a94c66")
			elif y < ep[x] + 2:
				c = Color("f2dcd2")
			elif y < 74:
				c = Color("c66b78")
				if rng.randf() < 0.12:
					c = Color("b85a6a")
			elif y < 88:
				c = Color("6e1222")
			elif y < 90:
				c = Color("d99aa0")
			elif y < 120:
				c = Color("c9787c")
			elif y < 123:
				c = Color("eedfd6") if rng.randf() < 0.8 else Color("d9b0b0")
			else:
				var row := (y - 123) % 9
				if row == 0:
					c = Color("5e1520")
				elif row == 1:
					c = Color("cf5a52")
				elif row == 8:
					c = Color("86262c")
				else:
					c = Color("9c3036") if (x + (y - 123) / 9 * 2) % 3 == 0 else Color("b23c3e")
			c = c.lightened(rng.randf_range(-0.03, 0.03))
			img.set_pixel(x, y, c)
	# epidermis cells
	var row_i := 0
	var cy := 8.0
	while cy < 34.0:
		var r := lerpf(6.0, 4.2, (cy - 8.0) / 26.0)
		var cx := 4.0 + (row_i % 2) * r
		while cx < w + 4:
			var top := Color("e59bb0").lerp(Color("c76a86"), (cy - 8.0) / 26.0)
			_fill_circle(img, cx, cy, r, Color("9c4660"), ep)
			_fill_circle(img, cx - 0.3, cy - 0.3, r - 1.3, top, ep)
			_fill_circle(img, cx - 1.5, cy - 1.5, 1.4, top.lightened(0.35), ep)
			_fill_circle(img, cx + 0.5, cy + 0.5, 1.0, top.darkened(0.3), ep)
			cx += r * 2.0
		cy += r * 1.75
		row_i += 1
	# capillary loops hanging into the dermis
	var x0 := 0.0
	while x0 < w:
		var crest := x0 + 36.0
		var top_y := int(34.0 + 2.5 * sin(crest * 0.13)) + 4
		for yy in range(top_y, 68):
			for dx in [-4, -3, 3, 4]:
				_px(img, int(crest) + dx, yy, Color("7c1426"))
			_px(img, int(crest) - 2, yy, Color("a52438"))
		for dx in range(-4, 5):
			_px(img, int(crest) + dx, top_y, Color("7c1426"))
			_px(img, int(crest) + dx, top_y + 1, Color("7c1426"))
		x0 += 48.3
	# nerves (gold) with nodes
	_line(img, Vector2(20, 70), Vector2(170, 58), Color("d9b443"))
	_line(img, Vector2(20, 71), Vector2(170, 59), Color("a8862a"))
	_line(img, Vector2(300, 62), Vector2(470, 70), Color("d9b443"))
	_line(img, Vector2(300, 63), Vector2(470, 71), Color("a8862a"))
	for n in [Vector2(95, 64), Vector2(390, 66)]:
		for dy in range(-3, 4):
			for dx in range(-3 + absi(dy), 4 - absi(dy)):
				_px(img, int(n.x) + dx, int(n.y) + dy, Color("f0d878") if dx + dy < 0 else Color("c9a43a"))
	# sweat gland
	_fill_circle(img, 230, 60, 6, Color("8a2a3a"), null)
	_fill_circle(img, 230, 60, 4, Color("e08a6a"), null)
	_fill_circle(img, 229, 59, 1.5, Color("f4c2a0"), null)
	# blood vessel band: packed red cells
	for i in 520:
		var px := rng.randf_range(0, w)
		var py := rng.randf_range(76, 87)
		_fill_circle(img, px, py, rng.randf_range(1.0, 1.8), Color("c2303e"), null)
		_px(img, int(px) - 1, int(py) - 1, Color("e05a5e"))
	# fat: voronoi cells
	var sites: Array[Vector2] = []
	for i in 60:
		sites.append(Vector2(rng.randf_range(-6, w + 6), rng.randf_range(88, 122)))
	for y in range(90, 120):
		for x in w:
			var p := Vector2(x, y)
			var d1 := 1e9
			var d2 := 1e9
			var best := Vector2.ZERO
			for s in sites:
				var d := p.distance_to(s)
				if d < d1:
					d2 = d1
					d1 = d
					best = s
				elif d < d2:
					d2 = d
			var c: Color
			if d2 - d1 < 1.6:
				c = Color("c9787c")
			else:
				var rel := p - best
				if rel.x + rel.y < -6.0:
					c = Color("f2d885")
				elif rel.x + rel.y > 7.0:
					c = Color("c9982f")
				else:
					c = Color("e3b748")
			img.set_pixel(x, y, c)
	# sparse green-grey specks in muscle
	for i in 90:
		var px := rng.randi_range(0, w - 3)
		var py := rng.randi_range(126, h - 2)
		_px(img, px, py, Color("6f8a62"))
		_px(img, px + 1, py, Color("8faa80"))
	_tissue_tex = ImageTexture.create_from_image(img)
	return _tissue_tex


static func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)


static func _fill_circle(img: Image, cx: float, cy: float, r: float, c: Color, clip_bottom) -> void:
	for y in range(int(cy - r - 1), int(cy + r + 2)):
		for x in range(int(cx - r - 1), int(cx + r + 2)):
			if Vector2(x + 0.5 - cx, y + 0.5 - cy).length() <= r:
				if clip_bottom != null and x >= 0 and x < img.get_width() and y >= clip_bottom[x]:
					continue
				if clip_bottom != null and y < 3:
					continue
				_px(img, x, y, c)


static func _line(img: Image, a: Vector2, b: Vector2, c: Color) -> void:
	var n := int(a.distance_to(b))
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		_px(img, int(p.x), int(p.y + sin(p.x * 0.08) * 2.0), c)


static func draw_bullet(ci: CanvasItem, tip: Vector2, blood: float) -> void:
	set_xf(ci, tip, 1.5)
	var x := 0.0
	var y := 0.0
	poly(ci, [Vector2(x - 7, y - 38), Vector2(x + 7, y - 38), Vector2(x + 7, y - 14), Vector2(x + 4, y - 5), Vector2(x, y), Vector2(x - 4, y - 5), Vector2(x - 7, y - 14)], Color("c98d3a"))
	poly(ci, [Vector2(x - 7, y - 38), Vector2(x - 3, y - 38), Vector2(x - 3, y - 6), Vector2(x - 4, y - 5), Vector2(x - 7, y - 14)], Color("f0cf7a"))
	poly(ci, [Vector2(x + 3, y - 38), Vector2(x + 7, y - 38), Vector2(x + 7, y - 14), Vector2(x + 4, y - 5), Vector2(x + 3, y - 4)], Color("8b5a22"))
	ci.draw_rect(Rect2(x - 7, y - 28, 14, 2), Color("7a4a1a"))
	for i in 3:
		ci.draw_rect(Rect2(x - 5 + i * 4, y - 28, 2, 1), Color("f0cf7a"))
	if blood > 0.0:
		var b := clampf(blood, 0.0, 1.0)
		ci.draw_rect(Rect2(x - 5, y - 20 - 14 * b, 2, 12 * b + 6), BLOOD)
		ci.draw_rect(Rect2(x + 1, y - 16 - 10 * b, 3, 10 * b + 8), BLOOD_D)
		ci.draw_rect(Rect2(x - 2, y - 9, 3, 5), BLOOD)
	reset_xf(ci)
