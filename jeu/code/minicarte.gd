class_name MiniCarte extends Carte
## MINI-CARTE ronde, en haut à droite : les environs, peints comme la grande carte. Elle suit le joueur et tourne avec la vue.
## Légère : un bloc peint de temps en temps, redessinée dix fois par seconde au plus, et pas du tout si rien ne bouge.

const COTE_MINI := 96.0
const ECHELLE := 2.2      ## points d'écran par case
var _lacet := 0.0; var _cap := 0.0

func _init(j: Node) -> void:
	super(j); custom_minimum_size = Vector2.ZERO; size = Vector2.ONE * COTE_MINI; clip_contents = false; mouse_filter = MOUSE_FILTER_IGNORE; k = ECHELLE; mil = ou(j.moi.p); set_process_input(false)
func _process(dt: float) -> void:
	_t += dt; if _t < .033 or not is_visible_in_tree(): return
	var la: float = jeu.rendu.lacet; var tourne := absf(angle_difference(la, _lacet)) > .01; if _t < .1 and not tourne and not _manque: return
	_t = 0.0; var p := ou(jeu.moi.p); if not (tourne or _manque or p != mil or jeu.moi.a != _cap or jeu.autres): return
	if p.distance_to(mil) > 60: _faits.clear(); _im.fill(Color(TEINTES[0], 0)); _tex.update(_im)   # voyage d'un coup : rien de l'ancien endroit ne doit se voir
	mil = p; _lacet = la; _cap = jeu.moi.a; if _manque or _vu != Monde.bloc_de(Monde.case_de(p)): _environs()
	queue_redraw()
var _vu := Vector2i(-999, 0)
func _environs() -> void:
	var fin := Time.get_ticks_usec() + 1500; _vu = Monde.bloc_de(Monde.case_de(mil)); var L := []; _manque = false; var fait := false
	for y in range(-3, 4): for x in range(-3, 4):
		var b := _vu + Vector2i(x, y); var d := mil.distance_to(Vector2(b * Monde.B) + Vector2(8, 8)); if d > COTE_MINI / 2 / k + 28 or _faits.get(_place(b)) == b: continue   # 28 : demi-diagonale d'un bloc, et un bloc d'avance
		if b.x >= 0 and b.x < Monde.TAILLE / Monde.B and b.y >= -Monde.NORD / Monde.B and b.y < Monde.TAILLE / Monde.B: L.append([d, b])
	L.sort_custom(func(a, b): return a[0] < b[0])
	for l in L:
		if Time.get_ticks_usec() > fin: _manque = true; break
		_peindre_bloc(l[1]); _faits[_place(l[1])] = l[1]; fait = true
	if fait: _tex.update(_im)

func _draw() -> void:
	var T := vers(); var I := T.affine_inverse(); var c := size / 2; var r := size.x / 2 - 3; var P := PackedVector2Array(); var U := PackedVector2Array()
	for i in 40: var q := c + Vector2.from_angle(i * TAU / 40) * r; P.append(q); U.append(I * q / N)
	draw_circle(c, r + 3, Interface.PRUNE); draw_circle(c, r, TEINTES[0]); draw_colored_polygon(P, Color.WHITE, U, _tex)
	var repere := func(p: Vector2, col: Color, t: float, bord := false):   # bord : trop loin, il reste au bord et montre la direction
		var q := T * p - c; var l := q.length(); var m := r - t - 1; if l > m and not bord: return
		if l > m: q *= m / l
		draw_circle(c + q, t + 1.5, Interface.PRUNE); draw_circle(c + q, t, col)
	var monts := w.monts_ouverts()
	for i in w.entrees.size() if monts else 10: repere.call(Monde.centre(w.entrees[i]), Color("c9b6ff"), 4)
	for v in w.villages: if monts or v.biome < 3: repere.call(Monde.centre(v.c), Color("f6efe6") if v.ville() else Color("dcae78"), 5 if v.ville() else 4)
	for p in w.passages: repere.call(ou(Monde.centre(p)), Color(Donnees.TEINTES.passages[w.passages[p]].c[0]), 3)
	repere.call(Monde.centre(w.autel), Interface.ROSE, 4); repere.call(ou(jeu.chez_moi()), Interface.OR, 4, true)   # jaune : là où on se réveille
	if jeu.passant.has("p"): repere.call(jeu.passant.p, Color.WHITE, 4)
	var x: Vector2i = jeu.croix()
	if x != Vector2i.ZERO: var q := T * Monde.centre(x) - c; _croix(self, c + q.limit_length(r - 7), 4)   # trop loin, elle reste au bord et montre la direction
	for j in jeu.autres.values(): repere.call(ou(j.p), Color(Modeles.COULEURS[clampi(j.c, 0, 5)]), 4, true)
	var a := T.basis_xform(Vector2(sin(jeu.moi.a), cos(jeu.moi.a))).normalized(); var n := a.orthogonal()
	for e in [[1.5, Interface.PRUNE], [1.0, Color.WHITE]]: var z: float = 5 * e[0]; draw_colored_polygon(PackedVector2Array([c + a * z * 1.5, c + n * z - a * z, c - a * z * .5, c - n * z - a * z]), e[1])
	draw_arc(c, r + 1, 0, TAU, 48, Color.WHITE, 2.5, true)
