extends SceneTree
## Essais : godot --path jeu --script res://test/essai.gd -- solo | hote | invite | photos
## Joue vraiment au jeu et affiche OK / RATÉ.
var J: Jeu; var mode := "solo"; var rates := 0
func _initialize() -> void:
	mode = OS.get_cmdline_user_args()[0]; seed(7)
	J = load("res://jeu.tscn").instantiate(); root.add_child(J); await process_frame
	J.P = {"nom": mode, "c": 1, "inv": {"graine": 5}, "epee": 0, "q": 0, "n": {}, "lit": null, "eco": false, "muet": true, "ambiance": 5, "bruits": 5, "fr": false, "image": 3}; J._reglages(); J.ui.rafraichir()
	J.w = Monde.new(4242); J.rendu.charger(J.w); J.ui._couleurs(J.ui.accueil.find_children("*", "HBoxContainer", true, false)[0])
	await call(mode); print("FIN ", mode, " : ", "tout est OK" if rates == 0 else "%d RATÉ(S)" % rates); quit(rates)
func ok(n: String, v: bool) -> void: print("  OK   " if v else "  RATÉ ", n); if not v: rates += 1
func att(s: float) -> void: var f := Time.get_ticks_msec() + s * 1000; while Time.get_ticks_msec() < f: await process_frame
func pres(c: Vector2i) -> void: J.moi.p = Monde.centre(c) + Vector2(0, .95); J.moi.a = PI
func trouver(k: String) -> Vector2i:
	var b := Vector2i(-1, -1); var d := 1e9
	for y in Monde.TAILLE: for x in Monde.TAILLE:
		var c := Vector2i(x, y); var e := Monde.centre(c).distance_to(Monde.DEPART)
		if w().objet(c) == k and e < d and w().libre(Monde.centre(c) + Vector2(0, .95), .25): d = e; b = c
	return b
func w() -> Monde: return J.w
func frapper(n: int) -> void: for i in n: J._recharge = 0; J.agir(); await process_frame
func outil(id: String) -> void: for i in Donnees.TOOLS.size(): if Donnees.TOOLS[i].id == id: J.outil = i
func vide() -> Vector2i:
	for y in range(46, 56): for x in range(30, 44): var c := Vector2i(x, y); if w().objet(c) == "" and w().sol(c) == 0 and w().objet(c + Vector2i.DOWN) == "" and w().sol(c + Vector2i.DOWN) == 0: return c
	return Vector2i.ZERO
func solo() -> void:
	J.entrer("Essai"); await process_frame; var a := trouver("arbre"); pres(a); await frapper(1); ok("l'arbre tremble", J.rendu._effets.size() > 0); await frapper(2); ok("arbre coupé", w().objet(a) == "souche" and J.P.inv.get("bois", 0) >= 2)
	J.P.inv.merge({"bois": 60, "pierre": 40, "navet": 5, "poudre": 9}, true); outil("houe"); var c := vide(); pres(c); J.construire(c); ok("terre labourée", w().sol(c) == 2); outil("graine"); J.construire(c); ok("semé", w().objet(c) == "navet")
	w().t += 80; ok("mûr", w().stade(c) == 3); outil("epee"); pres(c); var n: int = J.P.inv.navet; await frapper(1); ok("récolté", J.P.inv.navet > n and w().objet(c) == "")
	w().poser(c, 0, "", 0)
	for t in ["mur", "porte", "lit", "feu", "cloture"]: outil(t); J.moi.p = Monde.centre(c) + Vector2(0, 1.2); J.construire(c); ok("posé : " + t, w().objet(c) == t); outil("marteau"); J.construire(c); ok("démonté : " + t, w().objet(c) == "")
	outil("sol"); J.construire(c); ok("plancher", w().sol(c) == 4)
	outil("epee"); J.moi.p = Monde.DEPART; var b := Betes.nouvelle("korrigan", J.devant(.8)); J.betes.append(b); await frapper(4); ok("korrigan vaincu", not b in J.betes)
	pres(Monde.AUTEL); J.moi.p = Monde.centre(Monde.AUTEL) + Vector2(0, 1); J._utiliser(Monde.AUTEL); ok("le boss arrive", J.betes.any(func(m): return m.k == "twrch")); var haut: bool = not w().solide(Vector2i(0, 0)); for m in J.betes.duplicate(): if m.k == "twrch": J.moi.p = m.p + Vector2(0, 2); J.frapper(m.id, 5, Vector2.UP); for i in 12: J.frapper(m.id, 5, Vector2.UP)
	ok("boss vaincu, ronces ouvertes", w().boss1); J.moi.pv = 1; J.moi.inv = 0; J._blesser(5, J.moi.p + Vector2.UP); ok("tombé au combat", J.moi.ko > 0); J.moi.ko = .01; await att(.1); ok("réveil", J.moi.pv == 10)
	var p0: Vector2 = J.moi.p; J.ui.stick_v = Vector2(0, 1); await att(.5); J.ui.stick_v = Vector2.ZERO; ok("marche", J.moi.p.distance_to(p0) > .8)
	# caméra : vue éloignée fixe, vue rapprochée qui passe derrière le joueur
	var R := J.rendu; J.moi.p = Monde.DEPART; await att(.6); var l0: float = R.lacet; J.ui.stick_v = Vector2(-1, 0); await att(.5); ok("vue éloignée fixe", absf(angle_difference(l0, R.lacet)) < .02)
	R.horizon = true; J.moi.p = Monde.DEPART; l0 = R.lacet; await att(1); var tour := angle_difference(l0, R.lacet); ok("vue proche : suit à gauche (%.2f)" % tour, tour > .4 and tour < 1.1)
	J.ui.stick_v = Vector2.ZERO; await att(3.5); ok("à l'arrêt, finit derrière lui", absf(angle_difference(J.moi.a + PI, R.lacet)) < .3)
	J.ui.stick_v = Vector2(1, 0); await att(1.3); l0 = R.lacet; await att(.7); ok("suit à droite", angle_difference(l0, R.lacet) < -.3)
	J.ui.stick_v = Vector2(0, 1); await att(.8); l0 = R.lacet; await att(.4); ok("à reculons, ne tourne pas", absf(angle_difference(l0, R.lacet)) < .02); J.ui.stick_v = Vector2(.1, -1); await att(.4); ok("tout droit, ne tourne pas", absf(angle_difference(l0, R.lacet)) < .02)
	J.ui.stick_v = Vector2.ZERO; await att(.3); ok("à l'arrêt, ne tourne pas", absf(angle_difference(l0, R.lacet)) < .02); R.quart += 1; await att(1); ok("bouton : quart de tour", absf(angle_difference(l0, R.lacet) - PI / 2) < .02)
	R.horizon = false; await att(1); ok("retour à un angle fixe", absf(angle_difference(R.quart * PI / 2 + PI / 4, R.lacet)) < .02); R.quart = 0; R.lacet = PI / 4
	# vrais doigts : manche et gros bouton en même temps, puis barre d'outils
	J.moi.p = Monde.DEPART; p0 = J.moi.p; var nb: int = J.moi.nb; doigt(0, Vector2(90, 420), true); glisse(0, Vector2(90, 480)); doigt(1, J.ui.b_agir.get_global_rect().get_center(), true); await att(.5); ok("marche au doigt", J.moi.p.distance_to(p0) > .5); ok("frappe en marchant", J.moi.nb > nb)
	doigt(0, Vector2(90, 480), false); doigt(1, J.ui.b_agir.get_global_rect().get_center(), false); await process_frame; ok("doigts levés", J._stick < 0 and J._agir < 0); var o: Control = J.ui.outils[3]; doigt(0, o.get_global_rect().get_center(), true); doigt(0, o.get_global_rect().get_center(), false); await att(.05); ok("outil choisi au doigt", J.outil == 3); J.outil = 0
	doigt(0, o.get_global_rect().get_center(), true); glisse(0, o.get_global_rect().get_center() - Vector2(80, 0), Vector2(-80, 0)); doigt(0, Vector2.ZERO, false); ok("barre glissée sans choisir", J.ui.defile < -50 and J.outil == 0)
	J._mes_t = 5; J._mes_n = 50; J._surveiller(0); J._mes_t = 5; J._mes_n = 50; J._surveiller(0); ok("image allégée si ça rame", J.P.image == 2 and is_equal_approx(root.scaling_3d_scale, .85))
	J.changer_langue(); ok("français", J.tr("Bois") == "Bois"); J.changer_langue(); ok("anglais", J.tr("Bois") == "Wood")
	J.ui.ouvrir_sac(); var va: Control = J.ui.panneau.find_child("vol_ambiance", true, false); var vb: Control = J.ui.panneau.find_child("vol_bruits", true, false)
	for i in 5: va.get_child(0).pressed.emit()
	for i in 2: vb.get_child(0).pressed.emit()
	ok("volumes séparés", J.son.vol_ambiance == 0 and is_equal_approx(J.son.vol_bruits, .6) and not J.son.muet and vb.get_child(1).text == "Sound effects: 60%"); var nv: int = J.son._n; J.son.jouer("oiseau"); ok("ambiance coupée seule", J.son._n == nv); J.son.jouer("pas"); ok("bruitage au bon volume", J.son._n != nv and is_equal_approx(J.son._voix[nv].volume_db, linear_to_db(.6)))
	J.sauver(); J.P.ambiance = 5; J.P.bruits = 5; J._lire(); ok("volumes gardés", J.P.ambiance == 0 and J.P.bruits == 3); J.ui.panneau.visible = false; J.P.muet = true; J._reglages()
	J.sauver(); var m2 := w().exporter(); J._lire(); ok("sauvegarde relue", J.w.exporter().hash() == m2.hash())
	# tous les textes affichés ont leur traduction
	var manque := []; var re := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	for L in [Donnees.ITEMS.values(), Donnees.QUETES, Donnees.BIOMES, Ciel.NOMS, Donnees.TOOLS.map(func(x): return x.n), Donnees.EPEES.map(func(x): return x.n), Donnees.MOBS.values().map(func(x): return x.n)]: for s in L: if not Langue.EN.has(s): manque.append(s)
	for f in ["jeu", "interface", "reseau"]:
		for l in FileAccess.get_file_as_string("res://code/%s.gd" % f).split("\n"):
			if l.contains("dire(") or l.contains("tr(") or l.contains("_texte(") or l.contains("_bouton(") or l.contains("etat(") or l.contains("coupe.emit("):
				for r in re.search_all(l): var s := r.get_string(1).c_unescape(); if (s.contains(" ") or s.length() > 9) and not Langue.EN.has(s): manque.append(s)
	print("  sans traduction : ", manque)
func hote() -> void:
	J.heberger("Hote", "Mon Village"); ok("village ouvert", J.reseau.en_ligne()); await att(7); ok("invité vu", J.autres.size() == 1)
	var c := vide(); J.P.inv.bois = 50; J.moi.p = Monde.centre(c) + Vector2(0, 1.2); outil("mur"); J.construire(c); var k := Betes.nouvelle("korrigan", Vector2(40, 52)); J.betes.append(k); await att(5); ok("porte de l'invité reçue", w().objet(Vector2i(33, 57)) == "porte"); ok("monstre frappé par l'invité", k.hp < k.maxi); await att(2)
func invite() -> void:
	await att(2); J.rejoindre("Invite", "mon village"); await att(3.5); ok("monde reçu", J.actif and not J.reseau.hote() and J.w.graine == 4242)
	await att(3); ok("hôte vu", J.autres.has(1)); ok("mur de l'hôte reçu", w().modifs.values().any(func(m): return "mur" in m)); ok("monstre vu", J.betes.size() > 0); J.poser(Vector2i(33, 57), 0, "porte")
	for m in J.betes: J.reseau.envoyer("frappe", [m.id, 1, Vector2.UP], 1)
	await att(1.5)
func photo(n: String) -> void: await att(.8); await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("user://%s.png" % n)
func photos() -> void:
	await att(1); await photo("accueil"); J.entrer("Stroller"); J.P.inv.merge({"bois": 60, "pierre": 40, "navet": 5, "poudre": 9}, true)
	w().t = 60; J.moi.p = Vector2(36.5, 51.5); var o := Vector2i(33, 46)
	for y in 4: for x in 5:
		var c := o + Vector2i(x, y); var bord := x == 0 or x == 4 or y == 0 or y == 3; w().poser(c, 4, ("porte" if x == 2 and y == 3 else "mur") if bord else "lit" if x == 1 and y == 1 else "", 0)
	for x in 5: for y in 2: w().poser(Vector2i(39 + x, 50 + y), 2, "navet", w().t - 25 * x)
	w().poser(Vector2i(37, 53), 0, "feu", 0); J.betes.append(Betes.nouvelle("korrigan", Vector2(40.5, 54))); J.ui.rafraichir()
	await photo("jour"); var a := trouver("arbre"); pres(a); outil("epee"); await frapper(1); await att(.15); await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("user://arbre.png")
	J.moi.p = Vector2(36.5, 51.5); J.P.image = 0; J._qualite(); await photo("leger"); J.P.image = 3; J._qualite(); J.rendu.horizon = true; w().t = 196; await att(1.5); await photo("soir"); J.rendu.horizon = false; w().t = 250; Ciel.forcee = 3; await att(3); await photo("nuit"); J.ui.ouvrir_sac(); await photo("sac")
	print("triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " appels ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
func doigt(i: int, p: Vector2, bas: bool) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.pressed = bas; e.position = root.get_screen_transform() * p; Input.parse_input_event(e); Input.flush_buffered_events()
func glisse(i: int, p: Vector2, r := Vector2.ZERO) -> void: var e := InputEventScreenDrag.new(); e.index = i; e.relative = root.get_screen_transform().basis_xform(r); e.position = root.get_screen_transform() * p; Input.parse_input_event(e); Input.flush_buffered_events()
func icone() -> void:
	J.rendu.icones({"k": "korrigan"}); var v: SubViewport = J.rendu.get_child(-1); v.size = Vector2i(512, 512); v.get_child(0).look_at_from_position(Vector3(.6, 1.2, 4), Vector3.ZERO); v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; await att(.5); v.get_texture().get_image().save_png("user://icone.png")
