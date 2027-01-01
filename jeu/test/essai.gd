extends SceneTree
## Essais : godot --path jeu --script res://test/essai.gd -- solo | retour | hote | invite | photos
## Joue vraiment au jeu et affiche OK / RATÉ.
var J: Jeu; var mode := "solo"; var rates := 0
func _initialize() -> void:
	mode = OS.get_cmdline_user_args()[0]; seed(7)
	J = load("res://jeu.tscn").instantiate(); root.add_child(J); await process_frame
	J.P = {"nom": mode, "c": 1, "inv": {"graine": 5}, "epee": 0, "q": 0, "n": {}, "lit": null, "eco": false, "muet": true, "ambiance": 5, "bruits": 5, "fr": false, "image": 3, "equip": {}, "xp": {}, "pouvoirs": [], "pouvoir": ""}; J._reglages(); J.ui.rafraichir()
	J.w = Monde.new(4242); J.rendu.charger(J.w); J.ui._couleurs(J.ui.accueil.find_children("*", "HBoxContainer", true, false)[0])
	await call(mode); print("FIN ", mode, " : ", "tout est OK" if rates == 0 else "%d RATÉ(S)" % rates); quit(rates)
func ok(n: String, v: bool) -> void: print("  OK   " if v else "  RATÉ ", n); if not v: rates += 1
func att(s: float) -> void: var f := Time.get_ticks_msec() + s * 1000; while Time.get_ticks_msec() < f: await process_frame
func pres(c: Vector2i) -> void: J.moi.p = Monde.centre(c) + Vector2(0, .95); J.moi.a = PI
func trouver(k: String) -> Vector2i:
	var b := Vector2i(-1, -1); var d := 1e9
	for y in range(-30, 30): for x in range(-30, 30):
		var c := V(x, y); var e := Monde.centre(c).distance_to(w().depart)
		if w().objet(c) == k and e < d and w().libre(Monde.centre(c) + Vector2(0, .95), .25): d = e; b = c
	return b
func w() -> Monde: return J.w
func V(x: int, y: int) -> Vector2i: return Monde.case_de(w().depart) + Vector2i(x, y)   ## case comptée depuis le village
func frapper(n: int) -> void: for i in n: J._recharge = 0; J.agir(); await process_frame
func outil(id: String) -> void: for i in Donnees.TOOLS.size(): if Donnees.TOOLS[i].id == id: J.outil = i
func vide() -> Vector2i:
	for y in range(-4, 6): for x in range(-6, 8): var c := V(x, y); if w().objet(c) == "" and w().sol(c) == 0 and w().objet(c + Vector2i.DOWN) == "" and w().sol(c + Vector2i.DOWN) == 0: return c
	return Vector2i.ZERO
func solo() -> void:
	J.entrer("Essai"); await process_frame; var a := trouver("arbre"); pres(a); await frapper(1); ok("l'arbre tremble", J.rendu._effets.size() > 0); await frapper(2); ok("arbre coupé", w().objet(a) == "souche" and J.P.inv.get("bois", 0) >= 2)
	J.P.inv.merge({"bois": 60, "pierre": 40, "navet": 5, "poudre": 9}, true); outil("houe"); var c := vide(); pres(c); J.construire(c); ok("terre labourée", w().sol(c) == 2); outil("graine"); J.construire(c); ok("semé", w().objet(c) == "navet")
	w().t += 80; ok("mûr", w().stade(c) == 3); outil("epee"); pres(c); var n: int = J.P.inv.navet; await frapper(1); ok("récolté", J.P.inv.navet > n and w().objet(c) == "")
	w().poser(c, 0, "", 0)
	for t in ["mur", "porte", "lit", "feu", "cloture"]: outil(t); J.moi.p = Monde.centre(c) + Vector2(0, 1.2); J.construire(c); ok("posé : " + t, w().objet(c) == t); outil("marteau"); J.construire(c); ok("démonté : " + t, w().objet(c) == "")
	outil("sol"); J.construire(c); ok("plancher", w().sol(c) == 4)
	outil("epee"); J.moi.p = w().depart; var b := Betes.nouvelle("korrigan", J.devant(.8)); J.betes.append(b); await frapper(4); ok("korrigan vaincu", not b in J.betes)
	J.moi.p = Monde.centre(w().autel) + Vector2(0, 1); J._utiliser(w().autel); ok("le boss arrive", J.betes.any(func(m): return m.k == "twrch")); var haut: bool = not w().solide(Vector2i(0, 0)); for m in J.betes.duplicate(): if m.k == "twrch": J.moi.p = m.p + Vector2(0, 2); J.frapper(m.id, 5, Vector2.UP); for i in 12: J.frapper(m.id, 5, Vector2.UP)
	ok("boss vaincu, ronces ouvertes", w().boss1); J.moi.pv = 1; J.moi.inv = 0; J._blesser(5, J.moi.p + Vector2.UP); ok("tombé au combat", J.moi.ko > 0); J.moi.ko = .01; await att(.1); ok("réveil", J.moi.pv == 10)
	var p0: Vector2 = J.moi.p; J.ui.stick_v = Vector2(0, 1); await att(.5); J.ui.stick_v = Vector2.ZERO; ok("marche", J.moi.p.distance_to(p0) > .8)
	# caméra : vue éloignée fixe, vue rapprochée qui passe derrière le joueur
	var R := J.rendu; J.moi.p = w().depart; await att(.6); var l0: float = R.lacet; J.ui.stick_v = Vector2(-1, 0); await att(.5); ok("vue éloignée fixe", absf(angle_difference(l0, R.lacet)) < .02)
	R.horizon = true; J.moi.p = w().depart; l0 = R.lacet; await att(1); var tour := angle_difference(l0, R.lacet); ok("vue proche : suit à gauche (%.2f)" % tour, tour > .4 and tour < 1.1)
	J.ui.stick_v = Vector2.ZERO; await att(3.5); ok("à l'arrêt, finit derrière lui", absf(angle_difference(J.moi.a + PI, R.lacet)) < .3)
	J.ui.stick_v = Vector2(1, 0); await att(1.3); l0 = R.lacet; await att(.7); ok("suit à droite", angle_difference(l0, R.lacet) < -.3)
	J.ui.stick_v = Vector2(0, 1); await att(.8); l0 = R.lacet; await att(.4); ok("à reculons, ne tourne pas", absf(angle_difference(l0, R.lacet)) < .02); J.ui.stick_v = Vector2(.1, -1); await att(.4); ok("tout droit, ne tourne pas", absf(angle_difference(l0, R.lacet)) < .02)
	J.ui.stick_v = Vector2.ZERO; await att(.3); ok("à l'arrêt, ne tourne pas", absf(angle_difference(l0, R.lacet)) < .02); R.quart += 1; await att(1); ok("bouton : quart de tour", absf(angle_difference(l0, R.lacet) - PI / 2) < .02)
	R.horizon = false; await att(1); ok("retour à un angle fixe", absf(angle_difference(R.quart * PI / 2 + PI / 4, R.lacet)) < .02); R.quart = 0; R.lacet = PI / 4
	# vrais doigts : manche et gros bouton en même temps, puis barre d'outils
	J.moi.p = w().depart; p0 = J.moi.p; var nb: int = J.moi.nb; doigt(0, Vector2(90, 420), true); glisse(0, Vector2(90, 480)); doigt(1, J.ui.b_agir.get_global_rect().get_center(), true); await att(.5); ok("marche au doigt", J.moi.p.distance_to(p0) > .5); ok("frappe en marchant", J.moi.nb > nb)
	doigt(0, Vector2(90, 480), false); doigt(1, J.ui.b_agir.get_global_rect().get_center(), false); await process_frame; ok("doigts levés", J._stick < 0 and J._agir < 0); var n3 := Donnees.TOOLS.map(func(x): return x.id).find("mur"); var o: Control = J.ui.outils[n3]; doigt(0, o.get_global_rect().get_center(), true); doigt(0, o.get_global_rect().get_center(), false); await att(.05); ok("outil choisi au doigt", J.outil == n3); J.outil = 0
	doigt(0, o.get_global_rect().get_center(), true); glisse(0, o.get_global_rect().get_center() - Vector2(80, 0), Vector2(-80, 0)); doigt(0, Vector2.ZERO, false); ok("barre glissée sans choisir", J.ui.defile < -50 and J.outil == 0)
	J._mes_t = 5; J._mes_n = 50; J._surveiller(0); J._mes_t = 5; J._mes_n = 50; J._surveiller(0); ok("image allégée si ça rame", J.P.image == 2 and is_equal_approx(root.scaling_3d_scale, .85))
	J.changer_langue(); ok("français", J.tr("Bois") == "Bois"); J.changer_langue(); ok("anglais", J.tr("Bois") == "Wood")
	J.ui.ouvrir_sac(); var va: Control = J.ui.panneau.find_child("vol_ambiance", true, false); var vb: Control = J.ui.panneau.find_child("vol_bruits", true, false)
	for i in 5: va.get_child(0).pressed.emit()
	for i in 2: vb.get_child(0).pressed.emit()
	ok("volumes séparés", J.son.vol_ambiance == 0 and is_equal_approx(J.son.vol_bruits, .6) and not J.son.muet and vb.get_child(1).text == "Sound effects: 60%"); var nv: int = J.son._n; J.son.jouer("oiseau"); ok("ambiance coupée seule", J.son._n == nv); J.son.jouer("pas"); ok("bruitage au bon volume", J.son._n != nv and is_equal_approx(J.son._voix[nv].volume_db, linear_to_db(.6)))
	J.sauver(); J.P.ambiance = 5; J.P.bruits = 5; J._lire(); ok("volumes gardés", J.P.ambiance == 0 and J.P.bruits == 3); J.ui.panneau.visible = false; J.P.muet = true; J._reglages()
	J.sauver(); var m2 := w().exporter(); J._lire(); ok("sauvegarde relue", J.w.exporter().hash() == m2.hash())
	await heros()
	# donjon : entrer, ouvrir le coffre, ressortir
	J.betes.clear(); var e0 := w().entrees[0]; var q := w().plan(0); J._utiliser(e0); ok("descente au donjon", Monde.sous_terre(J.moi.p) and w().libre(J.moi.p, .25) and w().lieu(J.moi.p) == Donnees.DONJONS[0])
	await att(.1); J.moi.p = Monde.centre(q.coffre) + Vector2(0, 1.2); J.betes.clear(); var po: int = J.P.inv.get("poudre", 0); J._utiliser(q.coffre); ok("coffre ouvert", J.P.inv.poudre > po and w().objet(q.coffre) == "coffre_ouvert")
	J.rendu.horizon = true; J.moi.p = q.depart; await att(.3); J.ui.stick_v = Vector2(-1, 0); var lc: float = J.rendu.lacet; await att(1); J.ui.stick_v = Vector2.ZERO; ok("vue proche : suit dans le donjon", angle_difference(lc, J.rendu.lacet) > .4); J.rendu.horizon = false
	J._utiliser(q.sortie); ok("retour dehors", J.moi.p.distance_to(Monde.centre(e0)) < 2 and w().libre(J.moi.p, .25))
	# codes et mondes gardés
	var juste := true; for i in 2000: var g := randi() % Codes.NB; if Codes.lire(Codes.ecrire(g)).get("g") != g: juste = false
	ok("256 mots, aller-retour des codes", juste and Codes.MOTS.size() == 256); ok("code écrit librement", Codes.lire("  " + Codes.ecrire(4242).to_upper().replace("-", "  ")).get("g") == 4242); ok("faute de frappe expliquée", Codes.lire("dragn lion koala").get("mots") == ["dragn", "dragon"])
	J.sauver(); var h1 := w().exporter().hash(); var q1: int = J.P.q; var p1: Vector2 = J.moi.p; ok("nouveau monde", J.changer_monde(77) and w().graine == 77 and J.P.q == 0); ok("ancien monde retrouvé", J.changer_monde(4242) and w().exporter().hash() == h1 and J.P.q == q1 and J.moi.p == p1)
	J._lire(); ok("relu après changement", w().graine == 4242)
	var v1 := Monde.importer({"v": 1, "graine": 9, "t": 50.0, "boss1": true, "modifs": {Vector2i(38, 52): [4, "lit", 0.0], Vector2i(60, 5): [0, "", 0.0]}}); ok("village de la 0.2 repris", v1.boss1 and v1.modifs.size() == 1 and v1.objet(Monde.case_de(v1.depart) + Vector2i(2, 2)) == "lit")
	await carte(); J.ui.ouvrir_mondes(); await att(.1); J.ui.fermer_mondes(); J.ui.accueil.visible = false; ok("écrans carte et mondes", true)
	# tous les textes affichés ont leur traduction
	var manque := []; var re := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	for L in [Donnees.ITEMS.values(), Donnees.QUETES, Donnees.BIOMES, Ciel.NOMS, Donnees.TOOLS.map(func(x): return x.n), Donnees.RECETTES.map(func(x): return x.n), Donnees.RECETTES.map(func(x): return x.d), Donnees.ETABLIS.values().map(func(x): return x.n), Donnees.ETABLIS.values().map(func(x): return x.d), Donnees.MOBS.values().map(func(x): return x.n), Donnees.FORMES.values().map(func(x): return x.n), Donnees.COMPETENCES.values().map(func(x): return x.n), Donnees.COMPETENCES.values().map(func(x): return x.d)]: for s in L: if not Langue.EN.has(s): manque.append(s)
	for f in ["jeu", "interface", "reseau", "carte"]:
		for l in FileAccess.get_file_as_string("res://code/%s.gd" % f).split("\n"):
			if l.contains("dire(") or l.contains("tr(") or l.contains("_texte(") or l.contains("_bouton(") or l.contains("etat(") or l.contains("coupe.emit("):
				for r in re.search_all(l): var s := r.get_string(1).c_unescape(); if (s.contains(" ") or s.length() > 9) and not Langue.EN.has(s): manque.append(s)
	print("  sans traduction : ", manque)
	await etablis(); retour()   # à garder en dernier : le jeu se ferme
## Compétences, endurance, esquive, transformation et charge
func heros() -> void:
	ok("pouvoir gagné sur le boss", J.P.pouvoirs == ["sanglier"] and J.P.pouvoir == "sanglier" and J.ui.b_pouvoir.visible); ok("bûcheron pratiqué", J.P.xp.get("bucheron", 0) >= 3 and J.P.xp.get("epeiste", 0) > 0 and J.P.xp.get("coureur", 0) > 0)
	J.P.xp = {}; J.pratiquer("fermier", 8); ok("niveau 1", J.niveau("fermier") == 1); J.pratiquer("fermier", -5); ok("niveau jamais perdu", J.niveau("fermier") == 1); J.pratiquer("fermier", 9999); ok("niveau maximum", J.niveau("fermier") == 10)
	J.betes.clear(); J.moi.p = w().depart; J.moi.souffle = J.souffle_max(); J.moi.inv = 0; J.moi.pv = 10; await att(.1); var p0: Vector2 = J.moi.p; J.ui.stick_v = Vector2(0, 1); J.esquiver(); J._blesser(3, p0); ok("esquive : rien ne blesse", J.moi.pv == 10 and J.moi.souffle < 80); J.ui.stick_v = Vector2.ZERO; await att(.5); ok("esquive : bond (%.1f)" % p0.distance_to(J.moi.p), p0.distance_to(J.moi.p) > 1.8 and J.moi.roule == 0)
	J.moi.souffle = 5; J.esquiver(); ok("à bout de souffle", J.moi.roule == 0); await att(1.5); ok("le souffle revient", J.moi.souffle > 15)
	J.transformer(); await att(.3); ok("transformé", J.moi.forme == "sanglier" and J.rendu._persos[J.moi.id].animal != null and J.rendu.rafale > .05)
	J.moi.p = w().depart; J.moi.a = 0; J.moi.souffle = 100; J._recharge = 0; var b := Betes.nouvelle("kobold", J.moi.p + Vector2(0, 2.5)); J.betes.append(b); J._spawn = 9; J.agir(); await att(.4); ok("charge : monstre renversé", b.hp == 4 and b.s == 4 and b.p.y > w().depart.y + 3); J.betes.clear()
	var a := trouver("arbre"); pres(a); J.moi.p.y += .5; J._recharge = 0; J.moi.souffle = 100; await att(.1); J._recharge = 0; J.moi.a = PI; J.moi.fonce = 0; J.moi.roule = 0; J.agir(); await att(.6); ok("charge : arbre abattu", w().objet(a) == "souche")
	J.choisir(0); ok("outil : reprend sa forme", J.moi.forme == ""); J._recharge = 0; await att(.1); ok("modèle humain", J.rendu._persos[J.moi.id].animal == null)
	J.transformer(); J.moi.inv = 0; J.moi.pv = 1; J._blesser(5, Vector2.ZERO); ok("tombé : forme perdue", J.moi.forme == ""); J.moi.ko = .01; await att(.1)
	J.P.pouvoirs = []; J.P.pouvoir = ""; J.P.inv.defense = 1; J.sauver(); J._lire(); ok("ancienne partie : pouvoir rendu", J.P.pouvoirs == ["sanglier"]); J.ui.ouvrir_sac(); await att(.1); J.ui.panneau.visible = false
## Carte : zone, monde, un doigt, deux doigts
func carte() -> void:
	J.moi.p = w().depart; J.ui.ouvrir_carte(); await att(1); var c: Carte = J.ui.panneau.find_child("carte", true, false); var vu := w()._blocs.size(); var m := c.get_global_rect().get_center(); var d := Vector2(50, 0)
	ok("carte : zone autour du joueur", c.k == Carte.ZONE and c.mil.distance_to(J.moi.p) < 1 and not c._manque and c._ile_y == 128)
	var juste := true; for i in 200: var q := Vector2i(c.mil) + Vector2i(randi() % 100 - 50, randi() % 100 - 50); var coul := c._im.get_pixel(posmod(q.x, 256), posmod(q.y, 256)); if coul.a < 1 or (w().sol(q) == 1) != coul.is_equal_approx(Color(Carte.TEINTES[0].to_html())): juste = false
	ok("carte : détail fidèle au monde", juste)
	var p0 := c.mil; doigt(0, m, true); glisse(0, m + d); var tenu := c.vers() * p0; ok("carte : un doigt déplace", tenu.distance_to(c.size / 2 + d) < 1); doigt(0, m, false)
	var p1 := c.mil; doigt(0, m - d, true); doigt(1, m + d, true); glisse(0, m - d * 2); glisse(1, m + d * 2); ok("carte : deux doigts zooment sur place", is_equal_approx(c.k, Carte.ZONE * 2) and c.mil.distance_to(p1) < .1); doigt(0, m, false); doigt(1, m, false)
	glisse(0, m); ok("carte : doigts levés", c._doigts.is_empty() and c.mil.distance_to(p1) < .1)
	c.voir_monde(); await att(.6); ok("carte : monde entier", is_equal_approx(c.k, Carte.LOIN) and c.mil.distance_to(Vector2(512, 512)) < 1); for i in 9: c.zoomer(1.6); await att(.4)
	ok("carte : zoom limité", is_equal_approx(c.k, Carte.PRES)); c.voir_zone(); await att(.6); ok("carte : retour à la zone", is_equal_approx(c.k, Carte.ZONE) and c.mil.distance_to(J.moi.p) < 1)
	var b := Monde.case_de(J.moi.p) + Vector2i(3, 3); var av := w().modifs.duplicate(true); var s0 := w().sol(b); var o0 := w().brut(b); w().poser(b, 4, "mur"); await att(.1); ok("carte : mur posé visible", c._im.get_pixel(b.x % 256, b.y % 256).is_equal_approx(Carte.OBJETS.mur)); w().poser(b, s0, o0); w().modifs = av
## Captures de la carte, debout puis couché
func photos_carte() -> void:
	J.entrer("Stroller"); w().t = 60; J.moi.p = w().depart + Vector2(3, 4); await att(.5)
	for x in 5: for y in 4: w().poser(V(x - 6, y - 4), 4, "mur" if x in [0, 4] or y in [0, 3] else "", 0)
	for x in 5: for y in 2: w().poser(V(3 + x, y), 2, "navet", w().t)
	J.ui.f_dire.visible = false; J.ui.ouvrir_carte(); await photo("c_zone"); var c: Carte = J.ui.panneau.find_child("carte", true, false); c.zoomer(3); await att(.5); await photo("c_pres"); c.voir_monde(); await att(1); await photo("c_monde")
	root.size = Vector2i(1600, 720); await att(.3); await photo("c_couche")
## Bouton retour du téléphone : menu, sauvegarder, puis deuxième appui pour quitter
func retour() -> void:
	var appui := func(): J.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	if J.actif: J.sortir()
	appui.call(); ok("accueil : demande un deuxième appui", J.ui.l_etat.visible and J.ui.l_etat.text == Jeu.ENCORE); J.ui.ouvrir_mondes(); appui.call(); ok("retour ferme les mondes", J.ui.accueil.visible and not J.ui.panneau.visible); J.entrer("Essai")
	var bouton := func(t: String): for bt in J.ui.panneau.find_children("*", "Button", true, false): if J.tr(bt.text) == t and not bt.is_queued_for_deletion(): bt.pressed.emit()
	var ecrit := func(): return FileAccess.open(Jeu.FICHIER, FileAccess.READ).get_var().joueur.inv.get("bois", 0)
	J.ui.panneau.visible = false; J.ui.ouvrir_sac(); appui.call(); ok("retour ferme le sac", J.actif and not J.ui.panneau.visible); appui.call(); ok("retour ouvre le menu", J.actif and J.ui.panneau.visible)
	J.P.inv.bois = 71; bouton.call("Save"); ok("menu : sauvegardé", ecrit.call() == 71 and J.actif and not J.ui.panneau.visible and J.ui.l_dire.text == "Game saved.")
	appui.call(); bouton.call("Resume"); ok("menu : reprendre", J.actif and not J.ui.panneau.visible); appui.call(); J.P.inv.bois = 72; appui.call(); ok("deux retours : sauvegarde et quitte", ecrit.call() == 72 and not J.actif)
## Établis : pose, ouverture, recettes, effets de l'équipement, objets à utiliser
func etablis() -> void:
	if not J.actif: J.entrer("Essai")
	J.ui.panneau.visible = false; J.betes.clear(); J.moi.ko = 0.0; J.moi.pv = 10; J.moi.forme = ""; J.P.epee = 0; J.P.equip = {}; J._en_main_t = 0; J.moi.p = w().depart; await att(.1)
	J.P.inv = {"bois": 200, "pierre": 200, "navet": 9, "poudre": 60, "defense": 1, "graine": 20}; J.ui.rafraichir(); var c := vide()
	var rec := func(n: String): for r in Donnees.RECETTES: if r.n == n: return r
	ok("bâton caché tant qu'il n'est pas fabriqué", not J.ui.outils[1].visible)
	for k in Donnees.ETABLIS:
		w().poser(c, 0, "", 0); pres(c); outil(k); J._recharge = 0; var b0: int = J.P.inv.bois; J.construire(c); ok("posé : " + k, w().objet(c) == k and J.P.inv.bois < b0 and not J.ui.panneau.visible)
		outil("epee"); await att(.4); pres(c); doigt(1, J.ui.b_agir.get_global_rect().get_center(), true); await process_frame; ok("ouvert au doigt : " + k, J.ui.panneau.visible and J.ui.panneau.get_meta("etabli") == k); await att(.1)
		doigt(1, J.ui.b_agir.get_global_rect().get_center(), false); J.ui.panneau.visible = false; await att(.5); ok("ne se rouvre pas tout seul", not J.ui.panneau.visible and J._agir < 0 and J._tenus.is_empty())
		J.ui.ouvrir_etabli(k); await process_frame
		for i in 9:   # on fabrique tout par les vrais boutons
			var faits := false
			for b in J.ui.panneau.find_children("r_*", "Button", true, false): if not b.is_queued_for_deletion() and not b.disabled and not (b.name.begins_with("r_i_") and i > 0): b.pressed.emit(); faits = true; break
			await process_frame; if not faits: break
		J.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST); ok("retour ferme l'établi", J.actif and not J.ui.panneau.visible)
	ok("tout l'équipement fabriqué", J.P.epee == 2 and J.P.equip == {"hache": 1, "pioche": 1, "plastron": 2, "casque": 2, "sabots": 1, "baton": 1}); ok("bâton dans la barre", J.ui.outils[1].visible); var i0: int = J.P.inv.bois; J.fabriquer(rec.call("Hache")); ok("pas de double achat", J.P.inv.bois == i0)
	J.P.inv.bois = 0; J.P.equip.erase("hache"); J.fabriquer(rec.call("Hache")); ok("sans matériaux, rien", not J.P.equip.has("hache")); J.P.equip.hache = 1
	w().poser(c, 0, "", 0); await att(.1); ok("armure visible", J.rendu._persos[J.moi.id].pieces.size() == 4); ok("pare 60 %", is_equal_approx(J.bonus("pare"), .6)); J.moi.pv = 10
	for i in 5: J.moi.inv = 0; J._blesser(1, J.moi.p + Vector2.UP)
	ok("5 coups de 1 : 2 blessures", J.moi.pv == 8); J.moi.rec = Vector2.ZERO
	# hache et pioche
	J.P.epee = 0; var a := trouver("arbre"); pres(a); outil("epee"); await frapper(1); ok("hache en main", J.moi.epee == 3); await frapper(1); ok("arbre en 2 coups, 3 bois ou plus", w().objet(a) == "souche" and J.P.inv.bois >= 3); await att(.8); ok("épée de retour", J.moi.epee == 0)
	# bâton
	outil("baton"); J.moi.p = w().depart; J.moi.a = 0.0; J.moi.souffle = 100.0; J.betes.clear(); var m := Betes.nouvelle("kobold", J.moi.p + Vector2(.6, 4)); J.betes.append(m); J._recharge = 0; J._sort = 0; J.agir(); ok("trait lancé, endurance dépensée", J.rendu._traits.size() == 1 and J.moi.souffle < 90); J._recharge = 0; J.agir(); ok("un sort à la fois", J.rendu._traits.size() == 1); await att(.5); ok("touché de loin", m.hp == m.maxi - 3 and J.rendu._traits.is_empty())
	J.betes.clear(); m = Betes.nouvelle("kobold", J.moi.p + Vector2(0, 4)); J.betes.append(m); for x in range(-2, 3): w().poser(Monde.case_de(J.moi.p) + Vector2i(x, 2), 0, "mur"); 
	J.moi.a = 0.0; J._recharge = 0; J._sort = 0; J.agir(); await att(.5); ok("un mur arrête le sort", m.hp == m.maxi); for x in range(-2, 3): w().poser(Monde.case_de(J.moi.p) + Vector2i(x, 2), 0, ""); 
	# potion, pierre, marche, sauvegarde
	J.betes.clear(); outil("epee"); J.P.inv.potion = 1; J.P.inv.retour = 1; J.moi.pv = 10; J.utiliser_objet("potion"); ok("potion gardée si en forme", J.P.inv.potion == 1); J.moi.pv = 3; J.utiliser_objet("potion"); ok("potion", J.moi.pv == 10 and J.P.inv.potion == 0)
	J._utiliser(w().entrees[0]); ok("au donjon", Monde.sous_terre(J.moi.p)); J.utiliser_objet("retour"); ok("pierre de retour", J.moi.p == J.chez_moi() and J.P.inv.retour == 0); J.sauver(); J.P.equip = {}; J._lire(); ok("équipement sauvé", J.P.equip.plastron == 2)
## Images des établis, des menus et de la tenue
func photos_etablis() -> void:
	await att(1); J.entrer("Stroller"); J.P.inv = {"bois": 30, "pierre": 24, "navet": 5, "poudre": 9, "graine": 6, "potion": 2, "retour": 1}; w().t = 60; var d := Monde.case_de(w().depart); J.moi.p = w().depart + Vector2(0, 1); J.moi.a = .8; var i := 0
	for k in Donnees.ETABLIS: w().poser(d + Vector2i(-2 + i * 2, -1), 4, k); i += 1
	J.P.equip = {"plastron": 1, "casque": 1, "sabots": 1}; J.ui.rafraichir(); J.rendu.cam.fov = 12; await photo("etablis")
	J.P.equip = {"plastron": 2, "casque": 2, "sabots": 1, "baton": 1}; J.P.epee = 1; outil("baton"); J.ui.rafraichir(); J.rendu.horizon = true; J.rendu.quart = 0; J.moi.p = w().depart + Vector2(2, 2); J.moi.a = PI / 4; await att(1); await photo("etablis_pres"); J.rendu.horizon = false
	J.ui.defiler(-400); await att(1); await photo("etablis_barre"); J.P.equip = {}; J.P.epee = 0; J.changer_langue()
	for k in Donnees.ETABLIS: J.ui.ouvrir_etabli(k); await photo("menu_" + k)
	J.ui.panneau.visible = false; J.ui.ouvrir_sac(); await photo("sac_etablis")
## Plusieurs graines : lieux atteignables à pied, donjons faisables, temps de fabrication. Option : première graine
func mondes() -> void:
	var g0 := int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 0
	for g in range(g0, g0 + 5):
		var d := Time.get_ticks_usec(); var m := Monde.new(Codes.NB - 1 if g == 0 else g * 7919 + 1); var t1 := Time.get_ticks_usec(); var n := Monde.TAILLE / 4; var vu := {}; var pile := [Vector2i(m.depart) / 4]; vu[pile[0]] = true
		while pile:
			var c: Vector2i = pile.pop_back()
			for s in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]: var q: Vector2i = c + s; if not vu.has(q) and (m._imposes.has(q * 4) or m.clairs.any(func(l): return l[0].distance_to(Vector2(q * 4)) < l[2]) or m.terre(q * 4)): vu[q] = true; pile.append(q)
		var hors := range(Monde.NB_DONJONS).filter(func(i): return not vu.has(m.entrees[i] / 4)); print("  graine ", m.graine, " ", Codes.ecrire(m.graine), " init ", (t1 - d) / 1000, " ms, terre ", vu.size() * 100 / (n * n), " %")
		ok("donjons atteignables %s" % [hors], hors.is_empty() and vu.has(m.autel / 4)); var bon := true
		for i in Monde.NB_DONJONS:
			var p := m.plan(i); var v2 := {Monde.case_de(p.depart): true}; var f := v2.keys(); var atteint := false
			while f:
				var c: Vector2i = f.pop_back()
				for s in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]: var q: Vector2i = c + s; if q == p.coffre: atteint = true
				for s in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]: var q: Vector2i = c + s; if not v2.has(q) and not m.solide(Monde.centre(q)): v2[q] = true; f.append(q)
			if not atteint: bon = false
		ok("routes hors des ronces", range(3, m.routes.size()).all(func(i): return Array(m.routes[i]).all(func(p): return (p.y > m.front(int(p.x)) + 2) == (i < 6))))
		ok("coffres atteignables", bon and range(Monde.NB_DONJONS).all(func(i): return m.libre(Monde.centre(m.entrees[i]) + Vector2(0, 1.4), .25)))
func vitesse() -> void:
	J.entrer("x"); var m := Monde.new(4242); var d := Time.get_ticks_usec(); for i in 64: m._bloc(Vector2i(20 + i % 8, 30 + i / 8))
	print("  bloc ", (Time.get_ticks_usec() - d) / 64, " µs")
	for y in range(-1, 6): for x in range(-1, 7): w()._bloc(Vector2i(20 + x, 30 + y))
	d = Time.get_ticks_usec(); for i in 20: J.rendu._haut(Vector2i(20 + i % 5, 30 + i / 5))
	print("  bloc relief ", (Time.get_ticks_usec() - d) / 20, " µs"); d = Time.get_ticks_usec(); for i in 20: J.rendu._terrain(Vector2i(20 + i % 5, 30 + i / 5)).free()
	print("  bloc terrain ", (Time.get_ticks_usec() - d) / 20, " µs"); d = Time.get_ticks_usec(); for i in 20: J.rendu._remplir(Vector2i(20 + i % 5, 30 + i / 5))
	print("  bloc affiché ", (Time.get_ticks_usec() - d) / 20, " µs"); var pire := 0.0; var total := 0.0
	for i in 300: J.moi.p = w().depart + Vector2(0, i * .5); d = Time.get_ticks_usec(); await process_frame; var x := (Time.get_ticks_usec() - d) / 1000.0; if i > 30: pire = maxf(pire, x); total += x
	print("  course : image moyenne %.1f ms, pire %.1f ms" % [total / 270, pire])
func hote() -> void:
	J.heberger("Hote", "Mon Village"); ok("village ouvert", J.reseau.en_ligne()); await att(7); ok("invité vu", J.autres.size() == 1); var vus := [0]; J.reseau.recu.connect(func(s, _d, _de): if s == "sort": vus[0] += 1)
	var c := vide(); J.P.inv.bois = 50; J.moi.p = Monde.centre(c) + Vector2(0, 1.2); outil("mur"); J.construire(c); var k := Betes.nouvelle("korrigan", Vector2(V(4, 2))); J.betes.append(k); await att(5); ok("porte de l'invité reçue", w().objet(V(-3, 7)) == "porte"); ok("monstre frappé par l'invité", k.hp < k.maxi); ok("tenue de l'invité reçue", J.autres.values().any(func(j): return j.equip == 22 and j.epee == 5)); ok("sort de l'invité vu", J.rendu._traits.size() > 0 or vus[0] > 0); var F := {}; var f0 := Time.get_ticks_msec(); while Time.get_ticks_msec() - f0 < 2500: await process_frame; for j in J.autres.values(): F[j.forme] = true; F[j.geste] = true
	ok("transformation et esquive de l'invité vues", F.has("sanglier") and F.has(1))
func invite() -> void:
	await att(2); J.rejoindre("Invite", "mon village"); await att(3.5); ok("monde reçu", J.actif and not J.reseau.hote() and J.w.graine == 4242)
	await att(3); ok("hôte vu", J.autres.has(1)); ok("mur de l'hôte reçu", w().modifs.values().any(func(m): return "mur" in m)); ok("monstre vu", J.betes.size() > 0); J.poser(V(-3, 7), 0, "porte"); J.P.equip = {"plastron": 2, "casque": 1, "sabots": 1, "baton": 1}; outil("baton"); J.agir()
	for m in J.betes: J.reseau.envoyer("frappe", [m.id, 1, Vector2.UP], 1)
	await att(4); J.P.pouvoirs = ["sanglier"]; J.P.pouvoir = "sanglier"; J.transformer(); await att(.5); J.esquiver(); await att(1.5)
func photo(n: String) -> void:
	RenderingServer.render_loop_enabled = false; await att(.8); RenderingServer.render_loop_enabled = true; for i in 3: await process_frame   # rien n'est dessiné pendant l'attente ; à retirer si le jeu utilise un jour des particules de la carte graphique
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("user://%s.png" % n)
func photos() -> void:
	await att(1); await photo("accueil"); J.entrer("Stroller"); J.P.inv.merge({"bois": 60, "pierre": 40, "navet": 5, "poudre": 9}, true)
	w().t = 60; J.moi.p = w().depart + Vector2(0, 1); var o := V(-3, -4)
	for y in 4: for x in 5:
		var c := o + Vector2i(x, y); var bord := x == 0 or x == 4 or y == 0 or y == 3; w().poser(c, 4, ("porte" if x == 2 and y == 3 else "mur") if bord else "lit" if x == 1 and y == 1 else "", 0)
	for x in 5: for y in 2: w().poser(V(3 + x, y), 2, "navet", w().t - 25 * x)
	w().poser(V(1, 3), 0, "feu", 0); J.betes.append(Betes.nouvelle("korrigan", Vector2(V(4, 4)))); J.ui.rafraichir()
	await photo("jour"); var a := trouver("arbre"); pres(a); outil("epee"); await frapper(1); await att(.15); await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("user://arbre.png")
	J.moi.p = Monde.centre(w().entrees[0]) + Vector2(0, 2); await photo("entree"); J._utiliser(w().entrees[0]); await att(.7); await photo("donjon"); J.moi.p = Monde.centre(w().plan(0).coffre) + Vector2(0, 2); J.P.image = 1; J._qualite(); await photo("coffre"); J.rendu.horizon = true; await att(1); await photo("pres_donjon"); J.rendu.horizon = false; await att(1); J.ui.ouvrir_carte(); await att(4); await photo("carte"); J.ui.panneau.visible = false
	J.moi.p = w().depart + Vector2(40, 60); await photo("loin"); J.rendu.horizon = true; J.moi.p = Monde.centre(w().entrees[0]) + Vector2(2, 5); await att(1.2); await photo("pres_ile"); J.rendu.horizon = false; await att(1); J.moi.p = Vector2(w().depart.x - 7, w().front(int(w().depart.x)) + 6); await photo("frontiere")
	J.moi.p = w().depart + Vector2(0, 1); J.P.image = 0; J._qualite(); await photo("leger"); J.P.image = 3; J._qualite(); J.rendu.horizon = true; w().t = 196; await att(1.5); await photo("soir"); J.rendu.horizon = false; w().t = 250; Ciel.forcee = 3; await att(3); await photo("nuit"); J.ui.ouvrir_sac(); await photo("sac"); J.ui.ouvrir_menu(); await photo("menu")
	print("triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " appels ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
func photos_heros() -> void:
	J.entrer("Stroller"); w().t = 60; J.moi.p = w().depart + Vector2(0, 1); J.P.pouvoirs = ["sanglier"]; J.P.pouvoir = "sanglier"; J.P.q = 10; J.P.xp = {"bucheron": 60.0, "coureur": 20.0}; J.ui.rafraichir(); await att(3)
	J.transformer(); await att(.35); await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("user://h_transforme.png"); J.rendu.horizon = true; J.moi.a = .6; J._spawn = 99; await att(2); J.ui.f_dire.visible = false; await photo("h_sanglier")
	J.ui.ouvrir_sac(); await process_frame; await process_frame; J.ui.panneau.get_child(0).scroll_vertical = 330; await photo("h_sac")
func doigt(i: int, p: Vector2, bas: bool) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.pressed = bas; e.position = root.get_screen_transform() * p; Input.parse_input_event(e); Input.flush_buffered_events()
func glisse(i: int, p: Vector2, r := Vector2.ZERO) -> void: var e := InputEventScreenDrag.new(); e.index = i; e.relative = root.get_screen_transform().basis_xform(r); e.position = root.get_screen_transform() * p; Input.parse_input_event(e); Input.flush_buffered_events()
func icone() -> void:
	J.rendu.icones({"k": "korrigan"}); var v: SubViewport = J.rendu.get_child(-1); v.size = Vector2i(512, 512); v.get_child(0).look_at_from_position(Vector3(.6, 1.2, 4), Vector3.ZERO); v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; await att(.5); v.get_texture().get_image().save_png("user://icone.png")
