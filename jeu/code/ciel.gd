class_name Ciel extends Node3D
## CIEL, SOLEIL ET MÉTÉO. Tout dépend de l'heure du monde : chaque joueur voit donc le même temps.

## Ambiances : [seconde du cycle, haut du ciel, horizon, soleil, force soleil, lumière ambiante, force ambiante]
static var AMB := [
	[0, "7c8fd0", "ffb59a", "ffa68c", .55, "b8a4c4", .55], [10, "84a6e0", "ffc9a0", "ffc08c", .78, "c6b4c2", .55], [22, "6fb7ea", "ffe3bd", "ffe0b0", .85, "c2cdd6", .55], [90, "4fa9ea", "d4f0fb", "fff4dc", .98, "ccdcdf", .56],
	[155, "5b9fe0", "ffe6b8", "ffdf9e", .96, "cfcbc8", .55], [174, "6c86cc", "ffc47e", "ffb562", .97, "ccaeae", .55], [188, "6a5cb0", "ff8f62", "ff8648", .93, "be92b2", .55], [202, "3a3a86", "c8688c", "d07a98", .45, "7c72b0", .62],
	[222, "151a48", "39407e", "8fa6ff", .42, "5c68b0", .66], [280, "1c2458", "5a548e", "8fa6ff", .4, "626cb0", .66], [300, "7c8fd0", "ffb59a", "ffb08a", .55, "b8a4c4", .55],
].map(func(l): return l.map(func(v): return Color(v) if v is String else float(v)))
const NOMS := ["Beau temps", "Nuageux", "Pluie", "Orage", "Éclaircie", "Aurore boréale"]
const BRUME := Color("b4d2c8")
const BUEE := Color("cfc79a")   ## brume dorée du marais
const POUDRIN := Color("dce8f6")   ## air glacé des monts
const ROUSSE := Color("c4614a")   ## lumière de la lune rousse
const AURORE := Color("4fb8a8")
const MAUVE := Color("7f6ad0")   ## deuxième couleur des aurores
const LUEURS := [Color("ff9d86"), Color("ff7434")]   ## feu du ciel à l'aube (rose) et au crépuscule (orange)
const TRANCHE := 70.0   ## durée d'une météo

static var forcee := -1   ## pour les essais
static func meteo(w: Monde) -> int:
	if forcee >= 0: return forcee
	var ev := Evenements.fiche(w); if ev.has("ciel"): return ev.ciel
	var n := int(w.t / TRANCHE); var r := Monde.h(n, 17, w.graine)
	return 0 if n < 2 or r < .5 else 1 if r < .7 else 2 if r < .9 else 3   # le premier matin est toujours beau
## De jour, la plupart des pluies laissent passer le soleil : c'est le temps des arcs-en-ciel
static func eclaircie(w: Monde) -> bool: var s := fmod(w.t, Donnees.JOUR); return s > 12 and s < 186 and meteo(w) == 2 and Monde.h(int(w.t / TRANCHE), 23, w.graine) < .8
static func nom(w: Monde) -> String: var s := fmod(w.t, Donnees.JOUR); return NOMS[4 if eclaircie(w) else 5 if boreale(w) and meteo(w) == 0 and s > 210 and s < 296 else meteo(w)]
## Nuits d'aurore hors des Monts gelés : environ une sur trois, et toujours la troisième. Jamais sous la lune rousse
static func boreale(w: Monde) -> bool: var n := int(maxf(0, w.t - 20) / Donnees.JOUR); return n == 2 or (n > 2 and Monde.h(n, 29, w.graine) < .32)
## Force du lever ou du coucher de soleil, de 0 à 1, selon la seconde du jour
static func feu(s: float) -> float: return smoothstep(158, 184, s) * (1 - smoothstep(200, 214, s)) if s > 150 and s < 250 else smoothstep(286, 299, s) if s > 150 else 1 - smoothstep(9, 32, s)

var soleil := DirectionalLight3D.new(); var appoint := DirectionalLight3D.new(); var env := Environment.new()
var _dome := MeshInstance3D.new(); var _pluie := MeshInstance3D.new(); var _nuages := MultiMeshInstance3D.new(); var _U: ShaderMaterial; var _UP: ShaderMaterial; var _mn: StandardMaterial3D; var _neige := MeshInstance3D.new(); var _UN: ShaderMaterial; var _derive := 0.0; var _arc := MeshInstance3D.new(); var _UA: ShaderMaterial; var arc := 0.0   ## arc = force de l'arc-en-ciel, de 0 à 1
var _rais := MeshInstance3D.new(); var _UR: ShaderMaterial; var _voiles := MeshInstance3D.new(); var _UV: ShaderMaterial; var _file := MeshInstance3D.new(); var _UF: ShaderMaterial; var _bor := 0.0; var _pluie_e := 0.0   ## rayons du soir, rideaux d'aurore, étoiles filantes
var _rousse := 0.0; var _couv := 0.0; var _eclair := 0.0; var _prochain := 4.0
var etat := {"nuit": 0.0, "vent": .05, "pluie": 0.0, "eclair": false, "couvert": 0.0, "abri": false, "foret": 0.0, "marais": 0.0, "neige": 0.0, "feu": 0.0, "lueur": Color.BLACK, "etoiles": 0.0, "aurore": 0.0}   ## foret, marais, neige = part de brume, de 0 à 1 dans la Forêt-Noire, le Marais slave et les Monts gelés

func _ready() -> void:
	soleil.shadow_enabled = true; soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; soleil.directional_shadow_max_distance = 55; soleil.shadow_bias = .04; soleil.shadow_normal_bias = 1.2; soleil.shadow_opacity = .8
	appoint.light_energy = .12; appoint.rotation_degrees = Vector3(-25, 150, 0); add_child(soleil); add_child(appoint)
	env.background_mode = Environment.BG_COLOR; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_DEPTH; env.fog_sky_affect = 0; env.fog_depth_curve = 1.0
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var s := SphereMesh.new(); s.radius = 300; s.height = 600; s.radial_segments = 24; s.rings = 12; _U = _mat("res://code/ciel.gdshader"); _dome.mesh = s; _dome.material_override = _U; _dome.cast_shadow = 0; add_child(_dome)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = Modeles.maillage("nuage"); mm.instance_count = 16; _nuages.multimesh = mm; _nuages.cast_shadow = 0
	_mn = StandardMaterial3D.new(); _mn.disable_fog = true; _nuages.material_override = _mn; _nuages.custom_aabb = AABB(Vector3(-200, -50, -200), Vector3(400, 200, 400)); add_child(_nuages)
	# Pluie : 420 traits déplacés par la carte graphique seule
	var V := PackedVector3Array(); var C := PackedColorArray()
	for i in 420: var p := Vector3(randf_range(-13, 13), randf() * 14, randf_range(-13, 13)); V.append(p); V.append(p); C.append(Color(0, 0, 0)); C.append(Color(1, 0, 0))
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_COLOR] = C; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, a)
	_UP = _mat("res://code/pluie.gdshader"); _pluie.mesh = m; _pluie.material_override = _UP; _pluie.cast_shadow = 0; _pluie.custom_aabb = AABB(Vector3(-20, -2, -20), Vector3(40, 20, 40)); add_child(_pluie)
	# Neige : 380 flocons accrochés au monde, eux aussi déplacés par la carte graphique
	V.clear(); C.clear(); var U := PackedVector2Array()
	for i in 380: var p := Vector3(randf() * 26, randf() * 12, randf() * 26); var k := Color(randf(), randf(), 0); for u in [[0, 1], [1, -1], [-1, -1]]: V.append(p); C.append(k); U.append(Vector2(u[0], u[1]))
	a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_COLOR] = C; a[Mesh.ARRAY_TEX_UV] = U; var f := ArrayMesh.new(); f.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_UN = _mat("res://code/neige.gdshader"); _neige.mesh = f; _neige.material_override = _UN; _neige.cast_shadow = 0; _neige.custom_aabb = AABB(Vector3(-14, -2, -14), Vector3(28, 16, 28)); add_child(_neige)
	# Arc-en-ciel : un ruban de 32 morceaux, dessiné seulement quand on le voit, et après le dôme du ciel (priorité 1)
	V.clear(); U.clear(); var I := PackedInt32Array()
	for i in 33:
		for r in [.78, 1.0]: V.append(Vector3(cos(PI * i / 32) * r, sin(PI * i / 32) * r, 0)); U.append(Vector2(i / 32.0, 0.0 if r < 1 else 1.0))
		if i < 32: I.append_array([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2])
	a = []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_INDEX] = I; var q := ArrayMesh.new(); q.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_UA = _mat("res://code/arc.gdshader"); _UA.render_priority = 1; _arc.mesh = q; _arc.material_override = _UA; _arc.cast_shadow = 0; _arc.visible = false; add_child(_arc)
	# Rayons du soir et du matin : 9 rubans. Aurore : 2 rideaux de 56 morceaux. Étoiles filantes : 110 traits. Un seul appel de dessin chacun, tout bouge dans la carte graphique, rien n'est dessiné quand il n'y a rien à voir
	_UR = _effet(_rais, "rayon", _rubans(9, 1)); _UV = _effet(_voiles, "aurore", _rubans(2, 56)); _UF = _effet(_file, "filante", _rubans(110, 1))
## n rubans de m morceaux : UV = place dans le ruban, COLOR = trois nombres au hasard (rouge : rang)
func _rubans(n: int, m: int) -> ArrayMesh:
	var V := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var I := PackedInt32Array()
	for i in n:
		var k := Color(float(i) / n, Monde.h(i, 41), Monde.h(i, 42))
		for j in m + 1: for y in 2: V.append(Vector3.ZERO); C.append(k); U.append(Vector2(float(j) / m, y))
		var o := i * (m + 1) * 2; for j in m: var q := o + j * 2; I.append_array([q, q + 1, q + 2, q + 1, q + 3, q + 2])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_COLOR] = C; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_INDEX] = I; var r := ArrayMesh.new(); r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return r
func _effet(n: MeshInstance3D, f: String, m: Mesh) -> ShaderMaterial: var u := _mat("res://code/%s.gdshader" % f); u.render_priority = 1; n.mesh = m; n.material_override = u; n.cast_shadow = 0; n.visible = false; n.custom_aabb = AABB(Vector3(-280, -60, -280), Vector3(560, 340, 560)); add_child(n); return u
func _mat(f: String) -> ShaderMaterial: var m := ShaderMaterial.new(); m.shader = load(f); return m

func maj(w: Monde, t: float, dt: float, c: Vector3, loin: float, abri := false, lacet := 0.0) -> Dictionary:
	var s := fmod(w.t, Donnees.JOUR); var i := 0
	while i < AMB.size() - 2 and AMB[i + 1][0] <= s: i += 1
	var A: Array = AMB[i]; var B: Array = AMB[i + 1]; var k: float = (s - A[0]) / (B[0] - A[0]); var M := meteo(w)
	if Monde.sous_terre(Vector2(c.x, c.z)): return _dessous()
	soleil.visible = true; appoint.light_energy = .12; var ici := w.biome(Vector2(c.x, c.z)); etat.foret = lerpf(etat.foret, float(ici == 1), minf(1, dt * .8)); etat.marais = lerpf(etat.marais, float(ici == 2), minf(1, dt * .8)); etat.neige = lerpf(etat.neige, float(ici == 3), minf(1, dt * .8)); var br := maxf(maxf(etat.foret, etat.marais), etat.neige * .8)
	var perce := eclaircie(w); _couv = lerpf(_couv, .22 if perce else [0.0, .4, .72, .95][M], minf(1, dt * .5)); etat.pluie = lerpf(etat.pluie, [0.0, 0.0, .5, .85][M], minf(1, dt * .6)); etat.vent = lerpf(etat.vent, [.05, .08, .1, .26][M] + Evenements.fiche(w).get("vent", 0.0), minf(1, dt * .6))
	etat.couvert = _couv; etat.eclair = false
	if M == 3 and etat.pluie > .5:
		_prochain -= dt
		if _prochain < 0: _prochain = randf_range(4, 12); _eclair = 1; etat.eclair = true
	_eclair = maxf(0, _eclair - dt * 3.2)
	var jour := s < 206; var a := (s / 206 if jour else (s - 206) / 94) * PI
	etat.nuit = clampf((s - 192) / 28 if s > 150 else (8 - s) / 20, 0, 1)
	var d := Vector3(cos(a), maxf(.03, sin(a) * 1.6), -.9).normalized(); var el := maxf(.24, d.y)   # l'astre se lève à l'est et se couche à l'ouest
	soleil.look_at_from_position(c + Vector3(d.x, el, d.z) * 30, c)
	var passage := minf(minf(1, absf(s - 206) / 7), (s + 2 if s < 150 else 302 - s) / 7)
	soleil.light_color = A[3].lerp(B[3], k); soleil.light_energy = lerpf(A[4], B[4], k) * (1 + (1 - el) * .75) * (1 - _couv * .72) * passage + _eclair
	env.ambient_light_color = A[5].lerp(B[5], k); env.ambient_light_energy = lerpf(A[6], B[6], k) * (1 - _couv * .1) + _eclair * .5
	_bor = lerpf(_bor, float(boreale(w) and not Evenements.fiche(w).has("butin")), minf(1, dt * .8)); var aurore: float = maxf(etat.neige, _bor * .85) * etat.nuit * (1 - _couv * .8)
	if aurore > .01: env.ambient_light_color = env.ambient_light_color.lerp(AURORE.lerp(MAUVE, .5 + sin(t * .17) * .5), aurore * (.3 + sin(t * .35) * .12))
	var fe := feu(s) * (1 - _couv * .9); var lu: Color = LUEURS[int(s > 150 and s < 250)]; etat.feu = fe; etat.lueur = lu; etat.aurore = aurore; etat.etoiles = etat.nuit * (1 - _couv)
	_rousse = lerpf(_rousse, etat.nuit if Evenements.fiche(w).has("butin") else 0.0, minf(1, dt * .8)); if _rousse > .01: env.ambient_light_color = env.ambient_light_color.lerp(ROUSSE, _rousse * .55); soleil.light_color = soleil.light_color.lerp(ROUSSE, _rousse * .6)
	if soleil.shadow_enabled:   # ce moteur de rendu ajoute une lumière à ombres APRÈS conversion des couleurs : on calcule l'énergie qui donne le bon total
		var a_: Color = env.ambient_light_color.srgb_to_linear() * env.ambient_light_energy; var s_: Color = soleil.light_color.srgb_to_linear() * soleil.light_energy; var r := Color.BLACK
		for n in 3: r[n] = pow(pow(a_[n] + s_[n], .4545) - pow(a_[n], .4545), 2.2)
		var m := maxf(.0001, maxf(r.r, maxf(r.g, r.b))); soleil.light_color = Color(r.r / m, r.g / m, r.b / m).linear_to_srgb(); soleil.light_energy = m
	var gris: Color = Color("8b93a8") * (1 - etat.nuit * .75); var haut: Color = A[1].lerp(B[1], k).lerp(gris, _couv * .8); var bas: Color = A[2].lerp(B[2], k).lerp(gris, _couv * .7)
	_U.set_shader_parameter("haut", haut.lerp(Color.WHITE, _eclair * .5)); _U.set_shader_parameter("bas", bas); _U.set_shader_parameter("astre", d); _U.set_shader_parameter("cs", A[3].lerp(B[3], k) * (1 - _couv * .8)); _U.set_shader_parameter("nuit", etat.nuit * (1 - _couv)); _U.set_shader_parameter("feu", fe); _U.set_shader_parameter("lueur", lu); _U.set_shader_parameter("temps", fmod(t, 3600))
	_dome.position = Vector3(c.x, 0, c.z); _dome.visible = loin > .03; env.background_color = bas; env.fog_light_color = bas.lerp(BRUME.lerp(BUEE, etat.marais / maxf(.001, etat.foret + etat.marais)).lerp(POUDRIN, etat.neige) * (1 - etat.nuit * .7), br * .7); env.fog_depth_begin = lerpf(62 - loin * 38, 25 - loin * 20, br); env.fog_depth_end = lerpf(130 - loin * (60 + etat.pluie * 20), 62 - loin * 16, br)   # la brume ne coûte rien : elle est déjà calculée partout
	_nuages.visible = loin > .05
	if _nuages.visible:
		for j in 16: var e := .7 + Monde.h(j, 3) * .9; _nuages.multimesh.set_instance_transform(j, Transform3D(Basis.from_scale(Vector3.ONE * e), Vector3(c.x + fmod(Monde.h(j, 1) * 160 + t * (1 + etat.vent * 12), 160) - 80, 15 + Monde.h(j, 2) * 9, c.z + Monde.h(j, 4) * 160 - 80)))
		_mn.albedo_color = bas.lerp(Color.WHITE, .55 * (1 - _couv * .6)).lerp(lu.lerp(Color.WHITE, .3), fe * .6)
	# Arc-en-ciel : pluie et soleil ensemble ; il monte vite et s'attarde un peu après la pluie. Vue de loin : posé derrière le joueur. Vue proche : très loin dans le ciel, dos au soleil
	arc = move_toward(arc, 1.0 if etat.pluie > .15 and _couv < .45 and etat.nuit < .1 and etat.neige < .5 else 0.0, dt * (.4 if etat.pluie > .15 else .12)); var fa: float = arc * (1 - etat.nuit) * clampf(absf(loin - .5) * 2.5 - .25, 0, 1); _arc.visible = fa > .01 and not abri
	if _arc.visible:
		var v := Vector3(-d.x, 0, .9).normalized() if loin > .5 else Vector3(-sin(lacet), 0, -cos(lacet)); var e := 34.0 if loin > .5 else 3.1
		_arc.transform = Transform3D(Basis(Vector3.UP, atan2(-v.x, -v.z)).scaled(Vector3.ONE * e), c + v * (110.0 if loin > .5 else 3.2) + Vector3(0, -3.0 if loin > .5 else -.3, 0)); _UA.set_shader_parameter("force", fa)
	# Vue de loin, on ne voit pas le ciel : aurore et étoiles filantes passent au-dessus du paysage, en haut de l'écran. Vue proche : elles sont dans le ciel
	var ciel := loin > .5; var net := clampf(absf(loin - .5) * 2.5 - .25, 0, 1); var tc := fmod(t, 3600)
	_rais.visible = fe > .03 and not abri and soleil.shadow_enabled   # pas dans la qualité la plus légère
	if _rais.visible: _rais.position = c; _UR.set_shader_parameter("c", c); _UR.set_shader_parameter("vers", Vector3(d.x, .62, d.z).normalized()); _UR.set_shader_parameter("lueur", lu.lerp(Color("ffd98a"), .3)); _UR.set_shader_parameter("force", fe); _UR.set_shader_parameter("t", tc)
	_voiles.visible = aurore * net > .01 and not abri
	if _voiles.visible: _voiles.transform = Transform3D(Basis.IDENTITY if ciel else Basis(Vector3.UP, lacet), Vector3(c.x, 0, c.z) if ciel else c); _UV.set_shader_parameter("ciel", float(ciel)); _UV.set_shader_parameter("force", aurore * net); _UV.set_shader_parameter("t", tc)
	_pluie_e = lerpf(_pluie_e, 1.0 if Evenements.fiche(w).has("tombe") else .03, minf(1, dt)); _file.visible = etat.etoiles * net > .1 and not abri
	if _file.visible: _file.position = Vector3(c.x, 0, c.z) if ciel else c; _UF.set_shader_parameter("ciel", float(ciel)); _UF.set_shader_parameter("dense", _pluie_e); _UF.set_shader_parameter("force", etat.etoiles * net); _UF.set_shader_parameter("t", tc)
	etat.abri = abri; _pluie.visible = etat.pluie > .03 and not abri and etat.neige < .5; _pluie.position = c; _UP.set_shader_parameter("t", fmod(t, 1000)); _UP.set_shader_parameter("vent", etat.vent * 1.6); _UP.set_shader_parameter("o", etat.pluie * .6)
	_neige.visible = etat.neige > .5 and not abri   # il neige toujours un peu, et beaucoup quand il pleuvrait ailleurs
	if _neige.visible: _derive = fmod(_derive + (.4 + etat.vent * 14) * dt, 26); _neige.position = c; _UN.set_shader_parameter("c", c); _UN.set_shader_parameter("t", fmod(t, 3600)); _UN.set_shader_parameter("derive", _derive); _UN.set_shader_parameter("dense", .28 + etat.pluie * .85); _UN.set_shader_parameter("lum", 1 - etat.nuit * .4)
	return etat
## Sous terre : ni soleil ni pluie, une pénombre violette et la lanterne du joueur
func _dessous() -> Dictionary:
	_couv = 0.0; etat.merge({"nuit": 1.0, "vent": 0.0, "pluie": 0.0, "eclair": false, "couvert": 0.0, "abri": false, "foret": 0.0, "marais": 0.0, "neige": 0.0, "feu": 0.0, "etoiles": 0.0, "aurore": 0.0}, true)
	soleil.visible = false; appoint.light_energy = .3; _dome.visible = false; _nuages.visible = false; _pluie.visible = false; _neige.visible = false; _arc.visible = false; _rais.visible = false; _voiles.visible = false; _file.visible = false; arc = 0.0; var n := Color("1b1430")
	env.ambient_light_color = Color("9a8fd0"); env.ambient_light_energy = .62; env.background_color = n; env.fog_light_color = n; env.fog_depth_begin = 62; env.fog_depth_end = 130
	return etat
