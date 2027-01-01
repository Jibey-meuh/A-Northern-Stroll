class_name Rendu extends Node3D
## RENDU 3D. Lit le monde, ne le modifie jamais. Le décor est regroupé par bloc et par modèle, seulement autour du joueur.

const B := Monde.B
const SOUPLES := {"arbre": 1.0, "sapin": 1.0, "herbe": 1.6, "fleur": 1.3, "navet1": 1.0, "navet2": 1.0, "navet3": .6}
const PLATS := ["labour", "sol", "tonte", "gravats", "fleur", "champi", "paroi"]
const LOIN := 45.0               ## au-delà, copains et monstres ne sont pas dessinés
const SOLIDES_HAUTS := ["arbre", "sapin", "ronce", "menhir", "rocher", "paroi", "entree"]

var w: Monde; var ciel := Ciel.new(); var cam := Camera3D.new()
var quart := 0; var lacet := PI / 4; var incl := 0.0; var horizon := false
var suivi := 0.0                 ## vue rapprochée : angle ajouté aux quarts de tour pour passer derrière le joueur
var _cap := NAN; var _quart := 0  ## dernière direction de marche, à rejoindre même après l'arrêt ; oubliée si on tourne la vue au bouton
var _blocs := {}                 ## Vector2i -> {n: Node3D, lots: {modèle: MultiMesh}, place: {case: [modèle, index, souplesse, type]}, vivant}
var _sales := {}; var _hauteurs := {}; var _effets := []
var _mat_sol := StandardMaterial3D.new(); var _mat := ShaderMaterial.new(); var _eau := MeshInstance3D.new(); var _mat_perso := StandardMaterial3D.new()
var _persos := {}; var _betes := {}; var _flammes := {}; var _lampes: Array[OmniLight3D] = []; var _curseur := MeshInstance3D.new()
var _vols := []; var _part := {}; var _papillons := []; var _tic := 0.0; var _tic_etabli := 0.0; var _traits := []; var _mat_trait := StandardMaterial3D.new(); var t := 0.0
var rafale := 0.0; var _phase := 0.0   ## coup de vent qui retombe vite ; balancement des arbres cumulé
signal ramasse(k: String)

func _ready() -> void:
	add_child(ciel); cam.fov = 24; cam.near = .5; cam.far = 400; add_child(cam); cam.make_current()
	for m in [_mat_sol, _mat_perso]: m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.roughness = 1; m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	# silhouette visible derrière les arbres et les murs
	_mat_perso.stencil_mode = BaseMaterial3D.STENCIL_MODE_XRAY; _mat_perso.stencil_color = Color("b9a6e0")
	_mat.shader = load("res://code/decor.gdshader")
	var p := PlaneMesh.new(); p.size = Vector2(700, 700); _eau.mesh = p; _eau.position.y = -.2; _eau.cast_shadow = 0; var me := ShaderMaterial.new(); me.shader = load("res://code/eau.gdshader"); _eau.material_override = me; add_child(_eau)
	for i in 3: var l := OmniLight3D.new(); l.omni_range = 7 if i < 2 else 5; l.light_color = Color("ff9a4c") if i < 2 else Color("ffd9a0"); l.omni_attenuation = 1.2; l.light_specular = 0; add_child(l); _lampes.append(l)
	var q := TorusMesh.new(); q.inner_radius = .56; q.outer_radius = .68; q.rings = 4; q.ring_segments = 4; _curseur.mesh = q; _curseur.scale.y = .2; _curseur.rotation.y = PI / 4; _curseur.cast_shadow = 0
	var mc := StandardMaterial3D.new(); mc.shading_mode = 0; mc.no_depth_test = true; mc.transparency = 1; mc.disable_fog = true; _curseur.material_override = mc; add_child(_curseur); _curseur.visible = false
	for k in [["feuilles", "84c766", 9], ["copeaux", "c98d5c", 7], ["eclats", "b9bbcd", 7], ["poussiere", "efe0bd", 6], ["etoiles", "ffe08a", 12], ["coeurs", "ff8fa8", 6], ["tourbillon", "9fd67a", 18], ["magie", "c9b6ff", 9], ["braises", "ff9a4c", 5]]: _part[k[0]] = _particules(k[1], k[2], k[0])
	var tb: CPUParticles3D = _part.tourbillon; tb.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING; tb.emission_ring_axis = Vector3.UP; tb.emission_ring_radius = .9; tb.emission_ring_inner_radius = .6; tb.emission_ring_height = .5
	tb.lifetime = 1.3; tb.spread = 10; tb.gravity = Vector3(0, 1.4, 0); tb.tangential_accel_min = 7; tb.tangential_accel_max = 10; tb.radial_accel_min = -7; tb.radial_accel_max = -5; tb.explosiveness = .7
	_mat_trait.vertex_color_use_as_albedo = true; _mat_trait.vertex_color_is_srgb = true; _mat_trait.shading_mode = 0
	for i in 7:   # papillons le jour, lucioles la nuit
		var n := Node3D.new(); var mm := StandardMaterial3D.new(); mm.shading_mode = 0; mm.cull_mode = 2; var ailes := []
		for s in [-1, 1]: var a := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(.11, .01, .13); a.mesh = b; a.material_override = mm; a.cast_shadow = 0; var g := Node3D.new(); a.position.x = s * .06; g.add_child(a); n.add_child(g); ailes.append(g)
		add_child(n); _papillons.append({"n": n, "a": ailes, "m": mm, "p": Vector2.ZERO, "c": Color(["fff6e0", "ffd76e", "f7a6c0", "9fd8ff"][i % 4]), "h": i * 1.7})

func _particules(col: String, n: int, genre: String) -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.emitting = false; p.one_shot = true; p.amount = n; p.explosiveness = .95; p.lifetime = 1.5 if genre == "feuilles" else .6; p.local_coords = false
	var m := BoxMesh.new(); m.size = Vector3(.11, .03, .09) if genre in ["feuilles", "tourbillon"] else Vector3.ONE * (.11 if genre == "poussiere" else .08); p.mesh = m
	var mt := StandardMaterial3D.new(); mt.albedo_color = Color(col); mt.shading_mode = 0 if genre in ["etoiles", "coeurs", "magie", "braises"] else 1; p.material_override = mt; p.cast_shadow = 0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = .45 if genre == "feuilles" else .15; p.direction = Vector3.UP; p.spread = 70; p.initial_velocity_min = .6; p.initial_velocity_max = 1.0 if genre == "feuilles" else 2.4
	p.gravity = Vector3(.3, -1.6, 0) if genre == "feuilles" else Vector3(0, .6, 0) if genre in ["poussiere", "coeurs", "magie", "braises"] else Vector3(0, -6, 0); p.angular_velocity_min = -300; p.angular_velocity_max = 300; p.angle_max = 360
	var c := Curve.new(); c.add_point(Vector2(0, 1)); c.add_point(Vector2(.6, .9)); c.add_point(Vector2(1, 0)); p.scale_amount_curve = c; add_child(p); return p
func poussiere(genre: String, p: Vector2, haut := .3) -> void: var q: CPUParticles3D = _part[genre]; q.position = pos3(p, haut); q.restart(); q.emitting = true

func charger(m: Monde) -> void:
	if w and w.change.is_connected(_case_change): w.change.disconnect(_case_change)
	w = m; w.change.connect(_case_change); _hauteurs.clear(); _effets.clear(); _sales.clear()
	for b in _blocs.values(): b.n.queue_free()
	_blocs.clear()
	for L in [_persos, _betes, _flammes]:
		for v in L.values(): (v.g if v is Dictionary else v).queue_free()
		L.clear()
	for v in _vols: v.n.queue_free()
	_vols.clear()
	for v in _traits: v.n.queue_free()
	_traits.clear()
func _case_change(c: Vector2i) -> void: _sales[Monde.bloc_de(c)] = true
func tout_salir() -> void: for k in _blocs: _sales[k] = true

# ---------- terrain ----------
## Hauteurs des 17 x 17 coins d'un bloc : relief doux, aplati au village et au cercle de pierres, plage près de l'eau
func _haut(k: Vector2i) -> PackedFloat32Array:
	if _hauteurs.has(k): return _hauteurs[k]
	var H := PackedFloat32Array(); H.resize((B + 1) * (B + 1)); const R := 4; const L := B + 2 * R + 1
	if k.x >= (Monde.DX - Monde.DPAS / 2) >> 4: _hauteurs[k] = H; return H   # sous terre, tout est plat
	var G := Monde.grille(k, 8, w.graine + 3); var mil := Vector2(k * B) + Vector2(8, 8); var pres := w.clairs.filter(func(l): return l[0].distance_to(mil) < 30)
	var S := PackedByteArray(); S.resize(L * L); var o := k * B - Vector2i(R, R); var eau := false
	for y in L: for x in L: if w.sol(o + Vector2i(x, y)) == 1: S[y * L + x] = 1; eau = true
	for y in B + 1:
		for x in B + 1:
			var X := x + R; var Y := y + R; var n := S[Y * L + X] + S[Y * L + X - 1] + S[(Y - 1) * L + X] + S[(Y - 1) * L + X - 1]; var dist := 9.0
			if eau and n == 0: for b in range(-R, R): for a in range(-R, R): if S[(Y + b) * L + X + a]: dist = minf(dist, maxf(a if a >= 0 else -a - 1, b if b >= 0 else -b - 1))
			var gx := k.x * B + x; var gy := k.y * B + y; var plat := 1.0; for l in pres: plat = minf(plat, maxf(0, (l[0].distance_to(Vector2(gx, gy)) - l[1] + 1) / 5))
			H[y * (B + 1) + x] = -1.1 if n == 4 else -.28 if n > 0 else ((G[y * 17 + x] * 1.5 - .2) * plat + .12 + (.25 if gy < w.front(gx) else 0.0)) * minf(1, dist / 3.2)
	_hauteurs[k] = H; return H
func altitude(p: Vector2) -> float:
	var c := Monde.case_de(p); var H := _haut(Monde.bloc_de(c)); var x := c.x & 15; var y := c.y & 15; var u := p.x - c.x; var v := p.y - c.y; var i := y * (B + 1) + x
	var a := H[i]; var b := H[i + 1]; var d := H[i + B + 1]; var e := H[i + B + 2]; var s := w.sol(c)
	return (a + (b - a) * u + (d - a) * v if u + v < 1 else e + (d - e) * (1 - u) + (b - e) * (1 - v)) + (.06 if s == 4 else .04 if s == 2 else 0.0)
func pos3(p: Vector2, h := 0.0) -> Vector3: return Vector3(p.x, altitude(p) + h, p.y)

static var TONS := {"herbe": ["86c463", "94d06e", "79b858"], "foret": ["4c8a66", "568f6c", "437c5d"], "chemin": ["e3c68e", "d8b97f", "dcc088"], "sable": ["f1dca6", "ead29a", "f4e2b2"], "dalle": ["6d6690", "746d98", "676089"], "vide": ["1b1430", "1b1430", "1b1430"], "fond": ["58a9ae", "4f9fa8", "58a9ae"]}
static func _static_init() -> void: for k in TONS: TONS[k] = TONS[k].map(func(c): return Color(c))
func _terrain(k: Vector2i) -> MeshInstance3D:
	var H := _haut(k); var P := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var coins := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]
	var G := Monde.grille(k, 8, 8)
	for y in B:
		for x in B:
			var gx := k.x * B + x; var gy := k.y * B + y; var s := w.sol(Vector2i(gx, gy)); var q := coins.map(func(c): return Vector3(x + c.x, H[(y + c.y) * (B + 1) + x + c.x], y + c.y)); var mn := minf(minf(q[0].y, q[1].y), minf(q[2].y, q[3].y))
			for n in 2:
				var r := Monde.h(gx, gy, 20 + n); var nom := "dalle" if s == 5 else "vide" if s == 6 else ("fond" if mn < -1 else "sable") if s == 1 else "chemin" if s == 3 else "sable" if mn < -.2 else "foret" if gy + sin(gx * .9) * 1.2 < w.front(gx) + 1 else "herbe"
				var c: Color = TONS[nom][int(r * 2.999)]
				if nom == "herbe" or nom == "foret": c.h += (G[y * 17 + x] - .5) * .05; c.v += (r - .5) * .035
				var tr: Array = [q[0], q[1], q[2]] if n == 0 else [q[1], q[3], q[2]]; var nn: Vector3 = (tr[2] - tr[0]).cross(tr[1] - tr[0]).normalized()
				for v in tr: P.append(v); N.append(nn); C.append(c)
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = P; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_COLOR] = C; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var i := MeshInstance3D.new(); i.mesh = m; i.material_override = _mat_sol; i.cast_shadow = 0; return i

# ---------- décor ----------
func _remplir(k: Vector2i) -> void:
	var b: Dictionary
	if _blocs.has(k): b = _blocs[k]
	else: b = {"n": Node3D.new(), "lots": {}, "place": {}, "vivant": false, "etablis": []}; b.n.position = Vector3(k.x * B, 0, k.y * B); b.n.add_child(_terrain(k)); add_child(b.n); _blocs[k] = b
	var L := {}; b.place = {}; b.vivant = false; b.etablis = []
	for y in B:
		for x in B:
			var c := k * B + Vector2i(x, y); var s := w.sol(c); var o := w.objet(c)
			if s == 2: _plus(L, b, "labour", c, 0, 1, -.04, false)
			elif s == 4: _plus(L, b, "sol", c, 0, 1, -.06, false)
			if o == "": if w.brut(c) != "": b.vivant = true
			if o == "": continue
			var d: Dictionary = Donnees.OBJ[o]; if d.has("regrow") or d.has("crop"): b.vivant = true
			if Donnees.ETABLIS.has(o): b.etablis.append([c, o])
			var droit := d.has("built") or o in ["autel", "rune", "entree", "sortie", "coffre", "coffre_ouvert", "paroi"]; var r := 0.0 if droit else Monde.h(c.x, c.y, 31) * TAU
			if (o == "porte" or o == "cloture") and (_bati(c + Vector2i.UP) or _bati(c + Vector2i.DOWN)) and not (_bati(c + Vector2i.LEFT) or _bati(c + Vector2i.RIGHT)): r = PI / 2
			_plus(L, b, {"portail": "ronce", "souche2": "souche"}.get(o, o) + (str(w.stade(c)) if d.has("crop") else ""), c, r, 1.0 if droit else .85 + Monde.h(c.x, c.y, 32) * .35, 0, true)
	for n in b.lots: if not L.has(n): b.lots[n].visible = false
	for n in L:
		var mi: MultiMeshInstance3D = b.lots.get(n)
		if not mi: mi = MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = Modeles.maillage(n); mi.multimesh = mm; mi.material_override = _mat; mi.cast_shadow = 0 if n in PLATS or n == "herbe" or n.begins_with("navet") else 1; b.n.add_child(mi); b.lots[n] = mi
		mi.visible = true; mi.multimesh.instance_count = L[n].size()
		for i in L[n].size(): mi.multimesh.set_instance_transform(i, L[n][i]); mi.multimesh.set_instance_color(i, Color.WHITE); mi.multimesh.set_instance_custom_data(i, _custom(n, 0, 0))
func _custom(n: String, x: float, z: float) -> Color: return Color(x, SOUPLES.get(n, 0.0), z, 1.0 if n in SOLIDES_HAUTS else 2.0 if n == "mur" or n == "porte" else 0.0)
func _plus(L: Dictionary, b: Dictionary, n: String, c: Vector2i, r: float, e: float, dy: float, suivi: bool) -> void:
	if not L.has(n): L[n] = []
	if suivi: b.place[c] = [n, L[n].size()]
	L[n].append(Transform3D(Basis(Vector3.UP, r).scaled(Vector3.ONE * e), Vector3((c.x & 15) + .5, altitude(Monde.centre(c)) + dy, (c.y & 15) + .5)))
func _bati(c: Vector2i) -> bool: return w.brut(c) in ["mur", "porte", "cloture"]

## Petites réactions du décor. genre : "coup" (l'arbre tremble), "rebond" (objet posé), "frole" (herbe traversée) ; retard en secondes
func reagir(c: Vector2i, genre: String, sens := 1.0, retard := 0.0) -> void:
	for e in _effets: if e.c == c and e.g == genre and genre == "frole" and e.t < .5: return
	_effets.append({"c": c, "g": genre, "t": -retard, "s": sens})
func _animer_decor(dt: float) -> void:
	for i in range(_effets.size() - 1, -1, -1):
		var e: Dictionary = _effets[i]; e.t += dt; if e.t < 0: continue
		var b = _blocs.get(Monde.bloc_de(e.c)); var fini: bool = e.t > .9
		if fini: _effets.remove_at(i)
		if not b or not b.place.has(e.c): continue
		var p: Array = b.place[e.c]; var x := 0.0; var z := 0.0; var q := exp(-5.0 * e.t)
		if not fini: match e.g:
			"coup": x = sin(e.t * 34) * .13 * q * e.s; z = -sin(e.t * 30) * .07 * q
			"rebond": z = -cos(e.t * 20) * .45 * q
			"frole": x = sin(e.t * 12) * .5 * q * e.s
		b.lots[p[0]].multimesh.set_instance_custom_data(p[1], _custom(p[0], x, z))

# ---------- personnages ----------
func _maille(n: String, parent: Node3D, p := Vector3.ZERO, teinte := "", m: Material = null) -> MeshInstance3D: var i := MeshInstance3D.new(); i.mesh = Modeles.maillage(n, teinte); i.material_override = m if m else _mat_perso; i.position = p; parent.add_child(i); return i
## Corps d'animal d'un joueur transformé, avec son bonnet
func _animal(g: Node3D, forme: String, col: String) -> Dictionary:
	var b := Node3D.new(); g.add_child(b); _maille(forme, b); _maille("s_bonnet", b, Vector3(0, .82, .4), col); var L := []
	for p in [Vector3(-.2, .28, .26), Vector3(.2, .28, .26), Vector3(-.2, .28, -.38), Vector3(.2, .28, -.38)]: L.append(_maille("s_patte", b, p))
	return {"b": b, "pattes": L}
func _joueur_animal(P: Dictionary, j: Dictionary) -> void:
	var fonce: bool = j.fonce > 0; var v := 24.0 if fonce else 15.0; var b: Node3D = P.animal.b; var m := 1.0 if j.marche or fonce else 0.0
	for i in 4: P.animal.pattes[i].rotation.x = sin(t * v + (0.0 if i in [0, 3] else PI)) * .8 * m
	b.position = Vector3(0, absf(sin(t * v)) * .08 * m, 0); b.rotation = Vector3(.16 if fonce else sin(t * v) * .05 * m, 0, 0 if m else sin(t * 1.6 + P.ph) * .02)
	var r := 1 + sin(t * 2.4 + P.ph) * .015; b.scale = Vector3(2 - r, r, 1.12 if fonce else 1.0); _rouler(b, j.roule, .5)
## Galipette autour du milieu du corps
func _rouler(b: Node3D, reste: float, mil: float) -> void:
	if reste <= 0: return
	var a := (1 - reste / Donnees.ESQUIVE.t) * TAU; b.rotation = Vector3(a, 0, 0); b.position = Vector3(0, mil - mil * cos(a) + .12 * sin(a / 2), -mil * sin(a))
## j : Dictionary {id, p, a, c, epee, marche, coup, touche, ko, forme, roule, fonce}
func _joueur(j: Dictionary, dt: float) -> void:
	var P = _persos.get(j.id)
	if P and P.c != j.c: P.g.queue_free(); P = null
	if not P:
		var g := Node3D.new(); var b := Node3D.new(); g.add_child(b); var col: String = Modeles.COULEURS[clampi(j.c, 0, 5)]; add_child(g); var main := Node3D.new(); b.add_child(main)
		P = {"g": g, "b": b, "c": j.c, "e": -1, "eq": 0, "pieces": [], "jg": _maille("jambe", b, Vector3(-.12, .22, 0)), "jd": _maille("jambe", b, Vector3(.12, .22, 0)), "corps": _maille("corps", b, Vector3.ZERO, col), "tete": _maille("tete", b, Vector3(0, .68, 0), col), "main": main, "lame": null, "pas": 0.0, "ph": randf() * 9, "f": "", "animal": null, "n": -9.0}; _persos[j.id] = P
	if P.f != j.forme:
		P.f = j.forme; P.n = t; P.b.visible = j.forme == ""; if P.animal: P.animal.b.queue_free(); P.animal = null
		if j.forme != "": P.animal = _animal(P.g, j.forme, Modeles.COULEURS[clampi(j.c, 0, 5)])
	var ne: float = t - P.n; var gr := 1 - exp(-6 * ne) * cos(ne * 15) * .8; P.g.scale = Vector3(2 - gr, gr, 2 - gr) if ne < 1 else Vector3.ONE   # rebond en changeant de forme
	if P.e != j.epee: P.e = j.epee; if P.lame: P.lame.queue_free()
	if not is_instance_valid(P.lame) or P.lame.is_queued_for_deletion(): P.lame = _maille(Donnees.LAMES[clampi(j.epee, 0, Donnees.LAMES.size() - 1)], P.main)
	if P.eq != j.get("equip", 0): P.eq = j.equip; _habiller(P)
	var s := sin(t * 13) if j.marche else 0.0; P.g.position = pos3(j.p); P.g.rotation.y = lerp_angle(P.g.rotation.y, j.a, minf(1, dt * 16))
	P.jg.rotation.x = s * .9; P.jd.rotation.x = -s * .9; P.b.position.y = absf(s) * .07; var r := 1 + sin(t * 2.4 + P.ph) * .015 - (absf(cos(t * 13)) - .5) * (.07 if j.marche else 0.0)
	P.corps.scale = Vector3(2 - r, r, 2 - r); P.tete.position.y = .68 * r; P.tete.rotation = Vector3(0, 0 if j.marche else sin(t * .7 + P.ph) * .22, s * .07)   # respire et regarde autour de lui
	P.b.rotation.x = -1.45 if j.ko else 0.0; if j.ko: P.b.position.y = .2
	_rouler(P.b, j.roule, .45); if P.animal: _joueur_animal(P, j)
	var k: float = j.coup; P.main.rotation = Vector3(.1 if k > 0 else -.7, 1.7 - (1 - k) * 3.3 if k > 0 else .1, 0); P.main.position = Vector3(.3 - ((1 - k) * .25 if k > 0 else 0.0), .45, .08)
	P.g.visible = not (j.touche and int(t * 14) % 2 == 1); P.vu = t
	if j.marche and not j.ko:
		P.pas += dt
		if P.pas > (.11 if j.fonce > 0 else .24): P.pas = 0.0; pas.emit(j.id, j.p)
signal pas(id, p: Vector2)
## Armure, casque et sabots portés : 2 bits par pièce (voir Jeu.tenue)
func _habiller(P: Dictionary) -> void:
	for n in P.pieces: n.queue_free()
	P.pieces = []; var a: int = P.eq & 3; var c: int = P.eq >> 2 & 3
	if a: P.pieces.append(_maille("plastron%d" % mini(a, 2), P.corps))
	if c: P.pieces.append(_maille("casque%d" % mini(c, 2), P.tete))
	if P.eq >> 4 & 3: for j in [P.jg, P.jd]: P.pieces.append(_maille("sabot", j))
func _bete(m: Betes.Bete, dt: float) -> void:
	var M := m.def(); var boss := M.has("boss"); var P = _betes.get(m.id)
	if not P:
		var g := Node3D.new(); var b := Node3D.new(); g.add_child(b); add_child(g); var mt := StandardMaterial3D.new(); mt.vertex_color_use_as_albedo = true; mt.vertex_color_is_srgb = true; mt.roughness = 1; mt.specular_mode = 2; mt.emission_enabled = true; mt.emission = Color("5fe0ff") if m.k == "follet" else Color.WHITE; _maille(m.k, b, Vector3.ZERO, "", mt)
		P = {"g": g, "b": b, "m": mt, "ailes": []}
		if m.k == "nachtkrapp": for s in [0.0, PI]: var a := Node3D.new(); a.position = Vector3(.18 if s == 0.0 else -.18, .9, 0); a.rotation.y = s; b.add_child(a); P.ailes.append(_maille("aile", a, Vector3.ZERO, "", mt))
		var al := MeshInstance3D.new()
		if boss: al.mesh = PlaneMesh.new(); al.mesh.size = Vector2(1.5, 9); al.position = Vector3(0, .15, 4.5)
		else: al.mesh = CylinderMesh.new(); al.mesh.top_radius = .75; al.mesh.bottom_radius = .75; al.mesh.height = .02; al.position.y = .1
		var ma := StandardMaterial3D.new(); ma.albedo_color = Color(1, .23, .32, .45); ma.transparency = 1; ma.shading_mode = 0; al.material_override = ma; al.cast_shadow = 0; g.add_child(al); P.al = al; g.scale = Vector3.ONE * .1; _betes[m.id] = P
	P.vu = t; P.g.scale = P.g.scale.lerp(Vector3.ONE, minf(1, dt * 9)); P.g.position = pos3(m.p); P.g.rotation.y = lerp_angle(P.g.rotation.y, m.a, minf(1, dt * 12)); P.al.visible = m.s == 2
	var saut := .15 + sin(t * 4 + m.id) * .12 if M.has("vole") else 0.0 if m.s == 4 else absf(sin(t * (6 if boss else 9) + m.id)) * (.05 if boss else .14)
	P.b.position = Vector3(sin(t * 55) * .03 if m.s == 2 else 0.0, saut, 0); P.b.rotation = Vector3(-.25 if m.s == 2 else .3 if m.s == 3 else 0.0, 0, sin(t * 7) * .12 if m.s == 4 else 0.0); var e := 1 + maxf(0, m.flash) * .8 - (saut * .5 if not boss else 0.0); P.b.scale = Vector3(e, 2 - e, e)
	P.m.emission_energy_multiplier = .8 if m.flash > 0 else .5 if m.k == "follet" else 0.0
	for a in P.ailes: a.rotation.z = sin(t * 11 + m.id) * .7

## Un objet ramassé saute puis vole jusqu'au joueur
func butin(k: String, de: Vector2, n: int) -> void:
	for i in mini(n, 4):
		var o := _maille({"pierre": "gravats", "navet": "navet3"}.get(k, "i_" + k), self, Vector3.ZERO, "", _mat_sol); o.scale = Vector3.ONE * .55; var a := randf() * TAU
		_vols.append({"n": o, "k": k, "t": -i * .07, "de": pos3(de, .4), "v": Vector3(cos(a) * .8, 0, sin(a) * .8)})
func _animer_vols(dt: float, moi: Vector2) -> void:
	for i in range(_vols.size() - 1, -1, -1):
		var v: Dictionary = _vols[i]; v.t += dt; var q := maxf(0, v.t); var sol: Vector3 = v.de + v.v * minf(q, .45) * 1.6; sol.y += absf(sin(minf(q, .45) / .45 * PI)) * .9
		v.n.position = sol if q < .5 else sol.lerp(pos3(moi, .6), ease((q - .5) / .28, 2)); v.n.rotation.y = q * 6; v.n.visible = v.t >= 0
		if q > .78: v.n.queue_free(); _vols.remove_at(i); ramasse.emit(v.k)

## Trait magique du bâton
func trait_magique(de: Vector2, vers: Vector2) -> void:
	if de.distance_to(_centre) > LOIN: return
	var n := _maille("trait", self, pos3(de, .7), "", _mat_trait); n.cast_shadow = 0; _traits.append({"n": n, "de": pos3(de, .7), "vers": pos3(vers, .6), "p": vers, "t": 0.0, "d": maxf(.05, de.distance_to(vers) / Donnees.SORT.v)})
func _animer_traits(dt: float) -> void:
	for i in range(_traits.size() - 1, -1, -1):
		var v: Dictionary = _traits[i]; v.t += dt; v.n.position = v.de.lerp(v.vers, minf(1, v.t / v.d)); v.n.rotation = Vector3(t * 9, t * 13, 0); v.n.scale = Vector3.ONE * (1 + sin(t * 40) * .2)
		if v.t >= v.d: v.n.queue_free(); _traits.remove_at(i); poussiere("magie", v.p, .6)
## Braises de la forge et étincelles de la table de magie, pour la plus proche de chaque sorte
func _animer_etablis(p: Vector2, dt: float) -> void:
	_tic_etabli += dt; if _tic_etabli < .9: return
	_tic_etabli = 0.0; var pres := {}
	for b in _blocs.values(): for e in b.etablis: var d := Monde.centre(e[0]).distance_to(p); if d < 11 and (not pres.has(e[1]) or d < pres[e[1]][0]): pres[e[1]] = [d, Monde.centre(e[0])]
	if pres.has("forge"): poussiere("braises", pres.forge[1] + Vector2(-.18, -.2), 1.5)
	if pres.has("magie"): poussiere("magie", pres.magie[1], .9)

var _centre := Vector2.ZERO   ## position du joueur, pour ignorer ce qui est loin
func viser(c, ok: bool) -> void:
	_curseur.visible = c != null
	if c != null: _curseur.position = pos3(Monde.centre(c), .08); _curseur.scale = Vector3(1, .2, 1) * (1 + sin(t * 6) * .04); _curseur.material_override.albedo_color = Color.WHITE if ok else Color("ff5a5a")

## etat : {moi, autres: Array, betes: Array[Bete]}
func dessiner(moi: Dictionary, autres: Array, betes: Array[Betes.Bete], dt: float) -> Dictionary:
	t += dt; var p: Vector2 = moi.p; _centre = p; var ici := pos3(p); var cb := Monde.bloc_de(Monde.case_de(p)); var rayon := 3 if horizon else 2
	# blocs : on oublie les lointains, puis on en crée un par image (les 9 plus proches d'un coup au premier affichage)
	for k in _blocs.keys(): if maxi(absi(k.x - cb.x), absi(k.y - cb.y)) > 4: _blocs[k].n.queue_free(); _blocs.erase(k)
	if _hauteurs.size() > 150: for k in _hauteurs.keys(): if not _blocs.has(k): _hauteurs.erase(k)
	var neufs := 0
	for r in range(0, rayon + 1):
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var k := cb + Vector2i(x, y); if maxi(absi(x), absi(y)) != r or _blocs.has(k) or (neufs > 0 and _blocs.size() >= 9): continue
				neufs += 1
				if _blocs.size() < 9 or _hauteurs.has(k): _remplir(k)
				else: _haut(k)   # travail partagé sur deux images : le relief, puis le décor
	_tic += dt; if _tic > 1: _tic = 0.0; for k in _blocs: if _blocs[k].vivant: _sales[k] = true
	for k in _sales: if _blocs.has(k): _remplir(k)
	_sales.clear(); _animer_decor(dt); _animer_vols(dt, p); _animer_traits(dt); _animer_etablis(p, dt)
	# vue rapprochée : en marchant de côté, la caméra passe lentement derrière, et finit son tour à l'arrêt ; tout droit ou à reculons, elle ne bouge pas. Vue éloignée : retour à l'angle fixe le plus proche
	if not horizon: quart += roundi(suivi / (PI / 2)); suivi = 0.0; _cap = NAN
	elif moi.marche: _cap = moi.a
	elif quart != _quart: _cap = NAN
	_quart = quart
	if not is_nan(_cap): var cote := sin(_cap + PI - lacet); suivi += signf(cote) * maxf(0, absf(cote) - .2) * 1.1 * dt
	lacet = lerp_angle(lacet, quart * PI / 2 + PI / 4 + suivi, minf(1, dt * 7)); incl = lerpf(incl, 1.0 if horizon else 0.0, minf(1, dt * 5))
	var taille := get_viewport().get_visible_rect().size; var pitch := .62 - incl * .54; var D := (34.0 if taille.x < taille.y else 27.0) * (1 - incl * .68); var vise := ici.y + .6 + incl * 2.6; cam.fov = 24 + incl * 24
	cam.position = Vector3(p.x + sin(lacet) * cos(pitch) * D, maxf(vise + sin(pitch) * D, ici.y + 1.6), p.y + cos(lacet) * cos(pitch) * D); cam.look_at(Vector3(p.x, vise, p.y))
	var c := ciel.maj(w, t, dt, ici, incl); var tc := fmod(t, 3600)
	rafale *= exp(-1.6 * dt); var vent: float = c.vent + rafale; _phase = fmod(_phase + (1.6 + vent * 9) * dt, TAU)
	_mat.set_shader_parameter("temps", tc); _mat.set_shader_parameter("vent", vent); _mat.set_shader_parameter("phase", _phase); _mat.set_shader_parameter("joueur", ici); _mat.set_shader_parameter("versCam", Vector2(sin(lacet), cos(lacet))); _mat.set_shader_parameter("horizon", incl); _mat.set_shader_parameter("dedans", 1.0 if w.sol(Monde.case_de(p)) == 4 else 0.0)
	_eau.visible = not Monde.sous_terre(p); _eau.position = Vector3(p.x, -.2, p.y); var me: ShaderMaterial = _eau.material_override; me.set_shader_parameter("temps", tc); me.set_shader_parameter("ciel", ciel.env.background_color); me.set_shader_parameter("lum", 1 - c.nuit * .62 - c.couvert * .2)
	_joueur(moi, dt); for j in autres: if j.p.distance_to(p) < LOIN: _joueur(j, dt)
	for m in betes: if m.p.distance_to(p) < LOIN: _bete(m, dt)
	for L in [_persos, _betes]: for k in L.keys(): if L[k].vu != t: L[k].g.queue_free(); L.erase(k)
	_feux(p, c, ici); _bestioles(p, c, dt)
	return c
func _feux(p: Vector2, c: Dictionary, ici: Vector3) -> void:
	var L := w.feux.keys().filter(func(f): return Monde.centre(f).distance_to(p) < 26); L.sort_custom(func(a, b): return Monde.centre(a).distance_to(p) < Monde.centre(b).distance_to(p))
	for f in _flammes.keys(): if not f in L: _flammes[f].queue_free(); _flammes.erase(f)
	for i in L.size():
		if not _flammes.has(L[i]): var mt := StandardMaterial3D.new(); mt.vertex_color_use_as_albedo = true; mt.vertex_color_is_srgb = true; mt.shading_mode = 0; var n := _maille("flamme", self, pos3(Monde.centre(L[i])), "", mt); n.cast_shadow = 0; _flammes[L[i]] = n
		var o: Node3D = _flammes[L[i]]; o.scale = Vector3(1 + sin(t * 11 + i) * .1, 1 + sin(t * 9 + i) * .16, 1); o.rotation.y = t * 2
	for i in 2: _lampes[i].visible = i < L.size(); if i < L.size(): _lampes[i].position = pos3(Monde.centre(L[i]), 1); _lampes[i].light_energy = (.5 + c.nuit * 2.2) * (1 + sin(t * 12 + i) * .08)
	_lampes[2].visible = c.nuit > .02; _lampes[2].position = ici + Vector3(0, 1.6, 0); _lampes[2].light_energy = c.nuit * .8
func _bestioles(p: Vector2, c: Dictionary, dt: float) -> void:
	var nuit: bool = c.nuit > .5
	for b in _papillons:
		b.n.visible = c.pluie < .2; if not b.n.visible: continue
		if b.p.distance_to(p) > 9: b.p = p + Vector2.from_angle(randf() * TAU) * randf_range(3, 8)
		b.p += Vector2(cos(t * .9 + b.h * 3), sin(t * .7 + b.h * 5)) * dt * (.5 if nuit else 1.1)
		b.n.position = pos3(b.p, maxf(.5, 1.1 + sin(t * 2.1 + b.h) * .45)); b.n.rotation.y = t * .6 + b.h; b.n.scale = Vector3.ONE * (.45 * (1 + sin(t * 3 + b.h * 2)) if nuit else 1.0); b.m.albedo_color = Color("e9ff8a") if nuit else b.c
		for i in 2: b.a[i].rotation.z = (sin(t * 22 + b.h) * .9) * (1 if i else -1)

func ecran(p: Vector2, h: float) -> Vector2: return cam.unproject_position(pos3(p, h))
## Point du sol sous le doigt
func sous_doigt(e: Vector2):
	var o := cam.project_ray_origin(e); var d := cam.project_ray_normal(e); var l := 0.0
	while l < 90: l += .25; var q := o + d * l; if q.y < altitude(Vector2(q.x, q.z)): return Vector2(q.x, q.z)
	return null

## Icônes photographiées depuis les modèles 3D
func icones(noms: Dictionary) -> Dictionary:
	var out := {}
	for id in noms:
		var v := SubViewport.new(); v.size = Vector2i(128, 128); v.transparent_bg = true; v.own_world_3d = true; v.msaa_3d = Viewport.MSAA_4X; v.render_target_update_mode = SubViewport.UPDATE_ONCE; add_child(v)
		var k := Camera3D.new(); k.projection = Camera3D.PROJECTION_ORTHOGONAL; k.size = 1.5; v.add_child(k); k.look_at_from_position(Vector3(3, 3, 4), Vector3.ZERO); var l := DirectionalLight3D.new(); v.add_child(l); l.look_at_from_position(Vector3(-2, 4, 4), Vector3.ZERO); l.light_energy = .75
		var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = 2; e.ambient_light_color = Color("f5e6ee"); e.ambient_light_energy = .6; k.environment = e
		var o := MeshInstance3D.new(); o.mesh = Modeles.maillage(noms[id]); o.material_override = _mat_sol; v.add_child(o); var b := o.mesh.get_aabb(); var z: float = 1.15 / b.get_longest_axis_size()
		if noms[id] == "i_sanglier": o.rotation = Vector3(.35, .35, 0); z *= 1.15
		if noms[id] in Donnees.LAMES: o.rotation = Vector3(-1, .2, .9); z *= 1.5
		o.scale = Vector3.ONE * z; o.position = -(o.basis * b.get_center()); out[id] = v.get_texture()
	return out
