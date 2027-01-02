class_name Rendu extends Node3D
## RENDU 3D. Lit le monde, ne le modifie jamais. Le décor est regroupé par bloc et par modèle, seulement autour du joueur.

const B := Monde.B
const SOUPLES := {"arbre": 1.0, "sapin": 1.0, "aulne": 1.1, "saule": 1.5, "roseau": 1.6, "canneberge": .8, "myrtillier": .8, "epicea": .8, "bouleau": 1.3, "plaquebiere": .8, "herbe": 1.6, "fleur": 1.3, "navet1": 1.0, "navet2": 1.0, "navet3": .6, "jonquille": 1.1, "tulipe": .9, "renoncule": .9, "pivoine": .6, "amaryllis": .7, "lys": 1.0, "orchidee": .9, "iris": 1.0, "marguerite": 1.5, "coquelicot": 1.5, "bleuet": 1.5, "belle": .6, "belle_nue": .6, "pousse": 1.0}
const PLATS := ["labour", "tonte", "gravats", "fleur", "champi", "paroi", "myrtillier", "myrtillier_nu", "canneberge", "canneberge_nu", "roseau", "nenuphar", "plaquebiere", "plaquebiere_nu", "etoile", "cepe", "branche", "girolle", "luisant", "fissure", "tessons", "pousse"] + Donnees.FLEURS
const ETAGE := 1.34              ## hauteur d'un étage
const PENTE := .62               ## hauteur gagnée par case de toit, en partant du bord
const LOIN := 45.0               ## au-delà, copains et monstres ne sont pas dessinés
const SOLIDES_HAUTS := ["arbre", "sapin", "aulne", "saule", "isba", "ronce", "menhir", "rocher", "paroi", "entree", "epicea", "bouleau", "pic", "ygg", "drakkar", "troll_pierre", "palissade", "porche", "rempart"]

var zoom := 1.0; var _zoom := 1.0   ## recul de la caméra choisi dans les réglages, et sa valeur du moment
var w: Monde; var ciel := Ciel.new(); var cam := Camera3D.new()
var quart := 0; var lacet := PI / 4; var incl := 0.0; var horizon := false
var suivi := 0.0                 ## vue rapprochée : angle ajouté aux quarts de tour pour passer derrière le joueur
var _cap := NAN; var _quart := 0  ## dernière direction de marche, à rejoindre même après l'arrêt ; oubliée si on tourne la vue au bouton
var _blocs := {}                 ## Vector2i -> {n: Node3D, lots: {modèle: MultiMesh}, place: {case: [modèle, index] ou ["", pied du mur]}, fixes: {clé: [modèles, positions]}, murs: {clé: maillage}, echeance : heure du monde où quelque chose y poussera}
var abri := false; var _etage := 0   ## le joueur est sous un toit ou un étage ; niveau où il se trouve
var _sales := {}; var _reliefs := {}; var _hauteurs := {}; var _prets := {}; var _effets := []
var _mat_sol := StandardMaterial3D.new(); var _mat := ShaderMaterial.new(); var _mat_maison := ShaderMaterial.new(); var _eau := MeshInstance3D.new(); var _mat_perso := StandardMaterial3D.new()
var _persos := {}; var _betes := {}; var _flammes := {}; var _lampes: Array[OmniLight3D] = []; var _curseur := MeshInstance3D.new(); var _curseur_mur := MeshInstance3D.new()
var _vols := []; var _part := {}; var _papillons := []; var _tic_etabli := 0.0; var _traits := []; var _mat_trait := StandardMaterial3D.new(); var t := 0.0
var rafale := 0.0; var _phase := 0.0   ## coup de vent qui retombe vite ; balancement des arbres cumulé
signal ramasse(k: String)

func _ready() -> void:
	add_child(ciel); cam.fov = 24; cam.near = .5; cam.far = 400; add_child(cam); cam.make_current()
	for m in [_mat_sol, _mat_perso]: m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.roughness = 1; m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	# silhouette visible derrière les arbres et les murs
	_mat_perso.stencil_mode = BaseMaterial3D.STENCIL_MODE_XRAY; _mat_perso.stencil_color = Color("b9a6e0")
	_mat.shader = load("res://code/decor.gdshader"); _mat_maison.shader = load("res://code/maison.gdshader")
	var p := PlaneMesh.new(); p.size = Vector2(700, 700); _eau.mesh = p; _eau.position.y = -.2; _eau.cast_shadow = 0; var me := ShaderMaterial.new(); me.shader = load("res://code/eau.gdshader"); _eau.material_override = me; add_child(_eau)
	for i in 3: var l := OmniLight3D.new(); l.omni_range = 7 if i < 2 else 5; l.light_color = Color("ff9a4c") if i < 2 else Color("ffd9a0"); l.omni_attenuation = 1.2; l.light_specular = 0; add_child(l); _lampes.append(l)
	var q := TorusMesh.new(); q.inner_radius = .56; q.outer_radius = .68; q.rings = 4; q.ring_segments = 4; _curseur.mesh = q; _curseur.scale.y = .2; _curseur.rotation.y = PI / 4; _curseur.cast_shadow = 0
	var mc := StandardMaterial3D.new(); mc.shading_mode = 0; mc.no_depth_test = true; mc.transparency = 1; mc.disable_fog = true; _curseur.material_override = mc; add_child(_curseur); _curseur.visible = false
	var bm := BoxMesh.new(); bm.size = Vector3(1, .07, .17); _curseur_mur.mesh = bm; _curseur_mur.material_override = mc; _curseur_mur.cast_shadow = 0; add_child(_curseur_mur); _curseur_mur.visible = false
	for k in [["feuilles", "84c766", 9], ["copeaux", "c98d5c", 7], ["eclats", "b9bbcd", 7], ["poussiere", "efe0bd", 6], ["etoiles", "ffe08a", 12], ["coeurs", "ff8fa8", 6], ["tourbillon", "9fd67a", 18], ["magie", "c9b6ff", 9], ["braises", "ff9a4c", 5], ["brume", "e2f4f0", 10], ["potion", "a6e86a", 14], ["bulles", "d6f2e6", 4], ["givre", "c9f1ff", 12]]: _part[k[0]] = _particules(k[1], k[2], k[0])
	var tb: CPUParticles3D = _part.tourbillon; tb.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING; tb.emission_ring_axis = Vector3.UP; tb.emission_ring_radius = .9; tb.emission_ring_inner_radius = .6; tb.emission_ring_height = .5
	tb.lifetime = 1.3; tb.spread = 10; tb.gravity = Vector3(0, 1.4, 0); tb.tangential_accel_min = 7; tb.tangential_accel_max = 10; tb.radial_accel_min = -7; tb.radial_accel_max = -5; tb.explosiveness = .7
	_mat_trait.vertex_color_use_as_albedo = true; _mat_trait.vertex_color_is_srgb = true; _mat_trait.shading_mode = 0
	for i in 7:   # papillons le jour, lucioles la nuit
		var n := Node3D.new(); var mm := StandardMaterial3D.new(); mm.shading_mode = 0; mm.cull_mode = 2; var ailes := []
		for s in [-1, 1]: var a := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(.11, .01, .13); a.mesh = b; a.material_override = mm; a.cast_shadow = 0; var g := Node3D.new(); a.position.x = s * .06; g.add_child(a); n.add_child(g); ailes.append(g)
		add_child(n); _papillons.append({"n": n, "a": ailes, "m": mm, "p": Vector2.ZERO, "c": Color(["fff6e0", "ffd76e", "f7a6c0", "9fd8ff"][i % 4]), "h": i * 1.7})

func _particules(col: String, n: int, genre: String) -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.emitting = false; p.one_shot = true; p.amount = n; p.explosiveness = .95; p.lifetime = 1.5 if genre == "feuilles" else .6; p.local_coords = false
	var m := BoxMesh.new(); m.size = Vector3(.11, .03, .09) if genre in ["feuilles", "tourbillon"] else Vector3.ONE * (.11 if genre == "poussiere" else .2 if genre in ["brume", "potion"] else .08); p.mesh = m
	var mt := StandardMaterial3D.new(); mt.albedo_color = Color(col); mt.shading_mode = 0 if genre in ["etoiles", "coeurs", "magie", "braises", "givre"] else 1; p.material_override = mt; p.cast_shadow = 0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = .45 if genre == "feuilles" else .15; p.direction = Vector3.UP; p.spread = 70; p.initial_velocity_min = .6; p.initial_velocity_max = 1.0 if genre == "feuilles" else 2.4
	p.gravity = Vector3(.3, -1.6, 0) if genre == "feuilles" else Vector3(0, .6, 0) if genre in ["poussiere", "coeurs", "magie", "braises", "brume", "bulles", "givre"] else Vector3(0, -6, 0); p.angular_velocity_min = -300; p.angular_velocity_max = 300; p.angle_max = 360
	var c := Curve.new(); c.add_point(Vector2(0, 1)); c.add_point(Vector2(.6, .9)); c.add_point(Vector2(1, 0)); p.scale_amount_curve = c; add_child(p); return p
func poussiere(genre: String, p: Vector2, haut := .3) -> void: var q: CPUParticles3D = _part[genre]; q.position = pos3(p, haut); q.restart(); q.emitting = true

## Anneau qui s'élargit d'un coup sur le sol, là où un choc a frappé
func onde(p: Vector2, r: float, col := Color(1, .95, .8, .55)) -> void:
	poussiere("poussiere", p, .1); var a := _maille_ronde(col); add_child(a); a.position = pos3(p, .12); a.scale = Vector3(.3, 1, .3)
	var q := create_tween(); q.tween_property(a, "scale", Vector3(r, 1, r), .22); q.parallel().tween_property(a.material_override, "albedo_color:a", 0.0, .3); q.tween_callback(a.queue_free)
## Éventail posé au sol, pointé vers +z, de la même ouverture que Betes.ANGLE
func _maille_cone(c: Color) -> MeshInstance3D:
	var P := PackedVector3Array(); for i in 8: for k in [0, i, i + 1]: P.append(Vector3.ZERO if P.size() % 3 == 0 else Vector3(sin((k / 4.0 - 1) * Betes.ANGLE), 0, cos((k / 4.0 - 1) * Betes.ANGLE)))
	var g := []; g.resize(Mesh.ARRAY_MAX); g[Mesh.ARRAY_VERTEX] = P; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, g); var a := _maille_ronde(c); a.mesh = m; a.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED; return a
## Souffle de givre : l'éventail blanchit d'un coup, des cristaux volent
func souffle(p: Vector2, a: float, l: float) -> void:
	var c := _maille_cone(Color(.8, .95, 1, .75)); add_child(c); c.position = pos3(p, .3); c.rotation.y = a; c.scale = Vector3(.4, 1, .4); var q := create_tween()
	q.tween_property(c, "scale", Vector3(l, 1, l), .2); q.tween_property(c.material_override, "albedo_color:a", 0.0, .35); q.tween_callback(c.queue_free); poussiere("givre", p + Vector2(sin(a), cos(a)) * l * .6, .5)
## Traces de pas dans la neige : toujours les mêmes, les plus vieilles sont déplacées
const NB_TRACES := 60
var _traces: MultiMesh; var _n_trace := 0
func trace(p: Vector2, a: float) -> void:
	if not _traces:
		_traces = MultiMesh.new(); _traces.transform_format = MultiMesh.TRANSFORM_3D; _traces.mesh = Modeles.maillage("flocon_trace"); _traces.instance_count = NB_TRACES; _traces.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new(); mi.multimesh = _traces; mi.material_override = _mat_sol; mi.cast_shadow = 0; mi.custom_aabb = AABB(Vector3(-3000, -50, -3000), Vector3(6000, 100, 6000)); add_child(mi)
	var d := Vector2(cos(a), -sin(a)) * (.1 if _n_trace % 2 else -.1); _traces.set_instance_transform(_n_trace % NB_TRACES, Transform3D(Basis(Vector3.UP, a), pos3(p + d, .012))); _n_trace += 1; _traces.visible_instance_count = mini(_n_trace, NB_TRACES)
## Fiole lancée en cloche de a vers b, en d secondes
func fiole(a: Vector2, b: Vector2, d: float) -> void:
	if Monde.au_sol(a).distance_to(_centre) > LOIN: return
	var o := _maille("i_philtre", self, pos3(a, 1.2), "", _mat_sol); o.scale = Vector3.ONE * .5; var x := pos3(a, 1.2); var y := pos3(b, .2); var q := create_tween()
	q.tween_method(func(k: float): o.position = x.lerp(y, k) + Vector3(0, sin(k * PI) * 1.4, 0); o.rotation = Vector3(k * 9, k * 5, 0), 0.0, 1.0, d); q.tween_callback(o.queue_free)
func _maille_ronde(c: Color) -> MeshInstance3D:
	var a := MeshInstance3D.new(); var m := CylinderMesh.new(); m.top_radius = 1; m.bottom_radius = 1; m.height = .02; m.radial_segments = 20; m.rings = 0; a.mesh = m; a.cast_shadow = 0
	var t_ := StandardMaterial3D.new(); t_.albedo_color = c; t_.transparency = 1; t_.shading_mode = 0; a.material_override = t_; return a

func charger(m: Monde) -> void:
	if w and w.change.is_connected(_case_change): w.change.disconnect(_case_change)
	w = m; w.change.connect(_case_change); _hauteurs.clear(); _effets.clear(); _sales.clear()
	for b in _blocs.values(): b.n.queue_free()
	_blocs.clear(); _oublier_prets()
	for L in [_persos, _betes, _flammes]:
		for v in L.values(): (v.g if v is Dictionary else v).queue_free()
		L.clear()
	for v in _vols: v.n.queue_free()
	_vols.clear(); _allures.clear(); _n_trace = 0; if _traces: _traces.visible_instance_count = 0
	for v in _traits: v.n.queue_free()
	_traits.clear()
func _oublier_prets() -> void:
	for n in _prets.values(): n.free()
	_prets.clear()
func _case_change(c: Vector2i) -> void:
	var s := Monde.au_sol_c(c); _sales[Monde.bloc_de(s)] = true; if w.voilee(s): _reliefs[Monde.bloc_de(s)] = true   # la salle secrète apparaît, son sol aussi
	if c.x >= Monde.SOCLE.x or Monde.est_arete(c):   # un mur touche aussi les cases voisines ; un sol aplani change le relief autour
		for y in range(-1, 2): for x in range(-1, 2): var k := Monde.bloc_de(s + Vector2i(x, y)); _sales[k] = true; if c.x >= Monde.SOCLE.x: _hauteurs.erase(k); _reliefs[k] = true
	elif c != s: for x in [-3, 3]: for y in [-3, 3]: _sales[Monde.bloc_de(s + Vector2i(x, y))] = true   # un toit change la pente de ses voisins
	if c != s: for y in range(-1, 2): for x in range(-1, 2): var k := Monde.bloc_de(s) + Vector2i(x, y); if _blocs.has(k) and not _sales.has(k) and _blocs[k].etages.values().any(func(e): return e.has("dedans")): _sales[k] = false   # une pièce à cheval sur deux blocs peut s'ouvrir
## Serveur sans écran : oublie ce qui attendait d'être dessiné
func oublier() -> void:
	for L in [_vols, _traits]: for v in L: v.n.queue_free()
	_vols.clear(); _traits.clear(); _effets.clear(); _sales.clear(); _reliefs.clear()
func tout_salir() -> void: for k in _blocs: _blocs[k].echeance = -INF   # refaits un par image

# ---------- terrain ----------
## Hauteurs des 17 x 17 coins d'un bloc : relief doux, aplati au village et au cercle de pierres, plage près de l'eau
func _haut(k: Vector2i) -> PackedFloat32Array:
	if _hauteurs.has(k): return _hauteurs[k]
	var H := PackedFloat32Array(); H.resize((B + 1) * (B + 1)); const R := 4; const L := B + 2 * R + 1
	if k.x >= (Monde.DX - Monde.DPAS / 2) >> 4: _hauteurs[k] = H; return H   # sous terre, tout est plat
	var nord := k.y < 0; var M: PackedFloat64Array = Monde.grille(k, 32, w.graine + 13) if nord else PackedFloat64Array()   # les monts : de grandes bosses de neige
	var G := Monde.grille(k, 8, w.graine + 3); var mil := Vector2(k * B) + Vector2(8, 8); var pres := w.clairs.filter(func(l): return l[0].distance_to(mil) < maxf(30, l[1] + 16))
	var S := PackedByteArray(); S.resize(L * L); var o := k * B - Vector2i(R, R); var eau := false
	for y in L: for x in L: var s := w.sol(o + Vector2i(x, y)); if s == 1 or s == 7: S[y * L + x] = 1 if s == 1 else 2; eau = true
	for y in B + 1:
		for x in B + 1:
			var X := x + R; var Y := y + R; var q := [S[Y * L + X], S[Y * L + X - 1], S[(Y - 1) * L + X], S[(Y - 1) * L + X - 1]]; var n := q.count(1); var glace := q.has(2); var dist := 9.0
			if eau and n == 0 and not glace: for b in range(-R, R): for a in range(-R, R): if S[(Y + b) * L + X + a]: dist = minf(dist, maxf(a if a >= 0 else -a - 1, b if b >= 0 else -b - 1))
			var gx := k.x * B + x; var gy := k.y * B + y; var plat := 1.0; for l in pres: plat = minf(plat, maxf(0, (l[0].distance_to(Vector2(gx, gy)) - l[1] + 1) / 5))
			if nord: H[y * (B + 1) + x] = -1.1 if n == 4 else -.28 if n > 0 else .02 if glace else ((G[y * 17 + x] * 1.1 - .2 + M[y * 17 + x] * M[y * 17 + x] * 1.9) * plat + .3) * minf(1, dist / 3.2); continue
			var marais := clampf((w.front2(gx) - gy) / 10.0, 0, 1)   # de plus en plus plat
			H[y * (B + 1) + x] = -1.1 if n == 4 else -.28 if n > 0 else ((G[y * 17 + x] * 1.5 - .2) * plat * lerpf(1, .3, marais) + .12 + (.25 * (1 - marais) if gy < w.front(gx) else 0.0)) * minf(1, dist / 3.2)
	if w.socles:   # sous une maison, le sol est plat ; les cases voisines font le talus
		for y in range(-1, B + 1): for x in range(-1, B + 1):
			var h = w.socles.get(k * B + Vector2i(x, y)); if h == null: continue
			for j in 2: for i in 2: if x + i >= 0 and x + i <= B and y + j >= 0 and y + j <= B: H[(y + j) * (B + 1) + x + i] = h
	_hauteurs[k] = H; return H
## Hauteur moyenne du terrain sous ces cases, pour y asseoir une maison
func moyenne(L: Array[Vector2i]) -> float:
	var s := 0.0; for c in L: s += altitude(Monde.centre(Monde.au_sol_c(c))) - (.06 if Monde.plancher(w.sol(Monde.au_sol_c(c))) else 0.0)
	return maxf(.14, s / L.size())
func altitude(p: Vector2) -> float: return _base(p) + w.montee(p) * ETAGE
## Hauteur du sol ou du plancher, sans compter les marches
func _base(p: Vector2) -> float:
	var n := Monde.niveau(p); if n: return _base(Monde.centre(Monde.case_de(Monde.au_sol(p)))) + ETAGE * n + (.06 if not Monde.plancher(w.sol(Monde.case_de(Monde.au_sol(p)))) else 0.0)
	var c := Monde.case_de(p); var H := _haut(Monde.bloc_de(c)); var x := c.x & 15; var y := c.y & 15; var u := p.x - c.x; var v := p.y - c.y; var i := y * (B + 1) + x
	var a := H[i]; var b := H[i + 1]; var d := H[i + B + 1]; var e := H[i + B + 2]; var s := w.sol(c)
	if s == 1: return maxf(-.24, a + (b - a) * u + (d - a) * v if u + v < 1 else e + (d - e) * (1 - u) + (b - e) * (1 - v))   # à la surface de l'eau
	return (a + (b - a) * u + (d - a) * v if u + v < 1 else e + (d - e) * (1 - u) + (b - e) * (1 - v)) + (.06 if Monde.plancher(s) else .04 if s == 2 else 0.0)
func pos3(p: Vector2, h := 0.0) -> Vector3: return Vector3(p.x, altitude(p) + h, p.y - Monde.niveau(p) * Monde.HAUT)

static var TONS := {"herbe": ["86c463", "94d06e", "79b858"], "foret": ["4c8a66", "568f6c", "437c5d"], "chemin": ["e3c68e", "d8b97f", "dcc088"], "sable": ["f1dca6", "ead29a", "f4e2b2"], "marais": ["75934f", "7f9c58", "6b8849"], "boue": ["8f7c58", "86734f", "988560"], "tourbe": ["5f7468", "677c6e", "586c60"], "dalle": ["6d6690", "746d98", "676089"], "vide": ["1b1430", "1b1430", "1b1430"], "fond": ["58a9ae", "4f9fa8", "58a9ae"], "neige": ["ccd9ea", "d5e0ef", "c3d2e6"], "glace": ["8cc6dc", "97cfe3", "82bcd5"], "galets": ["a9b3c4", "b7c0cf", "9da8bb"], "piste": ["a6b5cb", "9cacc4", "b0bed2"], "givre": ["7f93b8", "889cc0", "768aaf"]}
static func _static_init() -> void: for k in TONS: TONS[k] = TONS[k].map(func(c): return Color(c))
func _terrain(k: Vector2i) -> MeshInstance3D:
	var H := _haut(k); var P := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); P.resize(B * B * 6); N.resize(B * B * 6); C.resize(B * B * 6); var j := 0
	var G := Monde.grille(k, 8, 8); var donjon := Monde.num_donjon(Vector2(k * B)) if k.x * B >= Monde.DX - Monde.DPAS / 2 else -1; var dalle := "givre" if donjon >= 10 else "tourbe" if donjon >= 8 else "dalle"; var nord := k.y < 0
	for x in B:
		var gx := k.x * B + x; var onde_ := sin(gx * .9) * 1.2; var f := w.front(gx) + 1; var f2 := w.front2(gx) + 1
		for y in B:
			var gy := k.y * B + y; var s := w.sol(Vector2i(gx, gy)); var l := y * (B + 1) + x; var q0 := Vector3(x, H[l], y); var q1 := Vector3(x + 1, H[l + 1], y); var q2 := Vector3(x, H[l + B + 1], y + 1); var q3 := Vector3(x + 1, H[l + B + 2], y + 1); var mn := minf(minf(q0.y, q1.y), minf(q2.y, q3.y))
			var humide := gy + onde_ < f2; var nom := dalle if s == 5 else "vide" if s == 6 else "glace" if s == 7 else ("fond" if mn < -1 else "galets" if s == 1 or mn < -.2 else "piste" if s == 3 else "neige") if nord else ("fond" if mn < -1 else "boue" if humide else "sable") if s == 1 else "chemin" if s == 3 else ("boue" if humide else "sable") if mn < -.2 else "marais" if humide else "foret" if gy + onde_ < f else "herbe"
			var tons: Array = TONS[nom]; var nuance := nom == "herbe" or nom == "foret" or nom == "marais"; j = (y * B + x) * 6
			for n in 2:
				var r := Monde.h(gx, gy, 20 + n); var c: Color = tons[int(r * 2.999)]
				if nuance: c.h += (G[y * 17 + x] - .5) * .05; c.v += (r - .5) * .035
				var t0 := q0 if n == 0 else q1; var t1 := q1 if n == 0 else q3; var nn := (q2 - t0).cross(t1 - t0).normalized()
				P[j] = t0; P[j + 1] = t1; P[j + 2] = q2; for v in 3: N[j + v] = nn; C[j + v] = c
				j += 3
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = P; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_COLOR] = C; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var i := MeshInstance3D.new(); i.mesh = m; i.material_override = _mat_sol; i.cast_shadow = 0; return i

# ---------- décor ----------
func _remplir(k: Vector2i, toits := true) -> void:
	var b: Dictionary
	if _blocs.has(k): b = _blocs[k]
	else: b = {"n": Node3D.new(), "lots": {}, "place": {}, "echeance": INF, "etablis": [], "etages": {}, "murs": {}, "meubles": []}; b.n.position = Vector3(k.x * B, 0, k.y * B); b.terrain = null
	if not b.terrain:   # bloc neuf : son sol est peut-être déjà prêt (voir dessiner)
		if _prets.has(k) and _reliefs.has(k): _prets[k].free(); _prets.erase(k)
		b.terrain = _prets[k] if _prets.has(k) else _terrain(k); _prets.erase(k); _reliefs.erase(k); b.n.add_child(b.terrain); add_child(b.n); _blocs[k] = b
	if _reliefs.has(k): _reliefs.erase(k); b.terrain.queue_free(); b.terrain = _terrain(k); b.n.add_child(b.terrain)
	var L := {}; b.place = {}; b.fixes = {}; b.closes = {}; b.echeance = INF; b.etablis = []
	for y in B:
		for x in B:
			var c := k * B + Vector2i(x, y); var s := w.sol(c); var o := w.objet(c)
			if s == 2: _plus(L, b, "labour", c, 0, 1, -.04, false)
			elif Monde.plancher(s): _planches(b, c, s)
			if o == "" or o in ["isba_bord", "isba_vide", "ygg_bord", "drakkar_bord", "seuil"]: continue
			var d: Dictionary = Donnees.OBJ[o]
			if d.has("regrow"): b.echeance = minf(b.echeance, w.date(c) + d.regrow[1])
			elif d.has("crop"): var st := w.stade(c); if st < 3: b.echeance = minf(b.echeance, w.date(c) + (st + 1) * Donnees.POUSSE)
			if o == "pose": _par_terre(L, b, c); continue
			if Donnees.ETABLIS.has(o) or o == "passage": b.etablis.append([c, o])
			var droit := d.has("built") or o in ["autel", "rune", "isba", "ygg", "drakkar", "bonhomme", "entree", "sortie", "coffre", "coffre_ouvert", "coffret", "coffret_ouvert", "fissure", "paroi", "palissade", "porche", "rempart", "fontaine", "comptoir", "etal", "etal2", "etal_armes", "etal_armures", "etal_habits", "etal_epices", "malle", "malle_ouverte"]; var r := Monde.quart(w.date(c)) * PI / 2 if d.has("tourne") else 0.0 if droit else Monde.h(c.x, c.y, 31) * TAU
			if o == "porte" and _debout(c): r = PI / 2
			_plus(L, b, {"portail": "ronce", "portail2": "ronce", "souche2": "souche", "souche3": "souche", "souche4": "souche", "souche5": "souche", "souche6": "souche", "eclats_givre": "gravats", "roseau_nu": "tonte", "mousse": "tonte", "mousse2": "tonte", "mousse3": "tonte", "mousse4": "tonte", "tige": "tonte", "tige_belle": "belle_nue"}.get(o, "pousse" if o in Donnees.TIGES else Donnees.modele(o, Monde.teinte(w.date(c)))) + (str(w.stade(c)) if d.has("crop") else ""), c, r, 1.0 if droit else .85 + Monde.h(c.x, c.y, 32) * .35, 0, true)
	_murs(b, k)
	for n in range(1, Donnees.ETAGES + 2): if w.hauts.has(k) or b.etages.has(n): _remplir_etage(L, b, k, n, toits)
	_souder(b)
	for n in b.lots: if not L.has(n): b.lots[n].visible = false; b.lots[n].multimesh.instance_count = 0
	for n in L:
		var mi: MultiMeshInstance3D = b.lots.get(n)
		if not mi: mi = MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = Modeles.maillage(n.get_slice("|", 0)); mi.multimesh = mm; mi.material_override = _mat; mi.cast_shadow = 0 if n.get_slice(":", 0) in PLATS or n == "herbe" or n.begins_with("navet") else 1; _ranger(b, mi, n); b.lots[n] = mi
		mi.visible = true; mi.multimesh.instance_count = L[n].size()
		for i in L[n].size(): mi.multimesh.set_instance_transform(i, L[n][i]); mi.multimesh.set_instance_color(i, Color.WHITE); mi.multimesh.set_instance_custom_data(i, _custom(n, 0, 0))
func _planches(b: Dictionary, c: Vector2i, s: int) -> void:
	var p := Vector3((c.x & 15) + .5, _base(Monde.centre(c)), (c.y & 15) + .5); var cle := Monde.niveau_c(c) * 2; _fixe(b, "sol:%d" % Monde.matiere(s), cle, Transform3D(Basis(), p - Vector3(0, .06, 0)))
	if Monde.tapis(s): _fixe(b, "tapis:%d" % mini(Monde.tapis(s) - 1, 5), cle, Transform3D(Basis(), p))
func _etage_de(b: Dictionary, n: int) -> void: if n and not b.etages.has(n): b.etages[n] = {"n": Node3D.new(), "toit": null}; b.n.add_child(b.etages[n].n)
## Sous un toit, les meubles ne font d'ombre que si on est entré ; à l'étage, dans une pièce close, ils ne sont même pas dessinés
func _ranger(b: Dictionary, mi: MultiMeshInstance3D, n: String) -> void:
	var niv := int(n.get_slice("|", 1)) if n.contains("|") else 0; var ou: Node3D = b.etages[niv].n if niv else b.n
	if n.ends_with("|d"):
		if niv: if not b.etages[niv].has("dedans"): b.etages[niv].dedans = Node3D.new(); ou.add_child(b.etages[niv].dedans)
		if niv: ou = b.etages[niv].dedans
		elif mi.cast_shadow: b.meubles.append(mi); mi.cast_shadow = 0
	ou.add_child(mi)
## Murs posés entre les cases, avec un poteau aux angles et aux changements de matière
func _murs(b: Dictionary, k: Vector2i) -> void:
	var coins := {}
	for e in w.aretes.get(k, {}):
		var n := Monde.niveau_c(e); _etage_de(b, n); var m := Monde.milieu(Monde.au_sol_c(e) + (Monde.BORD_V if Monde.debout(e) else Monde.BORD_H)) - Vector2(k * B)
		var o := w.brut(e); var nu: bool = o in Donnees.CLOTURES and not n and not Monde.deux_cotes(e).any(func(c): return Monde.plancher(w.sol(c)))
		var h := [_sommet(Monde.deux_cotes(e)[0]), _sommet(Monde.deux_cotes(e)[0] + (Vector2i.DOWN if Monde.debout(e) else Vector2i.RIGHT))] if nu else [_pied(e), _pied(e)]   # dans l'herbe, une clôture suit la pente
		_poser_mur(b, Donnees.modele("pan_" + o, Monde.teinte(w.date(e))), e, PI / 2 if Monde.debout(e) else 0.0, Vector3(m.x, (h[0] + h[1]) / 2, m.y), n, h[0] - h[1] if Monde.debout(e) else h[1] - h[0])
	for q in [k, k + Vector2i.LEFT, k + Vector2i.UP]:
		for e in w.aretes.get(q, {}):
			var c := Monde.deux_cotes(e)[0]
			for x in [c, c + (Vector2i.DOWN if Monde.debout(e) else Vector2i.RIGHT)]: if Monde.bloc_de(Monde.au_sol_c(x)) == k: coins.get_or_add(x, []).append(e)
	for c in coins:
		var E: Array = coins[c].filter(func(e): return w.brut(e) in Donnees.PAROIS)
		if E.is_empty():   # rien que des clôtures : un piquet à chaque bout
			var haut: float = coins[c].map(func(e): return _pied(e) if Monde.niveau_c(c) or Monde.deux_cotes(e).any(func(x): return Monde.plancher(w.sol(x))) else _sommet(c)).max()
			_poser_mur(b, "piquet", Vector2i(-1, -1), 0, Vector3(c.x & 15, haut, c.y & 15), Monde.niveau_c(c)); continue
		var mat := -1; var h := -9.0; var change := false
		for e in E:
			h = maxf(h, _pied(e)); if w.brut(e) == "porte": continue
			var t_ := Monde.teinte(w.date(e)); change = change or (mat >= 0 and mat != t_); mat = t_
		if E.size() == 2 and Monde.debout(E[0]) == Monde.debout(E[1]) and not change: continue
		_poser_mur(b, Donnees.modele("poteau", maxi(mat, 0)), Vector2i(-1, -1), 0, Vector3(c.x & 15, h, c.y & 15), Monde.niveau_c(c))
## Hauteur du pied d'un mur : celle du plancher qu'il borde, sinon le plus haut des deux côtés
func _pied(e: Vector2i) -> float:
	var nu := -9.0; var sol := -9.0
	for s in Monde.deux_cotes(e): var h := _base(Monde.centre(s)); nu = maxf(nu, h); if Monde.plancher(w.sol(s)): sol = maxf(sol, h)
	return sol if sol > -9 else nu
## Hauteur du terrain au coin nord-ouest d'une case
func _sommet(c: Vector2i) -> float: return _haut(Monde.bloc_de(c))[(c.y & 15) * (B + 1) + (c.x & 15)]
## pente : ce que le panneau monte d'un bout à l'autre
func _poser_mur(b: Dictionary, n: String, e: Vector2i, r: float, p: Vector3, niv: int, pente := 0.0) -> void:
	if e.x >= 0: b.place[e] = ["", p]
	_fixe(b, n, niv * 2 + 1, Transform3D(Basis(Vector3(0, pente, 0) + Basis(Vector3.UP, r).x, Vector3.UP, Basis(Vector3.UP, r).z), p))
func _fixe(b: Dictionary, n: String, cle: int, tr: Transform3D) -> void: var F: Array = b.fixes.get_or_add(cle, [[], []]); F[0].append(n); F[1].append(tr)
## Murs d'un côté, planchers et tapis de l'autre (sans ombre) : soudés en un seul maillage par niveau, quels que soient les modèles et les couleurs. Clé = niveau x 2, + 1 pour les murs
static var _patrons := {}
func _souder(b: Dictionary) -> void:
	for cle in b.murs: b.murs[cle].visible = b.fixes.has(cle)
	for cle in b.fixes:
		var F: Array = b.fixes[cle]; var P := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var V := PackedVector2Array()
		for i in F[0].size():
			var n: String = F[0][i]; var tr: Transform3D = F[1][i]; if not _patrons.has(n): _patrons[n] = Modeles.maillage(n).surface_get_arrays(0)
			var a: Array = _patrons[n]; P.append_array(tr * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)); N.append_array(Transform3D(tr.basis) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array)); C.append_array(a[Mesh.ARRAY_COLOR])
			var u := PackedVector2Array(); u.resize(a[Mesh.ARRAY_VERTEX].size()); u.fill(Vector2(tr.origin.x, tr.origin.z)); U.append_array(u); u.fill(Vector2(tr.origin.y, cle & 1)); V.append_array(u)
		var g := []; g.resize(Mesh.ARRAY_MAX); g[Mesh.ARRAY_VERTEX] = P; g[Mesh.ARRAY_NORMAL] = N; g[Mesh.ARRAY_COLOR] = C; g[Mesh.ARRAY_TEX_UV] = U; g[Mesh.ARRAY_TEX_UV2] = V
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, g); var mi: MeshInstance3D = b.murs.get(cle)
		if not mi: mi = MeshInstance3D.new(); mi.material_override = _mat_maison; mi.cast_shadow = cle & 1; _etage_de(b, cle / 2); (b.etages[cle / 2].n if cle > 1 else b.n).add_child(mi); b.murs[cle] = mi
		mi.mesh = m
## Un niveau au-dessus du sol : planchers, murs, meubles et toit, rangés à part pour pouvoir les cacher
func _remplir_etage(L: Dictionary, b: Dictionary, k: Vector2i, n: int, refaire_toit: bool) -> void:
	_etage_de(b, n)
	var toits: Array[Vector2i] = []
	for c in w.hauts.get(k, {}):
		if Monde.niveau_c(c) != n: continue
		var s := w.sol(c); var o := w.objet(c)
		if s != 6: _planches(b, c, s)
		if o == "toit": toits.append(c)
		elif o == "pose": _par_terre(L, b, c)
		elif o != "" and o != "tremie":
			var r := Monde.quart(w.date(c)) * PI / 2 if Donnees.OBJ[o].has("tourne") else 0.0
			_plus(L, b, Donnees.modele(o, Monde.teinte(w.date(c))), c, r, 1, 0, true)
			if Donnees.ETABLIS.has(o) or o == "passage": b.etablis.append([c, o])
	if not refaire_toit: return
	var e: Dictionary = b.etages[n]; if e.toit: e.toit.queue_free(); e.toit = null
	if toits: e.toit = _toiture(k, toits); e.n.add_child(e.toit)
## Toit à pentes : chaque point monte avec sa distance au bord, donc toutes les formes de maison se couvrent toutes seules
func _toiture(_k: Vector2i, L: Array[Vector2i]) -> MeshInstance3D:
	var tuiles := {}
	var a_toit := func(c: Vector2i) -> bool:
		if not tuiles.has(c): tuiles[c] = w.brut(c) == "toit"
		return tuiles[c]
	var i := MeshInstance3D.new(); i.mesh = _maille_toit(L, a_toit, func(c: Vector2i) -> Array: return [mini(Monde.teinte(w.date(c)), Donnees.TEINTES.toits.size() - 1), Monde.quart(w.date(c)), _base(Monde.centre(c)) - .04, range(1, Donnees.ETAGES + 2).any(func(n): return Monde.niveau_c(c) >= n and w.brut(c - Monde.DESSUS * n) == "cheminee")]); i.material_override = _mat_sol; return i
## fiche(case) = [matière, forme, hauteur du bas du toit, conduit de cheminée]
static func _maille_toit(L: Array[Vector2i], a_toit: Callable, fiche: Callable) -> ArrayMesh:
	var P := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray()
	for c in L:
		var F: Array = fiche.call(c); var coul := Color(Donnees.TEINTES.toits[F[0]].c[0]); var forme: int = F[1]; var base: float = F[2]; var pts := []
		for j in 3:
			for i in 3:   # neuf points par case, espacés d'une demi-case
				var d := 2.5; var q := Vector2(i, j) * .5
				for y in range(-3, 4): for x in range(-3, 4):
					if forme == 3 or (forme == 1 and y != 0) or (forme == 2 and x != 0): continue   # deux pans : la pente ne dépend que d'un sens
					var e := maxf(maxf(x - q.x, q.x - x - 1), maxf(y - q.y, q.y - y - 1)) if forme == 0 else maxf(x - q.x, q.x - x - 1) if forme == 1 else maxf(y - q.y, q.y - y - 1); if e < d and not a_toit.call(c + Vector2i(x, y)): d = maxf(0, e)
				if forme == 3: d = .12 / PENTE
				var v := Vector3((c.x & 15) + q.x, base + d * PENTE, (c.y & 15) + q.y); var s := Vector2.ZERO   # s : côté où le toit s'arrête
				for y in [-1, 1]: for x in [-1, 1]: if not a_toit.call(c + Vector2i((q + Vector2(x, y) * .25).floor())): s += Vector2(x, y)
				v += Vector3(signf(s.x) * .2, -.2 * PENTE if d == 0 else 0.0, signf(s.y) * .2); pts.append(v)   # le bord déborde un peu du mur
		var tri := func(x: Vector3, y: Vector3, z: Vector3, t: Color): P.append_array([x, y, z]); var nn := (z - x).cross(y - x).normalized(); for i in 3: N.append(nn); C.append(t)
		for j in 2:
			for i in 2:
				var p: Vector3 = pts[j * 3 + i]; var q: Vector3 = pts[j * 3 + i + 1]; var r: Vector3 = pts[j * 3 + i + 3]; var s: Vector3 = pts[j * 3 + i + 4]; var t := coul; t.v *= .93 + Monde.h(c.x * 2 + i, c.y * 2 + j, 77) * .12
				if absf(p.y - s.y) >= absf(q.y - r.y): tri.call(p, q, s, t); tri.call(p, s, r, t)
				else: tri.call(p, q, r, t); tri.call(q, s, r, t)
		if F.size() > 3 and F[3]:   # le conduit sort du toit, soudé à lui
			var m: Vector3 = pts[4]
			for g in [[.17, -.4, .5, Color("a5a4bd")], [.23, .5, .62, Color("8c8aa6")]]:
				var q := []; for d in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: q.append(m + Vector3(d.x * g[0], 0, d.y * g[0]))
				var b := Vector3(0, g[1], 0); var h := Vector3(0, g[2], 0); tri.call(q[0] + h, q[1] + h, q[2] + h, g[3]); tri.call(q[0] + h, q[2] + h, q[3] + h, g[3])
				for i in 4: var u: Vector3 = q[i]; var v: Vector3 = q[(i + 1) % 4]; tri.call(u + b, v + b, v + h, g[3].darkened(.08 * (i % 2))); tri.call(u + b, v + h, u + h, g[3].darkened(.08 * (i % 2)))
		for f in 4:   # tranche du bord, plus sombre, et pignon sous un toit à deux pans
			var a: Array = [[0, 1, 2], [2, 5, 8], [8, 7, 6], [6, 3, 0]][f]; if a_toit.call(c + Monde.COTES[f]): continue
			for i in 2:
				var p: Vector3 = pts[a[i]]; var q: Vector3 = pts[a[i + 1]]; var b := Vector3(0, -.13, 0); tri.call(p, p + b, q, coul.darkened(.22)); tri.call(q, p + b, q + b, coul.darkened(.22))
				if maxf(p.y, q.y) < base + .05 or forme == 3: continue
				var r := Vector3(Monde.COTES[f].x, 0, Monde.COTES[f].y) * -.16; var p0 := Vector3(p.x, base - .05, p.z) + r; var q0 := Vector3(q.x, base - .05, q.z) + r
				tri.call(p + r, p0, q + r, Color("f3e6cf")); tri.call(q + r, p0, q0, Color("e9d9bd"))
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = P; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_COLOR] = C; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
## À l'intérieur, on ne voit ni le toit ni les étages du dessus, autour du joueur
func _cacher_etages(cb: Vector2i) -> void:
	for k in _blocs:
		var b: Dictionary = _blocs[k]; var ombre := int(_cache(1, k, cb)); for m in b.meubles: if m.cast_shadow != ombre: m.cast_shadow = ombre
		if w.batis.has(k): for m in b.meubles: m.visible = ombre == 1   # les meubles des villages ne sont dessinés que quand on est entré dans une maison
		for n in b.etages: b.etages[n].n.visible = not _cache(n, k, cb); if b.etages[n].has("dedans"): b.etages[n].dedans.visible = _cache(n + 1, k, cb)
func _cache(n: int, k: Vector2i, cb: Vector2i) -> bool: return abri and n > _etage and maxi(absi(k.x - cb.x), absi(k.y - cb.y)) < 2
## Vrai si ce point est à un étage caché
func _invisible(p: Vector2) -> bool: return _cache(Monde.niveau(p), Monde.bloc_de(Monde.case_de(Monde.au_sol(p))), Monde.bloc_de(Monde.case_de(_centre)))
func _custom(n: String, x: float, z: float) -> Color: n = n.get_slice(":", 0); return Color(x, SOUPLES.get(n, 0.0), z, 1.0 if n in SOLIDES_HAUTS else 2.0 if n in ["mur", "porte"] else 3.0 if n == "belle" else 0.0)
func _plus(L: Dictionary, b: Dictionary, n: String, c: Vector2i, r: float, e: float, dy: float, suivi: bool) -> void:
	var niv := Monde.niveau_c(c); var dedans := suivi and w.couvert(Monde.centre(c)) and (niv == 0 or _close(b, c))
	if niv or dedans: n += "|%d" % niv + ("|d" if dedans else "")
	if not L.has(n): L[n] = []
	if suivi: b.place[c] = [n, L[n].size()]
	L[n].append(Transform3D(Basis(Vector3.UP, r).scaled(Vector3.ONE * e), Vector3((c.x & 15) + .5, _base(Monde.centre(c)) + dy, (c.y & 15) + .5)))
## Tas posé par terre : on voit son premier objet, ramené à la taille d'une petite chose ; une lame est couchée
func _par_terre(L: Dictionary, b: Dictionary, c: Vector2i) -> void:
	var D: Dictionary = w.reserves.get(c, {}); if D.is_empty(): return
	var k: String = D.keys()[0]; var R := Donnees.piece(k); var n: String = Donnees.image_objet(k) if R.is_empty() else "i_" + R.r.img if Modeles.LISTE.has("i_" + R.r.img) else R.r.img; if not Modeles.LISTE.has(n): n = "i_tourte"
	_plus(L, b, n, c, 0, 1, 0, true); var A := Modeles.maillage(n).get_aabb(); var B3 := Basis(Vector3.UP, (c.x * 7 + c.y * 13) % 12 * PI / 6) * (Basis(Vector3.RIGHT, PI / 2) if R and Donnees.MAINS.has(R.r.f) and A.get_longest_axis_index() == 1 else Basis()); B3 = B3.scaled(Vector3.ONE * (.75 if R else .5) / A.get_longest_axis_size())
	var m: Transform3D = L[b.place[c][0]][-1]; var T := Transform3D(B3) * A; m.basis = B3; m.origin += Vector3(-T.get_center().x, .01 - T.position.y, -T.get_center().z); L[b.place[c][0]][-1] = m
## Vrai si une pièce d'étage ne se voit pas du dehors : murs tout autour, pas de porte, couverte partout
func _close(b: Dictionary, c: Vector2i) -> bool:
	if not b.closes.has(c): var L := w.piece(c); var v := not L.is_empty() and not w.a_porte(L) and L.all(func(x): return w.couvert(Monde.centre(x))); b.closes[c] = v; for x in L: b.closes[x] = v
	return b.closes[c]
func _bati(c: Vector2i) -> bool: return w.brut(c) in Donnees.PAROIS
func _debout(c: Vector2i) -> bool: return (_bati(c + Vector2i.UP) or _bati(c + Vector2i.DOWN)) and not (_bati(c + Vector2i.LEFT) or _bati(c + Vector2i.RIGHT))

## Petites réactions du décor. genre : "coup" (l'arbre tremble), "rebond" (objet posé), "frole" (herbe traversée) ; retard en secondes
func reagir(c: Vector2i, genre: String, sens := 1.0, retard := 0.0) -> void:
	for e in _effets: if e.c == c and e.g == genre and genre == "frole" and e.t < .5: return
	_effets.append({"c": c, "g": genre, "t": -retard, "s": sens})
func _animer_decor(dt: float) -> void:
	var choc := Vector4(0, -99, 0, 0); var penche := 0.0
	for i in range(_effets.size() - 1, -1, -1):
		var e: Dictionary = _effets[i]; e.t += dt; if e.t < 0: continue
		var b = _blocs.get(Monde.bloc_de(Monde.au_sol_c(e.c))); var fini: bool = e.t > .9
		if fini: _effets.remove_at(i)
		if not b or not b.place.has(e.c): continue
		var p: Array = b.place[e.c]; var x := 0.0; var z := 0.0; var q := exp(-5.0 * e.t)
		if not fini: match e.g:
			"coup": x = sin(e.t * 34) * .13 * q * e.s; z = -sin(e.t * 30) * .07 * q
			"rebond": z = -cos(e.t * 20) * .45 * q
			"frole": x = sin(e.t * 12) * .5 * q * e.s
		if p[0] == "": var q0: Vector3 = b.n.position + p[1]; choc = Vector4(q0.x, q0.y, q0.z, z); penche = x; continue   # un seul mur bouge à la fois
		b.lots[p[0]].multimesh.set_instance_custom_data(p[1], _custom(p[0], x, z))
	_mat_maison.set_shader_parameter("choc", choc); _mat_maison.set_shader_parameter("penche", penche)

# ---------- personnages ----------
func _maille(n: String, parent: Node3D, p := Vector3.ZERO, teinte := "", m: Material = null) -> MeshInstance3D: var i := MeshInstance3D.new(); i.mesh = Modeles.maillage(n, teinte); i.material_override = m if m else _mat_perso; i.position = p; parent.add_child(i); return i
## Corps de chaque transformation : patte = modèle, p = attaches, bonnet = place du bonnet simple, puis des autres
const CORPS := {
	"sanglier": {"patte": "s_patte", "p": [Vector3(-.2, .28, .26), Vector3(.2, .28, .26), Vector3(-.2, .28, -.38), Vector3(.2, .28, -.38)], "bonnet": [Vector3(0, .82, .4), Vector3(0, .53, .38)]},
	"bouc": {"patte": "p_bouc", "p": [Vector3(-.17, .3, .22), Vector3(.17, .3, .22), Vector3(-.17, .3, -.38), Vector3(.17, .3, -.38)], "bonnet": [Vector3(0, 1.14, .46), Vector3(0, .85, .42)]},
	"brume": {"patte": "m_patte", "p": [Vector3(-.14, .44, .22), Vector3(.14, .44, .22), Vector3(-.14, .44, -.36), Vector3(.14, .44, -.36)], "bonnet": [Vector3(0, 1.3, .42), Vector3(0, 1.04, .4)]},
	"grenouille": {"patte": "g_patte", "p": [Vector3(-.3, .2, .24), Vector3(.3, .2, .24), Vector3(-.36, .2, -.26), Vector3(.36, .2, -.26)], "bonnet": [Vector3(0, .7, .14), Vector3(0, .48, .14)]},
	"sorciere": {"patte": "g_patte", "p": [], "bonnet": [Vector3(0, 1.25, .02), Vector3(0, .99, 0)]},
	"loup": {"patte": "l_patte", "p": [Vector3(-.17, .3, .22), Vector3(.17, .3, .22), Vector3(-.17, .3, -.42), Vector3(.17, .3, -.42)], "bonnet": [Vector3(0, 1.02, .48), Vector3(0, .74, .46)]},
	"dragon": {"patte": "d_patte", "p": [Vector3(-.22, .22, .16), Vector3(.22, .22, .16), Vector3(-.24, .22, -.34), Vector3(.24, .22, -.34)], "bonnet": [Vector3(0, 1.06, .32), Vector3(0, .78, .3)]},
}
## Corps d'animal d'un joueur transformé ; son bonnet est posé par _habiller
func _animal(g: Node3D, forme: String) -> Dictionary:
	var b := Node3D.new(); g.add_child(b); _maille(forme, b); var L := []
	for p in CORPS[forme].p: L.append(_maille(CORPS[forme].patte, b, p))
	return {"b": b, "pattes": L, "f": forme, "elan": 0.0, "bonnet": _maille("s_bonnet", b, Vector3.ZERO, "#ffffff")}
func _joueur_animal(P: Dictionary, j: Dictionary) -> void:
	var fonce: bool = j.fonce > 0; var v := 24.0 if fonce else 15.0; var b: Node3D = P.animal.b; var m := 1.0 if j.marche or fonce else 0.0
	for i in P.animal.pattes.size(): P.animal.pattes[i].rotation.x = sin(t * v + (0.0 if i in [0, 3] else PI)) * .8 * m
	b.position = Vector3(0, absf(sin(t * v)) * .08 * m, 0); b.rotation = Vector3(.16 if fonce else sin(t * v) * .05 * m, 0, 0 if m else sin(t * 1.6 + P.ph) * .02)
	var r := 1 + sin(t * 2.4 + P.ph) * .015; b.scale = Vector3(2 - r, r, 1.12 if fonce else 1.0); var C: Dictionary = Donnees.FORMES[P.animal.f].get("charge", {})
	P.animal.elan = P.animal.elan + get_process_delta_time() if fonce else 0.0; if C.has("fiole"): b.position.y = .28 + sin(t * 3 + P.ph) * .06; b.rotation = Vector3(-.35 if fonce else .18 * m, 0, sin(t * 2.2 + P.ph) * .06)   # le mortier flotte
	elif C.has("onde") and fonce: var q := minf(1, P.animal.elan / C.t); b.position.y = sin(q * PI) * 1.3; b.rotation.x = -.5 + q   # bond du bouc
	elif C.has("souffle") and fonce: b.rotation.x = -.35 + minf(1, P.animal.elan / C.t) * .65   # il inspire, puis souffle
	_rouler(b, j.roule, .5)
## Galipette autour du milieu du corps
func _rouler(b: Node3D, reste: float, mil: float) -> void:
	if reste <= 0: return
	var a := (1 - reste / Donnees.ESQUIVE.t) * TAU; b.rotation = Vector3(a, 0, 0); b.position = Vector3(0, mil - mil * cos(a) + .12 * sin(a / 2), -mil * sin(a))
## Hache, pioche, houe, marteau : demi-tour du manche, pour que le fer regarde devant le personnage. 0 pour les armes qui balaient
func _fer(lame: int) -> float: var n: String = Donnees.LAMES[clampi(lame, 0, Donnees.LAMES.size() - 1)]; return PI if n == "marteau" or n.begins_with("hache") or n.begins_with("pioche") or n.begins_with("houe") else 0.0
## j : Dictionary {id, p, a, c, epee, marche, coup, touche, ko, forme, roule, fonce}
func _joueur(j: Dictionary, dt: float) -> void:
	var P = _persos.get(j.id)
	if P and P.c != j.c: P.g.queue_free(); P = null
	if P and j.has("fixe") and P.eq == j.equip:   # un marchand qui respire : une image sur trois suffit
		if (_tour + j.n) % 3: P.vu = t; return
		dt *= 3
	if P and j.has("foulees") and P.has("poses"): P.vu = t; _marcheur(P, j, dt); return
	if not P:
		var g := Node3D.new(); var b := Node3D.new(); g.add_child(b); add_child(g); var main := Node3D.new(); b.add_child(main)
		P = {"g": g, "b": b, "c": j.c, "e": -1, "eq": -1, "jg": _maille("jambe", b, Vector3(-.12, .22, 0)), "jd": _maille("jambe", b, Vector3(.12, .22, 0)), "corps": _maille("corps", b, Vector3.ZERO, "#ffffff"), "tete": _maille("tete", b, Vector3(0, .68, 0)), "main": main, "lame": null, "pas": 0.0, "ph": randf() * 9, "f": "", "animal": null, "n": -9.0}; _persos[j.id] = P
	if P.f != j.forme:
		P.f = j.forme; P.n = t; P.b.visible = j.forme == ""; if P.animal: P.animal.b.queue_free(); P.animal = null
		if j.forme != "": P.animal = _animal(P.g, j.forme); P.eq = -1
	var ne: float = t - P.n; var gr := 1 - exp(-6 * ne) * cos(ne * 15) * .8; P.g.scale = (Vector3(2 - gr, gr, 2 - gr) if ne < 1 else Vector3.ONE) * (.82 if j.has("nain") else 1.0)   # rebond en changeant de forme
	if P.e != j.epee: P.e = j.epee; if P.lame: P.lame.queue_free()
	if not is_instance_valid(P.lame) or P.lame.is_queued_for_deletion(): P.lame = _maille(Donnees.LAMES[clampi(j.epee, 0, Donnees.LAMES.size() - 1)], P.main)
	if P.eq != j.get("equip", 0): P.eq = j.get("equip", 0); _habiller(P); if j.has("fixe"): _souder_corps(P, j)
	if j.has("foulees"): _promeneur(P, j); _marcheur(P, j, dt); return
	var s := sin(t * 13) if j.marche else 0.0; P.g.position = pos3(j.p, -.12 if j.forme == "grenouille" and w.sol(Monde.case_de(j.p)) == 1 else 0.0); P.g.rotation.y = lerp_angle(P.g.rotation.y, j.a, minf(1, dt * 16))
	P.jg.rotation.x = s * .9; P.jd.rotation.x = -s * .9; P.b.position.y = absf(s) * .07; var r := 1 + sin(t * 2.4 + P.ph) * .015 - (absf(cos(t * 13)) - .5) * (.07 if j.marche else 0.0)
	P.corps.scale = Vector3(2 - r, r, 2 - r); P.tete.position.y = .68 * r; P.tete.rotation = Vector3(0, 0 if j.marche else sin(t * .7 + P.ph) * .22, s * .07)   # respire et regarde autour de lui
	P.b.rotation.x = -1.45 if j.ko else 0.0; if j.ko: P.b.position.y = .2
	_rouler(P.b, j.roule, .45); if P.animal: _joueur_animal(P, j)
	var k: float = j.coup; var fer := _fer(j.epee)
	if k > 0 and fer: P.main.rotation = Vector3(lerpf(-1.9, .4, (1 - k) * (1 - k)), -.2, fer); P.main.position = Vector3(.3, .5, .12)   # de haut en bas, le fer devant
	else: P.main.rotation = Vector3(.1 if k > 0 else -.7, 1.7 - (1 - k) * 3.3 if k > 0 else .1, fer); P.main.position = Vector3(.3 - ((1 - k) * .25 if k > 0 else 0.0), .45, .08)
	P.g.visible = not (j.touche and int(t * 14) % 2 == 1) and not _invisible(j.p); P.vu = t
	if j.marche and not j.ko:
		P.pas += dt
		if P.pas > (.11 if j.fonce > 0 else .24): P.pas = 0.0; pas.emit(j.id, j.p)
signal pas(id, p: Vector2)
## Un villageois qui ne marche jamais : tout son corps en un seul maillage, donc un seul appel de dessin
static var _soudes := {}
func _souder_corps(P: Dictionary, j: Dictionary) -> void:
	var cle := [P.c, P.eq, j.has("nain")]
	if not _soudes.has(cle):
		var st := SurfaceTool.new(); var L := [[P.corps.mesh, Transform3D.IDENTITY], [P.tete.mesh, Transform3D(Basis(), Vector3(0, .68, 0))], [P.jg.mesh, Transform3D(Basis(), P.jg.position)], [P.jd.mesh, Transform3D(Basis(), P.jd.position)], [P.lame.mesh, Transform3D(Basis.from_euler(Vector3(-.7, .1, _fer(j.epee))), Vector3(.3, .45, .08))]]
		if j.has("nain"): L.append([Modeles.maillage("barbe"), L[1][1]])
		for x in L: st.append_from(x[0], 0, x[1])
		_soudes[cle] = st.commit()
	P.corps.mesh = _soudes[cle]; for n in [P.tete, P.jg, P.jd, P.main]: n.visible = false
## Un passant des villes : ses foulées sont des maillages tout prêts, qu'on échange comme les images d'un dessin animé. Un seul appel de dessin par personne, même en marche
static var _pas_prets := {}
const FOULEES := 5
func _promeneur(P: Dictionary, j: Dictionary) -> void:
	var cle := [P.c, P.eq]
	if P.get("foulee") != cle:
		P.foulee = cle
		if not _pas_prets.has(cle):
			var M := mailles_habit(P.eq, Modeles.COULEURS[clampi(P.c, 0, 5)]); var L := []
			for i in FOULEES:
				var a := (i / float(FOULEES - 1) * 2 - 1) * .8; var st := SurfaceTool.new()
				for x in [[M[0], Transform3D.IDENTITY], [M[1], Transform3D(Basis(Vector3.BACK, a * .07), Vector3(0, .68, 0))], [M[2], Transform3D(Basis(Vector3.RIGHT, a), Vector3(-.12, .22, 0))], [M[2], Transform3D(Basis(Vector3.RIGHT, -a), Vector3(.12, .22, 0))]]: st.append_from(x[0], 0, x[1])
				L.append(st.commit())
			_pas_prets[cle] = L
		P.poses = _pas_prets[cle]; for n in [P.tete, P.jg, P.jd, P.main]: n.visible = false
func _marcheur(P: Dictionary, j: Dictionary, dt: float) -> void:
	if P.get("q") == j.p and (_tour + j.n) % 3: return
	P.q = j.p; if _invisible(j.p): P.g.visible = false; return
	var s := sin(t * 9 + P.ph) if j.marche else 0.0; P.corps.mesh = P.poses[roundi((s + 1) / 2 * (FOULEES - 1))]; P.b.position.y = absf(s) * .05
	P.g.position = pos3(j.p); P.g.rotation.y = lerp_angle(P.g.rotation.y, j.a, minf(1, dt * 8)); P.g.visible = true; P.vu = t
## Vêtements et armure portés, d'après un seul nombre (voir Jeu.tenue). Tout est soudé au corps, à la tête et aux jambes : s'habiller n'ajoute aucun appel de dessin
func _habiller(P: Dictionary) -> void:
	var col: String = Modeles.COULEURS[clampi(P.c, 0, 5)]; var M := mailles_habit(P.eq, col); P.corps.mesh = M[0]; P.tete.mesh = M[1]; P.jg.mesh = M[2]; P.jd.mesh = M[2]
	if not P.animal: return
	var v := _bonnet_de(P.eq); var n: MeshInstance3D = P.animal.bonnet; var simple: bool = v.m == "bonnet"; n.visible = v.m != "b_aucun"   # le même bonnet, en petit, sur la tête de l'animal
	n.mesh = Modeles.maillage("s_bonnet" if simple else v.m, Donnees.couleur_habit(v, P.eq >> 20 & 15, col)); n.position = CORPS[P.animal.f].bonnet[0 if simple else 1]; n.scale = Vector3.ONE * (1.0 if simple else .62)
static func _vetement(D: Dictionary, i: int) -> Dictionary: return D.values()[i if i < D.size() else 0]
static func _bonnet_de(eq: int) -> Dictionary: return _vetement(Donnees.BONNETS, eq >> 15 & 31)
## [corps, tête, jambe] d'un joueur habillé
static func mailles_habit(eq: int, col: String) -> Array:
	var H := _vetement(Donnees.HABITS, eq >> 6 & 31); var B := _bonnet_de(eq); var a := eq & 3; var c := eq >> 2 & 3; var ch := Donnees.couleur_habit(H, eq >> 11 & 15, col)
	return [Modeles.maillage(H.m + (">plastron%d" % a if a else ""), ch), Modeles.maillage("tete>" + B.m + (">casque%d" % c if c else ""), Donnees.couleur_habit(B, eq >> 20 & 15, col)), Modeles.maillage(H.get("jambe", "jambe") + ["", ">sabot", ">botte", ">botte3"][eq >> 4 & 3], ch)]
func _bete(m: Betes.Bete, dt: float) -> void:
	var M := m.def(); var boss := M.has("boss"); var P = _betes.get(m.id)
	if not P:
		var g := Node3D.new(); var b := Node3D.new(); g.add_child(b); add_child(g); var mt := StandardMaterial3D.new(); mt.vertex_color_use_as_albedo = true; mt.vertex_color_is_srgb = true; mt.roughness = 1; mt.specular_mode = 2; mt.emission_enabled = true; mt.emission = Color("5fe0ff") if m.k == "follet" else Color.WHITE; _maille(m.mod if m.mod else m.k, b, Vector3.ZERO, "", mt)
		P = {"g": g, "b": b, "m": mt, "ailes": [], "rond": null, "s": 0, "ts": t}
		if M.has("onde"): P.rond = _maille_ronde(Color(1, .23, .32, .45) if m.k != "drekavac" else Color(.62, .5, 1, .5)); P.rond.scale = Vector3(M.onde, 1, M.onde); g.add_child(P.rond)
		if M.has("souffle"): P.cone = _maille_cone(Color(1, .23, .32, .45)); P.cone.scale = Vector3(M.souffle, 1, M.souffle); P.cone.position.y = .15; g.add_child(P.cone)
		if m.k == "nachtkrapp": for s in [0.0, PI]: var a := Node3D.new(); a.position = Vector3(.18 if s == 0.0 else -.18, .9, 0); a.rotation.y = s; b.add_child(a); P.ailes.append(_maille("aile", a, Vector3.ZERO, "", mt))
		var al := MeshInstance3D.new()
		if boss: al.mesh = PlaneMesh.new(); al.mesh.size = Vector2(1.5, 9); al.position = Vector3(0, .15, 4.5)
		else: al.mesh = CylinderMesh.new(); al.mesh.top_radius = .75; al.mesh.bottom_radius = .75; al.mesh.height = .02; al.position.y = .1
		var ma := StandardMaterial3D.new(); ma.albedo_color = Color(1, .23, .32, .45); ma.transparency = 1; ma.shading_mode = 0; al.material_override = ma; al.cast_shadow = 0; g.add_child(al); P.al = al; g.scale = Vector3.ONE * .1; _betes[m.id] = P
	P.vu = t; P.g.scale = P.g.scale.lerp(Vector3.ONE, minf(1, dt * 9)); P.g.position = pos3(m.p); P.g.rotation.y = lerp_angle(P.g.rotation.y, m.a, minf(1, dt * 12)); P.al.visible = m.s == 2 and not M.has("saute")
	if P.s != m.s: P.s = m.s; P.ts = t
	if P.rond: P.rond.visible = m.s in [7, 8] or (M.has("saute") and m.s in [2, 3]); P.rond.position = Vector3(0, .15, 0 if m.s == 7 else 4.0 if m.s == 8 else 4.0 * (1 - minf(1, (t - P.ts) / .5) if m.s == 3 else 1.0))   # le cercle où il va frapper
	if P.has("cone"): P.cone.visible = m.s == 11
	P.b.visible = not m.brume(); if m.brume() and int(t * 7) != int((t - dt) * 7): poussiere("brume", m.p, .5)
	var saut := .15 + sin(t * 4 + m.id) * .12 if M.has("vole") else 0.0 if m.s == 4 else absf(sin(t * (6 if boss else 9) + m.id)) * (.05 if boss else .14)
	if M.has("saute") and m.s == 3: saut = sin(minf(1, (t - P.ts) / .5) * PI) * 1.7
	if m.s == 10: saut = 0.0
	if M.has("cache"): P.terre = lerpf(P.get("terre", 1.0), float(m.s == 0), minf(1, dt * 7)); saut = lerpf(saut, -.52 + sin(t * 1.5 + m.id) * .03, P.terre)   # seuls ses yeux dépassent de la boue
	P.b.position = Vector3(sin(t * 55) * .03 if m.s in [2, 7, 8, 11] else 0.0, saut, 0); P.b.rotation = Vector3(-.25 if m.s in [2, 11] else .3 if m.s in [3, 12] else 0.0, 0, sin(t * 7) * .12 if m.s == 4 else 0.0); var e := 1 + maxf(0, m.flash) * .8 - (saut * .5 if not boss else 0.0); P.b.scale = Vector3(e, 2 - e, e)
	var gele := m.s == 10; if P.get("gele", false) != gele: P.gele = gele; P.m.emission = Color("4fb4ff") if gele or m.k == "follet" else Color.WHITE; if gele: poussiere("givre", m.p, .7)
	P.m.emission_energy_multiplier = .8 if m.flash > 0 else .55 if gele else .5 if m.k == "follet" else .25 if m.k == "reflet" else 0.0
	for a in P.ailes: a.rotation.z = sin(t * 11 + m.id) * .7

## Animaux gentils : un seul lot par pièce (corps, tête, pattes) et par sorte, donc le nombre d'animaux ne change presque pas le coût d'affichage
const ALLURES := {   # tete = attache de la tête, pattes = attaches, h = hauteur de patte
	"poule": {"tete": Vector3(0, .42, .16), "pattes": [Vector3(-.08, .16, 0), Vector3(.08, .16, 0)], "h": .14},
	"mouton": {"tete": Vector3(0, .62, .34), "pattes": [Vector3(-.17, .26, .2), Vector3(.17, .26, .2), Vector3(-.17, .26, -.22), Vector3(.17, .26, -.22)], "h": .24},
	"vache": {"tete": Vector3(0, .74, .46), "pattes": [Vector3(-.2, .28, .28), Vector3(.2, .28, .28), Vector3(-.2, .28, -.32), Vector3(.2, .28, -.32)], "h": .26},
	"herisson": {"tete": Vector3(0, .2, .2), "pattes": [Vector3(-.1, .08, .12), Vector3(.1, .08, .12), Vector3(-.1, .08, -.14), Vector3(.1, .08, -.14)], "h": .06},
	"grue": {"tete": Vector3(0, .74, .2), "pattes": [Vector3(-.08, .42, 0), Vector3(.08, .42, 0)], "h": .4},
	"renne": {"tete": Vector3(0, .88, .36), "pattes": [Vector3(-.15, .44, .24), Vector3(.15, .44, .24), Vector3(-.15, .44, -.3), Vector3(.15, .44, -.3)], "h": .4},
	"renard": {"tete": Vector3(0, .46, .24), "pattes": [Vector3(-.1, .2, .16), Vector3(.1, .2, .16), Vector3(-.1, .2, -.16), Vector3(.1, .2, -.16)], "h": .18},
}
const MAX_LOT := 40
var _lots := {}; var _tour := 0; var _rang := []; var _allures := {}   ## sorte -> [corps, têtes, pattes] ; animal -> {a : orientation douce, n : arrivée, q : baisse de la tête, y : couché}
func _lot_animaux(k: String) -> Array:
	if _lots.has(k): return _lots[k]
	var L := []
	for i in 3:
		var mi := MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = Modeles.maillage("a_" + k + ["", "_tete", "_patte"][i]); mm.instance_count = MAX_LOT * (4 if i == 2 else 1); mm.visible_instance_count = 0
		mi.multimesh = mm; mi.material_override = _mat_sol; mi.cast_shadow = 1 if i == 0 else 0; add_child(mi); L.append(mm)
	_lots[k] = L; return L
var ronde := []; var decor := []; var _figures := {}   ## passants : animaux en plus, et modèles posés [modèle, position, orientation]
func _figurer() -> void:
	for d in decor:
		if not _figures.has(d[0]): _figures[d[0]] = _maille(d[0], self, Vector3.ZERO, "", _mat_sol)
		var n: Node3D = _figures[d[0]]; n.position = pos3(d[1]); n.rotation.y = d[2]; n.scale.y = 1 + sin(t * 1.6) * .012
	for k in _figures.keys(): if not decor.any(func(d): return d[0] == k): _figures[k].queue_free(); _figures.erase(k)
func _troupeau(p: Vector2, pas: float) -> void:
	var dt := pas
	var nb := {}; var vus := {}; _tour += 1; var L0 := (w.animaux + ronde if ronde else w.animaux).filter(func(m): return Monde.au_sol(m.p).distance_to(p) < 27 and not _invisible(m.p)); var rang := L0.map(func(m): return m.id); var tout: bool = rang != _rang; _rang = rang
	for m: Animaux.Animal in L0:
		if nb.get(m.k, 0) >= MAX_LOT: continue
		var i: int = nb.get(m.k, 0); nb[m.k] = i + 1; vus[m.id] = true; var n: int = 1 if m.suit or m.saut > 0 else 2 if m.s == 1 else 4; if not tout and (_tour + i) % n: continue   # tranquille, il est redessiné une image sur deux, au repos une sur quatre
		var L := _lot_animaux(m.k); var A: Dictionary = ALLURES[m.k]
		if not _allures.has(m.id): _allures[m.id] = {"a": m.a, "n": t, "q": 0.0, "y": 0.0}
		var V: Dictionary = _allures[m.id]; dt = pas * n
		V.a = lerp_angle(V.a, m.a, minf(1, dt * 9)); var dort: bool = m.s == 4; var mange: bool = m.s in [2, 3]; var ph: float = t + m.id * 1.7
		V.q = lerpf(V.q, 1.0 if mange else .55 if dort else 0.0, minf(1, dt * 5)); V.y = lerpf(V.y, A.h * .8 if dort else 0.0, minf(1, dt * 4))
		var va: bool = m.s == 1; var age := m.age(w.t); var g: float = (.5 + .5 * age) * minf(1, .2 + (t - V.n) * 3); var v := 13.0 if m.k != "vache" else 9.0
		var saut: float = absf(sin(m.saut * TAU)) * .22 if m.saut > 0 else absf(sin(ph * v)) * .05 if va else 0.0; var r := 1 + sin(ph * (1.3 if dort else 2.3)) * .02
		var G := Transform3D(Basis(Vector3.UP, V.a).scaled(Vector3.ONE * g), pos3(m.p, (saut - V.y) * g)); L[0].set_instance_transform(i, G * Transform3D(Basis(Vector3.BACK, sin(ph * v) * .05 if va else 0.0).scaled(Vector3(2 - r, r, 1)), Vector3.ZERO))
		var hoche: float = V.q * (.75 + (sin(ph * 9) * .22 if mange else 0.0)) + (sin(ph * v) * .08 if va else 0.0); var tourne: float = 0.0 if va or mange or dort else sin(ph * .8) * .45
		L[1].set_instance_transform(i, G * Transform3D(Basis(Vector3.UP, tourne) * Basis(Vector3.RIGHT, hoche) * Basis.from_scale(Vector3.ONE * (1.35 - .35 * age)), A.tete))
		for j in 4:
			var q: Vector3 = A.pattes[j % A.pattes.size()]; var b := Basis(Vector3.RIGHT, sin(ph * v + (0.0 if j in [0, 3] else PI)) * .7 if va else 0.0)
			L[2].set_instance_transform(i * 4 + j, G * Transform3D(b, q + Vector3(0, V.y, 0)) if not dort else Transform3D(Basis.from_scale(Vector3.ZERO), G.origin))
	for k in _lots: for i in 3: _lots[k][i].visible_instance_count = nb.get(k, 0) * (4 if i == 2 else 1)
	for k in _allures.keys(): if not vus.has(k): _allures.erase(k)

## Un objet ramassé saute puis vole jusqu'au joueur
func butin(k: String, de: Vector2, n: int) -> void:
	for i in mini(n, 4):
		var o := _maille(Donnees.IMAGES.get(k, "i_" + k), self, Vector3.ZERO, "", _mat_sol); o.scale = Vector3.ONE * .55; var a := randf() * TAU
		_vols.append({"n": o, "k": k, "t": -i * .07, "de": pos3(de, .4), "v": Vector3(cos(a) * .8, 0, sin(a) * .8)})
func _animer_vols(dt: float, moi: Vector2) -> void:
	for i in range(_vols.size() - 1, -1, -1):
		var v: Dictionary = _vols[i]; v.t += dt; var q := maxf(0, v.t); var sol: Vector3 = v.de + v.v * minf(q, .45) * 1.6; sol.y += absf(sin(minf(q, .45) / .45 * PI)) * .9
		v.n.position = sol if q < .5 else sol.lerp(pos3(moi, .6), ease((q - .5) / .28, 2)); v.n.rotation.y = q * 6; v.n.visible = v.t >= 0
		if q > .78: v.n.queue_free(); _vols.remove_at(i); ramasse.emit(v.k)

## Trait magique du bâton
func trait_magique(de: Vector2, vers: Vector2) -> void:
	if Monde.au_sol(de).distance_to(_centre) > LOIN: return
	var n := _maille("trait", self, pos3(de, .7), "", _mat_trait); n.cast_shadow = 0; _traits.append({"n": n, "de": pos3(de, .7), "vers": pos3(vers, .6), "p": vers, "t": 0.0, "d": maxf(.05, de.distance_to(vers) / Donnees.SORT.v)})
func _animer_traits(dt: float) -> void:
	for i in range(_traits.size() - 1, -1, -1):
		var v: Dictionary = _traits[i]; v.t += dt; v.n.position = v.de.lerp(v.vers, minf(1, v.t / v.d)); v.n.rotation = Vector3(t * 9, t * 13, 0); v.n.scale = Vector3.ONE * (1 + sin(t * 40) * .2)
		if v.t >= v.d: v.n.queue_free(); _traits.remove_at(i); poussiere("magie", v.p, .6)
var _queue: CylinderMesh
func _trainee() -> Mesh:   # cône de lumière derrière l'étoile qui tombe
	if not _queue: _queue = CylinderMesh.new(); _queue.bottom_radius = .13; _queue.top_radius = 0.0; _queue.height = 1.1; _queue.radial_segments = 6; _queue.rings = 0; _queue.cap_bottom = false; var m := StandardMaterial3D.new(); m.shading_mode = 0; m.transparency = 1; m.blend_mode = 1; m.disable_fog = true; m.albedo_color = Color(1, .85, .45, .4); _queue.material = m
	return _queue
## Étoile filante : un trait clair descend du ciel jusqu'à la case
func filante(c: Vector2i, d: float) -> void:
	var b := pos3(Monde.centre(c), .2); if Vector2(b.x, b.z).distance_to(_centre) > LOIN: return
	var n := _maille("etoile", self, b, "", _mat_trait); n.cast_shadow = 0; n.scale = Vector3(.8, .8, 3); var a := b + Vector3(-5, 12, -3.5)
	var v := MeshInstance3D.new(); v.mesh = _trainee(); v.cast_shadow = 0; v.rotation.x = PI / 2; v.position.z = .55; n.add_child(v); n.look_at_from_position(a, b); var q := create_tween(); q.tween_property(n, "position", b, d).from(a).set_ease(Tween.EASE_IN); q.tween_callback(n.queue_free)
## Braises de la forge et étincelles de la table de magie, pour la plus proche de chaque sorte
func _animer_etablis(p: Vector2, dt: float) -> void:
	_tic_etabli += dt; if _tic_etabli < .9: return
	_tic_etabli = 0.0; var pres := {}
	for b in _blocs.values(): for e in b.etablis: var d := Monde.centre(e[0]).distance_to(p + Vector2(0, _etage * Monde.HAUT)); if d < 11 and (not pres.has(e[1]) or d < pres[e[1]][0]): pres[e[1]] = [d, Monde.centre(e[0])]
	if pres.has("forge"): poussiere("braises", pres.forge[1] + Vector2(-.18, -.2), 1.5)
	if pres.has("cuisine"): poussiere("poussiere", pres.cuisine[1], 1.1)
	if pres.has("passage"): poussiere("magie", pres.passage[1], .9)
	if pres.has("magie"): poussiere("magie", pres.magie[1], .9)

var _centre := Vector2.ZERO   ## position du joueur, pour ignorer ce qui est loin
## c = case ou bord de case visé, ou null
func viser(c, ok: bool, zone := Rect2i()) -> void:   ## zone = cases entourées ensemble (houe)
	var mur: bool = c != null and Monde.est_arete(c); _curseur.visible = c != null and not mur; _curseur_mur.visible = mur; if c == null: return
	_curseur.material_override.albedo_color = Color.WHITE if ok else Color("ff5a5a"); var e := 1 + sin(t * 6) * .04; var p := Monde.milieu(c)
	if mur: _curseur_mur.position = pos3(p, .1); _curseur_mur.rotation.y = PI / 2 if Monde.debout(c) else 0.0; _curseur_mur.scale = Vector3(e, 1, e)
	else: _curseur.mesh.inner_radius = .56 if zone.get_area() < 2 else .64; _curseur.position = pos3(p if zone.get_area() < 2 else Vector2(zone.position) + Vector2(zone.size) / 2, .08); _curseur.basis = Basis.from_scale(Vector3(maxi(1, zone.size.x), .2, maxi(1, zone.size.y)) * e) * Basis(Vector3.UP, PI / 4)

## etat : {moi, autres: Array, betes: Array[Bete]}
func dessiner(moi: Dictionary, autres: Array, betes: Array[Betes.Bete], dt: float) -> Dictionary:
	t += dt; var p := Monde.au_sol(moi.p); _centre = p; _etage = Monde.niveau(moi.p); abri = w.couvert(moi.p); var ici := pos3(moi.p); var cb := Monde.bloc_de(Monde.case_de(p)); var rayon := 3 if horizon or (zoom > 1.3 and get_viewport().get_visible_rect().size.aspect() > 1.2) else 2   # très loin et couché : on voit plus large
	# blocs : on oublie les lointains, puis on en crée un par image (les 9 plus proches d'un coup au premier affichage)
	for k in _blocs.keys(): if maxi(absi(k.x - cb.x), absi(k.y - cb.y)) > 4: _blocs[k].n.queue_free(); _blocs.erase(k)
	for k in _prets.keys(): if maxi(absi(k.x - cb.x), absi(k.y - cb.y)) > 4: _prets[k].free(); _prets.erase(k)
	if _hauteurs.size() > 150: for k in _hauteurs.keys(): if not _blocs.has(k): _hauteurs.erase(k)
	var neufs := 0
	for r in range(0, rayon + 1):
		for y in range(-r, r + 1):
			for x in range(-r, r + 1):
				var k := cb + Vector2i(x, y); if maxi(absi(x), absi(y)) != r or _blocs.has(k) or (neufs > 0 and _blocs.size() >= 9): continue
				neufs += 1
				if _blocs.size() < 9 or _prets.has(k): _remplir(k)
				elif _hauteurs.has(k): _prets[k] = _terrain(k)
				else: _haut(k)   # travail partagé sur trois images : le relief, le sol, puis le décor
	for k in _blocs: if w.t > _blocs[k].echeance and not _sales.has(k): _sales[k] = false; break   # quelque chose vient de pousser : un bloc par image, sans à-coup
	for k in _sales: if _blocs.has(k): _remplir(k, _sales[k])
	_sales.clear(); _cacher_etages(cb); _animer_decor(dt); _animer_vols(dt, moi.p); _animer_traits(dt); _animer_etablis(p, dt)
	# vue rapprochée : en marchant de côté, la caméra passe lentement derrière, et finit son tour à l'arrêt ; tout droit ou à reculons, elle ne bouge pas. Vue éloignée : retour à l'angle fixe le plus proche
	if not horizon: quart += roundi(suivi / (PI / 2)); suivi = 0.0; _cap = NAN
	elif moi.marche: _cap = moi.a
	elif quart != _quart: _cap = NAN
	_quart = quart
	if not is_nan(_cap): var cote := sin(_cap + PI - lacet); suivi += signf(cote) * maxf(0, absf(cote) - .2) * 1.1 * dt
	lacet = lerp_angle(lacet, quart * PI / 2 + PI / 4 + suivi, minf(1, dt * 7)); incl = lerpf(incl, 1.0 if horizon else 0.0, minf(1, dt * 5))
	_zoom = lerpf(_zoom, zoom, minf(1, dt * 6)); var taille := get_viewport().get_visible_rect().size; var pitch := .62 - incl * .54; var D := (34.0 if taille.x < taille.y else 27.0) * (1 - incl * .68) * lerpf(_zoom, 1 + (_zoom - 1) * .6, incl); var vise := ici.y + .6 + incl * 2.6; cam.fov = 24 + incl * 24
	cam.position = Vector3(p.x + sin(lacet) * cos(pitch) * D, maxf(vise + sin(pitch) * D, ici.y + 1.6), p.y + cos(lacet) * cos(pitch) * D); cam.look_at(Vector3(p.x, vise, p.y))
	var c := ciel.maj(w, t, dt, ici, incl, abri, lacet); var recul := maxf(0, _zoom - 1) * 34 * (1 - incl); ciel.env.fog_depth_begin += recul; ciel.env.fog_depth_end += recul; ciel.soleil.directional_shadow_max_distance = 55 * lerpf(minf(1, _zoom), 1, incl) + recul; var tc := fmod(t, 3600)
	rafale *= exp(-1.6 * dt); var vent: float = c.vent + rafale; _phase = fmod(_phase + (1.6 + vent * 9) * dt, TAU)
	_mat.set_shader_parameter("temps", tc); _mat.set_shader_parameter("vent", vent); _mat.set_shader_parameter("phase", _phase); _mat.set_shader_parameter("horizon", incl); var dedans := 1.0 if Monde.plancher(w.sol(Monde.case_de(moi.p))) else 0.0
	for m in [_mat, _mat_maison]: m.set_shader_parameter("joueur", ici); m.set_shader_parameter("versCam", Vector2(sin(lacet), cos(lacet))); m.set_shader_parameter("dedans", dedans); m.set_shader_parameter("nuit", c.nuit)
	_eau.visible = not Monde.sous_terre(p); _eau.position = Vector3(p.x, -.2, p.y); var me: ShaderMaterial = _eau.material_override; me.set_shader_parameter("marais", c.marais); me.set_shader_parameter("temps", tc); me.set_shader_parameter("ciel", ciel.env.background_color); me.set_shader_parameter("lum", 1 - c.nuit * .62 - c.couvert * .2); for k in ["feu", "lueur", "etoiles", "aurore"]: me.set_shader_parameter(k, c[k])
	_joueur(moi, dt); for j in autres: if Monde.au_sol(j.p).distance_to(p) < LOIN: _joueur(j, dt)
	for m in betes: if m.p.distance_to(p) < LOIN: _bete(m, dt)
	for L in [_persos, _betes]: for k in L.keys(): if L[k].vu != t: L[k].g.queue_free(); L.erase(k)
	_troupeau(p, dt); _figurer(); _feux(p, c, ici); _bestioles(p, c, dt)
	return c
var lueur := 0.0   ## de 0 à 1 : le joueur a mangé une soupe luisante
func _feux(p: Vector2, c: Dictionary, ici: Vector3) -> void:
	var loin := func(f: Vector2i) -> float: return Monde.centre(Monde.au_sol_c(f)).distance_to(p)
	var L := w.feux.keys().filter(func(f): return loin.call(f) < 26); var S := L + w.lampes.keys().filter(func(f): return loin.call(f) < 26 and not _invisible(Monde.centre(f))); S.sort_custom(func(a, b): return loin.call(a) < loin.call(b))
	for f in _flammes.keys(): if not f in L: _flammes[f].queue_free(); _flammes.erase(f)
	for i in L.size():
		if not _flammes.has(L[i]): var mt := StandardMaterial3D.new(); mt.vertex_color_use_as_albedo = true; mt.vertex_color_is_srgb = true; mt.shading_mode = 0; var n := _maille("flamme", self, pos3(Monde.centre(L[i])), "", mt); n.cast_shadow = 0; _flammes[L[i]] = n
		var o: Node3D = _flammes[L[i]]; var foyer := w.brut(L[i]) == "cheminee"; o.scale = Vector3(1 + sin(t * 11 + i) * .1, 1 + sin(t * 9 + i) * .16, 1) * (.62 if foyer else 1.0); o.rotation.y = t * 2; o.position = pos3(Monde.centre(L[i])) + (Vector3(0, .1, -.1).rotated(Vector3.UP, Monde.quart(w.date(L[i])) * PI / 2) if foyer else Vector3.ZERO); o.visible = not _invisible(Monde.centre(L[i]))
	for i in 2: _lampes[i].visible = i < S.size(); if i < S.size(): var feu := w.feux.has(S[i]); _lampes[i].light_color = Color("7fb4f0") if w.brut(S[i]) == "lampion" else Color("ff9a4c"); _lampes[i].position = pos3(Monde.centre(S[i]), 1.0 if feu else 1.25); _lampes[i].light_energy = (.5 + c.nuit * 2.2) * (1 + sin(t * 12 + i) * .08) if feu else c.nuit * (1.3 if w.brut(S[i]) == "lampion" else 1.9)
	_lampes[2].visible = c.nuit > .02; _lampes[2].position = ici + Vector3(0, 1.6, 0); _lampes[2].light_energy = c.nuit * (.8 + lueur * 1.5); _lampes[2].omni_range = 5 + lueur * 5; _lampes[2].light_color = Color("ffd9a0").lerp(Color("8ff0dc"), lueur * .7)
signal bulle(p: Vector2)
var _tic_bulle := 1.0
func _bestioles(p: Vector2, c: Dictionary, dt: float) -> void:
	_tic_bulle -= dt
	if c.marais > .5 and _tic_bulle < 0:   # des bulles montent des étangs
		_tic_bulle = randf_range(.4, 1.1); var q := p + Vector2.from_angle(randf() * TAU) * randf_range(1.5, 8); if w.sol(Monde.case_de(q)) == 1: poussiere("bulles", q, .05); bulle.emit(q)
	var nuit: bool = c.nuit > .5 or c.foret > .5   # dans la Forêt-Noire, des lucioles même le jour
	for b in _papillons:
		b.n.visible = c.pluie < .2 and c.neige < .5; if not b.n.visible: continue
		if b.p.distance_to(p) > 9: b.p = p + Vector2.from_angle(randf() * TAU) * randf_range(3, 8)
		b.p += Vector2(cos(t * .9 + b.h * 3), sin(t * .7 + b.h * 5)) * dt * (.5 if nuit else 1.1)
		b.n.position = pos3(b.p, maxf(.5, 1.1 + sin(t * 2.1 + b.h) * .45)); b.n.rotation.y = t * .6 + b.h; b.n.scale = Vector3.ONE * (.45 * (1 + sin(t * 3 + b.h * 2)) if nuit else 1.0); b.m.albedo_color = Color("e9ff8a") if nuit else Color("3fb9c9") if c.marais > .5 else b.c
		for i in 2: b.a[i].rotation.z = (sin(t * 22 + b.h) * .9) * (1 if i else -1)

func ecran(p: Vector2, h: float) -> Vector2: return cam.unproject_position(pos3(p, h))
## Point du sol sous le doigt, au niveau où se trouve le joueur
func sous_doigt(e: Vector2):
	var n := Vector2(0, _etage * Monde.HAUT)
	var o := cam.project_ray_origin(e); var d := cam.project_ray_normal(e); var l := 0.0
	while l < 90: l += .25; var q := o + d * l; if q.y < _base(Vector2(q.x, q.z) + n): return Vector2(q.x, q.z) + n
	return null

## Petit studio photo à fond transparent
func _studio(t_: Vector2i, large: float, oeil: Vector3, mode: SubViewport.UpdateMode) -> SubViewport:
	var v := SubViewport.new(); v.size = t_; v.transparent_bg = true; v.own_world_3d = true; v.msaa_3d = Viewport.MSAA_4X; v.render_target_update_mode = mode; add_child(v)
	var k := Camera3D.new(); k.projection = Camera3D.PROJECTION_ORTHOGONAL; k.size = large; v.add_child(k); k.look_at_from_position(oeil, Vector3.ZERO); var l := DirectionalLight3D.new(); v.add_child(l); l.look_at_from_position(Vector3(-2, 4, 4), Vector3.ZERO); l.light_energy = .75
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0, 0, 0, 0); e.ambient_light_source = 2; e.ambient_light_color = Color("f5e6ee"); e.ambient_light_energy = .6; k.environment = e
	return v
## Le joueur vu de près dans le vestiaire : {v : studio, g : personnage, m : [corps, tête, jambe, jambe]}. Le studio ne tourne que quand on le regarde (voir Interface.maj)
func mannequin() -> Dictionary:
	var v := _studio(Vector2i(264, 352), 2.3, Vector3(0, 1.1, 4), SubViewport.UPDATE_DISABLED); var g := Node3D.new(); g.position.y = -1.0; v.add_child(g); var L := []
	for p in [Vector3.ZERO, Vector3(0, .68, 0), Vector3(-.12, .22, 0), Vector3(.12, .22, 0)]: L.append(_maille("jambe", g, p, "", _mat_sol))
	return {"v": v, "g": g, "m": L}
## Icônes photographiées depuis les modèles 3D ; « modèle#couleur » donne sa couleur à un vêtement
func icones(noms: Dictionary) -> Dictionary:
	var out := {}
	for id in noms:
		var v := _studio(Vector2i(128, 128), 1.5, Vector3(3, 3, 4), SubViewport.UPDATE_ONCE); var nc: PackedStringArray = noms[id].split("#")
		var o := MeshInstance3D.new(); o.mesh = Modeles.maillage(nc[0], "#" + nc[1] if nc.size() > 1 else ""); o.material_override = _mat_sol; v.add_child(o); var b := o.mesh.get_aabb(); var z: float = 1.15 / b.get_longest_axis_size()
		if noms[id] == "i_sanglier": o.rotation = Vector3(.35, .35, 0); z *= 1.15
		if noms[id] in Donnees.LAMES: o.rotation = Vector3(-1, .2, .9); z *= 1.5
		if id.begins_with("hache") or id.begins_with("pioche") or id in ["marteau", "gourdin"]:   # le fer vu de côté : manche en diagonale, tête face à nous
			var k: Basis = v.get_child(0).basis; var haut := (k.x * .55 + k.y * .8 + k.z * .25).normalized(); var x := (k.z * .95 + k.x * .25).slide(haut).normalized(); o.basis = Basis(x, haut.cross(x), haut); z = 1.15 / b.get_longest_axis_size()
		o.scale = Vector3.ONE * z; o.position = -(o.basis * b.get_center()); out[id] = v.get_texture()
	return out
## Images du menu Bâtir : la pièce telle qu'elle sera une fois posée, dans la matière choisie (un bout de maison pour les murs, portes et toits).
## Un seul studio les photographie l'une après l'autre, une par image affichée, puis s'en va : rien ne reste en mémoire que les petites images
const APERCU := Vector2i(192, 144)
var _apercus := {}; var _a_photographier := []
func apercu(id: String, te := 0, forme := 0, mur := 0) -> ImageTexture:
	var cle := "%s:%d:%d:%d" % [id, te, forme if id in ["toit", "perso"] else 0, mur if id in ["toit", "porte", "etage"] else 0]
	if not _apercus.has(cle):
		_apercus[cle] = ImageTexture.create_from_image(Image.create_empty(APERCU.x, APERCU.y, false, Image.FORMAT_RGBA8)); _a_photographier.append([cle, id, te, forme, mur]); if _a_photographier.size() == 1: _photographier.call_deferred()
	return _apercus[cle]
func _photographier() -> void:
	if DisplayServer.get_name() == "headless": _a_photographier.clear(); return   # rien à voir pendant les essais sans écran
	var v := _studio(APERCU, 1, Vector3(3.6, 3.4, 5), SubViewport.UPDATE_DISABLED); var k: Camera3D = v.get_child(0); var g := Node3D.new(); v.add_child(g)
	while _a_photographier:
		var A: Array = _a_photographier[0]; for o in g.get_children(): g.remove_child(o); o.queue_free()
		var x0 := Vector2(1e9, 1e9); var x1 := -x0
		for x in maquette(A[1], A[2], A[3], A[4]):
			var o := MeshInstance3D.new(); o.mesh = x[0]; o.transform = x[1]; o.material_override = _mat_sol; g.add_child(o); var b: AABB = x[0].get_aabb()
			for i in 8: var p: Vector3 = (x[1] * b.get_endpoint(i)) * k.basis; x0 = x0.min(Vector2(p.x, p.y)); x1 = x1.max(Vector2(p.x, p.y))   # cadre au plus juste
		var c := (x0 + x1) / 2; k.size = maxf(x1.y - x0.y, (x1.x - x0.x) * APERCU.y / APERCU.x) * 1.04; k.position = k.basis * Vector3(c.x, c.y, 20)
		v.render_target_update_mode = SubViewport.UPDATE_ONCE; await RenderingServer.frame_post_draw
		var im := v.get_texture().get_image(); if im: im.convert(Image.FORMAT_RGBA8); _apercus[A[0]].update(im)
		_a_photographier.pop_front()
	v.queue_free()
## Modèles et places d'une pièce en situation : [[maillage, position], ...]
static func maquette(id: String, te: int, forme := 0, mur := 0) -> Array:
	var R := []; var pose := func(n: String, p: Vector3, r := 0.0): R.append([Modeles.maillage(n), Transform3D(Basis(Vector3.UP, r), p)])
	# une pièce de l x h cases ; face = devant, cote = à droite, noms des panneaux de gauche à droite ; fond = derrière et à gauche
	var piece := func(l: int, h: int, y: float, m: int, face: Array, cote: Array, fond: bool, p := 0):
		for i in face.size(): pose.call(Donnees.modele("pan_" + face[i], p if face[i] == "porte" else m), Vector3(i + .5, y, h))
		for i in cote.size(): pose.call(Donnees.modele("pan_" + cote[i], m), Vector3(l, y, h - i - .5), PI / 2)
		if fond: for i in l: pose.call("pan_mur:%d" % m, Vector3(i + .5, y, 0))
		if fond: for i in h: pose.call("pan_mur:%d" % m, Vector3(0, y, i + .5), PI / 2)
		for c in [[0, h, face or fond], [l, h, face or cote], [l, 0, cote or fond], [0, 0, fond]]: if c[2]: pose.call("poteau:%d" % m, Vector3(c[0], y, c[1]))
	match id:
		"perso":   # te = tenue, forme = couleur ; la septième est une silhouette
			var M := mailles_habit(te, (Modeles.COULEURS + ["#8d80a0"])[forme]); for p in [[0, Vector3.ZERO], [1, Vector3(0, .68, 0)], [2, Vector3(-.12, .22, 0)], [2, Vector3(.12, .22, 0)]]: var q := Basis(Vector3.UP, .4); R.append([M[p[0]], Transform3D(q, q * p[1])])
		"mur": piece.call(2, 2, 0, te, ["mur", "mur"], ["mur", "mur"], false)
		"fenetre": piece.call(2, 2, 0, te, ["fenetre", "mur"], ["mur", "fenetre"], false)
		"porte": piece.call(2, 1, 0, mur, ["porte", "mur"], ["mur"], false, te)
		"toit":
			piece.call(3, 2, 0, mur, ["fenetre", "porte", "fenetre"], ["mur", "fenetre"], true); var L: Array[Vector2i] = []; for x in 3: for y in 2: L.append(Vector2i(x, y))
			if forme < Donnees.FORMES_TOIT.size() - 1: R.append([_maille_toit(L, L.has, func(_c): return [te, forme, ETAGE - .04]), Transform3D.IDENTITY])
		"etage":
			piece.call(2, 2, 0, mur, ["porte", "fenetre"], ["mur", "fenetre"], false); for x in 2: for y in 2: pose.call("sol:%d" % te, Vector3(x + .5, ETAGE - .06, y + .5))
			piece.call(2, 2, ETAGE, mur, [], [], true)
		"cloture", "portillon":
			for i in 3: pose.call("piquet", Vector3(i, 0, 2)); if i < 2: pose.call("piquet", Vector3(2, 0, i)); pose.call("pan_cloture", Vector3(2, 0, i + .5), PI / 2); pose.call("pan_" + id if i == 0 else "pan_cloture", Vector3(i + .5, 0, 2))
		"sol": for x in 2: for y in 2: pose.call("sol:%d" % te, Vector3(x + .5, 0, y + .5))
		_: var m: String = Donnees.outil(id).get("put", id).trim_prefix("tige_"); pose.call(Donnees.modele(m, te) if Modeles.LISTE.has(Donnees.modele(m, te).get_slice(":", 0)) else "i_" + id, Vector3.ZERO)
	return R
