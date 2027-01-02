class_name Carte extends Control
## LA CARTE : un doigt la déplace, deux doigts zooment. De loin, l'île entière ; de près, chaque case (arbres, maisons, cultures).
## Les deux images se peignent petit à petit, quelques millisecondes par image affichée, pour ne pas figer les vieux téléphones.

const COTE := 292.0                 ## côté de la carte à l'écran
const LOIN := 284.0 / Monde.TAILLE  ## échelle (points d'écran par case) de l'île entière
const PRES := 9.0
const ZONE := 2.0                   ## échelle de la zone autour du joueur
const DETAIL := 1.73                ## à partir d'ici, chaque case est dessinée. Plus bas, la zone visible déborderait de l'image de 256 cases
const N := 256                      ## côté de l'image de détail : elle se répète, chaque bloc y a sa place fixe
const PAS := 8                      ## cases par point sur l'image de l'île
const BUDGET := 5000                ## temps de peinture par image, en microsecondes
const TEINTES := [Color("4fa3b8"), Color("8fcb6b"), Color("4c8a66"), Color("75934f"), Color("eaf1fa")]   ## eau, prairie, Forêt-Noire, Marais slave, Monts gelés
const SOLS := {1: Color("4fa3b8"), 2: Color("8a5f45"), 3: Color("e3c68e"), 4: Color("c98f5a"), 7: Color("a9dcec")}
const OBJETS := {"jarre": Color("c98560"), "palissade": Color("8a5a42"), "etal": Color("ff6b7d"), "etal2": Color("6fb7e8"), "etal_armes": Color("c9504c"), "etal_armures": Color("9b9db3"), "etal_habits": Color("8b6cc7"), "etal_epices": Color("7fd08a"), "rempart": Color("8b8da6"), "fontaine": Color("58a9ae"), "tableau": Color("ffe9a8"), "arbre": Color("5d9c4c"), "sapin": Color("2f6350"), "aulne": Color("8fae5a"), "myrtillier": Color("5a6fd0"), "rune": Color("9fe6f5"), "portail2": Color("a884d0"), "saule": Color("9db85c"), "roseau": Color("c2b56a"), "canneberge": Color("d8485a"), "nenuphar": Color("6fb98a"), "isba": Color("ff9a4c"), "isba_bord": Color("8a5a42"), "pieu": Color("f3e6cf"), "epicea": Color("3f7468"), "bouleau": Color("b9b48a"), "cristal": Color("58c4ec"), "plaquebiere": Color("f0a040"), "pic": Color("7d8ba6"), "cairn": Color("8f95a8"), "troll_pierre": Color("8f95a8"), "bonhomme": Color("ff9a4c"), "ygg": Color("8a6a4a"), "ygg_bord": Color("8a6a4a"), "drakkar": Color("b5484f"), "drakkar_bord": Color("8a5a42"), "rocher": Color("a9a7b5"), "menhir": Color("7d7a90"), "ronce": Color("6b4f86"), "portail": Color("a884d0"), "navet": Color("f3e9ff"), "mur": Color("7a4a35"), "fenetre": Color("ffe9a8"), "escalier": Color("e6b680"), "porte": Color("ffd166"), "lit": Color("ff8f9c"), "feu": Color("ff8a3d"), "cloture": Color("a8744c"), "portillon": Color("dcae78"), "forge": Color("ff6b7d"), "armurerie": Color("6fb7e8"), "magie": Color("b57bff"), "cuisine": Color("ffa25c")}

static var _ile: Image; static var _ile_tex: ImageTexture; static var _ile_g := -1; static var _ile_y := 0   ## gardée d'une ouverture à l'autre
var jeu: Node; var w: Monde; var k := ZONE; var mil := Vector2.ZERO   ## échelle et case au centre
var _im := Image.create(N, N, false, Image.FORMAT_RGBA8); var _tex: ImageTexture; var _faits := {}   ## place dans l'image -> bloc peint
var _doigts := {}; var _trajet: Tween; var _front := PackedVector2Array(); var _front2 := PackedVector2Array(); var _manque := true; var _t := 0.0

func _init(j: Node) -> void:
	jeu = j; w = j.w; custom_minimum_size = Vector2(COTE, COTE); clip_contents = true; texture_repeat = TEXTURE_REPEAT_ENABLED; texture_filter = TEXTURE_FILTER_NEAREST
	size_flags_horizontal = SIZE_SHRINK_CENTER; size_flags_vertical = SIZE_SHRINK_BEGIN
	_im.fill(Color(TEINTES[0], 0)); _tex = ImageTexture.create_from_image(_im); mil = _borner(ou(j.moi.p)); w.change.connect(_change)
	for x in range(0, Monde.TAILLE, 16): if w.terre(Vector2i(x, w.front(x))): _front.append(Vector2(x, w.front(x)))
	for x in range(0, Monde.TAILLE, 16): if w.terre(Vector2i(x, w.front2(x))): _front2.append(Vector2(x, w.front2(x)))
	if _ile_g != w.graine: _ile_g = w.graine; _ile_y = 0; _ile = Image.create(Monde.TAILLE / PAS, (Monde.NORD + Monde.TAILLE) / PAS, false, Image.FORMAT_RGB8); _ile.fill(TEINTES[0]); _ile_tex = ImageTexture.create_from_image(_ile)
## Sous terre, on est montré à l'entrée du donjon
func ou(p: Vector2) -> Vector2: return Monde.centre(w.entrees[Monde.num_donjon(p)]) if Monde.sous_terre(p) else Monde.au_sol(p)
func _change(c: Vector2i) -> void: _faits.erase(_place(Monde.bloc_de(c))); _manque = true
func _borner(p: Vector2) -> Vector2: var b := minf(Monde.TAILLE / 2.0, COTE / 2 / k); return p.clamp(Vector2(b, -Monde.NORD + minf(b, Monde.NORD / 2.0) if w.monts_ouverts() else b), Vector2.ONE * (Monde.TAILLE - b))
## Du monde vers la carte. Elle tourne avec la vue : le haut de la carte est le haut de l'écran
func vers() -> Transform2D: return Transform2D(jeu.rendu.lacet, size / 2) * Transform2D(0, Vector2(k, k), 0, -mil * k)

# ---------- déplacer, zoomer ----------
## Le lieu qui était sous le point a passe sous le point b, à l'échelle k * z
func glisser(a: Vector2, b: Vector2, z := 1.0) -> void:
	if _trajet: _trajet.kill()
	var p := vers().affine_inverse() * a; k = clampf(k * z, LOIN, PRES); mil = _borner(mil + p - vers().affine_inverse() * b); _manque = true; queue_redraw()
func montrer(p: Vector2) -> void: _aller(_borner((p + ou(jeu.moi.p)) / 2), clampf(COTE * .36 / maxf(20, p.distance_to(ou(jeu.moi.p)) / 2), LOIN, ZONE))   ## le joueur et ce point ensemble
func zoomer(z: float) -> void: _aller(mil, clampf(k * z, LOIN, PRES))
func voir_zone() -> void: _aller(ou(jeu.moi.p), ZONE)
func voir_monde() -> void: var n := ou(jeu.moi.p).y < 0; _aller(Vector2(Monde.TAILLE, -Monde.NORD if n else Monde.TAILLE) / 2, LOIN * (1.25 if n else 1.0))
func _aller(p: Vector2, z: float) -> void:
	if _trajet: _trajet.kill()
	var p0 := mil; var z0 := k; _trajet = create_tween().set_trans(Tween.TRANS_SINE); _trajet.tween_method(func(q: float): k = z0 * pow(z / z0, q); mil = _borner(p0.lerp(p, q)); _manque = true; queue_redraw(), 0.0, 1.0, .35)
## Les doigts sont lus ici, et non par les menus, pour en suivre deux à la fois
func _input(e: InputEvent) -> void:
	if not is_visible_in_tree(): return
	var T := get_global_transform_with_canvas().affine_inverse()
	if e is InputEventScreenTouch:
		if not e.pressed: _doigts.erase(e.index)
		elif _doigts.size() < 2 and Rect2(Vector2.ZERO, size).has_point(T * e.position) and not get_children().any(func(b): return b is Button and b.get_global_rect().has_point(e.position)): _doigts[e.index] = T * e.position
	elif e is InputEventScreenDrag and _doigts.has(e.index):
		var a: Vector2 = _doigts[e.index]; var b: Vector2 = T * e.position; _doigts[e.index] = b
		if _doigts.size() == 1: glisser(a, b); return
		for i in _doigts: if i != e.index: var c: Vector2 = _doigts[i]; glisser((a + c) / 2, (b + c) / 2, maxf(20, b.distance_to(c)) / maxf(20, a.distance_to(c)))
func _gui_input(e: InputEvent) -> void:   # molette, pour l'ordinateur
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: glisser(e.position, e.position, 1.2 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1 / 1.2)
	accept_event()   # la page ne défile pas quand on touche la carte

# ---------- peindre ----------
func _process(dt: float) -> void:
	_t += dt; if _t > .25: _t = 0; queue_redraw()   # les copains bougent
	var fin := Time.get_ticks_usec() + BUDGET
	if k >= DETAIL and _manque: _detailler(fin)
	if _ile_y < _ile.get_height() and Time.get_ticks_usec() < fin: _peindre_ile(fin)
func _teinte(x: int, y: int) -> Color: return TEINTES[4 if y < 0 else 1 if y >= w.front(x) else 2 if y >= w.front2(x) else 3]
func _peindre_ile(fin: int) -> void:
	while _ile_y < _ile.get_height() and Time.get_ticks_usec() < fin:
		var l := (_ile_y + Monde.NORD / PAS) % _ile.get_height()   # la grande île d'abord, puis les monts
		for x in _ile.get_width(): var c := Vector2i(x * PAS + PAS / 2, l * PAS + PAS / 2 - Monde.NORD); if w.terre(c): _ile.set_pixel(x, l, _teinte(c.x, c.y))
		_ile_y += 1
	_ile_tex.update(_ile); queue_redraw()
static func _place(b: Vector2i) -> Vector2i: return Vector2i(posmod(b.x, N / Monde.B), posmod(b.y, N / Monde.B))
func _coin() -> Vector2i: return Monde.bloc_de(Vector2i((mil - Vector2.ONE * size.length() / 2 / k).floor()))   ## premier bloc visible
func _detailler(fin: int) -> void:
	var o := _coin(); var r := size.length() / 2 / k + 12; var L := []
	for y in N / Monde.B: for x in N / Monde.B:
		var b := o + Vector2i(x, y); var p := _place(b); var d := mil.distance_to(Vector2(b * Monde.B) + Vector2(8, 8))
		if _faits.has(p) and _faits[p] != b: _im.fill_rect(Rect2i(p * Monde.B, Vector2i(Monde.B, Monde.B)), Color(TEINTES[0], 0)); _faits.erase(p)
		if d < r and not _faits.has(p): L.append([d, b])
	L.sort_custom(func(a, b): return a[0] < b[0]); _manque = false   # du centre vers les bords
	for l in L:
		if Time.get_ticks_usec() > fin: _manque = true; break
		_peindre_bloc(l[1]); _faits[_place(l[1])] = l[1]
	_tex.update(_im); queue_redraw()
func _peindre_bloc(b: Vector2i) -> void:
	var neuf := not w._blocs.has(b); var B := w._bloc(b); var p := _place(b) * Monde.B
	if neuf: w._blocs.erase(b)   # la carte ne remplit pas la mémoire du jeu
	for i in Monde.B * Monde.B:
		var x := i % Monde.B; var y := i / Monde.B; var c: Color = SOLS.get(4 if B.s[i] >= 16 else B.s[i], _teinte(b.x * Monde.B + x, b.y * Monde.B + y)); var o := B.o[i]
		if o and not (o == "portail" and w.boss1) and not (o == "portail2" and w.marais_ouvert()): c = OBJETS.get(o, c)
		_im.set_pixel(p.x + x, p.y + y, c)
	for e in w.aretes.get(b, {}): if w.brut(e) in Donnees.CLOTURES and not Monde.niveau_c(e): _im.set_pixel(p.x + (e.x & 15), p.y + (e.y & 15), OBJETS[w.brut(e)])

func _draw() -> void:
	var T := vers(); var f := get_theme_default_font(); var l := maxf(2, 2 / k)
	draw_rect(Rect2(Vector2.ZERO, size), TEINTES[0]); draw_set_transform_matrix(T); var monts := w.monts_ouverts(); var h0 := Monde.NORD if monts else 0
	draw_texture_rect_region(_ile_tex, Rect2(0, -h0, Monde.TAILLE, Monde.TAILLE + h0), Rect2(0, (Monde.NORD - h0) / PAS, Monde.TAILLE / PAS, (Monde.TAILLE + h0) / PAS))
	for i in w.routes.size() if monts else w.route_nord: draw_polyline(w.routes[i], SOLS[3] if i < w.route_nord else OBJETS.cairn, l)
	for i in w.villages.size(): if monts or w.villages[i].biome < 3: draw_polyline(w.ruelles[i], SOLS[3], l)
	if not w.boss1 and _front.size() > 1: draw_polyline(_front, OBJETS.ronce, l)
	if not w.marais_ouvert() and _front2.size() > 1: draw_polyline(_front2, OBJETS.ronce, l)
	if k >= DETAIL: var o := _coin() * Monde.B; draw_texture_rect_region(_tex, Rect2(o, Vector2(N, N)), Rect2(Vector2(_place(_coin()) * Monde.B), Vector2(N, N)))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	for i in w.entrees.size() if monts else 10: _point(f, T * Monde.centre(w.entrees[i]), str(i + 1), Color("c9b6ff"), 8)
	if w.boss1: _point(f, T * Monde.centre(w.rune), "!", Color("9fe6f5"), 8)
	if w.marais_ouvert(): _point(f, T * Monde.centre(w.isba), "!", Color("ffa25c"), 8)
	if monts: _point(f, T * Monde.centre(w.ygg), "!", Color("7fe0c0"), 8)
	if monts: for c in w.quais: _point(f, T * Monde.centre(c), "", Color("d8735f"), 6)
	_point(f, T * Monde.centre(w.autel), "!", Interface.ROSE, 8);
	for v in w.villages: if monts or v.biome < 3: _point(f, T * Monde.centre(v.c), "", Color("f6efe6") if v.ville() else Color("dcae78"), 9 if v.ville() else 7)
	_point(f, T * ou(jeu.chez_moi()), "", Interface.OR, 7)   # après les villages : on peut y avoir son lit
	for c in w.passages: _point(f, T * ou(Monde.centre(c)), "", Color(Donnees.TEINTES.passages[w.passages[c]].c[0]), 5)
	if k >= DETAIL: for m in w.animaux: if m.ami(): _point(f, T * ou(m.p), "", Color.WHITE, 2)
	if jeu.passant.has("o"): _point(f, T * (jeu.passant.p if jeu.passant.has("p") else jeu.passant.o), "?", Interface.OR, 8)
	var x: Vector2i = jeu.croix(); if x != Vector2i.ZERO: _croix(self, T * Monde.centre(x), 7)
	for j in jeu.autres.values() + [jeu.moi]: var p := T * ou(j.p); _point(f, p, "", Color(Modeles.COULEURS[clampi(j.c, 0, 5)]), 4); draw_arc(p, 7, 0, TAU, 20, Color.WHITE, 2, true)
static func _croix(q: CanvasItem, p: Vector2, r: float) -> void: for e in [[6.5, Interface.PRUNE, 1.5], [3.5, Color("ff5a52"), 0.0]]: for v: Vector2 in [Vector2(1, 1), Vector2(1, -1)]: q.draw_line(p - v * (r + e[2]), p + v * (r + e[2]), e[1], e[0], true)
func _point(f: Font, p: Vector2, s: String, c: Color, r: float) -> void: draw_circle(p, r + 2, Interface.PRUNE); draw_circle(p, r, c); if s: draw_string(f, p + Vector2(-10, 4.5), s, HORIZONTAL_ALIGNMENT_CENTER, 20, 12, Interface.PRUNE)
