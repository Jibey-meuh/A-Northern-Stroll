class_name Interface extends CanvasLayer
## INTERFACE TACTILE, construite par le code. Les boutons de jeu (classe Touche) acceptent plusieurs doigts à la fois ; les menus utilisent des boutons ordinaires.

const PRUNE := Color("33263d"); const VOILE := Color("33263de0"); const OR := Color("ffd166"); const ROSE := Color("ff6b7d")
const LANGUE := "English / Français"
const ECRANS := ["Écran : automatique", "Écran : portrait", "Écran : paysage"]
var jeu: Node; var img := {}
var hud := Control.new(); var barre := Control.new(); var calque := Control.new(); var panneau := Control.new(); var accueil := Control.new(); var stick := Control.new()
var b_carte: Touche; var mini_: MiniCarte; var b_agir: Touche; var b_manger: Touche; var b_esquive: Touche; var b_pouvoir: Touche; var souffle := Control.new(); var _souffle := -1.0; var _plat := 0; var touches: Array[Touche] = []; var outils: Array[Touche] = []
var l_quete := Label.new(); var l_temps := Label.new(); var l_dire := Label.new(); var f_dire := PanelContainer.new(); var vie := Control.new(); var res := Control.new(); var boss := Control.new()
var nom := LineEdit.new(); var village := LineEdit.new(); var l_etat := Label.new()
var _vue := ""; var _col: BoxContainer; var _bas: VBoxContainer   ## accueil : page ouverte, ses deux colonnes, et ce qui va tout en bas
var _creer := false; var _teint := 0; var _ordre := []; var _tous := false; var _code := false   ## nouveau personnage ou non, couleur essayée, mondes dans l'ordre de la page, liste dépliée, champ du code ouvert
var _zone := Rect2i(); var _zone_t := 0.0; var _noir := ColorRect.new()
var _vest: VBoxContainer; var _mannequin := {}; var _onglet := "bonnet"; var _essai := {"habit": "", "bonnet": ""}   ## vestiaire ouvert, personnage qui essaie, vêtements essayés
var _calque := true; var textes := []; var marge := Rect2(); var _msg := 0.0; var _lettres := 0.0; var pv := 0; var pv_max := 0; var _boss_nom := ""; var _boss_v := -1.0; var stick_p := Vector2.ZERO; var stick_v := Vector2.ZERO

class Touche extends Control:
	var tex: Texture2D; var trait_ := ""; var texte := ""; var coin := ""; var fond := Interface.VOILE; var choisi := false; var rond := false; var grise := false; var pastille := Color.TRANSPARENT; var usure := 0.0; var e := 1.0; var appui := false; var action: Callable
	func _ready() -> void: mouse_filter = MOUSE_FILTER_IGNORE; pivot_offset = size / 2
	func _process(dt: float) -> void:
		if not appui and e == 1.0: return   # au repos, rien à calculer
		e = lerpf(e, .88 if appui else 1.0, minf(1, dt * 18)); scale = Vector2.ONE * (e if appui else 2 - e if e < .99 else 1.0); pivot_offset = size / 2; if not appui and e > .999: e = 1.0; scale = Vector2.ONE
	func _draw() -> void:
		var s := StyleBoxFlat.new(); s.bg_color = Interface.OR if choisi else fond; s.set_corner_radius_all(int(size.x / 2) if rond else 15); s.anti_aliasing = true
		if rond and fond == Interface.ROSE: s.border_color = Color.WHITE; s.set_border_width_all(4)
		draw_style_box(s, Rect2(Vector2.ZERO, size)); var c := Interface.PRUNE if choisi else Color.WHITE; var f := get_theme_default_font()
		if tex: var k := size.x * (.66 if rond or texte else .8); draw_texture_rect(tex, Rect2((size.x - k) / 2, 1 if texte else (size.y - k) / 2, k, k), false, Color(1, 1, 1, .4 if grise else 1.0))
		if texte: draw_string(f, Vector2(0, size.y - 8), tr(texte), HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, c)
		if pastille.a > 0: draw_circle(Vector2(11, 11), 6.5, Color.WHITE); draw_circle(Vector2(11, 11), 5, pastille)   # matière ou couleur choisie
		if usure > 0: var l := size.x - 20; draw_rect(Rect2(10, 5, l, 4), Color(Interface.PRUNE, .35) if choisi else Color(1, 1, 1, .25)); draw_rect(Rect2(10, 5, l * (1 - usure), 4), Interface.couleur_usure(usure))   # ce qui reste avant qu'il casse
		if coin: draw_string(f, Vector2(0, 20 if rond else 14), coin, HORIZONTAL_ALIGNMENT_RIGHT, size.x - (12 if rond else 6), 12, Interface.PRUNE if choisi else Interface.OR)
		for l in {"r": [[18.3, 10.2, 21.2, 10.4, 21.2, 13.6, 18.3, 13.8, 17.8, 15.2, 19.6, 17.4, 17.4, 19.6, 15.2, 17.8, 13.8, 18.3, 13.6, 21.2, 10.4, 21.2, 10.2, 18.3, 8.8, 17.8, 6.6, 19.6, 4.4, 17.4, 6.2, 15.2, 5.7, 13.8, 2.8, 13.6, 2.8, 10.4, 5.7, 10.2, 6.2, 8.8, 4.4, 6.6, 6.6, 4.4, 8.8, 6.2, 10.2, 5.7, 10.4, 2.8, 13.6, 2.8, 13.8, 5.7, 15.2, 6.2, 17.4, 4.4, 19.6, 6.6, 17.8, 8.8, 18.3, 10.2], [14.9, 12.0, 14.5, 13.4, 13.4, 14.5, 12.0, 14.9, 10.6, 14.5, 9.5, 13.4, 9.1, 12.0, 9.5, 10.6, 10.5, 9.5, 12.0, 9.1, 13.4, 9.5, 14.5, 10.5, 14.9, 12.0]], "g": [[4, 5, 4, 11, 10, 11], [4.5, 11, 6, 7, 10, 4.5, 14, 4.3, 18, 7, 20, 11, 19, 16, 16, 19, 12, 20, 8, 19, 5, 16]], "d": [[20, 5, 20, 11, 14, 11], [19.5, 11, 18, 7, 14, 4.5, 10, 4.3, 6, 7, 4, 11, 5, 16, 8, 19, 12, 20, 16, 19, 19, 16]], "h": [[2, 18, 22, 18], [6, 18, 7, 14.5, 9.5, 12.6, 12, 12, 14.5, 12.6, 17, 14.5, 18, 18], [12, 4, 12, 8], [4, 9, 6.5, 11.5], [20, 9, 17.5, 11.5]], "s": [[5, 10, 6, 6, 9, 3.6, 12, 3, 15, 3.6, 18, 6, 19, 10, 19, 20, 5, 20, 5, 10], [8, 13, 16, 13, 16, 17, 8, 17, 8, 13]], "e": [[4, 6, 10, 12, 4, 18], [12, 6, 18, 12, 12, 18]], "c": [[3, 6, 9, 3.5, 15, 6, 21, 3.5, 21, 18, 15, 20.5, 9, 18, 3, 20.5, 3, 6], [9, 3.5, 9, 18], [15, 6, 15, 20.5]]}.get(trait_, []):
			var P := PackedVector2Array(); for i in range(0, l.size(), 2): P.append(Vector2(l[i], l[i + 1]) * size.x / 46.0 * 1.05 + size * .225)
			draw_polyline(P, Color(c, .4) if grise else c, 2.4, true)

func _touche(parent: Control, s: Vector2, a: Callable) -> Touche: var b := Touche.new(); b.size = s; b.action = a; parent.add_child(b); touches.append(b); return b
static func _boite(c: Color, r := 15, m := 10) -> StyleBoxFlat: var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(r); s.content_margin_left = m + 2; s.content_margin_right = m + 2; s.content_margin_top = m - 2; s.content_margin_bottom = m - 2; return s

func preparer(j: Node) -> void:
	jeu = j; var R = j.rendu; var N := {"epee0": "epee0", "epee1": "epee1", "epee2": "epee2", "epee3": "epee3", "marteau": "marteau"}
	for M in Donnees.MAINS.values(): for m in M.img: if m: N[m] = m
	for k in Donnees.ITEMS: N[k] = Donnees.image_objet(k)
	for o in Donnees.TOOLS: if o.has("cat") or o.id == "batir": N[o.id] = "i_" + o.id if Modeles.LISTE.has("i_" + o.id) else Donnees.modele("pan_" + o.id, 0) if o.id in Donnees.BORDS else Donnees.modele(o.id, 0)
	for r in Donnees.RECETTES: N[r.img] = "i_" + r.img if Modeles.LISTE.has("i_" + r.img) else r.img
	for k in Donnees.FORMES: N[k] = "i_" + k
	img = R.icones(N); img.epee = img.epee0; for k in Donnees.PLATS: if not img.has(k): img[k] = img.tourte
	var fv := FontVariation.new(); fv.base_font = load("res://police/Grandstander.ttf"); fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}; var th := Theme.new(); th.default_font = fv; th.default_font_size = 16
	th.set_stylebox("normal", "Button", _boite(OR)); th.set_stylebox("hover", "Button", _boite(OR)); th.set_stylebox("pressed", "Button", _boite(OR.darkened(.15))); th.set_stylebox("disabled", "Button", _boite(Color(1, 1, 1, .12))); th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: th.set_color(c, "Button", PRUNE)
	th.set_color("font_disabled_color", "Button", Color.WHITE); th.set_stylebox("normal", "LineEdit", _boite(Color.WHITE)); th.set_stylebox("focus", "LineEdit", _boite(Color.WHITE)); th.set_color("font_color", "LineEdit", PRUNE); th.set_color("font_placeholder_color", "LineEdit", Color(PRUNE, .55)); th.set_color("caret_color", "LineEdit", PRUNE)
	for c in [calque, hud, panneau, accueil]: c.set_anchors_preset(Control.PRESET_FULL_RECT); c.theme = th; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(c)
	calque.draw.connect(_dessiner_calque); hud.visible = false; panneau.visible = false
	for c in [vie, souffle, res, boss, barre, stick]: c.mouse_filter = Control.MOUSE_FILTER_IGNORE; hud.add_child(c)
	vie.draw.connect(_vie); souffle.draw.connect(_dessiner_souffle); res.draw.connect(_res); boss.draw.connect(_boss); stick.draw.connect(func(): if stick.visible: stick.draw_circle(stick_p, 56, Color(1, 1, 1, .22)); stick.draw_arc(stick_p, 56, 0, TAU, 40, Color(1, 1, 1, .5), 2, true); stick.draw_circle(stick_p + stick_v * 50, 27, Color.WHITE)); stick.visible = false
	l_quete.add_theme_stylebox_override("normal", _boite(VOILE, 14)); l_quete.add_theme_font_size_override("font_size", 14); l_quete.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; hud.add_child(l_quete)
	l_temps.add_theme_font_size_override("font_size", 12); l_temps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; l_temps.add_theme_constant_override("outline_size", 5); l_temps.add_theme_color_override("font_outline_color", PRUNE); hud.add_child(l_temps)
	f_dire.add_theme_stylebox_override("panel", _boite(Color.WHITE, 17, 13)); f_dire.mouse_filter = Control.MOUSE_FILTER_IGNORE; l_dire.add_theme_color_override("font_color", PRUNE); l_dire.add_theme_font_size_override("font_size", 15); l_dire.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l_dire.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; f_dire.add_child(l_dire); hud.add_child(f_dire); f_dire.visible = false
	for a in [["g", func(): R.quart -= 1], ["d", func(): R.quart += 1], ["h", func(): R.horizon = not R.horizon], ["s", func(): ouvrir_sac(false, "objets")], ["r", func(): ouvrir_sac(false, "partie")], ["c", func(): ouvrir_carte()]]: var b := _touche(hud, Vector2(44, 44), a[1]); b.trait_ = a[0]; b.name = "vue_" + a[0]
	b_carte = hud.get_node("vue_c"); b_carte.trait_ = ""; b_carte.size = Vector2.ONE * MiniCarte.COTE_MINI; b_carte.fond = Color.TRANSPARENT
	b_manger = _touche(hud, Vector2(58, 58), j.manger); b_manger.rond = true; b_manger.tex = img.navet_grille
	b_esquive = _touche(hud, Vector2(58, 58), j.esquiver); b_esquive.rond = true; b_esquive.trait_ = "e"; b_pouvoir = _touche(hud, Vector2(58, 58), j.transformer); b_pouvoir.rond = true
	b_agir = _touche(hud, Vector2(90, 90), j.agir); b_agir.rond = true; b_agir.fond = ROSE
	for i in Donnees.BARRE.size(): var b := _touche(barre, Vector2(60, 68), j.toucher_case.bind(i)); b.name = "case_%d" % i; outils.append(b)
	_noir.color = Color("1b1430"); _noir.set_anchors_preset(Control.PRESET_FULL_RECT); _noir.mouse_filter = Control.MOUSE_FILTER_IGNORE; _noir.modulate.a = 0; calque.add_child(_noir)
	b_tourne.size = Vector2(52, 52); b_tourne.visible = false; b_tourne.focus_mode = Control.FOCUS_NONE; for k in ["normal", "hover", "pressed"]: b_tourne.add_theme_stylebox_override(k, _boite(Color("5f6368e6"), 26))
	b_tourne.draw.connect(_dessiner_tourne); b_tourne.pressed.connect(func(): b_tourne.visible = false; jeu.son.jouer("clic"); _couche = _vers if _vers != DisplayServer.SCREEN_PORTRAIT else _couche; jeu.tourner_vers(_vers)); add_child(b_tourne)
	nom.placeholder_text = "Ton prénom"; nom.max_length = 14; village.placeholder_text = "Nom du village (ou adresse)"; village.max_length = 24; for c in [nom, village]: c.custom_minimum_size.y = 46
	aller("persos"); get_viewport().size_changed.connect(placer); placer()

func placer() -> void:
	var v := get_viewport().get_visible_rect().size; marge = Rect2(Vector2.ZERO, v); if jeu.actif: jeu._lacher()
	if OS.has_feature("mobile"): var z := DisplayServer.get_display_safe_area(); _zone = z; var e := Vector2(DisplayServer.window_get_size()); marge = Rect2(Vector2(z.position) / e * v, Vector2(z.size) / e * v)   # évite l'encoche
	var g := marge.position + Vector2(12, 10); var d := marge.end.x - 12
	var couche := v.y <= 500; var bord := g.x; if couche: g.x += 70   # couché : les outils sont en colonne au bord gauche, le reste se décale
	vie.position = g; souffle.position = g + Vector2(0, 26); l_quete.position = g + Vector2(0, 38); l_quete.size = Vector2(minf(d - 252 - g.x if couche else v.x - 142, 270), 0); res.position = Vector2(g.x, marge.end.y - 37) if couche else g + Vector2(0, 102 if v.x < 420 else 82)
	# mini-carte dans le coin ; les boutons dessous quand le téléphone est debout, à sa gauche quand il est couché
	for a in ([["c", 96, 0], ["g", 96, 100], ["d", 44, 100], ["h", 96, 148], ["s", 44, 148], ["r", 44, 196]] if v.y > 500 else [["c", 96, 0], ["g", 240, 0], ["d", 192, 0], ["h", 144, 0], ["s", 192, 48], ["r", 144, 48]]): hud.get_node("vue_" + a[0]).position = Vector2(d - a[1], g.y + a[2])
	l_temps.size = Vector2(200, 30); l_temps.position = Vector2(d - 304, g.y + 130) if v.y > 500 else Vector2(d - 200, g.y + 98); var W := minf(d - 106 - g.x, 400); var bx := minf(v.x / 2 - W / 2, d - 106 - W)
	if couche: var x1 := g.x + l_quete.size.x + 8; W = minf(400, d - 106 - x1); bx = clampf(v.x / 2 - W / 2, x1, d - 106 - W)   # couché : entre les cœurs et les boutons
	boss.position = Vector2(bx, g.y + (170 if v.y > 500 else 100)); boss.size = Vector2(W, 34)
	f_dire.size = Vector2(minf(v.x - 40 if v.y > 500 else maxf(v.x - 324, 250), 400), 0); f_dire.position = Vector2(v.x / 2 - f_dire.size.x / 2, maxf(v.y * .3, g.y + 250) if v.y > 500 else g.y + 140)
	b_agir.position = Vector2(d - 94, marge.end.y - 188); b_manger.position = Vector2(d - 166, marge.end.y - 156);
	var n := outils.size(); var h := minf(64, (marge.size.y - 20) / n - 4); barre.position = Vector2(bord, marge.get_center().y - (n * (h + 4) - 4) / 2) if couche else Vector2(marge.get_center().x - (n * 66 - 6) / 2.0, marge.end.y - 78)
	for i in n: outils[i].size = Vector2(60, h if couche else 68.0); outils[i].position = Vector2(0, i * (h + 4)) if couche else Vector2(i * 66, 0)
	var haut := v.y > 500   # debout : au-dessus du gros bouton ; couché : à gauche, car la carte et l'heure occupent le haut
	b_esquive.position = Vector2(d - 140, marge.end.y - 232) if haut else Vector2(d - 232, marge.end.y - 156); b_pouvoir.position = Vector2(d - 64, marge.end.y - 260) if haut else Vector2(d - 298, marge.end.y - 156)
	b_tourne.position = Vector2(minf(marge.get_center().x - 26, d - (230 if v.y > 500 else 358)), marge.end.y - 142)
	_adapter()
## Petite icône grise, comme celle d'Android (que le plein écran peut cacher) : le téléphone est tourné mais pas l'image. a = accéléromètre, dans le sens de l'image. Elle attend un peu, pour laisser la rotation automatique agir, et s'en va seule
var b_tourne := Button.new(); var _vers := -1; var _penche := 0.0; var _couche := DisplayServer.SCREEN_LANDSCAPE
func pencher(a: Vector3, dt: float) -> void:
	var v := get_viewport().get_visible_rect().size; var vers := -1
	if absf(a.x) > 7 and absf(a.y) < 4: vers = DisplayServer.SCREEN_PORTRAIT if v.x > v.y else DisplayServer.SCREEN_LANDSCAPE if a.x > 0 else DisplayServer.SCREEN_REVERSE_LANDSCAPE
	elif v.x > v.y and a.y < -7 and absf(a.x) < 4: vers = DisplayServer.SCREEN_REVERSE_LANDSCAPE if _couche == DisplayServer.SCREEN_LANDSCAPE else DisplayServer.SCREEN_LANDSCAPE
	if vers != _vers: _vers = vers; _penche = 0.0; b_tourne.visible = false
	elif vers >= 0: var avant := _penche; _penche += dt; if avant < 1.2 and _penche >= 1.2: b_tourne.visible = true
	if _penche > 8: b_tourne.visible = false
func _dessiner_tourne() -> void:   # un téléphone penché entre deux flèches
	var c := b_tourne.size / 2; var k := Transform2D(PI / 4, c); var P := PackedVector2Array(); for p in [[-5, -9], [5, -9], [5, 9], [-5, 9], [-5, -9]]: P.append(k * Vector2(p[0], p[1]))
	b_tourne.draw_polyline(P, Color.WHITE, 2.4, true)
	for i in 2: var a := PI * i; b_tourne.draw_arc(c, 16, a - .15, a + 1.25, 14, Color.WHITE, 2.4, true); var q := c + Vector2.from_angle(a - .15) * 16; var d := Vector2.from_angle(a - .15 - PI / 2); b_tourne.draw_colored_polygon(PackedVector2Array([q + d * 6, q + d.orthogonal() * 4.5, q - d.orthogonal() * 4.5]), Color.WHITE)
## Retourner le téléphone d'un paysage à l'autre change l'encoche de côté sans changer la taille de l'image : on vérifie chaque seconde
func _process(dt: float) -> void:
	if not jeu or not OS.has_feature("mobile"): return
	_zone_t += dt; if _zone_t > 1: _zone_t = 0.0; if DisplayServer.get_display_safe_area() != _zone: placer()
	pencher(Input.get_accelerometer(), dt)
	if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD): decaler(DisplayServer.virtual_keyboard_get_height() * get_viewport().get_visible_rect().size.y / maxf(1, DisplayServer.window_get_size().y))
## Remonte les menus quand le clavier du téléphone (hauteur h) cacherait le champ où l'on écrit
func decaler(h: float) -> void:
	var c := get_viewport().gui_get_focus_owner(); var y := 0.0
	if h > 0 and c is LineEdit: y = minf(0, get_viewport().get_visible_rect().size.y - h - 8 - (c.get_global_rect().end.y - accueil.position.y))
	if y != accueil.position.y: accueil.position.y = y; panneau.position.y = y
func rafraichir() -> void:
	var P: Dictionary = jeu.P
	for i in outils.size():
		var id: String = P.piece if P.barre[i] == "batir" and P.piece else P.barre[i]; var o := Donnees.outil(id); var b := outils[i]; b.choisi = id == Donnees.TOOLS[jeu.outil].id and not jeu.moi.forme; b.texte = Donnees.outil(P.barre[i]).n; b.tex = icone_outil(id); b.usure = jeu.usure(id, jeu.possede(id)) if Donnees.MAINS.has(id) else 0.0
		var c := Donnees.prix(id, jeu.teinte_de(id)); b.pastille = Color(Donnees.TEINTES[o.teintes][jeu.teinte_de(id)].c[0]) if o.has("teintes") else Color.TRANSPARENT
		b.grise = not jeu.peut(c); b.coin = "x%d" % jeu.avoir("graine") if id in ["graine", "houe"] else "+".join(c.values().map(func(a): return str(a))); b.queue_redraw()
	b_agir.tex = img[jeu.moi.forme] if jeu.moi.forme else icone_outil(Donnees.TOOLS[jeu.outil].id); b_agir.queue_redraw(); b_pouvoir.visible = P.pouvoir in P.pouvoirs; b_pouvoir.tex = img.get(P.pouvoir); b_pouvoir.choisi = jeu.moi.forme != ""; b_pouvoir.queue_redraw(); var repas: String = jeu.en_cas(); b_manger.visible = repas != ""; b_manger.coin = str(P.inv.get(repas, 0)); b_manger.tex = img.get(repas); b_manger.queue_redraw(); res.queue_redraw()
	if accueil.visible and not jeu.actif: aller(_vue)
	if panneau.visible and jeu.actif and _vest: _vestiaire.call_deferred()
	elif panneau.visible and jeu.actif and panneau.get_meta("sac", false): _sur_place(ouvrir_sac.bind(true))
	elif panneau.visible and jeu.actif and panneau.get_meta("coffre", false):
		if is_instance_valid(_tenu) and _tenu.is_pressed(): _retard = true   # un doigt est posé dessus : on attend qu'il se lève
		else: _sur_place(ouvrir_coffre.bind(panneau.get_meta("coffre")))
	elif panneau.visible and jeu.actif and panneau.get_meta("etabli", ""): _sur_place(ouvrir_etabli.bind(panneau.get_meta("etabli")))
## Refait un menu sans perdre sa place dans la page
func _sur_place(ouvrir: Callable) -> void:
	var y: int = panneau.get_child(-1).scroll_vertical; ouvrir.call(); _garder_place(panneau.get_child(-1), y)
func _garder_place(sc: ScrollContainer, y: int) -> void:
	if y == 0: return
	var b := sc.get_v_scroll_bar(); sc.set_meta("y", y)
	b.changed.connect(func(): if sc.has_meta("y") and b.max_value - b.page >= mini(y, 1): sc.scroll_vertical = y; sc.remove_meta("y"))
## Barre de vie : points de vie sur maximum ; elle s'allonge un peu quand le maximum monte
func _vie() -> void:
	var f := hud.get_theme_default_font(); var L := clampf(130 + (pv_max - 100) * .4, 130, 172); vie.draw_style_box(_boite(Color(PRUNE, .6), 8), Rect2(0, 0, L, 22)); var x := (L - 4) * clampf(float(pv) / maxi(1, pv_max), 0, 1)
	if x > 12: vie.draw_style_box(_boite(ROSE, 7), Rect2(2, 2, x, 18))
	elif pv > 0: vie.draw_rect(Rect2(5, 4, maxf(3, x - 3), 14), ROSE)
	var t := "%d / %d" % [pv, pv_max]; vie.draw_string_outline(f, Vector2(0, 16), t, 1, L, 14, 5, PRUNE); vie.draw_string(f, Vector2(0, 16), t, 1, L, 14)
	if Donnees.PLATS.has(jeu.P.plat):   # plat en cours et temps restant
		var s := "%d:%02d" % [int(jeu.P.plat_t) / 60, int(jeu.P.plat_t) % 60]; vie.draw_texture_rect(img.get(jeu.P.plat), Rect2(L + 4, -3, 27, 27), false); vie.draw_string_outline(f, Vector2(L + 32, 17), s, 0, -1, 14, 5, PRUNE); vie.draw_string(f, Vector2(L + 32, 17), s, 0, -1, 14)
func _dessiner_souffle() -> void:
	var L: float = 130.0 * jeu.souffle_max() / Donnees.ENDURANCE; souffle.draw_style_box(_boite(Color(PRUNE, .6), 4), Rect2(0, 0, L, 8)); var x: float = (L - 2) * jeu.moi.souffle / jeu.souffle_max(); if x > 6: souffle.draw_style_box(_boite(Color("8fdc8a"), 3), Rect2(1, 1, x, 6))
func _res() -> void:
	var x := 0.0; var f := hud.get_theme_default_font()
	for k in ["bois", "pierre", "navet"]: res.draw_texture_rect(img[k], Rect2(x, 0, 27, 27), false); var s := str(jeu.P.inv.get(k, 0)); res.draw_string_outline(f, Vector2(x + 28, 20), s, 0, -1, 15, 5, PRUNE); res.draw_string(f, Vector2(x + 28, 20), s, 0, -1, 15, OR if jeu.P.inv.get(k, 0) >= Jeu.limite(k) else Color.WHITE); x += 44 + s.length() * 9
func _boss() -> void:
	if _boss_v < 0: return
	var f := hud.get_theme_default_font(); var W := boss.size.x; boss.draw_string_outline(f, Vector2(0, 14), _boss_nom, 1, W, 15, 6, PRUNE); boss.draw_string(f, Vector2(0, 14), _boss_nom, 1, W, 15); var s := _boite(PRUNE, 7); boss.draw_style_box(s, Rect2(0, 20, W, 14)); s = _boite(ROSE, 5); if _boss_v > .01: boss.draw_style_box(s, Rect2(2, 22, maxf(10, (W - 4) * _boss_v), 10))

## Message : les lettres arrivent une à une, avec un petit babillage
func dire(s: String, duree := 3.0) -> void: l_dire.text = tr(s); l_dire.visible_characters = 0; _lettres = 0; _msg = duree + l_dire.text.length() / 45.0; f_dire.visible = true; f_dire.size.y = 0
func occupee() -> bool: return f_dire.visible and _msg > .5
func flotter(s: String, p: Vector2, c := Color.WHITE) -> void: textes.append({"s": s, "p": p, "c": c, "v": 1.0, "h": 1.6 + textes.filter(func(a): return a.v > .7).size() * .45})
func maj(dt: float) -> void:
	_msg -= dt
	if _mannequin:
		var vu: bool = _vest != null and panneau.visible; _mannequin.v.render_target_update_mode = SubViewport.UPDATE_ALWAYS if vu else SubViewport.UPDATE_DISABLED
		if vu: _mannequin.g.rotation.y += dt * .7
	if _msg < 0: f_dire.visible = false
	elif l_dire.visible_characters < l_dire.text.length():
		var av := int(_lettres / 3); _lettres += dt * 45; l_dire.visible_characters = int(_lettres); if int(_lettres / 3) != av: jeu.son.jouer("babil", .9 + randf() * .5)
	for i in range(textes.size() - 1, -1, -1): textes[i].v -= dt * .8; textes[i].h += dt * .7; if textes[i].v <= 0: textes.remove_at(i)
	var anime: bool = not textes.is_empty() or not jeu.autres.is_empty() or not jeu.betes.is_empty() or not jeu.w.animaux.is_empty() or not jeu.visiteur.is_empty() or not jeu.gens.is_empty() or jeu.passant.has("p"); if anime or _calque: calque.queue_redraw()
	_calque = anime; var mx: int = jeu.pv_max(); if jeu.moi.pv != pv or mx != pv_max or int(jeu.P.plat_t) != _plat: pv = jeu.moi.pv; pv_max = mx; _plat = int(jeu.P.plat_t); vie.queue_redraw()
	if jeu.moi.souffle != _souffle:
		_souffle = jeu.moi.souffle; souffle.queue_redraw(); var g: bool = _souffle < Donnees.ESQUIVE.cout; if b_esquive.grise != g: b_esquive.grise = g; b_esquive.queue_redraw()
	var w: Monde = jeu.w; var s := fmod(w.t, Donnees.JOUR); var h := fmod(6 + (s / 206 * 15 if s < 206 else 15 + (s - 206) / 94 * 9), 24); var n: int = jeu.autres.size()
	l_quete.text = Donnees.QUETES[jeu.P.q]; l_quete.size.y = 0; l_temps.text = "%d h %02d · %s\n%s%s" % [int(h), int(h * 4) % 4 * 15, tr(Evenements.fiche(w).get("n", Ciel.nom(w))), tr(w.lieu(jeu.moi.p)), tr(" · %d joueurs") % (n + 1) if n else ""]
	var b = null; for m in jeu.betes: if m.def().has("boss"): b = m
	var v: float = b.hp / float(b.maxi) if b else -1.0; var nom: String = tr(b.def().n) if b else ""; if v != _boss_v or nom != _boss_nom: _boss_v = v; _boss_nom = nom; boss.queue_redraw()
	if not mini_ or mini_.w != jeu.w:   # autre monde, autre carte
		if mini_: mini_.queue_free()
		mini_ = MiniCarte.new(jeu); b_carte.add_child(mini_)
	var vh: Touche = hud.get_node("vue_h"); if vh.choisi != jeu.rendu.horizon: vh.choisi = jeu.rendu.horizon; vh.queue_redraw()
	if stick.visible: stick.queue_redraw()
func _dessiner_calque() -> void:
	if not jeu or not jeu.actif: return
	var f := calque.get_theme_default_font(); var R: Rendu = jeu.rendu
	for j in jeu.autres.values(): if Monde.au_sol(j.p).distance_to(Monde.au_sol(jeu.moi.p)) < Rendu.LOIN: _ecrire(f, R.ecran(j.p, 1.95), j.nom, Color.WHITE, 14)
	for m in jeu.betes: if m.hp < m.maxi and not m.def().has("boss") and m.p.distance_to(jeu.moi.p) < Rendu.LOIN: var p := R.ecran(m.p, 1.7); calque.draw_rect(Rect2(p - Vector2(19, 4), Vector2(38, 7)), PRUNE); calque.draw_rect(Rect2(p - Vector2(17, 2), Vector2(34.0 * maxi(0, m.hp) / m.maxi, 3)), ROSE)
	for g in jeu.gens: if g.p.distance_to(Monde.au_sol(jeu.moi.p)) < (2.5 if g.has("foulees") else 9.0): _ecrire(f, R.ecran(g.p, 1.95), tr(g.nom), OR, 13)
	if jeu.visiteur and jeu.visiteur.p.distance_to(Monde.au_sol(jeu.moi.p)) < Rendu.LOIN: _ecrire(f, R.ecran(jeu.visiteur.p, 1.95), tr(jeu.visiteur.nom), OR, 14)
	if jeu.passant.has("p") and jeu.passant.p.distance_to(Monde.au_sol(jeu.moi.p)) < Rendu.LOIN: _ecrire(f, R.ecran(jeu.passant.p, 2.3 if jeu.passant.k.begins_with("troll") else 1.95), tr(Donnees.PASSANTS[jeu.passant.k].n), OR, 14)
	for m in w_animaux(): _bulle(f, R, m)
	for a in textes: _ecrire(f, R.ecran(a.p, a.h), a.s, Color(a.c, minf(1, a.v * 2.5)), 15)
func w_animaux() -> Array: return jeu.w.animaux.filter(func(m): return m.p.distance_to(jeu.moi.p) < 11)
## Au-dessus d'un animal : ce qu'il a à donner, ou de tout près ce qu'il aime manger, sa confiance et son nom
func _bulle(f: Font, R: Rendu, m: Animaux.Animal) -> void:
	var M := m.def(); var pret := m.pret(jeu.w.t); var pres: bool = m.p.distance_to(jeu.moi.p) < 2.8; var p := R.ecran(m.p, 1.25 if m.k in ["vache", "mouton"] else 1.0)
	if pres and m.ami(): _ecrire(f, p, m.nom, Color.WHITE, 13); p.y -= 16
	if not pret and not (pres and m.faim(jeu.w.t)): return
	p.y -= 14 + sin(R.t * 4 + m.id) * 2; calque.draw_circle(p, 15, Color(1, 1, 1, .95) if pret else Color(PRUNE, .85)); calque.draw_texture_rect(img[M.donne[0] if pret else M.aime], Rect2(p - Vector2(11, 11), Vector2(22, 22)), false)
	if not m.ami(): for i in M.amis: calque.draw_circle(p + Vector2((i - (M.amis - 1) / 2.0) * 10, 20), 3.5, ROSE if i < m.prive else Color(PRUNE, .7))
func _ecrire(f: Font, p: Vector2, s: String, c: Color, t: int) -> void: p -= Vector2(100, 0); calque.draw_string_outline(f, p, s, 1, 200, t, 6, Color(PRUNE, c.a)); calque.draw_string(f, p, s, 1, 200, t, c)

# ---------- menus ----------
## Largeur d'un menu : étroit debout, deux fois plus large couché s'il a beaucoup à montrer
func _largeur(large: bool) -> float: var v := get_viewport().get_visible_rect().size; return clampf(marge.size.x - 48, 292, 600) if large and v.x > v.y else 292.0
## Grille dont le nombre de colonnes suit la largeur du menu ; l = largeur d'une case
func _grille(p: Control, l: float, ecart := 6) -> GridContainer:
	var g := GridContainer.new(); g.set_meta("case", l); for c in ["h_separation", "v_separation"]: g.add_theme_constant_override(c, ecart)
	p.add_child(g); var m := p; while not m.has_meta("large"): m = m.get_parent()
	_colonnes(g, _largeur(m.get_meta("large"))); return g
func _colonnes(g: GridContainer, l: float) -> void:
	if g.has_meta("demi") and l >= 560: l = (l - 9) / 2   # dans une des deux colonnes de l'accueil
	var e := g.get_theme_constant("h_separation"); g.columns = maxi(1, int((l + e) / (g.get_meta("case") + e)))
	if g.has_meta("place"): var P: Array = g.get_meta("place"); g.custom_minimum_size.y = ceili(float(P[0]) / g.columns) * (P[1] + e) - e   # [cases, hauteur] : place gardée
## Le téléphone a tourné : les menus ouverts changent de largeur et de colonnes sans être refaits
func _adapter() -> void:
	for m in find_children("*", "VBoxContainer", true, false):
		if not m.has_meta("large"): continue
		var l := _largeur(m.get_meta("large")); m.custom_minimum_size.x = l; for g in m.find_children("*", "GridContainer", true, false): if g.has_meta("case"): _colonnes(g, l)
	if _col: _col.vertical = _largeur(true) < 560; var ou: Node = _col.get_parent() if _col.vertical else _col.get_child(0); if _bas.get_parent() != ou: _bas.reparent(ou)
func _carte(parent: Control, large: bool) -> VBoxContainer:
	var sc := ScrollContainer.new(); sc.set_anchors_preset(Control.PRESET_FULL_RECT); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; parent.add_child(sc); var ce := CenterContainer.new(); ce.size_flags_horizontal = 3; ce.size_flags_vertical = 3; sc.add_child(ce); sc.scroll_deadzone = 12; _laisser_glisser.call_deferred(sc)   # 12 : un doigt qui tremble appuie, il ne fait pas défiler
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", _boite(Color(PRUNE, .95), 24, 18)); ce.add_child(p); var v := VBoxContainer.new(); v.set_meta("large", large); v.custom_minimum_size.x = _largeur(large); v.add_theme_constant_override("separation", 9); p.add_child(v); return v
## Boutons et cadres laissent passer le doigt jusqu'à la page, sinon elle ne défile que si on touche le vide. Un glissement annule l'appui
func _laisser_glisser(sc: ScrollContainer) -> void: for c in sc.find_children("*", "Control", true, false): if c.mouse_filter == Control.MOUSE_FILTER_STOP and not c is Carte and not c is LineEdit: c.mouse_filter = Control.MOUSE_FILTER_PASS
func _bouton(p: Control, s: String, a: Callable, clair := false) -> Button:
	var b := Button.new(); b.text = s; b.custom_minimum_size.y = 48; b.pressed.connect(func(): jeu.son.jouer("clic"); a.call()); b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; p.add_child(b)
	if clair: for k in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(k, _boite(Color("4fc3b0")))
	return b
var _tenu: Button; var _retard := false   ## bouton sous le doigt ; fenêtre du coffre à refaire quand il se lèvera
## Appui long sur un bouton ; un appui court garde son action. Un doigt qui fait défiler la liste ne compte pas
func _long(b: Button, a: Callable) -> void:
	var t := Timer.new(); t.name = "long"; t.one_shot = true; t.wait_time = .45; b.add_child(t); b.button_down.connect(func(): _tenu = b; t.start())
	b.button_up.connect(func(): t.stop(); if _retard: _retard = false; rafraichir.call_deferred())
	t.timeout.connect(func(): if b.is_pressed(): jeu.son.jouer("clic"); a.call_deferred())
## Réglage de zoom : [−] nom [+], comme les volumes ; la caméra bouge tout de suite derrière le menu
func _zoom(p: Control) -> void:
	var h := HBoxContainer.new(); h.name = "zoom"; h.add_theme_constant_override("separation", 8); p.add_child(h); var l := Label.new(); var B := []
	var ecrire := func(): l.text = Donnees.ZOOMS[jeu.P.zoom][0]; B[0].disabled = jeu.P.zoom == 0; B[1].disabled = jeu.P.zoom == Donnees.ZOOMS.size() - 1
	for s in [["-", -1], ["+", 1]]: var b := _bouton(h, s[0], func(): jeu.changer_zoom(s[1]); ecrire.call(), true); b.custom_minimum_size.x = 56; b.add_theme_font_size_override("font_size", 22); B.append(b); if B.size() == 1: h.add_child(l)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; ecrire.call()
## Réglage de difficulté : [−] nom [+], puis ce qu'il change
func _difficulte(p: Control) -> void:
	var regle: bool = jeu.reseau.hote() or jeu.permanent; var K := Donnees.DIFFICULTES.keys(); var i := K.find(jeu.w.difficulte); var D: Dictionary = Donnees.DIFFICULTES[K[i]]; var pc := func(c: String) -> int: return roundi(D[c] * 100)
	var q := VBoxContainer.new(); q.name = "difficulte"; q.add_theme_constant_override("separation", 3); p.add_child(q); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); q.add_child(h); var moins := _bouton(h, "-", jeu.changer_difficulte.bind(-1), true)
	var l := _texte(h, tr("Difficulté : %s") % tr(D.n), 16); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; var plus := _bouton(h, "+", jeu.changer_difficulte.bind(1), true)
	for b in [moins, plus]: b.custom_minimum_size.x = 56; b.add_theme_font_size_override("font_size", 22)
	moins.name = "moins"; plus.name = "plus"; moins.disabled = not regle or i == 0; plus.disabled = not regle or i == K.size() - 1
	_texte(q, tr("Ennemis : vie %d %%, force %d %%, nombre %d %%. Fabriquer coûte %d %%. Guérison au repos : %d %%.") % [pc.call("pv"), pc.call("dmg"), pc.call("nombre"), pc.call("cout"), pc.call("repos")] + (" " + tr("Une chance sur %d de doubler le butin.") % roundi(1 / D.butin) if D.butin else ""), 12, Color(1, 1, 1, .7))
## Réglage de volume : [−] nom [+]. Le menu n'est pas reconstruit, pour garder sa place dans la page
func _volume(p: Control, s: String, cle: String, bs: Button) -> void:
	var h := HBoxContainer.new(); h.name = "vol_" + cle; h.add_theme_constant_override("separation", 8); p.add_child(h); var l := Label.new()
	var ecrire := func(): l.text = tr(s) % (jeu.P[cle] * 20); bs.text = "Sons : coupés" if jeu.P.muet else "Sons : activés"
	var moins := _bouton(h, "-", func(): jeu.changer_volume(cle, -1); ecrire.call(), true); h.add_child(l); var plus := _bouton(h, "+", func(): jeu.changer_volume(cle, 1); ecrire.call(), true)
	for b in [moins, plus]: b.custom_minimum_size.x = 56; b.add_theme_font_size_override("font_size", 22)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; ecrire.call()
func _texte(p: Control, s: String, t := 15, c := Color.WHITE) -> Label: var l := Label.new(); l.text = s; l.add_theme_font_size_override("font_size", t); l.add_theme_color_override("font_color", c); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; p.add_child(l); return l
# ---------- accueil : le personnage, puis le monde ----------
## Pages : « persos » (choisir), « heros » (créer ou modifier), « monde » (choisir et partir). Refaire la page ouverte garde sa place et ce qui est écrit
func aller(vue: String) -> void:
	if vue == "persos" and not jeu.persos(): vue = "heros"; if _vue != "heros" or not _creer: _creer = true; _teint = 0; nom.text = ""
	var y: int = accueil.get_child(0).scroll_vertical if vue == _vue and accueil.get_child_count() else 0
	if vue == "monde" and vue != _vue: _srv = -1; _ordre = jeu.mondes(); _tous = false; _code = false; _sup = -1
	for c in [nom, village]: if c.get_parent(): c.get_parent().remove_child(c)
	for c in accueil.get_children(): accueil.remove_child(c); c.queue_free()
	_vue = vue; var page := _carte(accueil, true); _col = BoxContainer.new(); _col.add_theme_constant_override("separation", 9); page.add_child(_col); var V := []   # couché : deux colonnes
	for p in [_col, _col, page]: var q := VBoxContainer.new(); q.add_theme_constant_override("separation", 9); q.size_flags_horizontal = Control.SIZE_EXPAND_FILL; p.add_child(q); V.append(q)
	_bas = V[2]
	match vue:
		"persos": _choix_perso(V[0], V[1])
		"heros": _atelier_perso(V[0], V[1])
		"monde": _choix_monde(V[0], V[1])
	if vue != "monde": _pied()
	_adapter(); _garder_place(accueil.get_child(0), y)
## Bouton retour du téléphone ; faux s'il n'y a pas de page avant celle-ci
func reculer() -> bool:
	if _vue == "persos" or not jeu.persos(): return false
	jeu._renoncer(); aller("persos" if _vue == "monde" or _creer else "monde"); return true
func _pied() -> void:
	var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 8); _bas.add_child(r)
	for b in [_bouton(r, LANGUE, jeu.changer_langue), _bouton(r, ECRANS[clampi(jeu.P.ecran, 0, 2)], jeu.changer_ecran)]: b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.add_theme_font_size_override("font_size", 14)
	_texte(_bas, "v%s · %s" % [ProjectSettings.get_setting("application/config/version"), ProjectSettings.get_setting("application/config/date", "")], 12, Color(1, 1, 1, .6)).horizontal_alignment = 1
	l_etat = _texte(_bas, "", 13, OR); l_etat.visible = false
func _portrait(Q: Dictionary, c := -1) -> Texture2D: return jeu.rendu.apercu("perso", jeu.tenue_de(Q), clampi(Q.c if c < 0 else c, 0, 5))
func _avancee(q: int) -> String: return tr("Objectif %d sur %d") % [q + 1, Donnees.QUETES.size()] if q else tr("Nouveau départ")
func _choix_perso(v: Control, d: Control) -> void:
	_texte(v, "A Northern Stroll", 32).horizontal_alignment = 1; _texte(v, "Le jour, cultive et bâtis ton village. La nuit, le folklore se réveille.", 14)
	_texte(d, "Choisis ton personnage", 20); var g := _grille(d, 142, 8); g.set_meta("demi", true)
	for Q in jeu.persos():
		var b := _bouton_image(g, "%s\n%s" % [Q.nom, _avancee(Q.q)], _portrait(Q), _prendre_perso.bind(Q.id), Q.id == jeu.P.id, true)
		b.name = "p_%d" % Q.id; b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_bouton_image(g, "Nouveau personnage", jeu.rendu.apercu("perso", 0, 6), _ouvrir_atelier.bind(true), false, false).name = "nouveau"
func _prendre_perso(id: int) -> void:
	if jeu.choisir_perso(id): aller("monde")
	else: etat("Ce personnage n’a pas pu être ouvert. Rien n’est perdu.")
func _ouvrir_atelier(creer: bool) -> void:
	_creer = creer; nom.text = "" if creer else jeu.P.nom; _teint = jeu.persos().size() % 6 if creer else clampi(jeu.P.c, 0, 5); aller("heros")
func _atelier_perso(v: Control, d: Control) -> void:
	var Q: Dictionary = Jeu.neuf() if _creer else jeu.P; _texte(v, "Nouveau personnage" if _creer else "Modifier le personnage", 20).horizontal_alignment = 1; var im := _vignette(v, _portrait(Q, _teint), Vector2(192, 144))
	_texte(d, "Son prénom et sa couleur", 14); d.add_child(nom); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 6); d.add_child(h)
	for i in 6: var b := Button.new(); b.name = "c_%d" % i; b.custom_minimum_size = Vector2(0, 40); b.size_flags_horizontal = 3; h.add_child(b); b.pressed.connect(func(): _teint = i; jeu.son.jouer("clic"); im.texture = _portrait(Q, i); _couleurs(h))
	_couleurs(h); if _creer: _texte(d, "Il part avec un gourdin, une houe et quelques graines. Tes autres personnages gardent tout.", 13, Color(1, 1, 1, .7))
	_bouton(d, "Créer" if _creer else "Enregistrer", func():
		if (jeu.creer_perso if _creer else jeu.modifier_perso).call(nom.text, _teint): aller("monde")
		else: etat("La sauvegarde a échoué. Vérifie la place libre du téléphone.")
	).name = "valider"
	if not jeu.persos(): return
	_bouton(d, "Retour", reculer, true)
	if _creer: return
	var s := _bouton(d, "Supprimer ce personnage", func(): pass, true); s.name = "supprimer"; s.pressed.connect(_supprimer_perso.bind(s))
func _supprimer_perso(b: Button) -> void:
	if b.text != SUR: b.text = SUR; return
	if jeu.supprimer_perso(): aller("persos")
	else: etat("La sauvegarde a échoué. Vérifie la place libre du téléphone.")
const SUR := "Appuie encore : il disparaîtra pour toujours, avec son sac."
var _sup := -1   ## monde qu'on s'apprête à supprimer
func _confirmer(v: Control, g: int) -> void:
	_texte(v, "Supprimer ce monde ? Ses maisons, ses coffres et ses animaux disparaîtront pour toujours, pour tous tes personnages. Ce que tu portes reste avec toi.", 14, OR); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); v.add_child(h)
	var non := _bouton(h, "Le garder", func(): _sup = -1; aller("monde"), true); non.name = "garder"
	var oui := _bouton(h, "Supprimer", func():
		_sup = -1; var fait: bool = jeu.supprimer_monde(g); _ordre = _ordre.filter(func(x): return x != g or not fait); aller("monde")
	); oui.name = "supprimer_monde"
	for b in [non, oui]: b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.add_theme_font_size_override("font_size", 14)
	for k in ["normal", "hover", "pressed"]: oui.add_theme_stylebox_override(k, _boite(ROSE))
const COURT := 3   ## mondes montrés avant de déplier la liste
func _choix_monde(v: Control, d: Control) -> void:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); v.add_child(h); _vignette(h, _portrait(jeu.P), Vector2(96, 72)); var q := VBoxContainer.new(); q.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(q)
	_texte(q, jeu.P.nom, 20).auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED; var r := HBoxContainer.new(); q.add_child(r)
	for a in [["Changer", reculer, "changer"], ["Modifier", _ouvrir_atelier.bind(false), "modifier"]]: var b := _bouton(r, a[0], a[1], true); b.name = a[2]; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.add_theme_font_size_override("font_size", 14)
	_texte(v, "Choisis un monde", 20); if not jeu.w.graine in _ordre: _ordre.push_front(jeu.w.graine)
	var err := Label.new(); var ouvrir := func(g: int):
		if jeu.changer_monde(g): _code = false; _sup = -1; aller("monde")
		else: err.visible = true; err.text = "Ce monde n’a pas pu être ouvert. Rien n’est perdu."
	for i in _ordre.size():
		var g: int = _ordre[i]; var ici: bool = g == jeu.w.graine; if i >= COURT and not _tous and not ici: continue
		var b := _bouton(v, "%s%s\n%s" % [Codes.ecrire(g), " ✓" if ici else "", _avancee(jeu.avance(g))], ouvrir.bind(g)); b.name = "m_%d" % g; b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED; b.add_theme_font_size_override("font_size", 15)
		for k in ["normal", "hover", "pressed"]:
			var x := _boite(Color(1, 1, 1, .14), 14, 6); if ici: x.border_color = OR; x.set_border_width_all(3)
			b.add_theme_stylebox_override(k, x)
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: b.add_theme_color_override(k, Color.WHITE)
		_long(b, func(): _sup = g; aller("monde")); if g == _sup: _confirmer(v, g)
	_texte(v, "Appuie longtemps sur un monde pour le supprimer.", 12, Color(1, 1, 1, .7))
	if _ordre.size() > COURT and not _tous: _bouton(v, tr("Tous tes mondes (%d)") % _ordre.size(), func(): _tous = true; aller("monde"), true).name = "tous"
	_difficulte(v); _bouton(v, "Jouer seul", jeu.jouer).name = "jouer"; var n := HBoxContainer.new(); n.add_theme_constant_override("separation", 8); v.add_child(n)
	for a in [["Nouveau monde", func(): ouvrir.call(randi() % Codes.NB), "hasard"], ["Écrire un code", func(): _code = not _code; aller("monde"), "code"]]: var b := _bouton(n, a[0], a[1], true); b.name = a[2]; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.add_theme_font_size_override("font_size", 14)
	if _code:
		_texte(v, "Trois mots suffisent pour recréer la même île, avec ses donjons. Tes autres mondes sont gardés.", 13); var champ := LineEdit.new(); champ.name = "champ"; champ.placeholder_text = "Code : trois mots"; champ.max_length = 48; champ.custom_minimum_size.y = 46; v.add_child(champ)
		_bouton(v, "Aller dans ce monde", func():
			var c := Codes.lire(champ.text)
			if c.has("g"): ouvrir.call(c.g)
			else: err.visible = true; err.text = tr(c.erreur) % c.mots if c.has("mots") else c.erreur
		).name = "y_aller"
	v.add_child(err); err.visible = false; err.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; err.add_theme_font_size_override("font_size", 13); err.add_theme_color_override("font_color", OR)
	_texte(d, "Avec des copains, sur le même Wi-Fi", 14, OR); d.add_child(village); var t := HBoxContainer.new(); t.add_theme_constant_override("separation", 8); d.add_child(t)
	for a in [["Héberger", jeu.heberger], ["Rejoindre", jeu.rejoindre]]: _bouton(t, a[0], func(): a[1].call(jeu.P.nom, village.text), true).size_flags_horizontal = 3
	_texte(d, "Héberger ouvre le monde choisi. Rejoindre t’emmène dans celui d’un copain.", 13, Color(1, 1, 1, .7)); _choix_serveur(d); l_etat = _texte(d, "", 13, OR); l_etat.visible = false
var _srv := -1   ## serveur dont la fiche est ouverte ; -1 aucun, taille de la liste = un nouveau
func _choix_serveur(d: Control) -> void:
	var L: Array = jeu.P.serveurs; _texte(d, "Serveurs toujours ouverts", 14, OR)
	for i in L.size():
		var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 8); d.add_child(r); var b := _bouton(r, L[i].nom, jeu.rejoindre_serveur.bind(i)); b.name = "s_%d" % i; b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.clip_text = true
		var f := _bouton(r, "Modifier", _ouvrir_serveur.bind(i), true); f.name = "sm_%d" % i; f.custom_minimum_size.x = 96; f.add_theme_font_size_override("font_size", 14)
	if _srv != L.size(): _bouton(d, "Ajouter un serveur", _ouvrir_serveur.bind(L.size()), true).name = "s_ajouter"
	if _srv < 0 or _srv > L.size(): return
	var S: Dictionary = L[_srv] if _srv < L.size() else {"nom": "", "adresse": "", "mot": ""}; var C := {}
	for c in [["adresse", "Adresse du serveur", 120], ["mot", "Mot de passe", 64], ["nom", "Son nom (au choix)", 24]]: var e := LineEdit.new(); e.name = "s_" + c[0]; e.text = S[c[0]]; e.placeholder_text = c[1]; e.max_length = c[2]; e.custom_minimum_size.y = 46; d.add_child(e); C[c[0]] = e
	_bouton(d, "Enregistrer", func():
		if jeu.garder_serveur(_srv, C.nom.text, C.adresse.text, C.mot.text): _srv = -1; aller("monde")
		else: etat("Cette adresse ne va pas. Exemple : 51.38.12.7")
	).name = "s_garder"
	if _srv == L.size(): _bouton(d, "Annuler", _ouvrir_serveur.bind(-1), true).name = "s_annuler"; return
	if jeu.a_copie(_srv): _bouton(d, "Ouvrir ma copie de ce monde", func():
		if jeu.ouvrir_copie(_srv): _srv = -1; aller("monde")
		else: etat("Cette île est déjà dans tes mondes."), true).name = "s_copie"
	_bouton(d, "Oublier ce serveur", func(): jeu.oublier_serveur(_srv); _srv = -1; aller("monde"), true).name = "s_oublier"
func _ouvrir_serveur(i: int) -> void: _srv = -1 if i == _srv else i; aller("monde")
func _couleurs(h: HBoxContainer) -> void:
	for i in 6:
		var s := _boite(Color(Modeles.COULEURS[i]), 13)
		if i == _teint: s.border_color = Color.WHITE; s.set_border_width_all(4)
		for k in ["normal", "hover", "pressed"]: h.get_child(i).add_theme_stylebox_override(k, s)
func etat(s: String) -> void: l_etat.text = s; l_etat.visible = s != ""
## Le sac a trois pages : l'inventaire (un onglet par type d'objet), le héros, puis la partie et ses réglages
const PAGES := {"objets": "Sac", "heros": "Héros", "partie": "Partie"}
const TRESORS := ["corne", "defense", "cloche", "couronne", "tasse", "pilon", "collier", "ecaille", "etoile", "torque", "coucou", "matriochka", "corne_boire"]
var _page := "objets"
func ouvrir_sac(garder := false, page := "") -> void:
	if panneau.visible and not garder: panneau.visible = false; return
	_page = page if page else _page if garder else "objets"; var v := _panneau("sac"); var t := HBoxContainer.new(); t.add_theme_constant_override("separation", 8); v.add_child(t)
	for k in PAGES: var b := _bouton(t, PAGES[k], ouvrir_sac.bind(true, k), k != _page); b.name = "p_" + k; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	match _page:
		"objets": _inventaire(v)
		"heros": _heros(v)
		"partie": _reglages(v)
	_bouton(v, "Fermer", func(): panneau.visible = false)
## Onglets de l'inventaire : nom et image
const POCHES := {"outils": ["Outils", "gourdin"], "plats": ["Plats", "soupe"], "ingredients": ["Ingrédients", "navet"], "matieres": ["Matières", "bois"], "magie": ["Magie", "potion"], "tresors": ["Trésors", "couronne"]}
const MAGIE := ["potion", "philtre", "retour", "poudre"]
var _poche := "outils"
## Onglet d'un objet. Un ingrédient est ce qu'une recette du feu ou de la cuisine demande
static func poche(k: String) -> String:
	if k in MAGIE: return "magie"
	if k in TRESORS or k == "carte": return "tresors"
	if Donnees.PLATS.has(k) or k == "tourte": return "plats"
	return "ingredients" if Donnees.RECETTES.any(func(r): return r.chez in ["feu", "cuisine"] and r.cost.has(k)) else "matieres"
func _inventaire(v: Control) -> void:
	var t := _grille(v, 93); var gris := Color(1, 1, 1, .7)
	for k in POCHES:
		var b := _bouton(t, POCHES[k][0], func(): _poche = k; ouvrir_sac(true)); b.name = "o_" + k; b.icon = img[POCHES[k][1]]; b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP; b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER; b.add_theme_constant_override("icon_max_width", 34); b.add_theme_font_size_override("font_size", 13); b.custom_minimum_size = Vector2(93, 62)
		for e in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(e, _boite(OR if k == _poche else Color("4fc3b0"), 14, 4))
	_bourse(v, true)
	var fond := VBoxContainer.new(); fond.custom_minimum_size.y = 250; fond.add_theme_constant_override("separation", 9); v.add_child(fond)   # place gardée : les onglets bougent moins sous le doigt
	if _poche == "outils": _mes_outils(fond); return
	var inv: Dictionary = jeu.P.inv; var L := Donnees.ITEMS.keys().filter(func(k): return inv.get(k, 0) > 0 and poche(k) == _poche and k != Donnees.MONNAIE)
	if _poche in ["plats", "ingredients"]: _texte(fond, "Les ingrédients se cuisinent : grille-les en touchant un feu, ou prépare de bons plats à la cuisine.", 13, gris)
	_texte(fond, "Sur toi : 50 bois, 50 pierres et 10 de chaque autre objet, au plus. Un coffre garde le reste.", 13, gris)
	if L.is_empty(): _texte(fond, "Vide pour l’instant."); return
	var g := _grille(fond, 290 if _poche == "plats" else 93)
	for k in L: (_repas if _poche == "plats" else _objet).call(g, k, inv[k])
## Combien de glands on a
func _bourse(v: Control, sac := false) -> void:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 6); v.add_child(h); _vignette(h, img.gland, Vector2(26, 26)); var l := _texte(h, Jeu.en_glands(jeu.glands()), 16, OR); l.name = "bourse"; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if sac and jeu.glands(): _poser(h, Donnees.MONNAIE)
func _mes_outils(v: Control) -> void:
	var g := _grille(v, 93)
	for f in Donnees.CASES:
		if Donnees.MAINS.has(f): _mes_pieces(g, f)
	_texte(v, "Encadré : en main ou sur toi. Touche une pièce pour en changer.", 13, Color(1, 1, 1, .7))
	if Donnees.ARMURES.keys().any(func(f): return jeu.a_piece(f, 1) or jeu.a_piece(f, 2) or jeu.a_piece(f, 3)): _texte(v, "Armure", 20); var ga := _grille(v, 93); for f in Donnees.ARMURES: _mes_pieces(ga, f)
	_reparations(v, "main")
	var neufs := Donnees.RECETTES.filter(func(r): return r.chez == "main" and jeu.a_faire(r))
	if neufs: _texte(v, "À fabriquer à la main", 20); var m := _grille(v, 290, 9); for r in neufs: _recette(m, r)
## Toutes les pièces qu'on a dans ce genre : celle en main est encadrée, la barre dit ce qu'il en reste
func _mes_pieces(g: Control, f: String) -> void:
	for r in Donnees.pieces(f):
		if not jeu.a_piece(f, r.niv): continue
		var mien: bool = jeu.possede(f) == r.niv; var b := _bouton_image(g, tr(r.n), img[r.img], ouvrir_fiche.bind(f), false, true); b.name = "f_" + f if mien else "f_%s_%d" % [f, r.niv]; b.add_theme_constant_override("icon_max_width", 52); b.add_theme_font_size_override("font_size", 12); b.custom_minimum_size = Vector2(93, 96); b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		if mien: for e in ["normal", "hover", "pressed"]: var x := _boite(Color(1, 1, 1, .14), 14, 5); x.border_color = OR; x.set_border_width_all(3); b.add_theme_stylebox_override(e, x)
		if jeu.usure(f, r.niv) > 0: var j := _jauge(b, jeu.usure(f, r.niv)); j.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE); j.offset_left = 12; j.offset_right = -12; j.offset_top = 7; j.offset_bottom = 12
static func couleur_usure(u: float) -> Color: return Color("8fdc8a") if u < .5 else Color("ffb347") if u < .8 else ROSE
func _jauge(p: Control, u: float) -> ProgressBar:
	var b := ProgressBar.new(); b.show_percentage = false; b.custom_minimum_size.y = 5; b.max_value = 1; b.step = 0; b.value = 1 - u; b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for s in [["background", Color(1, 1, 1, .2)], ["fill", couleur_usure(u)]]: var f := StyleBoxFlat.new(); f.bg_color = s[1]; f.set_corner_radius_all(3); b.add_theme_stylebox_override(s[0], f)
	p.add_child(b); return b
## Ce qui se répare ici : image, état, prix
func _reparations(v: Control, chez: String) -> void:
	var L: Array = jeu.a_reparer(chez); if L.is_empty(): return
	_texte(v, "À réparer", 20); var g := _grille(v, 290, 9)
	for r in L:
		var u: float = jeu.usure(r.f, r.niv); var c: Dictionary = jeu.prix_reparer(r); var b := _bouton(g, "%s\n%s\n%s" % [tr(r.n), tr("Cassé") if u >= 1 else tr("Encore solide à %d %%") % ceili(100 - u * 100), _compte(c)], jeu.reparer.bind(r)); b.name = "q_" + r.img; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = not jeu.peut(c); b.icon = img[r.img]; b.add_theme_constant_override("icon_max_width", 52); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.add_theme_font_size_override("font_size", 14); b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
## Un plat : image, nombre, effet, et s'il fera monter la vie
func _repas(g: Control, k: String, n: int) -> void:
	var c := PanelContainer.new(); c.add_theme_stylebox_override("panel", _boite(Color(1, 1, 1, .08), 14, 6)); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; g.add_child(c); var h: BoxContainer = HBoxContainer.new(); h.add_theme_constant_override("separation", 8); c.add_child(h); _vignette(h, img[k], Vector2(52, 52))
	var q := VBoxContainer.new(); q.size_flags_horizontal = Control.SIZE_EXPAND_FILL; q.add_theme_constant_override("separation", 1); h.add_child(q); _texte(q, "%s x%d" % [tr(Donnees.ITEMS[k]), n], 15); _texte(q, jeu.effet_plat(k) if Donnees.PLATS.has(k) else "Une surprise à chaque bouchée.", 12, Color(1, 1, 1, .8))
	if jeu._nouveau(k): _texte(q, tr("Jamais goûté : +%d PV pour toujours") % Donnees.VIE.gout, 12, OR)
	h = _colonne(h); var b := _bouton(h, "Manger", jeu.utiliser_objet.bind(k)); b.name = "u_" + k; b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; b.autowrap_mode = TextServer.AUTOWRAP_OFF; b.add_theme_font_size_override("font_size", 13)
	_poser(h, k)
## Boutons l'un sur l'autre, à droite d'une ligne : le texte garde sa largeur
func _colonne(p: Control) -> BoxContainer: var q := VBoxContainer.new(); q.add_theme_constant_override("separation", 6); q.alignment = BoxContainer.ALIGNMENT_CENTER; p.add_child(q); return q
## Bouton « Poser » : par terre, devant soi
func _poser(p: Control, k: String) -> Button: var b := _bouton(p, "Poser", ouvrir_poser.bind(k), true); b.name = "d_" + k.get_slice(":", 0); b.autowrap_mode = TextServer.AUTOWRAP_OFF; b.add_theme_font_size_override("font_size", 13); return b
## Petite fenêtre « combien ? » : un seul, dix, la moitié, ou tout (au plus : la place qu'il y a)
func _combien(titre: String, k: String, n: int, au_plus: int, faire: Callable) -> VBoxContainer:
	var v := _panneau("coffre"); _texte(v, titre, 20); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); v.add_child(h); _vignette(h, img[k], Vector2(48, 48)); _texte(h, "%s x%d" % [tr(Donnees.ITEMS[k]), n], 15).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var g := HBoxContainer.new(); g.add_theme_constant_override("separation", 8); v.add_child(g); var N := {1: "1"}; if n > 20: N[10] = "10"
	if n > 3: N[n / 2] = tr("Moitié") + "\n%d" % (n / 2)
	for x in N.keys(): if x >= au_plus: N.erase(x)
	N[au_plus] = (tr("Tout") if au_plus == n else tr("Au plus")) + "\n%d" % au_plus
	for x in N: var b := _bouton(g, N[x], faire.bind(x)); b.name = "n_%d" % x; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED; b.add_theme_font_size_override("font_size", 14)
	return v
## Appui long sur un objet du coffre ou du sac : n'en passer qu'une partie
func partager(c: Vector2i, cote: String, k: String) -> void:
	var sac := cote == "s_"; var n: int = jeu._a_donner(k) if sac else jeu.w.reserves.get(c, {}).get(k, 0); var place: int = n if sac else mini(n, jeu._place(k)); var faire: Callable = jeu.ranger_au_coffre if sac else jeu.prendre_au_coffre
	if place <= 1: faire.call(c, k); return
	var sc: Node = panneau.find_child("fond_coffre", true, false); var y: int = sc.scroll_vertical if sc else 0
	var v := _combien("Ranger dans le coffre" if sac else "Prendre dans le coffre", k, n, place, func(x): faire.call(c, k, x); ouvrir_coffre(c, cote, y)); _bouton(v, "Retour", ouvrir_coffre.bind(c, cote, y), true)
## Combien en poser ? Un seul objet se pose tout de suite
func ouvrir_poser(k: String) -> void:
	var n: int = jeu._a_donner(k); if n <= 1: jeu.poser_objet(k, n); return
	var v := _combien("Poser par terre", k, n, n, func(x): jeu.poser_objet(k, x))
	_texte(v, "Chacun peut le ramasser.", 13, Color(1, 1, 1, .7)); _bouton(v, "Retour", ouvrir_sac.bind(true), true)
func _objet(g: Control, k: String, n: int) -> void:
	var c := PanelContainer.new(); c.add_theme_stylebox_override("panel", _boite(Color(1, 1, 1, .08), 14, 6)); c.custom_minimum_size.x = 93; g.add_child(c); var q := VBoxContainer.new(); c.add_child(q)
	_vignette(q, img[k], Vector2(76, 44)); _texte(q, "%d/%d" % [n, Jeu.limite(k)], 15, OR if n < Jeu.limite(k) else ROSE).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _texte(q, Donnees.ITEMS[k], 12).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if k in Donnees.USAGES: _bouton(q, "Utiliser", jeu.utiliser_objet.bind(k)).add_theme_font_size_override("font_size", 13)
	_poser(q, k)
func _vignette(p: Control, im: Texture2D, t: Vector2) -> TextureRect: var i := TextureRect.new(); i.texture = im; i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; i.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; i.custom_minimum_size = t; p.add_child(i); return i
func _heros(v: Control) -> void:
	var P: Dictionary = jeu.P; var n := 0; for k in Donnees.COMPETENCES: n += jeu.niveau(k)
	_texte(v, tr("Points de vie : %d / %d") % [jeu.moi.pv, jeu.pv_max()], 20).name = "pv"; _texte(v, tr("%d au départ") % Donnees.VIE.base + "\n" + tr("+%d : %d plats goûtés sur %d") % [Donnees.VIE.gout * P.gouts.size(), P.gouts.size(), Donnees.a_gouter().size()] + "\n" + tr("+%d : niveaux de compétence") % (Donnees.VIE.niveau * n) + ("\n" + tr("+%d : plat en cours") % jeu.bonus("max") if jeu.bonus("max") else ""), 14, OR)
	_texte(v, "Goûte de nouveaux plats et progresse : ta vie monte pour toujours.", 13, Color(1, 1, 1, .7))
	_texte(v, "Équipement", 20); var eq := []; for r in Donnees.RECETTES: if r.has("f") and not Donnees.MAINS.has(r.f) and jeu.possede(r.f) == r.niv: eq.append(tr(r.n))
	if eq: _texte(v, ", ".join(eq))
	if eq: _texte(v, "Pour en changer : Sac, onglet des outils.", 13, Color(1, 1, 1, .7))
	_texte(v, "Casques, plastrons et bottes se fabriquent à l’armurerie (menu Bâtir).", 13, Color(1, 1, 1, .7))
	_bouton(v, "Vêtements", ouvrir_vestiaire.bind(false), true).name = "vestiaire"; _competences(v, P)
func _reglages(v: Control) -> void:
	var P: Dictionary = jeu.P; var code := Codes.ecrire(jeu.w.graine); _texte(v, tr("Code de ce monde : %s") % code, 14)
	_bouton(v, "Copier le code", func(): DisplayServer.clipboard_set(code); dire("Code copié. Un copain qui l’écrit aura la même île."); panneau.visible = false, true)
	if jeu.reseau.en_ligne(): _texte(v, tr("Village « %s »%s") % [jeu.nom_village, tr("\nAdresse pour tes copains : ") + jeu.reseau.adresse() if jeu.reseau.hote() else ""], 14)
	var o := _grille(v, 290, 9); _bouton(o, "Économie de batterie : oui, 30 images/s" if P.eco else "Économie de batterie : non, 60 images/s", jeu.changer_eco, true); var bs := _bouton(o, "Sons : coupés" if P.muet else "Sons : activés", jeu.changer_son, true); _volume(o, "Ambiance : %d %%", "ambiance", bs); _volume(o, "Bruitages : %d %%", "bruits", bs); _zoom(o); _bouton(o, tr("Qualité d’image : %d/4") % (P.image + 1), jeu.changer_image, true); _bouton(o, LANGUE, jeu.changer_langue, true); _bouton(o, ECRANS[clampi(P.ecran, 0, 2)], jeu.changer_ecran, true).name = "ecran"
	var hote: bool = jeu.reseau.hote(); var br := _bouton(o, Donnees.RYTHMES[jeu.w.rythme][0], jeu.changer_rythme, true); br.name = "rythme"; br.disabled = not (hote or jeu.permanent)
	for b in o.get_children(): b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_difficulte(v); _texte(v, "Les cultures, les animaux et la météo suivent le rythme des jours." if hote or jeu.permanent else "L’hébergeur règle le rythme des jours.", 13, Color(1, 1, 1, .7))
	_bouton(v, "Changer de personnage ou de monde", jeu.sortir, true)

# ---------- outils ----------
## Niveau montré : celui qu'on a, ou le premier qu'on pourra fabriquer
func _niveau(f: String) -> int: return maxi(jeu.possede(f), 1 if Donnees.MAINS[f].n == "" else 0)
func nom_outil(id: String) -> String: var n: int = _niveau(id) if Donnees.MAINS.has(id) else 0; return tr(Donnees.recette(id, n).n if n else Donnees.MAINS[id].n if Donnees.MAINS.has(id) else Donnees.outil(id).n)
func icone_outil(id: String) -> Texture2D: return img[Donnees.MAINS[id].img[clampi(_niveau(id), 0, 3)] if Donnees.MAINS.has(id) else id]
## Appui long sur une case de la barre : quel outil y mettre ?
func ouvrir_outils(i: int) -> void:
	var v := _panneau("outils"); _texte(v, "Changer d’outil", 20); _texte(v, "Il prendra la place de celui que tu as touché.", 13, Color(1, 1, 1, .7)); var g := _grille(v, 142, 8)
	for id in Donnees.CASES:
		var o := Donnees.outil(id); var a_moi: bool = jeu.possede(o.si) > 0 if o.has("si") else jeu.possede(id) >= 0
		var b := _bouton_image(g, nom_outil(id) + "\n" + tr(o.d if a_moi else "À fabriquer à la table de magie" if o.has("si") else "À fabriquer dans ton sac"), icone_outil(id), jeu.ranger_outil.bind(i, id), id == jeu.P.barre[i], a_moi); b.name = "c_" + id; b.disabled = not a_moi
		b.add_theme_constant_override("icon_max_width", 64); b.custom_minimum_size = Vector2(142, 132); b.add_theme_font_size_override("font_size", 13)
	_bouton(v, "Fermer", func(): panneau.visible = false)
## Toutes les pièces d'un genre, du bois au givre : celles qu'on a (à prendre en main ou à mettre), et où faire les autres
func ouvrir_fiche(f: String) -> void:
	var arme := Donnees.MAINS.has(f); var v := _panneau("outils"); _texte(v, Donnees.outil(f).n if arme else Donnees.ARMURES[f], 20); _texte(v, Donnees.outil(f).d if arme else "Chaque coup reçu l’use un peu.", 14, OR); var g := _grille(v, 290, 8)
	for r in Donnees.pieces(f):
		var i: int = r.niv; var a_moi: bool = jeu.a_piece(f, i); var ici: bool = jeu.possede(f) == i; var c := PanelContainer.new(); var s := _boite(Color(1, 1, 1, .14 if a_moi else .06), 14, 6); if ici: s.border_color = OR; s.set_border_width_all(3)
		c.name = "n_%d" % i; c.add_theme_stylebox_override("panel", s); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; g.add_child(c); var h: BoxContainer = HBoxContainer.new(); h.add_theme_constant_override("separation", 8); c.add_child(h)
		_vignette(h, img[r.img], Vector2(58, 58)).modulate.a = 1.0 if a_moi else .6; var q := VBoxContainer.new(); q.size_flags_horizontal = Control.SIZE_EXPAND_FILL; q.add_theme_constant_override("separation", 2); h.add_child(q)
		_texte(q, r.n, 15); _texte(q, r.d, 13, Color(1, 1, 1, .8)); var u: float = jeu.usure(f, i)
		if not a_moi: _texte(q, _compte(jeu.cout(r.cost)), 13, OR); _texte(q, "À fabriquer dans ton sac" if r.chez == "main" else tr("À fabriquer : %s") % tr(Donnees.ETABLIS[r.chez].n).to_lower(), 12, Color(1, 1, 1, .7)); continue
		if u > 0: _jauge(q, u); _texte(q, (tr("Cassé") if u >= 1 else tr("Encore solide à %d %%") % ceili(100 - u * 100)) + " · " + (tr("À réparer dans ton sac") if r.chez == "main" else tr("À réparer : %s") % tr(Donnees.ETABLIS[r.chez].n).to_lower()), 12, ROSE if u >= .8 else Color(1, 1, 1, .7))
		if ici and arme: _texte(q, "En main", 13, OR)
		else: h = _colonne(h); var b := _bouton(h, "Enlever" if ici else "Prendre" if arme else "Mettre", func(): jeu.equiper(f, 0 if ici else i); _sur_place(ouvrir_fiche.bind(f))); b.name = "t_%d" % i; b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; b.autowrap_mode = TextServer.AUTOWRAP_OFF; b.add_theme_font_size_override("font_size", 13)
		if not ici and r.has("cost"): _poser(h, jeu.cle_piece(r))
	_bouton(v, "Retour", ouvrir_sac.bind(true), true); _bouton(v, "Fermer", func(): panneau.visible = false)
func _compte(c: Dictionary) -> String: return ", ".join(c.keys().map(func(a): return "%d/%d %s" % [jeu.avoir(a), c[a], tr(Donnees.ITEMS[a]).to_lower()]))

func _competences(v: Control, P: Dictionary) -> void:
	if P.pouvoirs:
		_texte(v, "Pouvoir", 20); if P.pouvoirs.size() > 1: _texte(v, "Une seule transformation à la fois.", 13)
		for k in P.pouvoirs: if Donnees.FORMES.has(k): var b := _bouton(v, tr(Donnees.FORMES[k].n) + (" ✓" if k == P.pouvoir else ""), jeu.choisir_pouvoir.bind(k), true); b.icon = img[k]; b.expand_icon = true
	_texte(v, "Compétences", 20); _texte(v, "Elles montent quand tu les pratiques.", 13); var g := _grille(v, 290, 9)
	for k in Donnees.COMPETENCES:
		var n: int = jeu.niveau(k); var C: Dictionary = Donnees.COMPETENCES[k]; var q := VBoxContainer.new(); q.add_theme_constant_override("separation", 2); q.size_flags_horizontal = Control.SIZE_EXPAND_FILL; g.add_child(q)
		var h := HBoxContainer.new(); q.add_child(h); _texte(h, C.n, 15).size_flags_horizontal = Control.SIZE_EXPAND_FILL; _texte(h, str(n), 15, OR).autowrap_mode = TextServer.AUTOWRAP_OFF
		var b := ProgressBar.new(); b.show_percentage = false; b.custom_minimum_size.y = 8; b.max_value = 1; b.step = 0; b.value = 1.0 if n == Donnees.NIVEAU_MAX else (P.xp.get(k, 0.0) - Donnees.seuil(n)) / (Donnees.seuil(n + 1) - Donnees.seuil(n))
		for s in [["background", Color(1, 1, 1, .15)], ["fill", Color("8fdc8a")]]: var f := StyleBoxFlat.new(); f.bg_color = s[1]; f.set_corner_radius_all(4); b.add_theme_stylebox_override(s[0], f)
		q.add_child(b); _texte(q, C.d, 12, Color(1, 1, 1, .7))

## Établi : ce qui est à réparer, puis une recette par bouton, sauf les pièces qu'on a déjà
func ouvrir_etabli(k: String) -> void:
	if k == "metier": ouvrir_vestiaire(true); return
	var E: Dictionary = Donnees.ETABLIS[k]; var v := _panneau("etabli"); panneau.set_meta("etabli", k); _texte(v, E.n, 20); _texte(v, E.d, 14, OR); _reparations(v, k); if jeu.a_reparer(k): _texte(v, "À fabriquer", 20)
	var g := _grille(v, 290, 9); var faits := []
	for r in Donnees.RECETTES:
		if r.chez != k: continue
		if r.has("f") and not jeu.a_faire(r): faits.append(tr(r.n)); continue
		_recette(g, r)
	if jeu.coffres_pres(): _texte(v, "Ce que contient ton coffre, tout près, compte aussi.", 13, Color(1, 1, 1, .7))
	elif Donnees.RECETTES.any(func(r): return r.chez == k and (not r.has("f") or jeu.a_faire(r)) and not jeu.tient_au_sac(jeu.cout(r.cost))): _texte(v, "Certains prix dépassent ce que ton sac peut porter. Avec un coffre à moins de 10 cases, ce qu’il contient compte aussi.", 13, OR)
	if faits: _texte(v, tr("Déjà à toi : ") + ", ".join(faits), 13, Color(1, 1, 1, .7))
	_bouton(v, "Fermer", func(): panneau.visible = false, true)
## Bouton d'une recette : image, effet, prix
func _recette(g: Control, r: Dictionary) -> void:
	var b := _bouton(g, "%s\n%s\n%s" % [tr(r.n), jeu.effet(r), _compte(jeu.cout(r.cost))], jeu.fabriquer.bind(r)); b.name = "r_" + r.img; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.disabled = not jeu.peut(jeu.cout(r.cost)); b.icon = img[r.img]; b.add_theme_constant_override("icon_max_width", 52); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.add_theme_font_size_override("font_size", 14)
var _cote := "k_"   ## onglet ouvert du coffre : k_ = ce qu'il contient, s_ = ce qu'on a dans le sac
## Coffre de la maison : une petite fenêtre, deux onglets. Un toucher fait passer un objet du coffre au sac, ou l'inverse
func ouvrir_coffre(c: Vector2i, cote := _cote, y := 0) -> void:
	if not jeu.w.bahuts.has(c): panneau.visible = false; return
	var vieux: Node = panneau.find_child("fond_coffre", true, false); if panneau.visible and vieux and cote == _cote: y = vieux.scroll_vertical
	_cote = cote; var sac := cote == "s_"; var S: Dictionary = jeu.P.inv if sac else jeu.w.reserves.get(c, {}); var v := _panneau("coffre"); panneau.set_meta("coffre", c); _texte(v, "Coffre", 20)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); v.add_child(h)
	for x in [["k_", "Dans le coffre"], ["s_", "Dans ton sac"]]: var b := _bouton(h, x[1], func(): ouvrir_coffre(c, x[0]), x[0] != cote); b.name = "v_" + x[0]; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.add_theme_font_size_override("font_size", 14)
	var sc := ScrollContainer.new(); sc.name = "fond_coffre"; sc.custom_minimum_size.y = 190 if get_viewport().get_visible_rect().size.y > 420 else 158; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.scroll_deadzone = 12; v.add_child(sc); var fond := VBoxContainer.new(); fond.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(fond)
	var rang := POCHES.keys(); var cles := Donnees.ITEMS.keys(); var L := cles.filter(func(k): return S.get(k, 0) > 0 and k != Donnees.MONNAIE).map(func(k): return [rang.find(poche(k)), cles.find(k), k]); L.sort(); var g := _grille(fond, 88)
	var E: Array = jeu.pieces_libres().map(func(r): return jeu.cle_piece(r)) if sac else S.keys().filter(func(k): return ":" in k); for k in E: L.append([99, 0, k])
	for x in L:
		var k: String = x[2]; var n: int = S.get(k, 1); var R := Donnees.piece(k); var plein: bool = not sac and jeu._place(k) <= 0; var b := _bouton_image(g, tr(Donnees.nom_objet(k)) + ("" if R and n == 1 else "\n" + ("%d/%d" % [n, Jeu.limite(k)] if sac else str(n))), img[R.r.img if R else k], (jeu.ranger_au_coffre if sac else jeu.prendre_au_coffre).bind(c, k), false, not plein); b.name = cote + k.get_slice(":", 0); _long(b, partager.bind(c, cote, k))
		b.add_theme_constant_override("icon_max_width", 36); b.add_theme_font_size_override("font_size", 11); b.custom_minimum_size = Vector2(88, 84); b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		if R and R.u: var l := _jauge(b, R.u / float(Donnees.SOLIDITE[R.r.f][R.r.niv])); l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE); l.offset_left = 12; l.offset_right = -12; l.offset_top = 7; l.offset_bottom = 12
	if L: _texte(v, "Appui long : n’en passer qu’une partie.", 12, Color(1, 1, 1, .7))
	if L.is_empty(): _texte(fond, "Vide pour l’instant.", 14, Color(1, 1, 1, .7))
	elif not sac and L.any(func(x): return jeu._place(x[2]) <= 0): _texte(v, "En sombre : tu en as déjà autant que possible.", 12, Color(1, 1, 1, .7))
	if y: _garder_place(sc, y)
	var bas := HBoxContainer.new(); bas.add_theme_constant_override("separation", 8); v.add_child(bas); if sac: var t := _bouton(bas, "Tout ranger", jeu.tout_ranger.bind(c)); t.name = "tout"; t.size_flags_horizontal = Control.SIZE_EXPAND_FILL; t.disabled = not L.any(func(x): return not x[2] in Donnees.USAGES and not ":" in x[2])
	_bouton(bas, "Fermer", func(): panneau.visible = false, true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
## Tableau d'annonces : l'événement en cours, le prochain, et trois demandes
func ouvrir_annonces() -> void:
	var w: Monde = jeu.w; var v := _panneau("annonces"); var gris := Color(1, 1, 1, .7); _texte(v, "Tableau d’annonces", 20); var E := Evenements.fiche(w); if E: _texte(v, "%s. %s" % [tr(E.n), tr(E.d)], 14, OR)
	var s := Evenements.prochain(w)
	if s: _texte(v, (tr("Cette nuit : %s.") if s[1] == 0 else tr("Demain soir : %s.") if s[2] and s[1] == 1 else tr("Demain : %s.") if s[1] == 1 else tr("Dans %d jours : ") % s[1] + "%s.") % tr(Donnees.EVENEMENTS[s[0]].n), 13, gris)
	if jeu.passant.has("o"): _texte(v, Donnees.PASSANTS[jeu.passant.k].d, 14, OR)
	var L := Evenements.annonces(w); var N := {}; for a in L: if a.has("bat") and not img.has("m_" + a.bat[0]): N["m_" + a.bat[0]] = a.bat[0]
	if N: img.merge(jeu.rendu.icones(N))
	var g := _grille(v, 290, 9); var C: Dictionary = jeu.carnet_annonces()
	for a in L:
		var fait: bool = a.id in C.faites; var but: String = "%d/%d %s" % [mini(C.n.get(a.id, 0), a.bat[1]), a.bat[1], tr(Donnees.MOBS[a.bat[0]].n)] if a.has("bat") else ", ".join(a.apporte.keys().map(func(k): return "%d/%d %s" % [jeu.avoir(k), a.apporte[k], tr(Donnees.ITEMS[k]).to_lower()]))
		var b := _bouton(g, tr(a.d) + "\n" + (tr("C’est fait, merci !") if fait else but + "\n" + tr("Récompense : ") + _prix(a.gain)), jeu.rendre_annonce.bind(a)); b.name = "a_" + a.id; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = not jeu.annonce_prete(a); b.icon = img["m_" + a.bat[0] if a.has("bat") else a.apporte.keys()[0]]; b.add_theme_constant_override("icon_max_width", 52); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.add_theme_font_size_override("font_size", 14)
	_texte(v, tr("Nouvelles annonces dans %d jour(s).") % ceili((Evenements.PERIODE - fmod(w.t, Evenements.PERIODE)) / Donnees.JOUR), 13, gris); _bouton(v, "Fermer", func(): panneau.visible = false, true)
## Le colporteur : trois échanges par visite
func ouvrir_troc(genre := "", village := -1) -> void:   ## genre = étal d'un village (ETALS), sinon le colporteur
	var v := _panneau("annonces"); var E: Dictionary = Donnees.ETALS.get(genre, {"n": "Colporteur", "d": "Bonjour ! Regarde, je fais de bons échanges. Je repars ce soir."}); _texte(v, E.n, 20); _texte(v, E.d, 14, OR)
	if genre:   # les boutiques se paient en glands : deux onglets ; le colporteur, lui, échange toujours
		_bourse(v); var t := _grille(v, 142, 8); for x in [[false, "Acheter"], [true, "Vendre"]]: var b := _bouton(t, x[1], func(): _vend = x[0]; _sur_place(ouvrir_troc.bind(genre, village)), x[0] != _vend); b.name = "v_vendre" if x[0] else "v_acheter"; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if _vend: _ventes(v, genre, village); _bouton(v, "Fermer", func(): panneau.visible = false, true); return
	var g := _grille(v, 290, 9)
	var L: Array = jeu.offres(genre, village) if genre else Evenements.trocs(jeu.w); var N := {}
	for o in L: if o.has("habit"): var id := _icone_de(Jeu.GARDE_ROBE[o.genre][o.habit]); if not img.has(id): N[id] = id
	if N: img.merge(jeu.rendu.icones(N))
	if L.is_empty(): _texte(v, "Tu as déjà tout ce que je vends.", 15)
	for o in L:
		var k: String = o.r.img if o.has("r") else o.habit if o.has("habit") else o.donne[0]; var t := tr(o.r.n) + "\n" + tr(o.r.d) if o.has("r") else tr(Jeu.GARDE_ROBE[o.genre][o.habit].n) if o.has("habit") else "%d %s" % [o.donne[1], tr(Donnees.ITEMS[k])]
		if E.has("mange"): t = tr(Donnees.ITEMS[k]); for r in Donnees.RECETTES: if r.get("donne", [""])[0] == k: t += "\n" + jeu.effet(r)
		if o.has("promo"): t += "\n★ " + tr("À moitié prix aujourd’hui")
		var b := _bouton(g, "%s\n%s %s" % [t, tr("Prix :") if genre else tr("contre"), Jeu.en_glands(o.cost.gland) if genre else _compte(o.cost)], jeu.troquer.bind(o, genre, village)); b.name = "t_" + k; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = not jeu.peut(o.cost); b.icon = img[_icone_de(Jeu.GARDE_ROBE[o.genre][k]) if o.has("habit") else k]; b.add_theme_constant_override("icon_max_width", 52); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.add_theme_font_size_override("font_size", 14)
	_bouton(v, "Fermer", func(): panneau.visible = false, true)
var _vend := false   ## onglet ouvert chez un marchand
## Ce que ce marchand reprend, et à quel prix
func _ventes(v: Control, genre: String, village: int) -> void:
	var E: Dictionary = Donnees.ETALS[genre]; var refaire := _sur_place.bind(ouvrir_troc.bind(genre, village)); var g := _grille(v, 290, 9); var L: Array = jeu.a_vendre(genre); var F: Array = jeu.pieces_a_vendre(genre)
	var ligne := func(im: Texture2D, nom: String, prix: String, B: Array):
		var c := PanelContainer.new(); c.add_theme_stylebox_override("panel", _boite(Color(1, 1, 1, .08), 14, 6)); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; g.add_child(c); var h: BoxContainer = HBoxContainer.new(); h.add_theme_constant_override("separation", 8); c.add_child(h); _vignette(h, im, Vector2(46, 46))
		var q := VBoxContainer.new(); q.size_flags_horizontal = Control.SIZE_EXPAND_FILL; q.size_flags_vertical = Control.SIZE_SHRINK_CENTER; q.add_theme_constant_override("separation", 1); h.add_child(q); _texte(q, nom, 15); _texte(q, prix, 13, OR)
		for x in B: var b := _bouton(h, x[1], func(): x[2].call(); refaire.call()); b.name = x[0]; b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; b.autowrap_mode = TextServer.AUTOWRAP_OFF; b.add_theme_font_size_override("font_size", 13); b.custom_minimum_size.x = 48
	for k in L: var n: int = jeu.P.inv[k]; ligne.call(img[k], "%s x%d" % [tr(Donnees.ITEMS[k]), n], Jeu.en_glands(jeu.prix_vente(k)) + " " + tr("pièce"), [["v1_" + k, "1", jeu.vendre.bind(k, 1, genre)]] + ([["vt_" + k, "Tout", jeu.vendre.bind(k, n, genre)]] if n > 1 else []))
	for r in F: ligne.call(img[r.img], tr(r.n), Jeu.en_glands(jeu.prix_piece(r)), [["vp_" + r.img, "Vendre", jeu.vendre_piece.bind(r, genre)]])
	if L.is_empty() and F.is_empty(): _texte(v, "Tu n’as rien pour cette boutique.", 15)
	_texte(v, tr("Ici, on achète : ") + ", ".join(E.achete.map(func(k): return tr(Donnees.ITEMS[k]).to_lower())) + (", " + ", ".join(E.f.map(func(f): return tr(Donnees.ARMURES.get(f, Donnees.outil(f).get("n", ""))).to_lower())) if E.has("f") else ""), 13, Color(1, 1, 1, .7))
## Un dialogue, une réplique à la fois ; suite = menu à ouvrir après la dernière
func ouvrir_dialogue(nom: String, dit: Array, suite := Callable(), vues := 1) -> void:
	_msg = 0; f_dire.visible = false; var v := _panneau("annonces"); _texte(v, nom, 20)
	for i in vues: var l := _texte(v, dit[i][1], 16, Color.WHITE if dit[i][0] else OR); if dit[i][0]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if vues < dit.size(): _bouton(v, "Continuer", ouvrir_dialogue.bind(nom, dit, suite, vues + 1)).name = "suite"
	elif suite.is_valid(): _bouton(v, "Voir ses échanges", suite).name = "suite"
	_bouton(v, "Fermer", func(): panneau.visible = false, true)
## Un passant : une réplique à la fois, puis ce qu'il demande
func ouvrir_passant(vues := 1) -> void:
	if not jeu.passant.has("p"): panneau.visible = false; return
	_msg = 0; f_dire.visible = false; var k: String = jeu.passant.k; var D: Dictionary = Donnees.PASSANTS[k]; var C: Dictionary = jeu.carnet_passant(k); var v := _panneau("annonces"); _texte(v, D.n, 20); var gris := Color(1, 1, 1, .7)
	if C.e == 0 and not C.lu:
		for i in mini(vues, D.dit.size()): var l := _texte(v, D.dit[i][1], 16, Color.WHITE if D.dit[i][0] else OR); if D.dit[i][0]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if vues < D.dit.size(): _bouton(v, "Continuer", ouvrir_passant.bind(vues + 1)).name = "suite"; return
		C.lu = true
	if C.e == 2:
		_texte(v, D.merci, 16, OR); if k == "troll_pont": var b := _bouton(v, tr("Traverser (1 %s)") % tr(Donnees.ITEMS.pierre).to_lower(), jeu.payer_peage); b.name = "peage"; b.disabled = not jeu.peut({"pierre": 1})
		_bouton(v, "Fermer", func(): panneau.visible = false, true); return
	var fini: bool = D.has("dispute") and C.n >= D.dispute.size(); _texte(v, "Ils en ont pour toute la nuit. Reviens au lever du soleil." if fini else D.demande, 15, OR); var s: String = D.get("bouton", "")
	if D.has("apporte") or D.has("cost"): var A: Dictionary = D.get("apporte", D.get("cost", {})); s = tr(s) + "\n" + ", ".join(A.keys().map(func(a): return "%d/%d %s" % [jeu.avoir(a), A[a], tr(Donnees.ITEMS[a]).to_lower()]))
	elif D.has("lampes"): s = tr(s) + "\n" + tr("Lanternes : %d/%d") % [mini(jeu.lanternes(), D.lampes), D.lampes]
	elif D.has("bat") and C.e == 1: _texte(v, tr("Prophétie : %d/%d") % [C.n, D.bat], 16); s = ""
	elif D.has("dispute"):
		s = "" if fini else D.dispute[C.n]; if C.n and not fini: _texte(v, "Ils crient tous en même temps. Quand ils se calment, pose une autre question.", 14, gris)
	if s: var b := _bouton(v, s, jeu.aider_passant.bind(k)); b.name = "aider"; b.disabled = not jeu.passant_pret(k)
	if D.has("gain") and not D.has("ronde"): _texte(v, tr("Récompense : ") + _prix(D.gain), 13, gris)
	_bouton(v, "Fermer", func(): panneau.visible = false, true)
## Vestiaire : on essaie en touchant, même ce qu'on n'a pas encore. Au métier à tisser, on coud et on teint ; depuis le sac, on ne fait que se changer
func ouvrir_vestiaire(metier: bool) -> void:
	if not _mannequin: _mannequin = jeu.rendu.mannequin()
	_mannequin.g.rotation.y = .35; for g in _essai: _essai[g] = jeu.P[g]
	var N := {}
	for g in Jeu.GARDE_ROBE: for k in Jeu.GARDE_ROBE[g]: var V: Dictionary = Jeu.GARDE_ROBE[g][k]; var id := _icone_de(V); if not img.has(id): N[id] = ("tete>" if k == "aucun" else "") + id
	img.merge(jeu.rendu.icones(N)); _vest = _panneau("vestiaire"); panneau.set_meta("etabli", "metier" if metier else ""); _vestiaire()
func _icone_de(V: Dictionary) -> String: return V.m + Donnees.couleur_habit(V, 0, Modeles.COULEURS[clampi(jeu.P.c, 0, 5)])
## Remplit le vestiaire sans le recréer, pour garder sa place dans la page
func _vestiaire() -> void:
	if not _vest: return
	for c in _vest.get_children(): _vest.remove_child(c); c.queue_free()
	var metier: bool = panneau.get_meta("etabli") == "metier"; var v := _vest; var D: Dictionary = Jeu.GARDE_ROBE[_onglet]; var k: String = _essai[_onglet]; var a_moi: bool = jeu.a_vetement(_onglet, k); var gris := Color(1, 1, 1, .7)
	var M: Array = Rendu.mailles_habit(jeu.tenue(_essai.habit, _essai.bonnet), Modeles.COULEURS[clampi(jeu.P.c, 0, 5)]); for i in 4: _mannequin.m[i].mesh = M[mini(i, 2)]
	_texte(v, "Métier à tisser" if metier else "Vêtements", 20); var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 10); v.add_child(h)
	var im := TextureRect.new(); im.texture = _mannequin.v.get_texture(); im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; im.custom_minimum_size = Vector2(126, 168); h.add_child(im)
	var q := VBoxContainer.new(); q.size_flags_horizontal = Control.SIZE_EXPAND_FILL; q.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(q); _texte(q, D[k].n, 17)
	if a_moi: _texte(q, "Sur toi en ce moment.", 13, gris)
	else:
		_texte(q, _compte(jeu.cout(D[k].cost)), 14, OR)
		var b := _bouton(q, "Coudre", jeu.coudre.bind(_onglet, k)); b.name = "coudre"; b.disabled = not jeu.peut(jeu.cout(D[k].cost))
	var t := HBoxContainer.new(); t.add_theme_constant_override("separation", 8); v.add_child(t)
	for o in [["bonnet", "Bonnets"], ["habit", "Tenues"]]: var b := _bouton(t, o[1], func(): _onglet = o[0]; _vestiaire.call_deferred(), o[0] != _onglet); b.name = "o_" + o[0]; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var g := _grille(v, 68)
	for x in D:
		var eu: bool = jeu.a_vetement(_onglet, x); if not eu and not metier: continue
		var b := _bouton(g, "", _essayer.bind(_onglet, x), true); b.name = "v_" + x; b.custom_minimum_size = Vector2(68, 64); b.icon = img[_icone_de(D[x])]; b.expand_icon = true; b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER; b.tooltip_text = D[x].n
		for e in ["normal", "hover", "pressed"]:
			var s := _boite(Color(1, 1, 1, .2 if eu else .06), 14, 4)
			if x == k: s.border_color = OR; s.set_border_width_all(3)
			b.add_theme_stylebox_override(e, s)
		for e in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]: b.add_theme_color_override(e, Color(1, 1, 1, 1.0 if eu else .55))
	if not metier: _texte(v, "Pour en coudre d’autres et les teindre, construis un métier à tisser (menu Bâtir).", 13, gris)
	elif a_moi:
		_texte(v, tr("Teindre : %s. Tu en as %d.") % [_prix(Donnees.PRIX_TEINTURE), jeu.avoir("petale")], 14, OR); var n := _grille(v, 36)
		for i in range(1, Donnees.TEINTURES.size() + 1):
			var b := Button.new(); b.name = "c_%d" % i; b.custom_minimum_size = Vector2(36, 40); b.pressed.connect(jeu.teindre.bind(_onglet, k, i)); b.disabled = not jeu.peut(Donnees.PRIX_TEINTURE); n.add_child(b)
			for e in ["normal", "hover", "pressed", "disabled"]:
				var s := _boite(Color(Donnees.TEINTURES[i - 1], .45 if e == "disabled" else 1.0), 11, 2)
				if i == jeu.teinture(k): s.border_color = Color.WHITE; s.set_border_width_all(4)
				b.add_theme_stylebox_override(e, s)
		if jeu.teinture(k): _bouton(v, "Couleur d’origine", jeu.teindre.bind(_onglet, k, 0), true).name = "c_0"
		if not jeu.peut(Donnees.PRIX_TEINTURE): _texte(v, "Les pétales se cueillent sur les fleurs.", 13, gris)
	if jeu.P.equip.has("plastron") or jeu.P.equip.has("casque") or jeu.P.equip.has("sabots"):
		_bouton(v, "Armure : visible à la place des vêtements" if jeu.P.armure_vue else "Armure : cachée sous les vêtements", jeu.changer_armure_vue, true).name = "armure"; _texte(v, "Cachée ou visible, elle te protège toujours.", 13, gris)
	_bouton(v, "Fermer", func(): panneau.visible = false); _laisser_glisser(panneau.get_child(-1))
func _essayer(genre: String, k: String) -> void:
	_essai[genre] = k
	if jeu.a_vetement(genre, k): jeu.porter(genre, k)
	_vestiaire.call_deferred()
## Fiche d'un animal apprivoisé
func ouvrir_animal(m: Animaux.Animal) -> void:
	jeu._lacher(); var M := m.def(); var v := _panneau("animal"); var t: float = jeu.w.t; var id := m.id; var ferme := func(): panneau.visible = false
	var n := LineEdit.new(); n.text = m.nom; n.max_length = 14; n.custom_minimum_size.y = 46; n.name = "nom"; v.add_child(n); n.text_submitted.connect(func(s): jeu.demander(id, "nommer", s))
	n.focus_exited.connect(func(): if n.text != m.nom: jeu.demander(id, "nommer", n.text))
	_texte(v, tr(M.n) + (tr(" · petit, il grandit") if m.age(t) < 1 else ""), 14, OR)
	_texte(v, "Encore trop jeune pour donner quelque chose." if m.age(t) < 1 else tr("A faim. Aime : %s. Il broute aussi l’herbe tout seul.") % tr(Donnees.ITEMS[M.aime]).to_lower() if m.repas < 0 else tr("Bien nourri. Bientôt : %s.") % tr(Donnees.ITEMS[M.donne[0]]).to_lower(), 14)
	if m.age(t) >= 1: _texte(v, "Dans un enclos fermé : il donne deux fois plus." if jeu.w.enclos(m.p) else "Dans un enclos fermé par des clôtures et un portillon, il donnerait deux fois plus. Deux adultes nourris côte à côte ont un petit.", 13, Color(1, 1, 1, .7))
	if M.has("croc"): _texte(v, "Quand il te suit, il mord les monstres.", 13, Color(1, 1, 1, .7))
	var suit: bool = m.suit == jeu.moi.id; _bouton(v, "Caresser", func(): ferme.call(); jeu.demander(id, "caresser")).name = "caresser"
	_bouton(v, "Reste ici" if suit else "Suis-moi", func(): ferme.call(); jeu.demander(id, "rester" if suit else "suivre"), true).name = "suivre"
	var b: Button = _bouton(v, "Rendre sa liberté", func(): pass, true); b.name = "liberer"; b.pressed.connect(func():
		if b.has_meta("sur"): ferme.call(); jeu.demander(id, "liberer")
		else: b.set_meta("sur", 1); b.text = "Touche encore pour le laisser partir")
	_bouton(v, "Fermer", ferme, true)
## Menu Bâtir : un onglet par type de pièce ; le dernier ouvert est retenu. Seules les images de l'onglet ouvert sont fabriquées
var _rayon := "maison"
func ouvrir_batir(rayon := "") -> void:
	_rayon = rayon if rayon else _rayon; var v := _panneau("batir"); var h := HBoxContainer.new(); v.add_child(h); _texte(h, "Bâtir", 20).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var de := _bouton(h, "Démonter", jeu.choisir_piece.bind("marteau"), true); de.name = "demonter"; de.icon = img.marteau; de.add_theme_constant_override("icon_max_width", 34); de.custom_minimum_size.x = 150
	var t := _grille(v, 93); var R: Array = jeu.P.recents; var I := {"recents": R[0] if R else "batir"}; I.merge(Donnees.ICONES_RAYONS)
	for r in I:
		var b := _bouton(t, Donnees.RAYONS.get(r, "Récents"), ouvrir_batir.bind(r)); b.name = "r_" + r; b.icon = img[I[r]]; b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP; b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER; b.add_theme_constant_override("icon_max_width", 34); b.add_theme_font_size_override("font_size", 13); b.custom_minimum_size = Vector2(93, 62)
		for k in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(k, _boite(OR if r == _rayon else Color("4fc3b0"), 14, 4))
	_texte(v, "Choisis une pièce : elle se range dans la case Bâtir, en bas. Retouche-la pour changer sa couleur." if _rayon != "recents" or R else "Les pièces que tu choisis se rangent ici.", 13, Color(1, 1, 1, .7))
	var L: Array = R.map(Donnees.outil) if _rayon == "recents" else Donnees.TOOLS.filter(func(o): return o.get("cat") == _rayon); var g := _grille(v, 93)
	g.set_meta("place", [mini(10, Donnees.RAYONS.keys().map(func(r): return Donnees.TOOLS.filter(func(o): return o.get("cat") == r).size()).max()), 118]); _colonnes(g, _largeur(true))   # même hauteur pour tous : les onglets ne bougent pas sous le doigt
	for o in L:
		var peut: bool = jeu.peut(Donnees.prix(o.id, jeu.teinte_de(o.id))); var b := _bouton_image(g, "%s\n%s" % [tr(o.n), _prix_de(o.id, jeu.teinte_de(o.id))], _apercu(o.id, jeu.teinte_de(o.id)), func(): ouvrir_teintes(o.id) if o.has("teintes") else jeu.choisir_piece(o.id), false, peut)
		b.name = "b_" + o.id; b.size_flags_vertical = 0; b.add_theme_constant_override("icon_max_width", 80); b.add_theme_font_size_override("font_size", 12); b.custom_minimum_size = Vector2(93, 118)
		for k in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(k, _boite(Color(1, 1, 1, .12 if peut else .05), 14, 4))
	_bouton(v, "Fermer", func(): panneau.visible = false)
func _prix(c: Dictionary) -> String: return ", ".join(c.keys().map(func(a): return "%d %s" % [c[a], tr(Donnees.ITEMS[a]).to_lower()]))
func _prix_de(id: String, te: int) -> String: return tr("prix de ses murs") if id == "etage" else _prix(Donnees.prix(id, te)) + (tr(" par case") if id == "toit" else "")
func _apercu(id: String, te: int, forme := -1) -> Texture2D: return jeu.rendu.apercu(id, te, jeu.forme_toit() if forme < 0 else forme, jeu.teinte_de("mur"))
## Bouton à image : la pièce posée, puis son nom et son prix ; entouré s'il est choisi
func _bouton_image(g: Control, s: String, im: Texture2D, a: Callable, choisi: bool, peut: bool) -> Button:
	var b := _bouton(g, s.replace("\n", " ✓\n") if choisi and "\n" in s else s + (" ✓" if choisi else ""), a); b.icon = im; b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP; b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_constant_override("icon_max_width", 128); b.add_theme_font_size_override("font_size", 14); b.custom_minimum_size = Vector2(142, 146)
	for k in ["normal", "hover", "pressed"]:
		var x := _boite(Color(1, 1, 1, .14 if peut else .06), 14, 5); if choisi: x.border_color = OR; x.set_border_width_all(3)
		b.add_theme_stylebox_override(k, x)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]: b.add_theme_color_override(k, Color.WHITE)
	return b
## Matières ou couleurs d'une pièce
func ouvrir_teintes(id: String) -> void:
	var o := Donnees.outil(id); var v := _panneau("batir"); _texte(v, o.n, 20); if o.has("d"): _texte(v, o.d, 13, Color(1, 1, 1, .7))
	var T: Array = Donnees.TEINTES[o.teintes]; var g := _grille(v, 142, 8)
	for i in T.size(): _bouton_image(g, "%s\n%s" % [tr(T[i].n), _prix_de(id, i)], _apercu(id, i), jeu.choisir_piece.bind(id, i), i == jeu.teinte_de(id), jeu.peut(Donnees.prix(id, i))).name = "t_%d" % i
	if id == "toit":   # la forme vaut pour toute la maison visée
		_texte(v, "Forme", 16, OR); var q := _grille(v, 142, 8)
		for i in Donnees.FORMES_TOIT.size(): var b := _bouton_image(q, tr(Donnees.FORMES_TOIT[i]), _apercu(id, jeu.teinte_de(id), i), func(): jeu.P.teintes.forme = i; jeu.choisir_piece("toit"), i == jeu.forme_toit(), true); b.name = "f_%d" % i; b.custom_minimum_size.y = 128
	_bouton(v, "Toutes les pièces", ouvrir_batir, true); _bouton(v, "Fermer", func(): panneau.visible = false)
## Menu du bouton retour du téléphone ; un deuxième appui sur retour quitte
func ouvrir_menu() -> void:
	var v := _panneau("menu"); _texte(v, "Menu", 20); _bouton(v, "Reprendre", func(): panneau.visible = false)
	_bouton(v, "Sauvegarder", func(): panneau.visible = false; dire("Partie sauvegardée." if jeu.sauver() else "La sauvegarde a échoué. Vérifie la place libre du téléphone."), true)
	_bouton(v, "Réglages", ouvrir_sac.bind(true, "partie"), true).name = "reglages"; _bouton(v, "Changer de personnage ou de monde", jeu.sortir, true).name = "changer"; _bouton(v, "Sauvegarder et quitter", jeu.quitter_jeu, true); _texte(v, "Ou appuie encore sur retour pour quitter.", 13).horizontal_alignment = 1
## Vide le panneau et le rouvre sous un autre genre : menu, sac, ou carte
func _panneau(genre: String) -> VBoxContainer:
	_vest = null; for c in panneau.get_children(): c.queue_free()
	panneau.visible = true; panneau.set_meta("sac", genre == "sac"); panneau.set_meta("etabli", ""); panneau.set_meta("coffre", null); panneau.set_meta("menu", genre == "menu"); return _carte(panneau, genre in ["sac", "outils", "batir", "etabli", "vestiaire", "annonces"])
func fondu() -> void: _noir.modulate.a = 1; create_tween().tween_property(_noir, "modulate:a", 0.0, .6)

# ---------- carte (voir carte.gd) ----------
func ouvrir_carte() -> void:
	var v := _panneau("carte"); var g := BoxContainer.new(); g.add_theme_constant_override("separation", 9); v.add_child(g); var c := Carte.new(jeu); c.name = "carte"; g.add_child(c)
	var d := VBoxContainer.new(); d.custom_minimum_size.x = 250; d.size_flags_horizontal = Control.SIZE_EXPAND_FILL; d.add_theme_constant_override("separation", 9); g.add_child(d)
	var sens := func(): g.vertical = get_viewport().get_visible_rect().size.x < 620   # téléphone couché : la carte à gauche, le reste à droite
	sens.call(); c.resized.connect(sens); get_viewport().size_changed.connect(c.emit_signal.bind("resized"))
	for a in [["-", 1 / 1.6, 8], ["+", 1.6, Carte.COTE - 52]]:
		var b := _bouton(c, a[0], func(): c.zoomer(a[1])); b.custom_minimum_size = Vector2(44, 44); b.size = Vector2(44, 44); b.position = Vector2(a[2], Carte.COTE - 52); b.add_theme_font_size_override("font_size", 22)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 8); d.add_child(h)
	for a in [["Ma zone", c.voir_zone], ["Le monde", c.voir_monde]]: _bouton(h, a[0], a[1], true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_texte(d, "Un doigt déplace la carte, deux doigts zooment.", 13); _texte(d, "Jaune : ton lit, là où tu te réveilles (sans lit, le départ). Beige : les villages. Blanc : les villes. Rose : autel. Violet : donjons. Bleu : pierre runique. Orange : maison du marais. Vert d’eau : Yggdrasil. Rouge : drakkars. Croix rouge : ton trésor. Cercle blanc : toi et tes copains.", 13); _texte(d, tr("Code de ce monde : %s") % Codes.ecrire(jeu.w.graine), 14, OR); _bouton(d, "Fermer", func(): panneau.visible = false)
