extends SceneTree
## Essais : godot --path jeu --script res://test/essai.gd -- solo | retour | hote | invite | photos
## Joue vraiment au jeu et affiche OK / RATÉ.
var J: Jeu; var mode := "solo"; var rates := 0
func _initialize() -> void:
	mode = OS.get_cmdline_user_args()[0]; seed(7)
	J = load("res://jeu.tscn").instantiate(); root.add_child(J); await process_frame
	J.P = {"id": 1, "nom": mode, "c": 1, "inv": {"graine": 5}, "epee": 0, "q": 0, "n": {}, "lit": null, "eco": false, "muet": true, "ambiance": 5, "bruits": 5, "fr": false, "image": 3, "ecran": 0, "zoom": 2, "equip": {}, "usure": {}, "xp": {}, "pouvoirs": [], "pouvoir": "", "recents": ["mur", "sol", "porte", "toit"], "barre": Donnees.BARRE_OUTILLEE.duplicate(), "bois": Donnees.A_MAIN.duplicate(), "piece": "", "barre_vue": true, "teintes": {}, "plat": "", "plat_t": 0.0, "vetements": {}, "habit": "tunique", "bonnet": "pointu", "armure_vue": false, "serveurs": [], "jeton": "", "gouts": []}; J._reglages(); J.ui.rafraichir()
	J.sans_fond = mode != "coffres" and OS.get_environment("LIMITES") == ""; Animaux._id = 0; J.w = Monde.new(4242); J.rendu.charger(J.w); J._carnets = {}; J.ui.aller("persos")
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
	for t in ["lit", "feu"]: outil(t); J.moi.p = Monde.centre(c) + Vector2(0, 1.2); J.construire(c); ok("posé : " + t, w().objet(c) == t); outil("marteau"); J.construire(c); ok("démonté : " + t, w().objet(c) == "")
	outil("sol"); J.construire(c); ok("plancher", w().sol(c) == 4)
	await batir(); J.moi.p = w().depart
	outil("epee"); J.moi.p = w().depart; var b := Betes.nouvelle("korrigan", J.devant(.8)); J.betes.append(b); await frapper(4); ok("korrigan vaincu", not b in J.betes)
	J.moi.p = Monde.centre(w().autel) + Vector2(0, 1); J._utiliser(w().autel); ok("le boss arrive", J.betes.any(func(m): return m.k == "twrch")); var haut: bool = not w().solide(Vector2i(0, 0)); for m in J.betes.duplicate(): if m.k == "twrch": J.moi.p = m.p + Vector2(0, 2); J.frapper(m.id, 5, Vector2.UP); for i in 12: J.frapper(m.id, 5, Vector2.UP)
	ok("boss vaincu, ronces ouvertes", w().boss1); J.moi.pv = 1; J.moi.inv = 0; J._blesser(5, J.moi.p + Vector2.UP); ok("tombé au combat", J.moi.ko > 0); J.moi.ko = .01; await att(.1); ok("réveil", J.moi.pv == J.pv_max())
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
	doigt(0, Vector2(90, 480), false); doigt(1, J.ui.b_agir.get_global_rect().get_center(), false); await process_frame; ok("doigts levés", J._stick < 0 and J._agir < 0); J.outil = 0
	J._mes_t = 5; J._mes_n = 50; J._surveiller(0); J._mes_t = 5; J._mes_n = 50; J._surveiller(0); ok("image allégée si ça rame", J.P.image == 2 and is_equal_approx(root.scaling_3d_scale, .85))
	J.changer_langue(); ok("français", J.tr("Bois") == "Bois"); J.changer_langue(); ok("anglais", J.tr("Bois") == "Wood")
	J.ui.ouvrir_sac(false, "partie"); var va: Control = J.ui.panneau.find_child("vol_ambiance", true, false); var vb: Control = J.ui.panneau.find_child("vol_bruits", true, false)
	for i in 5: va.get_child(0).pressed.emit()
	for i in 2: vb.get_child(0).pressed.emit()
	ok("volumes séparés", J.son.vol_ambiance == 0 and is_equal_approx(J.son.vol_bruits, .6) and not J.son.muet and vb.get_child(1).text == "Sound effects: 60%"); var nv: int = J.son._n; J.son.jouer("oiseau"); ok("ambiance coupée seule", J.son._n == nv); J.son.jouer("pas"); ok("bruitage au bon volume", J.son._n != nv and is_equal_approx(J.son._voix[nv].volume_db, linear_to_db(.6)))
	J.sauver(); J.P.ambiance = 5; J.P.bruits = 5; J._lire(); ok("volumes gardés", J.P.ambiance == 0 and J.P.bruits == 3); J.ui.panneau.visible = false; J.P.muet = true; J._reglages()
	J.sauver(); var m2 := w().exporter(); J._lire(); ok("sauvegarde relue", J.w.exporter().hash() == m2.hash())
	await arcs(); await ciels()
	await rythme(); await clotures()
	await outils()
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
	await carte(); J.ui.panneau.visible = false; await persos()
	# tous les textes affichés ont leur traduction
	var manque := []; var re := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	for L in [Donnees.ITEMS.values(), Donnees.QUETES, Donnees.BIOMES, Ciel.NOMS, Donnees.TOOLS.map(func(x): return x.n), Donnees.TOOLS.map(func(x): return x.get("d", "Bois")), Donnees.RAYONS.values(), Donnees.FORMES_TOIT, Donnees.TEINTES.values().reduce(func(a, b): return a + b, []).map(func(x): return x.n), Donnees.RECETTES.map(func(x): return x.n), Donnees.RECETTES.map(func(x): return x.get("d", "Bois")), Donnees.ETABLIS.values().map(func(x): return x.n), Donnees.EVENEMENTS.values().map(func(x): return x.n), Donnees.EVENEMENTS.values().map(func(x): return x.d), Donnees.ANNONCES.map(func(x): return x.d), textes_passants(), textes_villages(), Donnees.HABITS.values().map(func(x): return x.n), Donnees.BONNETS.values().map(func(x): return x.n), Donnees.ETABLIS.values().map(func(x): return x.d), Donnees.MOBS.values().map(func(x): return x.n), Donnees.ANIMAUX.values().map(func(x): return x.n), Donnees.FORMES.values().map(func(x): return x.n), Donnees.FORMES.values().map(func(x): return x.aide), Donnees.MOBS.values().map(func(x): return x.get("fin", "Bois")), Donnees.COMPETENCES.values().map(func(x): return x.n), Donnees.COMPETENCES.values().map(func(x): return x.d)]: for s in L: if not Langue.EN.has(s): manque.append(s)
	for f in ["jeu", "interface", "reseau", "carte"]:
		for l in FileAccess.get_file_as_string("res://code/%s.gd" % f).split("\n"):
			if l.contains("dire(") or l.contains("tr(") or l.contains("_texte(") or l.contains("_bouton(") or l.contains("etat(") or l.contains("coupe.emit("):
				for r in re.search_all(l): var s := r.get_string(1).c_unescape(); if (s.contains(" ") or s.length() > 9) and not Langue.EN.has(s): manque.append(s)
	print("  sans traduction : ", manque)
	if "court" in OS.get_cmdline_user_args(): return   # le reste se lance à part, en même temps (voir outils/essais.sh)
	await animaux(); await cuisine(); await repas(); await difficultes(); await champignons(); await fleurs(); await tresors(); await etablis(); await habits(); await foret(); await marais(); await monts(); await evenements(); await passants(); await villages(); await villes(); await menus(); await tourner(); retour()   # à garder en dernier : le jeu se ferme
func textes_villages() -> Array:
	var L := []; for D in Donnees.ETALS.values() + Donnees.PAROLES.values(): L += [D.n, D.get("d", "Bois")]; for x in D.get("dit", []): if x is String: L.append(x)
	for D in Donnees.ETALS.values(): for x in D.get("dit", []): L.append(x[1])
	for D in Donnees.PAROLES.values(): for x in D.dit: if x is Array: for y in x: L.append(y[1])
	return L
## Cases où l'on peut aller à pied depuis c, dans un rayon de r cases
func a_pied(m: Monde, c: Vector2i, r: int) -> Dictionary:
	var vu := {c: true}; var f := [c]
	while f: var q: Vector2i = f.pop_back(); for v in Monde.COTES: var x: Vector2i = q + v; if not vu.has(x) and maxi(absi(x.x - c.x), absi(x.y - c.y)) <= r and not (m.cloison(q, v) and m.brut(Monde.arete(q, v)) != "porte") and not m.solide(Monde.centre(x)): vu[x] = true; f.append(x)
	return vu
func villages() -> void:
	if not J.actif: J.entrer("Essai")
	var t0 := w(); var inv: Dictionary = J.P.inv.duplicate(); var n0: Dictionary = J.P.n.duplicate(true); J.ui.panneau.visible = false; J.betes.clear(); J.moi.ko = 0.0; J.moi.forme = ""; J.moi.inv = 999.0
	var g0 := int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 0
	for g in range(g0, g0 + 3):
		var m := Monde.new(g * 7919 + 1); var bio := m.villages.map(func(v): return v.biome); var faux := []
		for v in m.villages.filter(func(x): return not x.ville()):
			var c: Vector2i = v.c; var P := a_pied(m, c + Vector2i(0, 2), 30); var bout: Vector2 = m.ruelles[m.villages.find(v)][-1]
			if not P.has(c + v.porte * 14): faux.append([v.nom, "entrée fermée"])
			if not range(-1, 2).any(func(x): return range(-1, 2).any(func(y): return P.has(Vector2i(bout.round()) + Vector2i(x, y)))): faux.append([v.nom, "grand chemin"])
			if v.maisons < 6 or v.maisons > 10: faux.append([v.nom, v.maisons])
			var lits := 0; var malles := 0; var portes := 0
			for y in range(-12, 13): for x in range(-12, 13):
				var q := c + Vector2i(x, y); var o := m.brut(q); portes += int(m.brut(q + Monde.BORD_H) == "porte") + int(m.brut(q + Monde.BORD_V) == "porte")
				if o in ["lit", "malle"]: lits += int(o == "lit"); malles += int(o == "malle"); if not Monde.COTES.any(func(k): return P.has(q + k)): faux.append([v.nom, o, x, y])
				if m.plancher(m.sol(q)) != (m.brut(q + Monde.DESSUS) == "toit"): faux.append([v.nom, "toit", x, y])
				if m.sol(q) in [1, 7]: faux.append([v.nom, "eau", x, y])
			if lits != v.maisons or portes != v.maisons or malles == 0: faux.append([v.nom, "maisons", lits, portes, malles])
			for a in v.gens: if not m.libre(a[1], .25): faux.append([v.nom, a[0], "coincé"])
			var b := a_pied(m, c + v.porte * 15, 24); for q in b.keys(): if m.solide(Monde.centre(q), true): b.erase(q)
			var bete: Vector2 = Monde.centre(c + v.porte * 15); for i in 200: bete = m.bouger(bete, -Vector2(v.porte) * .1, .25, true)[0]
			if m.village(bete) >= 0 and maxf(absf(bete.x - c.x), absf(bete.y - c.y)) < 11: faux.append([v.nom, "un monstre entre"])
		ok("graine %d : villages %s, %s %s" % [m.graine, bio, m.villages.map(func(v): return [v.nom, v.maisons]), faux], bio.slice(0, 5) == [0, 0, 1, 2, 3] and faux.is_empty())
	# sauvegarde, ancien monde avec une ferme à l'endroit prévu
	J.w = Monde.new(4242); var V := J.w.villages[0]; var h := J.w.exporter(); var r := Monde.importer(bytes_to_var(var_to_bytes(h))); ok("villages relus au même endroit", r.villages.map(func(v): return v.c) == J.w.villages.map(func(v): return v.c) and r.brut(V.c) == "feu" and not h.modifs)
	var vieux := h.duplicate(true); vieux.erase("hameaux"); vieux.modifs = {V.c + Vector2i(3, 3): [0, "lit", 0.0], J.w.villages[1].c + Vector2i(1, 5): [0, "souche", 0.0]}; r = Monde.importer(vieux)
	ok("ancien monde : la ferme reste, le village va ailleurs", r.villages.size() == 9 and r.brut(V.c + Vector2i(3, 3)) == "lit" and r.villages.all(func(v): return Vector2(v.c - V.c).length() > 34) and r.brut(V.c) != "feu"); ok("souche effacée", r.modifs.size() == 1 and r.villages[1].c == J.w.villages[1].c)
	h.hameaux = [Vector2i(3, 3), "x"]; ok("liste abîmée refusée", Monde.importer(h).villages.size() == 9)
	# y vivre
	J.P.n = {}; J._ouvrir(); J._spawn = 999; V = J.w.villages[1]; var ce := Monde.centre(V.c); J.moi.p = ce + Vector2(0, 2); J.ui.f_dire.visible = false; J._veille = 0; await att(.3)
	ok("accueil au village", J.gens.size() == V.gens.size() and J.ui.l_dire.text.contains(V.nom) and w().lieu(J.moi.p) == V.nom); outil("mur"); J.P.inv = {"bois": 99, "pierre": 99}; J.batir_en(J.moi.p + Vector2(0, 1)); outil("marteau"); J.construire(V.c + Vector2i(-3, 4)); ok("on n'y construit ni ne démonte rien", J.P.inv.bois == 99 and w().modifs.is_empty())
	outil("epee"); var nain: Dictionary = J.gens.filter(func(g): return g.role == "bazar")[0]; J.moi.p = nain.p + Vector2(0, 1.2); J.moi.a = PI; await frapper(1); ok("le nain salue", J.ui.panneau.visible and bouton("suite") != null)
	for i in 3: bouton("suite").pressed.emit(); await process_frame
	var o: Dictionary = J.offres("bazar", 1)[0]; J.P.inv = o.cost.duplicate(); J.ui.ouvrir_troc("bazar", 1); J.troquer(o, "bazar", 1); ok("échange", J.P.inv.get(o.donne[0], 0) >= o.donne[1] and J.P.n.village == 1 and J.objectif_atteint(30)); J.troquer(o, "bazar", 1); ok("pas à crédit", J.P.n.village == 1); J.ui.panneau.visible = false
	for g in J.gens.duplicate(): for i in 5: J._bavarder(g); J.ui.panneau.visible = false
	var ma := V.c; for y in range(-12, 13): for x in range(-12, 13): if w().brut(V.c + Vector2i(x, y)) == "malle": ma = V.c + Vector2i(x, y)
	J.P.inv = {}; var q0 := Monde.quart(w().date(ma)); J._utiliser(ma); ok("coffre fouillé", J.P.inv.size() >= 2 and w().objet(ma) == "malle_ouverte" and Monde.quart(w().date(ma)) == q0); var I: Dictionary = J.P.inv.duplicate(); J._utiliser(ma); ok("une seule fois", J.P.inv == I); w().t += 1000; ok("rempli plus tard", w().objet(ma) == "malle"); w().t -= 1000
	J.P.inv = {}; J.moi.p = ce + Vector2(V.porte) * 6; var k := Betes.nouvelle("korrigan", ce + Vector2(V.porte) * 17); J.betes.append(k); await att(4); ok("les gardes chassent, sans butin", not k in J.betes and J.P.inv.is_empty()); k = Betes.nouvelle("follet", ce + Vector2(3, 3)); k.chasse = true; J.betes.append(k); await att(6); ok("ils attrapent ce qui vole ; butin si on a aidé", not k in J.betes and J.P.inv.has("poudre"))
	await att(5); ok("les gardes reprennent leur place", J.gens.filter(func(g): return g.role == "garde").all(func(g): return g.p.distance_to(g.poste) < .3))
	J.moi.p = ce; for i in 400: Betes.apparaitre(w(), J.betes, [J.moi.p] as Array[Vector2])
	ok("rien n'apparaît dedans", J.betes.all(func(m): return w().village(m.p) < 0))
	J.betes.clear(); J.w = t0; J._ouvrir(); J.P.inv = inv; J.P.n = n0; J._spawn = 0; J.moi.inv = 0.0; J.moi.pv = 100; J.moi.p = w().depart; J.gens = []; J.ui.panneau.visible = false; J.ui.rafraichir(); await process_frame
func villes() -> void:
	if not J.actif: J.entrer("Essai")
	var t0 := w(); var inv: Dictionary = J.P.inv.duplicate(); var n0: Dictionary = J.P.n.duplicate(true); var eq0 := [J.P.epee, J.P.equip.duplicate(), J.P.vetements.duplicate(), J.P.habit, J.P.bonnet]; J.ui.panneau.visible = false; J.betes.clear(); J.moi.ko = 0.0; J.moi.forme = ""; J.moi.inv = 999.0
	var g0 := int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 0; var H := Monde.DESSUS
	for g in range(g0, g0 + 3):
		var d := Time.get_ticks_usec(); var m := Monde.new(g * 7919 + 1); d = Time.get_ticks_usec() - d; var V := m.villages.filter(func(v): return v.ville()); var faux := []
		for v in V:
			var c: Vector2i = v.c; var D: int = v.demi; var P := a_pied(m, c + Vector2i(0, 1), 72); var bout: Vector2 = m.ruelles[m.villages.find(v)][-1]
			if not P.has(c + v.porte * (D + 2)): faux.append([v.nom, "entrée fermée"])
			if not range(-1, 2).any(func(x): return range(-1, 2).any(func(y): return P.has(Vector2i(bout.round()) + Vector2i(x, y)))): faux.append([v.nom, "grand chemin"])
			if m.cachettes.any(func(q): return Vector2(q - c).length() < D + 4): faux.append([v.nom, "coffre moussu"])
			for y in range(-D, D + 1): for x in range(-D, D + 1):
				var q := c + Vector2i(x, y); var o := m.brut(q); if m.sol(q) in [1, 7] and absi(x) + absi(y) < 2 * D - 2: faux.append([v.nom, "eau", x, y])
				if (o in ["lit", "malle", "magie", "cuisine", "comptoir", "forge", "armurerie", "metier", "fontaine", "tableau"] or o.begins_with("etal")) and not Monde.COTES.any(func(k): return P.has(q + k)): faux.append([v.nom, o, x, y])
			for a in v.gens: if a[0] != "citadin" and not m.libre(a[1], .25): faux.append([v.nom, a[0], "coincé"])
			for n in Villages.TOURS:
				var T := Villages.tour(v, n); var s := 0.0; while s < T[-1][1]: var p := Villages.promener(T, s); s += .2; if not m.libre(p[0], .2): faux.append([v.nom, "passant", n, p[0] - Monde.centre(c)]); break
			# la tour se monte à pied jusqu'au dernier étage
			var p: Vector2 = Monde.centre(c + Vector2i(10, -6)); for z in [Vector2(0, -2.2), Vector2(-1.6, 0), Vector2(0, 2.2), Vector2(-1.5, 0), Vector2(0, -2.6)]: for i in 60: p = m.suivre_niveau(m.bouger(p, z / 60, .25)[0])
			if Monde.niveau(p) != 2: faux.append([v.nom, "tour", Monde.niveau(p), Monde.au_sol(p) - Monde.centre(c)])
			var bete: Vector2 = Monde.centre(c + v.porte * (D + 3)); for i in 200: bete = m.bouger(bete, -Vector2(v.porte) * .1, .25, true)[0]
			if maxf(absf(bete.x - c.x), absf(bete.y - c.y)) < D - 1: faux.append([v.nom, "un monstre entre"])
		ok("graine %d (%d ms) : villes %s %s" % [m.graine, d / 1000, V.map(func(v): return [v.nom, v.maisons, Vector2i(Vector2(v.c - Monde.case_de(m.depart)).round())]), faux.slice(0, 6)], V.map(func(v): return v.biome) in [[0, 1, 2, 3], [0, 1, 3]] and faux.is_empty())
	# monde de la 0.25 : rien ne bouge, la ville évite ce qui est bâti
	J.w = Monde.new(4242); var V := J.w.villages[5]; var h := J.w.exporter(); var r := Monde.importer(bytes_to_var(var_to_bytes(h))); ok("villes relues au même endroit", r._lieux(true) == J.w._lieux(true) and r.brut(V.c) == "fontaine" and not h.modifs)
	var vieux := h.duplicate(true); vieux.erase("cites"); vieux.modifs = {V.c + Vector2i(3, 9): [0, "lit", 0.0]}; r = Monde.importer(vieux); ok("ancien monde : villages, coffres et ferme en place, la ville va ailleurs", r._lieux(false) == J.w._lieux(false) and r.cachettes == J.w.cachettes and r.brut(V.c + Vector2i(3, 9)) == "lit" and r._lieux(true).size() == 4 and r._lieux(true).all(func(c): return Vector2(c - V.c).length() > 30))
	h.cites = [Vector2i(3, 3), 7]; ok("liste abîmée refusée", Monde.importer(h).villages.size() == 9)
	# y vivre
	J.P.n = {}; J._ouvrir(); J._spawn = 999; V = w().villages[5]; var ce := Monde.centre(V.c); w().t = 60; J.moi.p = ce + Vector2(0, 2.2); J.ui.f_dire.visible = false; J._veille = 0; await att(.4)
	ok("accueil en ville (%d personnes)" % J.gens.size(), J.gens.size() == V.gens.size() and J.ui.l_dire.text.contains(V.nom))
	var cit: Dictionary = J.gens.filter(func(g): return g.role == "citadin")[2]; var q0: Vector2 = cit.p; await att(1.0); ok("les passants marchent", cit.p.distance_to(q0) > .6 or not cit.marche); J.moi.p = cit.p + Vector2(.6, 0); await att(.1); q0 = cit.p; await att(.6); ok("ils s'arrêtent pour qui vient à eux", cit.p == q0); J.moi.p = ce + Vector2(0, 2.2); await att(3); ok("puis rattrapent leur retard", absf(cit.s - w().t / w().vitesse() - cit.tour * 17) < .3)
	w().t = Donnees.NUIT + 5; J.moi.p = ce + Vector2(0, 9); J.rendu.charger(w()); J._hameaux.clear(); J._veille = 0; await att(.3); ok("la nuit, trois passants dehors", J.gens.filter(func(g): return g.role == "citadin").size() == Jeu.COUCHE_TARD); w().t = 60; J._hameaux.clear(); J._veille = 0; await att(.2)
	J.P.vetements = {}; outil("epee"); for k in ["armes", "armures", "tailleur", "epicier", "aubergiste", "mage"]:
		var m: Dictionary = J.gens.filter(func(g): return g.role == k)[0]; J.ui.panneau.visible = false; J._recharge = 0; J.moi.p = m.p + (Vector2(0, 2.1) if k == "aubergiste" else Vector2(0, 1.1)); J.moi.a = PI; if k == "aubergiste": J._utiliser(V.c + Vector2i(-10, -9))
		else: await frapper(1)
		var n := 0; while bouton("suite") and n < 9: n += 1; bouton("suite").pressed.emit(); await process_frame
		ok("%s : dialogue, puis %d articles" % [k, J.offres(k, 5).size()], n >= 2 and J.ui.panneau.visible and J.offres(k, 5).size() >= (1 if k == "mage" else 3)); J.ui.panneau.visible = false
	J.P.epee = 0; J.P.equip = {}; J.P.vetements = {}; var of: Array = J.offres("armes", 5); ok("un seul article à moitié prix", of.filter(func(o): return o.has("promo")).size() == 1)
	var e: Dictionary = of.filter(func(o): return o.r.f == "epee")[0]; J.P.inv = {}; J.troquer(e, "armes", 5); ok("pas à crédit", J.P.epee == 0); J.P.inv = e.cost.duplicate(); J.troquer(e, "armes", 5); ok("épée achetée", J.P.epee == 1 and J.P.inv.values().all(func(n): return n == 0) and J.offres("armes", 5).any(func(o): return o.r.f == "epee" and o.r.niv == 2))
	e = J.offres("armures", 5)[0]; J.P.inv = e.cost.duplicate(); J.troquer(e, "armures", 5); ok("armure achetée", J.P.equip.get(e.r.f) == 1)
	e = J.offres("tailleur", 5)[0]; J.P.inv = e.cost.duplicate(); J.troquer(e, "tailleur", 5); ok("vêtement acheté et porté", J.P.vetements.has(e.habit) and J.P[e.genre] == e.habit and J.offres("tailleur", 5).all(func(o): return o.habit != e.habit))
	J.moi.pv = 30; e = J.offres("aubergiste", 5)[0]; J.P.inv = e.cost.duplicate(); J.troquer(e, "aubergiste", 5); ok("repas à l'auberge", J.moi.pv > 30 and J.P.plat == e.donne[0] and J.objectif_atteint(32) and not J.P.inv.get(e.donne[0], 0)); J.P.plat = ""
	for k in Donnees.HABITS.keys() + Donnees.BONNETS.keys(): J.P.vetements[k] = 0
	J.ui.ouvrir_troc("tailleur", 5); ok("plus rien à vendre", J.offres("tailleur", 5).is_empty())
	J.ui.panneau.visible = false; J.moi.p = ce; for i in 400: Betes.apparaitre(w(), J.betes, [J.moi.p] as Array[Vector2])
	ok("rien n'apparaît dedans", J.betes.all(func(m): return w().village(m.p) < 0))
	J.betes.clear(); J.w = t0; J._ouvrir(); J.P.inv = inv; J.P.n = n0; J.P.epee = eq0[0]; J.P.equip = eq0[1]; J.P.vetements = eq0[2]; J.P.habit = eq0[3]; J.P.bonnet = eq0[4]; J._spawn = 0; J.moi.inv = 0.0; J.moi.pv = 100; J.moi.p = w().depart; J.gens = []; J.ui.panneau.visible = false; J.ui.rafraichir(); await process_frame
func photos_villes() -> void:
	J.entrer("Stroller"); J._spawn = 999; J.P.q = 30; J.P.inv = {"bois": 24, "pierre": 14, "navet": 5, "petale": 6, "etoile": 3}; J.P.epee = 1; Ciel.forcee = 0; Evenements.force = ""; J.changer_langue(); J.ui._msg = 0; J.ui.f_dire.visible = false; var A := OS.get_cmdline_user_args()
	for i in range(5, 9): if A.size() < 2 or str(i) in A: var V := w().villages[i]; w().t = 60 if i != 6 else 250; J._ici = i; J.moi.p = Monde.centre(V.c) + Vector2(1.5, 2.6); J.moi.a = .8; await photo("y_%d" % i); J.rendu.zoom = 2.2; await photo("y_%d_loin" % i); J.rendu.zoom = 1.0
	if A.size() > 1 and not "detail" in A: return
	var V := w().villages[5]; var ce := Monde.centre(V.c); w().t = 60; J._ici = 5; J.moi.p = ce + Vector2(V.porte) * 23; await photo("y_entree"); J.moi.p = ce + Vector2(-8, -7.6); await photo("y_auberge"); J.moi.p = ce + Vector2(9, -7); await photo("y_tour"); J.moi.p = ce + Vector2(-9, 8); await photo("y_artisans")
	J.moi.p = ce + Vector2(1.5, 3); J.moi.a = PI; J.rendu.horizon = true; await photo("y_horizon"); J.rendu.horizon = false
	for k in ["armes", "tailleur", "aubergiste", "mage"]: J.ui.ouvrir_troc(k, 5); await photo("y_m_" + k)
	J.ui.panneau.visible = false; J.ui.ouvrir_carte(); await photo("y_carte")
func photos_villages() -> void:
	J.entrer("Stroller"); J._spawn = 999; J.P.q = 30; J.P.inv = {"bois": 24, "pierre": 14, "navet": 5}; Ciel.forcee = 0; Evenements.force = ""; J.changer_langue(); J._ici = 0; J.ui._msg = 0; J.ui.f_dire.visible = false
	for i in w().villages.size():
		var V := w().villages[i]; w().t = 60 if i != 1 else 250; J._ici = i; J.moi.p = Monde.centre(V.c) + Vector2(0, 2.4); J.moi.a = .8; await photo("z_%d" % i)
	var V := w().villages[0]; w().t = 60; J.moi.p = Monde.centre(V.c) + Vector2(V.porte) * 14; await photo("z_entree"); J.rendu.horizon = true; await photo("z_horizon"); J.rendu.horizon = false
	V = w().villages[1]; J.moi.p = Monde.centre(V.c) + Vector2(-1.9, -1.9); J._veille = 0; await photo("z_nain"); var n: Dictionary = J.gens.filter(func(g): return g.role == "bazar")[0]; J.ui.ouvrir_dialogue("Nain", Donnees.ETALS.bazar.dit, J.ui.ouvrir_troc.bind("bazar", 1), 3); await photo("z_dit"); J.ui.ouvrir_troc("bazar", 1); await photo("z_troc"); J.ui.panneau.visible = false
	for y in range(-12, 13): for x in range(-12, 13): if w().brut(V.c + Vector2i(x, y)) == "malle": for k in Monde.COTES: if w().couvert(Monde.centre(V.c + Vector2i(x, y) + k)) and w().libre(Monde.centre(V.c + Vector2i(x, y) + k), .25): J.moi.p = Monde.centre(V.c + Vector2i(x, y) + k)
	await photo("z_dedans"); J.ui.ouvrir_carte(); await photo("z_carte")
## Événements du code du monde, semis, butin, visiteur, tableau d'annonces
func evenements() -> void:
	if not J.actif: J.entrer("Essai")
	J.rendu.charger(w()); J.ui.panneau.visible = false; J._spawn = 999; J.betes.clear(); w().animaux.clear(); J.moi.ko = 0.0; J.moi.forme = ""; outil("epee"); var t0: float = w().t; var inv: Dictionary = J.P.inv.duplicate(); var n0: Dictionary = J.P.n.duplicate(true); var avant: Dictionary = w().modifs.duplicate(true); J.moi.p = w().depart
	var vus := {}; var nb := 0
	for g in 40: for n in 40: var k := Evenements.prevu(g, n); if k: nb += 1; vus[k] = true; if Donnees.EVENEMENTS[k].has("nuit") != (n % 2 == 1): ok("jour et nuit", false)
	ok("tous les événements arrivent, environ une fois sur deux (%d)" % nb, vus.size() == Donnees.EVENEMENTS.size() and nb > 600 and nb < 900); ok("premier jour calme, deuxième animé", range(40).all(func(g): return Evenements.prevu(g, 0) == "" and Evenements.prevu(g, 1) == "" and Evenements.prevu(g, 2) != "" and Evenements.prevu(g, 3) != ""))
	w().t = 650; var jumeau := Monde.new(w().graine); jumeau.t = 650; jumeau.boss1 = w().boss1; jumeau.vaincus = w().vaincus; ok("même code, mêmes annonces", Evenements.annonces(w()) == Evenements.annonces(jumeau) and Evenements.prochain(w()) == Evenements.prochain(jumeau) and Evenements.annonces(w()).size() == 3)
	var neuf := Monde.new(5); ok("rien d'un biome fermé", range(60).all(func(i): neuf.t = i * 900.0; return Evenements.annonces(neuf).all(func(a): return a.get("b", 0) == 0) and Evenements.trocs(neuf).all(func(a): return a.get("b", 0) == 0)))
	for k in ["etoiles", "cepes", "vent"]:
		Evenements.force = k; w().t = 840 if k == "etoiles" else 650; J.P.inv = {}; J._semer(1000); await att(1.1); var o: String = Donnees.EVENEMENTS[k].seme; var ou: Array = w().modifs.keys().filter(func(c): return w().objet(c) == o); ok(k + " : " + o, ou.size() == 1)
		if ou: pres(ou[0]); J._coup_decor(ou[0], 1); ok("  ramassé", J.P.inv.values().any(func(x): return x > 0) and w().objet(ou[0]) == ""); w().poser(ou[0], 0, o, w().t); w().t += 300; ok("  disparaît tout seul", w().objet(ou[0]) == "" and not w().solide(Monde.centre(ou[0])))
	J.moi.p = w().depart; Evenements.force = "lune"; w().t = 850; J.P.inv = {}; J._butin("schrat", J.moi.p); J.P.inv = {}; for i in 20: J._butin("nachtkrapp", J.moi.p)
	ok("lune rousse : butin double", J.P.inv.poudre >= 40 and J.P.inv.poudre % 2 == 0)
	# tableau
	Evenements.force = ""; w().t = 920; J.P.inv = {"bois": 20}; J.P.n.erase("annonce"); J.P.n.erase("annonces"); var c := vide(); pres(c); outil("tableau"); J.construire(c); ok("tableau posé", w().tableaux.has(c)); outil("epee"); J._recharge = 0; J.agir(); ok("tableau ouvert", J.ui.panneau.visible and J.ui.panneau.find_children("a_*", "Button", true, false).size() == 3); J.ui.panneau.visible = false
	var A := {}; for i in 40: w().t = 20 + 900.0 * i; for a in Evenements.annonces(w()): if not A.has("bat" if a.has("bat") else "apporte"): A["bat" if a.has("bat") else "apporte"] = [a, w().t]
	for k in A:
		var a: Dictionary = A[k][0]; w().t = A[k][1]; J.P.inv = {}; J.rendre_annonce(a); ok(k + " : refusée tant que ce n'est pas fait", J.P.inv.is_empty())
		if k == "bat": for i in a.bat[1]: J._butin(a.bat[0], J.moi.p)
		else: J.P.inv = a.apporte.duplicate()
		J.ui.ouvrir_annonces(); await process_frame; var b: Button = J.ui.panneau.get_child(-1).find_child("a_" + a.id, true, false); ok("  prête", not b.disabled); var e0: int = J.P.inv.get("etoile", 0); b.pressed.emit(); await process_frame; var e1: int = J.P.inv.etoile; ok("  récompense", e1 == e0 + a.gain.etoile); J.rendre_annonce(a); ok("  une seule fois", J.P.inv.etoile == e1)
		var C: Dictionary = J.carnet_annonces().duplicate(true); J.sauver(); J._lire(); ok("  sauvée", J.carnet_annonces() == C); J.rendu.charger(w())
	w().t += 900; ok("nouvelle période : tout repart", J.carnet_annonces().faites.is_empty()); J.ui.panneau.visible = false; await process_frame
	# colporteur
	Evenements.force = "colporteur"; w().t = 1230; J._veille = 0; await att(.2); ok("colporteur près du tableau", not J.visiteur.is_empty() and J.visiteur.p.distance_to(Monde.centre(c)) < 5); J.moi.p = J.visiteur.p + Vector2(0, .8); J.moi.a = PI; J._recharge = 0; J.agir(); ok("il propose 3 échanges", J.ui.panneau.find_children("t_*", "Button", true, false).filter(func(x): return not x.is_queued_for_deletion()).size() == 3)
	var o: Dictionary = Evenements.trocs(w())[0]; J.P.inv = o.cost.duplicate(); J.troquer(o); ok("échange fait", J.P.inv[o.donne[0]] == o.donne[1] and not J.peut(o.cost)); J.troquer(o); ok("pas de crédit", J.P.inv[o.donne[0]] == o.donne[1]); J.ui.panneau.visible = false; Evenements.force = ""; J._veille = 0; await att(.2); ok("il repart", J.visiteur.is_empty())
	Evenements.force = null; w().animaux.clear(); w().modifs = avant; w().tableaux.clear(); w()._blocs.clear(); J.rendu.charger(w()); J.P.inv = inv; J.P.n = n0; w().t = t0; J._spawn = 0; J.moi.p = w().depart; J.ui.rafraichir()
func textes_passants() -> Array:
	var T := Donnees.PLATS.values().filter(func(x): return x.has("d")).map(func(x): return x.d)
	for D in Donnees.PASSANTS.values(): T += [D.n, D.d, D.demande] + D.dit.map(func(x): return x[1]) + D.get("dispute", []); for c in ["bouton", "merci"]: if D.has(c): T.append(D[c])
	return T
func bouton(n: String) -> Button:
	for b in J.ui.panneau.find_children(n, "Button", true, false): if not b.is_queued_for_deletion() and not J.ui.panneau.get_children().any(func(c): return c.is_queued_for_deletion() and c.is_ancestor_of(b)): return b
	return null
## Fait venir un passant et va le voir
func venir(k: String) -> void:
	Evenements.force_passant = k; J.passant = {}; J._veille = 0; J.moi.p = w().depart if Donnees.PASSANTS[k].has("lieu") else w().accueil(); await att(.1)
	if J.passant.has("p"): J.moi.p = J.passant.p + Vector2(.4, 1.9 if Donnees.PASSANTS[k].has("centre") else .9); J._veille = 0; await att(.1)
## Écoute tout le dialogue, au bouton
func ecouter() -> int:
	J.ui.panneau.visible = false; J._recharge = 0; J._parler("passant"); var n := 1; while bouton("suite") and n < 9: bouton("suite").pressed.emit(); n += 1; await process_frame
	return n
## Les passants et leurs dialogues : tirage, place, quêtes, récompenses
func passants() -> void:
	if not J.actif: J.entrer("Essai")
	J.rendu.charger(w()); J.ui.panneau.visible = false; J._spawn = 999; J.betes.clear(); w().animaux.clear(); J.moi.ko = 0.0; J.moi.forme = ""; outil("epee"); var t0: float = w().t; var inv: Dictionary = J.P.inv.duplicate(); var n0: Dictionary = J.P.n.duplicate(true); var avant: Dictionary = w().modifs.duplicate(true)
	var bon := true; var nb := 0; for g in 20: for s in 2:
		var V: Array = range(s, 120, 2).map(func(n): return Evenements.passant_prevu(g, n)).filter(func(k): return k != ""); nb += V.size(); var l := 4 if s else 5
		for i in V.size() / l:
			var U := {}; for k in V.slice(i * l, i * l + l): U[k] = Donnees.PASSANTS[k].has("nuit")
			if U.size() != l or U.keys().any(func(k): return Donnees.PASSANTS[k].has("nuit") != (s == 1)): bon = false
	ok("chacun son tour, jour et nuit (%d passants en 2400 tranches)" % nb, bon and nb > 1000 and nb < 1400)
	var rate := []; for g in 6:
		var m := Monde.new(1000 + g * 77); for k in Donnees.PASSANTS: var D: Dictionary = Donnees.PASSANTS[k]; var r: float = 1.7 if D.has("ronde") else 1.2 if D.get("betes", []).size() > 1 else 0.0; var q = Evenements.coin(m, D.get("lieu", ""), r); if q == null or not m.libre(q[0], .3): rate.append([g, k])
	ok("de la place dans 6 mondes %s" % [rate], rate.is_empty()); Evenements.force = ""
	for k in Donnees.PASSANTS:
		var D: Dictionary = Donnees.PASSANTS[k]; w().t = 1100.0 if D.has("nuit") else 920.0; J.P.n.erase("passants"); J.P.inv = {}; await venir(k); ok(k + " est là", J.passant.has("p")); if not J.passant.has("p"): continue
		J.moi.a = atan2(J.passant.ou[0].x - J.moi.p.x, J.passant.ou[0].y - J.moi.p.y); ok("  on lui parle en entier", await ecouter() == D.dit.size() and J.carnet_passant(k).lu and bouton("aider") != null)
		var b := bouton("aider"); if D.has("apporte") or D.has("cost") or D.has("lampes"): ok("  rien sans payer", b.disabled); J.aider_passant(k); ok("  refusé", J.P.inv.is_empty() and J.carnet_passant(k).e == 0)
		J.P.inv = (D.get("apporte", D.get("cost", {})) as Dictionary).duplicate(); if D.has("lampes"): var L := []; for i in 300: var c := Monde.case_de(Monde.centre(w().entrees[0]) + Vector2.from_angle(i * 2.4) * (2 + i * .02)); if L.size() < 3 and not c in L and w().sol(c) in [0, 3] and w().brut(c) in ["", "herbe", "fleur"]: L.append(c); w().poser(c, w().sol(c), "lanterne")
		J.ui.ouvrir_passant(); bouton("aider").pressed.emit(); await process_frame
		if D.has("bat"):
			ok("  prophétie acceptée", J.carnet_passant(k).e == 1); J._butin("lievre", J.moi.p) if Donnees.MOBS.has("lievre") else null; J.sauver(); J._lire(); J.rendu.charger(w()); Evenements.force_passant = ""; w().t += 600; J._veille = 0; await att(.1); for i in 3: J._butin("korrigan", J.moi.p)
		elif D.has("dispute"):
			J.aider_passant(k); ok("  il faut attendre", J.carnet_passant(k).n == 1); for i in 2: w().t += 12.1; J.aider_passant(k)
			ok("  dispute lancée", J.carnet_passant(k).n == 3); var ou: Array = J.carnet_passant(k).ou; J.ui.ouvrir_passant(); ok("  plus rien à demander", bouton("aider") == null); J.ui.panneau.visible = false; J._matin(); Evenements.force_passant = ""; J._veille = 0; await att(.1); ok("  changés en pierre", ou.all(func(q): return w().objet(Monde.case_de(q)) == "troll_pierre"))
		if D.has("vend"): ok("  tourte achetée", J.P.inv.get("tourte", 0) == 1 and J.P.inv.navet == 0); continue
		ok("  récompense", D.gain.keys().all(func(g): return J.P.inv.get(g, 0) >= D.gain[g]) and J.P.n.passants[k].e == 2); var I: Dictionary = J.P.inv.duplicate(); J.aider_passant(k); ok("  une seule fois", J.P.inv == I)
		if k == "troll_pont":
			var P: Array = w().modifs.keys().filter(func(c): return w().objet(c) == "pont"); ok("  pont posé, on passe dessus", P.size() == 1 and w().libre(Monde.centre(P[0]), .25)); J.P.inv.pierre = 1; J.ui.ouvrir_passant(); bouton("peage").pressed.emit(); ok("  péage", J.P.inv.pierre == 0); w().t += 1000; ok("  le pont s'en va", w().objet(P[0]) == ""); w().t -= 1000
		if k == "draugar": J._veille = 0; await att(.1); ok("  tambour", J.passant.decor.size() == 1)
		if k == "pecheur": var q: Vector2 = J.passant.p + Vector2.from_angle(PI / 2 - J.passant.decor[0][2]) * 1.3; ok("  face à l'eau", w().sol(Monde.case_de(q)) == 1)
	# tourtes : tous les effets, jamais assommé
	J.P.plat = ""; J.moi.pv = 1; J._deguster("tourte_sabot"); ok("mauvaise tourte : jamais assommé", J.moi.pv == 1 and J.bonus("souffle") == -30); J.moi.pv = 100; J._deguster("tourte_lourde"); ok("lourde : plus lent", J.bonus("vite") < 0)
	J.P.inv = {"tourte": 1}; J.utiliser_objet("tourte"); ok("mangée même en pleine forme", J.P.inv.tourte == 0 and J.P.plat.begins_with("tourte_")); J.P.plat = ""; await process_frame
	var cle := 0; Evenements.force_passant = null; Evenements.force = null; for m in 400: if Evenements.passant_prevu(w().graine, m) != "": cle = m; break
	w().t = cle / 2 * 300.0 + (200 if cle % 2 else 0) + 5; var j := Monde.new(w().graine); j.t = w().t; ok("même code, même passant", Evenements.passant(w()) == Evenements.passant(j) and Evenements.passant(j) != "")
	J.passant = {}; J.ui.panneau.visible = false; w().modifs = avant; w().lampes.clear(); w()._blocs.clear(); J.rendu.charger(w()); J.P.inv = inv; J.P.n = n0; w().t = t0; J._spawn = 0; J.moi.pv = 100; J.moi.p = w().depart; J.ui.rafraichir()
func photos_passants() -> void:
	J.entrer("Stroller"); J._spawn = 999; J.P.q = 16; J._ev = "x"; Evenements.force = ""; J.P.inv = {"navet": 3, "champignon": 2, "bois": 20, "pierre": 9}; Ciel.forcee = 0; J.ui.f_dire.visible = false
	for k in Donnees.PASSANTS:
		J._pa = ""; w().t = 1100.0 + 4 if Donnees.PASSANTS[k].has("nuit") else 1060.0; await venir(k); J.ui.f_dire.visible = false; J.ui._msg = 0; J.betes.clear(); w().animaux.clear(); J.moi.p = J.passant.p + Vector2(1.6, 2.4)
		if k == "draugar": J.carnet_passant(k).e = 2
		if k == "troll_pont": J._ponter()
		J._veille = 0; J._pa = J.passant.cle; await photo("y_" + k)
	await venir("pecheur"); await ecouter(); await photo("y_menu1"); await venir("trolls"); J.ui.ouvrir_passant(3); await photo("y_menu2"); J.changer_langue(); J.carnet_passant("trolls").lu = true; J.ui.ouvrir_passant(); await photo("y_menu3")
func photos_evenements() -> void:
	J.entrer("Stroller"); J._spawn = 999; J.P.q = 16; J.changer_langue(); J._ev = "x"; w().t = 250; Evenements.force = "etoiles"; J._veille = 999
	for y in range(-7, 8): for x in range(-7, 9): if w().sol(V(x, y)) != 1 and not w().objet(V(x, y)) in ["", "fleur"]: w().poser(V(x, y), w().sol(V(x, y)), "")
	w().poser(V(-2, -1), 0, "tableau"); w().poser(V(2, -1), 0, "astre"); for c in [V(-3, 2), V(1, 3), V(3, 1)]: w().poser(c, 0, "etoile", w().t)
	J.P.bonnet = "etoile"; J.P.vetements = {"etoile": 0}; J.moi.p = Monde.centre(V(0, 1)); J.ui.rafraichir(); J.ui.f_dire.visible = false; await photo("v_etoiles"); Evenements.force = "lune"; for i in 3: J.betes.append(Betes.nouvelle("korrigan", J.moi.p + Vector2(i * 2 - 2, 4)))
	await att(2); await photo("v_lune"); J.betes.clear(); Evenements.force = "colporteur"; w().t = 660; for i in 3: w().poser(V(-3 + i * 2, 2), 0, ["cepe", "branche", "etoile"][i], w().t)
	J._veille = 0; await att(.3); J.ui.f_dire.visible = false; await photo("v_jour"); J.P.inv = {"bois": 20, "pierre": 9, "etoile": 3, "navet": 5}; J.ui.ouvrir_annonces(); await photo("v_annonces"); J.ui.ouvrir_troc(); await photo("v_troc")
## Maison : murs entre les cases, finition automatique, étage, escalier à pied, toit, matières, meubles, démontage
func batir() -> void:
	var avant: Dictionary = w().modifs.duplicate(true); var inv: Dictionary = J.P.inv.duplicate(); J.betes.clear(); J._spawn = 999; J.P.inv = {"bois": 500, "pierre": 300, "graine": 50, "poudre": 20, "corne": 2, "defense": 1}
	# un terrain en pente, loin du village
	var o := V(0, 0); var pente := 0.0
	for y in range(-40, 40, 3): for x in range(-40, 40, 3):
		var q := V(x, y); var z := range(-2, 8).map(func(i): return range(-2, 8).all(func(j): return w().sol(q + Vector2i(i, j)) == 0 and not w().objet(q + Vector2i(i, j)) in ["ronce", "portail", "menhir", "entree", "autel", "rune"])); if not z.all(func(v): return v): continue
		var A := [0, 4].map(func(i): return J.rendu.altitude(Monde.centre(q + Vector2i(i, 0)))) + [0, 4].map(func(i): return J.rendu.altitude(Monde.centre(q + Vector2i(i, 4)))); if A.max() - A.min() > pente: pente = A.max() - A.min(); o = q
	ok("terrain en pente trouvé (%.2f)" % pente, pente > .4); var H := Monde.DESSUS; for y in range(-1, 7): for x in range(-1, 7): w().poser(o + Vector2i(x, y), 0, "")
	w().poser(o + Vector2i(3, 3), 0, "arbre"); var va := func(c: Vector2i): J.moi.p = Monde.centre(c)
	var pose := func(id: String, c: Vector2i, te := 0): J.P.teintes[id] = te; outil(id); J.construire(c)
	var bord := func(id: String, c: Vector2i, v: Vector2i, te := 0): va.call(c); J.P.teintes[id] = te; outil(id); J.murer(Monde.arete(c, v))
	# au gros bouton : le mur va sur le bord que l'on regarde
	va.call(o); J.moi.a = PI; outil("mur"); J.P.teintes.mur = 2; J._recharge = 0; J.agir(); ok("mur entre deux cases", w().brut(Monde.arete(o, Vector2i.UP)) == "mur" and w().sol(o) == 0 and w().objet(o) == "")
	J.moi.p = Monde.centre(o); J.ui.stick_v = Vector2(0, -1).rotated(J.rendu.lacet); await att(.5); J.ui.stick_v = Vector2.ZERO; ok("le mur arrête, la case reste libre", Monde.case_de(J.moi.p) == o and J.moi.p.y < o.y + .4)
	J.moi.p = Monde.centre(o) + Vector2(0, -1); J.moi.p = w().bouger(J.moi.p, Vector2(0, 2), .25)[0]; ok("pas de saut par-dessus le mur", J.moi.p.y < o.y)
	for i in 5: bord.call("mur", o + Vector2i(i, 0), Vector2i.UP, 2); bord.call("mur", o + Vector2i(0, i), Vector2i.LEFT, 2); bord.call("mur", o + Vector2i(4, i), Vector2i.RIGHT, 2); bord.call("fenetre" if i == 1 else "mur", o + Vector2i(i, 4), Vector2i.DOWN, 2)
	ok("fermée sans porte : pas encore finie", w().piece(o).size() == 25 and w().sol(o) == 0 and J.ui.l_dire.text.begins_with("The walls are closed")); var b0: int = J.P.inv.bois
	bord.call("porte", o + Vector2i(2, 4), Vector2i.DOWN); var cases := range(25).map(func(i): return o + Vector2i(i % 5, i / 5)); ok("porte posée : plancher et toit partout", cases.all(func(c): return Monde.plancher(w().sol(c)) and w().brut(c + H) == "toit")); ok("plancher et toit offerts, arbre récolté", J.P.inv.bois >= b0 - 3 + 1 and w().objet(o + Vector2i(3, 3)) == "")
	await att(.2); var hs := cases.map(func(c): return J.rendu.altitude(Monde.centre(c) + Vector2(.4, -.4))); ok("sol à niveau", hs.max() - hs.min() < .001); var bas := []; for c in cases: var k := Monde.bloc_de(c); bas.append(J.rendu._haut(k)[(c.y & 15) * 17 + (c.x & 15)]); ok("terrain aplani dessous", bas.max() - bas.min() < .001 and bas[0] < hs[0]); ok("toit dessiné", J.rendu._blocs[Monde.bloc_de(o)].etages[1].toit != null)
	va.call(o + Vector2i(2, 5)); ok("dehors : pas couvert", not w().couvert(J.moi.p)); b0 = J.P.inv.bois; J.P.teintes.fenetre = 1; outil("fenetre"); J.murer(Monde.arete(o + Vector2i(3, 4), Vector2i.DOWN)); ok("mur changé en fenêtre de pierre", w().brut(Monde.arete(o + Vector2i(3, 4), Vector2i.DOWN)) == "fenetre" and J.P.inv.bois == b0 + 1)
	J.moi.p = Monde.centre(o + Vector2i(2, 5)); J.ui.stick_v = Vector2(0, -1).rotated(J.rendu.lacet); await att(.5); J.ui.stick_v = Vector2.ZERO; ok("on entre par la porte", Monde.case_de(J.moi.p).y <= o.y + 4); ok("les monstres non", not w().libre(Monde.centre(o + Vector2i(2, 4)) + Vector2(0, .5), .25, true))
	# toit : forme et matière
	J.P.teintes.toit = 2; J.P.teintes.forme = 1; outil("toit"); var p0: int = J.P.inv.pierre; J.construire(o + Vector2i(2, 2)); ok("toit changé d'un coup", cases.all(func(c): return int(w().date(c + H)) == 2 + 16) and J.P.inv.pierre == p0 - 25); J.P.teintes.forme = 4; J.construire(o + Vector2i(2, 2)); ok("toit enlevé", cases.all(func(c): return w().brut(c + H) == "")); J.P.teintes.forme = 2; J.construire(o + Vector2i(2, 2)); ok("toit remis", cases.all(func(c): return int(w().date(c + H)) == 2 + 32))
	# étage et escalier
	J.P.teintes.etage = 2; outil("etage"); J.construire(o + Vector2i(2, 2)); ok("étage entier, toit remonté", cases.all(func(c): return Monde.matiere(w().sol(c + H)) == 2 and w().brut(c + H * 2) == "toit") and w().brut(Monde.arete(o, Vector2i.UP) + H) == "mur" and w().brut(Monde.arete(o + Vector2i(2, 4), Vector2i.DOWN) + H) == "fenetre")
	va.call(o + Vector2i(1, 3)); ok("dedans : couvert", w().couvert(J.moi.p)); outil("escalier"); J.construire(o + Vector2i(1, 2)); ok("escalier et trémie", w().objet(o + Vector2i(1, 2)) == "escalier" and w().brut(o + Vector2i(1, 2) + H) == "tremie")
	J.moi.p = Monde.centre(o + Vector2i(1, 3)); await att(.3); ok("étage caché dedans", J.rendu.abri and not J.rendu._blocs[Monde.bloc_de(o)].etages[1].n.visible); var h0: float = J.rendu.altitude(J.moi.p); var saut := [0.0]; var a0 := [h0]
	var monte := func(dir: float): J.ui.stick_v = Vector2(0, dir).rotated(J.rendu.lacet); var fin := Time.get_ticks_msec() + 650; while Time.get_ticks_msec() < fin: await process_frame; var a: float = J.rendu.altitude(J.moi.p); saut[0] = maxf(saut[0], absf(a - a0[0])); a0[0] = a
	await monte.call(-1); J.ui.stick_v = Vector2.ZERO; ok("monté à pied (niveau %d, +%.2f, saut %.2f)" % [Monde.niveau(J.moi.p), J.rendu.altitude(J.moi.p) - h0, saut[0]], Monde.niveau(J.moi.p) == 1 and absf(J.rendu.altitude(J.moi.p) - h0 - Rendu.ETAGE) < .1 and saut[0] < .5)
	await att(.1); ok("étage visible en haut", J.rendu._blocs[Monde.bloc_de(o)].etages[1].n.visible and J.rendu._etage == 1); ok("biome inchangé à l'étage", w().biome(J.moi.p) == w().biome(Monde.au_sol(J.moi.p)))
	var t0 := J.rendu.ecran(J.moi.p, 0); var vise = J.rendu.sous_doigt(t0); ok("doigt : vise l'étage", vise != null and vise.distance_to(J.moi.p) < .6)
	va.call(o + Vector2i(3, 2) + H); pose.call("lit", o + Vector2i(3, 1) + H, 1); ok("lit à l'étage", w().objet(o + Vector2i(3, 1) + H) == "lit")
	J.moi.p = Monde.centre(o + Vector2i(3, 4) + H); J.moi.a = 0; outil("marteau"); J._recharge = 0; J.agir(); ok("mur de l'étage démonté", w().brut(Monde.arete(o + Vector2i(3, 4), Vector2i.DOWN) + H) == ""); pose.call("sol", o + Vector2i(3, 5) + H); ok("balcon", w().sol(o + Vector2i(3, 5) + H) == 4)
	J._utiliser(o + Vector2i(3, 1) + H); ok("lit de l'étage retenu", Monde.niveau(J.chez_moi()) == 1); J.P.lit = null
	J.moi.p = Monde.centre(o + Vector2i(4, 0) + H); J.ui.stick_v = Vector2(1, -1).rotated(J.rendu.lacet); await att(.5); J.ui.stick_v = Vector2.ZERO; ok("on ne tombe pas du bord", Monde.niveau(J.moi.p) == 1 and Monde.case_de(J.moi.p) == o + Vector2i(4, 0) + H)
	J.moi.p = Monde.centre(o + Vector2i(1, 1) + H); await monte.call(1); J.ui.stick_v = Vector2.ZERO; ok("redescendu à pied", Monde.niveau(J.moi.p) == 0 and absf(J.rendu.altitude(J.moi.p) - h0) < .1)
	J.moi.p = Monde.centre(o + Vector2i(3, 2)); J.ui.stick_v = Vector2(-1, 0).rotated(J.rendu.lacet); await att(.5); J.ui.stick_v = Vector2.ZERO; ok("pas d'entrée par le côté", Monde.case_de(J.moi.p) == o + Vector2i(2, 2))
	va.call(o + Vector2i(3, 2)); for t in ["table", "chaise", "etagere", "plante", "lanterne", "banniere", "trophee"]: pose.call(t, o + Vector2i(3, 1)); var bon: bool = w().objet(o + Vector2i(3, 1)) == t; outil("marteau"); J.construire(o + Vector2i(3, 1)); ok("meuble : " + t, bon and w().objet(o + Vector2i(3, 1)) == "")
	pose.call("table", o + Vector2i(3, 1)); pose.call("tapis", o + Vector2i(3, 1), 3); ok("tapis sous la table", w().objet(o + Vector2i(3, 1)) == "table" and Monde.tapis(w().sol(o + Vector2i(3, 1))) == 4)
	pose.call("chaise", o + Vector2i(3, 3), 2); ok("chaise tournée vers le joueur", Monde.quart(w().date(o + Vector2i(3, 3))) == 2 and Monde.teinte(w().date(o + Vector2i(3, 3))) == 2)
	ok("marteau au doigt : un meuble, pas le mur", Monde.arete_visee(Monde.centre(o)) != Vector2i.ZERO); var copie := Monde.importer(bytes_to_var(var_to_bytes(w().exporter()))); ok("maison sauvée et relue", copie.exporter().hash() == w().exporter().hash() and copie.hauts.size() > 0 and copie.couvert(J.moi.p))
	# ancienne maison aux murs épais
	var m2 := Monde.new(4242); var v := V(2, 2); for i in 5: for j in 5: m2.modifs[v + Vector2i(i, j)] = [4, ("porte" if i == 2 and j == 4 else "mur") if i in [0, 4] or j in [0, 4] else "lit" if i == 1 and j == 1 else "", 0.0]
	var d2 := m2.exporter(); d2.v = 2; var w1 := J.w; J.w = Monde.importer(d2); J._ouvrir(); ok("ancienne maison : murs fins, sol et toit", J.w.objet(v) == "" and J.w.brut(Monde.arete(v, Vector2i.UP)) == "mur" and J.w.brut(Monde.arete(v + Vector2i(2, 4), Vector2i.DOWN)) == "porte" and J.w.brut(v + H) == "toit" and J.w.objet(v + Vector2i(1, 1)) == "lit" and J.w.piece(v).size() == 25); J.w = w1; J.rendu.charger(w1); await att(.2)
	J.moi.p = Monde.centre(o + Vector2i(3, 3) + H); w().poser(o + Vector2i(3, 3) + H, 6, ""); await att(.2); ok("plancher disparu : on retombe", Monde.niveau(J.moi.p) == 0)
	va.call(o + Vector2i(1, 3)); outil("marteau"); J.construire(o + Vector2i(1, 2)); ok("escalier démonté, trémie partie", w().objet(o + Vector2i(1, 2)) == "" and w().sol(o + Vector2i(1, 2) + H) == 4)
	# menu Bâtir, au doigt et aux boutons
	J.P.recents = ["mur", "sol", "porte", "toit"]; J.outil = 0; J.ui.rafraichir(); J.choisir(Donnees.TOOLS.find(Donnees.outil("batir"))); ok("menu Bâtir", J.ui.panneau.visible and J.outil == 0); await process_frame
	var rangees := Donnees.TOOLS.filter(func(x): return x.has("cat")); ok("onglets : chaque pièce a le sien, aucun n'est vide", rangees.all(func(x): return Donnees.RAYONS.has(x.cat)) and Donnees.RAYONS.keys().all(func(r): return rangees.any(func(x): return x.cat == r) and J.ui.img.has(Donnees.ICONES_RAYONS[r])))
	var onglet := func(r: String): J.ui.panneau.get_child(-1).find_child("r_" + r, true, false).pressed.emit(); for i in 3: await process_frame
	var haut_ := {}; for r in ["recents"] + Donnees.RAYONS.keys(): await onglet.call(r); haut_[J.ui.panneau.get_child(-1).find_child("r_atelier", true, false).global_position] = 1; if J.ui.panneau.get_child(-1).find_children("b_*", "Button", true, false).size() != (J.P.recents.size() if r == "recents" else rangees.filter(func(x): return x.cat == r).size()): haut_[r] = 1
	ok("onglets : bonnes pièces, et ils ne bougent pas %s" % [haut_.keys()], haut_.size() == 1); await onglet.call("deco"); J.ui.panneau.get_child(-1).find_child("b_banniere", true, false).pressed.emit(); await process_frame; await process_frame; J.ui.panneau.find_child("t_4", true, false).pressed.emit(); ok("pièce et couleur choisies", Donnees.TOOLS[J.outil].id == "banniere" and J.teinte_de("banniere") == 4 and not J.ui.panneau.visible and J.P.piece == "banniere" and J.P.recents[0] == "banniere" and J.P.recents.size() == 5)
	J.choisir(J.outil); ok("retoucher : couleurs", J.ui.panneau.visible); J.ui.panneau.visible = false; J.P.piece = ""; J.P.recents = ["mur", "sol", "porte", "toit"]
	w().modifs = avant; w().hauts.clear(); w().aretes.clear(); w().socles.clear(); w().feux.clear(); w().lampes.clear(); w()._blocs.clear(); J.rendu.charger(w()); J.P.inv = inv; J.P.teintes = {}; J.P.n.erase("toit"); J.P.n.erase("escalier"); J._spawn = 0; outil("epee"); J.ui.rafraichir(); J.moi.pv = 100
## Petite maison finie de 4 x 4 cases, porte au sud
func _maison(o: Vector2i) -> void:
	for y in range(-2, 7): for x in range(-2, 7): w().poser(o + Vector2i(x, y), 0, "")
	for i in 4: w().poser(Monde.arete(o + Vector2i(i, 0), Vector2i.UP), 6, "mur"); w().poser(Monde.arete(o + Vector2i(0, i), Vector2i.LEFT), 6, "mur"); w().poser(Monde.arete(o + Vector2i(3, i), Vector2i.RIGHT), 6, "mur"); w().poser(Monde.arete(o + Vector2i(i, 3), Vector2i.DOWN), 6, "porte" if i == 1 else "mur")
	J._finir(w().piece(o), true); await process_frame
## Sac limité, coffre sans fond : ranger, prendre, payer avec, et la sauvegarde
func coffres() -> void:
	if not J.actif: J.entrer("Essai")
	var eu := J.sans_fond; J.sans_fond = false; J._spawn = 999; J.betes.clear(); var avant: Dictionary = w().modifs.duplicate(true); var inv: Dictionary = J.P.inv; var o := V(-3, -3); var c := o + Vector2i(2, 1); var loin := o + Vector2i(40, 0)
	J.P.inv = {}; J.moi.p = Monde.centre(o + Vector2i(1, 5)); J.gagner("bois", 60, J.moi.p); J.gagner("pierre", 49, J.moi.p); J.gagner("pierre", 5, J.moi.p); J.gagner("navet", 12, J.moi.p); ok("sac : 50, 50 et 10 %s" % J.P.inv, J.P.inv == {"bois": 50, "pierre": 50, "navet": 10})
	J.P.inv.bois = 84; J.gagner("bois", 1, J.moi.p); ok("ancien sac trop plein : rien de perdu, rien de plus", J.P.inv.bois == 84)
	outil("bahut"); J.construire(o + Vector2i(1, 1)); ok("pas de coffre dehors", w().objet(o + Vector2i(1, 1)) == "" and J.P.inv.bois == 84); await _maison(o); J.moi.p = Monde.centre(o + Vector2i(1, 2)); outil("bahut"); J.construire(c); ok("coffre dans la maison", w().objet(c) == "bahut" and w().bahuts.has(c) and J.P.inv.bois == 76)
	J._utiliser(c); ok("il s'ouvre", J.ui.panneau.visible and J.ui.panneau.get_meta("coffre") == c); bouton("s_bois").pressed.emit(); await process_frame; await process_frame; ok("bois rangé", J.P.inv.bois == 0 and w().reserves[c].bois == 76)
	bouton("v_k_").pressed.emit(); await process_frame; await process_frame; ok("deux onglets", bouton("s_pierre") == null and bouton("k_bois") != null); bouton("k_bois").pressed.emit(); await process_frame; await process_frame; ok("repris : ce qui tient", J.P.inv.bois == 50 and w().reserves[c].bois == 26); J.P.inv.soupe = 2; bouton("v_s_").pressed.emit(); await process_frame; await process_frame; bouton("tout").pressed.emit(); await process_frame; await process_frame; ok("tout rangé, sauf le repas", J.P.inv.bois == 0 and J.P.inv.pierre == 0 and J.P.inv.soupe == 2 and w().reserves[c] == {"bois": 76, "pierre": 50, "navet": 10})
	J.gagner("bois", 500, J.moi.p); ok("trop-plein au coffre tout proche", J.P.inv.bois == 50 and w().reserves[c].bois == 526); J.payer({"bois": 120}); ok("payé avec le sac puis le coffre", J.P.inv.bois == 0 and w().reserves[c].bois == 456 and J.peut({"bois": 456}) and not J.peut({"bois": 457}))
	J.moi.p = Monde.centre(loin); ok("de loin, le coffre ne compte pas", not J.peut({"bois": 1}) and J.avoir("bois") == 0); J.P.inv = {"bois": 50, "navet": 10}; ok("sac plein : on refuse l'échange", not J._tient({"navet": 1}) and J._tient({"navet": 1}, {"navet": 2}))
	J.moi.p = Monde.centre(o + Vector2i(1, 2)); J.P.inv = {"bois": 50}; outil("marteau"); J.construire(c); ok("coffre plein : pas démonté", w().objet(c) == "bahut"); var copie := Monde.importer(bytes_to_var(var_to_bytes(w().exporter()))); ok("coffre sauvé et relu", copie.reserves.hash() == w().reserves.hash() and copie.bahuts.has(c))
	var faux := w().exporter(); faux.reserves = {c: {"bois": -5, "nimporte": 3, 4: 2, "navet": "x"}, "x": 1}; ok("coffre abîmé : ignoré", Monde.importer(faux).reserves.is_empty()); J._depot(c, "navet", -50, 1); ok("on ne prend pas plus qu'il n'y a", not w().reserves[c].has("navet")); w().reserves.clear(); J.construire(c); ok("vide : démonté", w().objet(c) == "" and not w().bahuts.has(c))
	w().modifs = avant; w().hauts.clear(); w().aretes.clear(); w().socles.clear(); w().bahuts.clear(); w().reserves.clear(); w()._blocs.clear(); J.rendu.charger(w()); J.P.inv = inv; J.sans_fond = eu; J._spawn = 0; outil("epee"); J.ui.panneau.visible = false; J.ui.rafraichir()
## Poser par terre, reprendre, armes comprises ; coffre à armes ; limites ; sauvegarde
func pose() -> void:
	if not J.actif: J.entrer("Essai")
	var eu := J.sans_fond; J.sans_fond = false; J._spawn = 999; J.betes.clear(); var avant: Dictionary = w().modifs.duplicate(true); var inv: Dictionary = J.P.inv; var us: Dictionary = J.P.usure; var eq: Dictionary = J.P.equip; var ep: int = J.P.epee; var bo: Array = J.P.bois; var o := V(-3, -3)
	for y in range(-4, 9): for x in range(-4, 9): w().poser(o + Vector2i(x, y), 0, "")
	var tas := func() -> Array: return w().modifs.keys().filter(func(c): return w().modifs[c][1] == "pose")
	J.P.inv = {"bois": 40, "navet": 1, "soupe": 2, "gland": 30}; J.moi.p = Monde.centre(o + Vector2i(2, 2)); J.moi.a = 0; J.ui.ouvrir_sac(false, "objets"); J.ui._poche = "matieres"; J.ui.ouvrir_sac(true); bouton("d_bois").pressed.emit(); await process_frame; await process_frame
	ok("combien ? 1, 10, la moitié, tout", ["n_1", "n_10", "n_20", "n_40"].all(func(n): return bouton(n) != null)); bouton("n_20").pressed.emit(); var c := o + Vector2i(2, 3); ok("posé juste devant", w().objet(c) == "pose" and w().reserves.get(c) == {"bois": 20} and J.P.inv.bois == 20 and not J.ui.panneau.visible)
	await att(.3); ok("dessiné", J.rendu._blocs[Monde.bloc_de(c)].place.has(c)); J.poser_objet("bois", 5); ok("même objet, même tas", tas.call().size() == 1 and w().reserves[c].bois == 25); ok("on marche dessus", w().libre(Monde.centre(c), .25))
	J.ui.ouvrir_poser("navet"); ok("un seul : posé tout de suite, à côté", tas.call().size() == 2 and J.P.inv.navet == 0); J.poser_objet("gland", 30); ok("glands à un ami", J.glands() == 0 and tas.call().size() == 3)
	var copie := Monde.importer(bytes_to_var(var_to_bytes(w().exporter()))); ok("sauvé et relu", copie.objet(c) == "pose" and copie.reserves.hash() == w().reserves.hash())
	J.P.inv.bois = 40; outil("epee"); J._recharge = 0; J.agir(); ok("gros bouton : ce qui tient, le reste attend %s" % w().reserves.get(c), J.P.inv.bois == 50 and w().reserves[c].bois == 15); J.P.inv.bois = 0; for x in tas.call(): J._ramasser(x)
	ok("tout repris, plus rien par terre", tas.call().is_empty() and w().reserves.is_empty() and J.P.inv.bois == 15 and J.P.inv.navet == 1 and J.glands() == 30)
	J.P.usure = {"hache1": 37, "epee1": 0, "casque1": 5}; J.P.equip = {"hache": 2}; J.P.epee = 1; J.P.bois = ["hache"]; ok("pièce en main : elle reste", J._a_donner("hache2:0") == 0 and J._a_donner("epee1:0") == 0); J.ui.ouvrir_fiche("hache"); bouton("d_hache1").pressed.emit()
	ok("hache posée avec son usure", not J.a_piece("hache", 1) and w().reserves.values() == [{"hache1:37": 1}]); await att(.3); ok("hache dessinée", J.rendu._blocs[Monde.bloc_de(c)].place.has(tas.call()[0]))
	copie = Monde.importer(bytes_to_var(var_to_bytes(w().exporter()))); ok("hache sauvée et relue", copie.reserves.hash() == w().reserves.hash()); J.P.usure.hache1 = 0; J._ramasser(tas.call()[0]); ok("déjà une pareille : elle attend", tas.call().size() == 1); J.P.usure.erase("hache1"); J._ramasser(tas.call()[0]); ok("reprise, usure gardée", J.P.usure.get("hache1") == 37 and J.possede("hache") == 2 and tas.call().is_empty())
	J.poser_objet("hache0:0", 1); ok("hachette de bois posée", not J.a_piece("hache", 0)); J._ramasser(tas.call()[0]); ok("et reprise", J.a_piece("hache", 0) and J.P.bois == ["hache"]); J.poser_objet("casque1:5", 1); J.P.usure.erase("casque1"); J._ramasser(tas.call()[0]); ok("un casque ramassé se porte s'il est le premier", J.possede("casque") == 1)
	for k in ["hache9:1", "hache1:-3", "hache1:x", "hache1:151", "lune1:0", "hache1", ":", "gourdin0:0", "1:1"]: ok("fausse pièce refusée : " + k, not Donnees.est_objet(k))
	J.P.inv = {}; for k in Donnees.ITEMS.keys().slice(0, 20): J.P.inv[k] = 1
	for k in Donnees.ITEMS.keys().slice(0, 20): J.poser_objet(k, 1)
	var par := {}; for x in tas.call(): par[Monde.bloc_de(x)] = par.get(Monde.bloc_de(x), 0) + 1
	ok("douze tas au plus par bloc %s" % par, par.values().all(func(n): return n <= Donnees.TAS) and tas.call().size() >= 12); J.ui.f_dire.visible = false; for x in tas.call(): J._ramasser(x)
	await _maison(o); c = o + Vector2i(2, 1); w().poser(c, w().sol(c), "bahut"); J.moi.p = Monde.centre(o + Vector2i(1, 2)); J.ui.ouvrir_coffre(c, "s_"); bouton("s_hache1").pressed.emit(); await process_frame; await process_frame; ok("arme au coffre", w().reserves.get(c, {}).get("hache1:37") == 1 and not J.a_piece("hache", 1)); bouton("v_k_").pressed.emit(); await process_frame; await process_frame; bouton("k_hache1").pressed.emit(); ok("et reprise du coffre", J.P.usure.get("hache1") == 37 and w().reserves.is_empty())
	J.P.inv.pierre = 3; J.poser_objet("pierre", 3); var t: Vector2i = tas.call()[0]; J._finir(w().piece(o), true); ok("maison refaite : le tas reste", w().objet(t) == "pose" and w().reserves[t] == {"pierre": 3})
	w().modifs = avant; for D in [w().hauts, w().aretes, w().socles, w().bahuts, w().reserves, w()._blocs]: D.clear()
	J.rendu.charger(w()); J.P.inv = inv; J.P.usure = us; J.P.equip = eq; J.P.epee = ep; J.P.bois = bo; J.sans_fond = eu; J._spawn = 0; outil("epee"); J.ui.panneau.visible = false; J.ui.rafraichir(); J.moi.p = w().depart
func photos_pose() -> void:
	J.sans_fond = false; J.entrer("Stroller"); J._spawn = 999; J.P.q = 30; J.changer_langue(); J._ici = 0; J._ev = "x"; J._veille = 9999; w().t = 60; Ciel.forcee = 0; var o := V(-3, -3); for y in range(-6, 12): for x in range(-6, 12): w().poser(o + Vector2i(x, y), 0, "")
	J.P.inv = {"bois": 40, "pierre": 20, "navet": 9, "soupe": 2, "gland": 30, "potion": 2, "oeuf": 3}; J.P.usure = {"hache1": 30, "epee1": 50, "casque1": 0, "pioche1": 0}; J.P.equip = {"hache": 2}; J.P.epee = 2; J.ui.rafraichir(); J.moi.p = Monde.centre(o + Vector2i(2, 2)); J.ui._poche = "matieres"; J.ui.ouvrir_sac(); await photo("o_sac"); J.ui.ouvrir_poser("bois"); await photo("o_combien"); J.ui.ouvrir_fiche("hache"); await photo("o_fiche"); J.ui._poche = "plats"; J.ui.ouvrir_sac(true, "objets"); await photo("o_plats")
	var traits := func() -> int: return int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	J.ui.panneau.visible = false; await att(1); var n0: int = traits.call()
	for k in ["bois", "pierre", "navet", "soupe", "gland", "potion", "oeuf", "hache1:30", "epee1:50", "casque1:0", "pioche1:0"]: J.poser_objet(k, 1)
	J.moi.p += Vector2(0, 2.6); await att(2); J.ui.f_dire.visible = false; print("appels de dessin : %d, puis %d avec onze tas différents" % [n0, traits.call()]); await photo("o_sol"); J.P.usure = {"hache1": 30, "epee1": 50}; await _maison(o); w().poser(o + Vector2i(2, 1), w().sol(o), "bahut"); J.moi.p = Monde.centre(o + Vector2i(1, 2)); J.ui.ouvrir_coffre(o + Vector2i(2, 1), "s_"); await photo("o_coffre")
## Un doigt posé au milieu d'un bouton pendant t secondes
func _appui(b: Control, t: float, glisser := 0.0) -> void:
	var p := b.get_global_rect().get_center(); doigt(0, p, true); await process_frame
	for i in 6 if glisser else 0: p.y -= glisser / 6; glisse(0, p, Vector2(0, -glisser / 6)); await process_frame
	await att(t); doigt(0, p, false); await process_frame; await process_frame
## Coffre : appui long pour n'en passer qu'une partie, dans les deux sens
func partage() -> void:
	if not J.actif: J.entrer("Essai")
	var eu := J.sans_fond; J.sans_fond = false; J._spawn = 999; J.betes.clear(); var avant: Dictionary = w().modifs.duplicate(true); var inv: Dictionary = J.P.inv; var o := V(-3, -3); await _maison(o); var c := o + Vector2i(2, 1); w().poser(c, w().sol(c), "bahut"); J.moi.p = Monde.centre(o + Vector2i(1, 2))
	J.P.inv = {"bois": 40, "navet": 1}; w().mettre(c, "pierre", 300); w().mettre(c, "oeuf", 7); J.ui.ouvrir_coffre(c, "s_"); await att(.2); await _appui(bouton("s_bois"), .6); ok("appui long : combien ?", bouton("n_1") != null and bouton("n_20") != null and bouton("n_40") != null and J.P.inv.bois == 40)
	bouton("n_1").pressed.emit(); await att(.1); ok("un seul rangé, le coffre se rouvre", J.P.inv.bois == 39 and w().reserves[c].bois == 1 and bouton("s_bois") != null); await _appui(bouton("s_bois"), .6); bouton("n_19").pressed.emit(); await att(.1); ok("la moitié rangée", J.P.inv.bois == 20 and w().reserves[c].bois == 20)
	await _appui(bouton("s_bois"), .15); ok("appui court : tout", J.P.inv.bois == 0 and w().reserves[c].bois == 40); await _appui(bouton("s_navet"), .6); ok("un seul objet : pas de question", J.P.inv.navet == 0 and w().reserves[c].navet == 1)
	J.ui.ouvrir_coffre(c, "k_"); await att(.2); await _appui(bouton("k_pierre"), .6); ok("300 pierres : pas plus que le sac n'en porte", bouton("n_1") != null and bouton("n_50") != null and bouton("n_150") == null); bouton("n_50").pressed.emit(); await att(.1); ok("pris", J.P.inv.pierre == 50 and w().reserves[c].pierre == 250)
	J.ui.partager(c, "k_", "oeuf"); ok("sept œufs : 1, 3 ou 7", bouton("n_3") != null and bouton("n_7") != null); bouton("n_3").pressed.emit(); await att(.1); ok("trois œufs pris", J.P.inv.oeuf == 3 and w().reserves[c].oeuf == 4)
	for k in Donnees.ITEMS.keys().slice(0, 30): w().mettre(c, k, 5)
	J.ui.ouvrir_coffre(c, "k_"); await att(.2); await _appui(bouton("k_bois"), .6, 60.0); ok("faire défiler n'est pas un appui long", bouton("n_1") == null and J.P.inv.bois == 0 and bouton("k_bois") != null)
	w().modifs = avant; for D in [w().hauts, w().aretes, w().socles, w().bahuts, w().reserves, w()._blocs]: D.clear()
	J.rendu.charger(w()); J.P.inv = inv; J.sans_fond = eu; J._spawn = 0; J.ui.panneau.visible = false; J.ui.rafraichir(); J.moi.p = w().depart
func photos_partage() -> void:
	J.changer_monde(77); w().poser(V(0, 3), 0, "feu"); J.changer_monde(4242); J.P.nom = "Jibey"; J.P.fr = true; J._reglages(); J.ui.aller("monde"); J.ui._sup = 77; J.ui.aller("monde"); await att(1); await photo("q_monde")
	J.sans_fond = false; J.entrer("Stroller"); J._spawn = 999; var o := V(-3, -3); await _maison(o); var c := o + Vector2i(2, 1); w().poser(c, w().sol(c), "bahut"); w().mettre(c, "bois", 300); w().mettre(c, "oeuf", 7); J.P.inv = {"bois": 20}; J.moi.p = Monde.centre(o + Vector2i(1, 2)); J.ui.ouvrir_coffre(c, "k_"); await photo("q_coffre"); J.ui.partager(c, "k_", "bois"); await photo("q_combien"); root.size = Vector2i(1600, 720); J.ui.ouvrir_coffre(c, "k_"); await att(.5); await photo("q_couche")
## Ateliers dans une maison finie, feu et cuisine dehors, cheminée
func ateliers() -> void:
	if not J.actif: J.entrer("Essai")
	J._spawn = 999; J.betes.clear(); J.P.inv = {"bois": 300, "pierre": 300, "poudre": 50, "graine": 50}; var o := V(-3, -3); await _maison(o); var d := o + Vector2i(1, 5); var i := o + Vector2i(2, 1)
	var essaie := func(id: String, c: Vector2i) -> bool: J.moi.p = Monde.centre(c) + Vector2(0, .9); outil(id); J.construire(c); var oui: bool = w().objet(c) == Donnees.outil(id).put; w().poser(c, w().sol(c), ""); J.ui.panneau.visible = false; return oui
	for k in ["forge", "armurerie", "magie", "metier", "cheminee", "bahut"]: ok("dedans seulement : " + k, essaie.call(k, i) and not essaie.call(k, d))
	for k in ["feu", "cuisine"]: ok("dehors seulement : " + k, essaie.call(k, d) and not essaie.call(k, i))
	w().poser(d, 0, "forge"); J.moi.p = Monde.centre(d) + Vector2(0, 1); J._utiliser(d); ok("ancienne forge dehors : sert toujours", J.ui.panneau.visible and J.ui.panneau.get_meta("etabli") == "forge"); J.ui.panneau.visible = false
	var toit := func() -> int: return J.rendu._blocs[Monde.bloc_de(i)].etages[1].toit.mesh.surface_get_array_len(0)
	await att(.3); var t0: int = toit.call(); J.moi.p = Monde.centre(i) + Vector2(0, 1); outil("cheminee"); J.construire(i); await att(.3); ok("cheminée : chauffe comme un feu, conduit sur le toit", w().feu_proche(J.moi.p, 3.3) != null and J.rendu._flammes.has(i) and toit.call() == t0 + 60)
	outil("marteau"); J.construire(i); await att(.3); ok("démontée : plus de flamme ni de conduit", w().feu_proche(J.moi.p, 3.3) == null and not J.rendu._flammes.has(i) and toit.call() == t0)
func photos_ateliers() -> void:
	J.entrer("Stroller"); J._spawn = 999; J.P.q = 30; J.changer_langue(); J._ici = 0; J._ev = "x"; J._veille = 9999; w().t = 240; Ciel.forcee = 0; var o := V(-3, -3); await _maison(o); w().poser(o + Vector2i(1, 0), w().sol(o), "cheminee"); w().poser(o + Vector2i(2, 0), w().sol(o), "forge"); w().poser(o + Vector2i(0, 1), w().sol(o), "cheminee", 16)
	J.ui.rafraichir(); J.moi.p = Monde.centre(o + Vector2i(1, 2)); await att(2); J.ui.f_dire.visible = false; await photo("a_dedans"); J.moi.p = Monde.centre(o + Vector2i(1, 5)); w().t = 60; await att(2); J.ui.f_dire.visible = false; await photo("a_dehors")
func photos_coffres() -> void:
	J.sans_fond = false; J.entrer("Stroller"); J._spawn = 999; J.P.q = 30; J.changer_langue(); J._ici = 0; J._ev = "x"; J._veille = 9999; w().t = 60; Ciel.forcee = 0; var o := V(-3, -3); await _maison(o); w().poser(o + Vector2i(2, 1), w().sol(o), "bahut"); for k in Donnees.ITEMS.keys().slice(0, 16): w().mettre(o + Vector2i(2, 1), k, 137)
	J.P.inv = {"bois": 50, "pierre": 32, "navet": 10, "soupe": 2, "poudre": 7}; J.moi.p = Monde.centre(o + Vector2i(1, 2)); J.ui.rafraichir(); await att(2); J.ui.f_dire.visible = false; await photo("c_piece"); J.ui.ouvrir_coffre(o + Vector2i(2, 1)); await photo("c_menu"); J.ui.ouvrir_coffre(o + Vector2i(2, 1), "s_"); await photo("c_sien"); J.ui.panneau.visible = false; J.ui.ouvrir_sac(); await photo("c_sac"); root.size = Vector2i(1600, 720); J.ui.panneau.visible = false; await att(1); J.ui.ouvrir_coffre(o + Vector2i(2, 1)); await photo("c_couche")
## Enclos de t cases à partir de o, portillon au sud dans la colonne p
func _pre(o: Vector2i, t: Vector2i, p: int) -> void:
	for x in t.x: w().poser(Monde.arete(o + Vector2i(x, 0), Vector2i.UP), 6, "cloture"); w().poser(Monde.arete(o + Vector2i(x, t.y - 1), Vector2i.DOWN), 6, "portillon" if x == p else "cloture")
	for y in t.y: w().poser(Monde.arete(o + Vector2i(0, y), Vector2i.LEFT), 6, "cloture"); w().poser(Monde.arete(o + Vector2i(t.x - 1, y), Vector2i.RIGHT), 6, "cloture")
## Clôtures entre deux cases ; anciennes clôtures, larges d'une case, reprises sans ouvrir un seul enclos
func clotures() -> void:
	if not J.actif: J.entrer("Essai")
	var avant: Dictionary = w().modifs.duplicate(true); var inv: Dictionary = J.P.inv.duplicate(); J.betes.clear(); J._spawn = 999; J.P.inv = {"bois": 200, "pierre": 200}; var o := V(-3, -3)
	for y in range(-3, 10): for x in range(-3, 10): w().poser(o + Vector2i(x, y), 0, "")
	J.moi.p = Monde.centre(o); J.moi.a = PI; outil("cloture"); J._recharge = 0; J.agir(); var e := Monde.arete(o, Vector2i.UP); ok("clôture sur le bord, case libre", w().brut(e) == "cloture" and w().brut(o) == "" and J.P.inv.bois == 199)
	ok("elle arrête le joueur", not w().bouger(Monde.centre(o), Vector2(0, -1), .25)[1]);
	for c in range(9).map(func(i): return Vector2i(i % 3, i / 3)): for v in Monde.COTES: if not Rect2i(0, 0, 3, 3).has_point(c + v): J.moi.p = Monde.centre(o + c); outil("portillon" if c == Vector2i(1, 2) and v == Vector2i.DOWN else "cloture"); J.murer(Monde.arete(o + c, v))
	ok("enclos fermé, sans toit ni plancher", w().enclos(Monde.centre(o)) and w().brut(o + Monde.DESSUS) == "" and w().sol(o) == 0 and w().piece(o).is_empty())
	var g := Monde.centre(o + Vector2i(1, 2)); ok("le portillon : moi oui, les bêtes non", w().bouger(g, Vector2(0, 1), .25)[1] and not w().bouger(g, Vector2(0, 1), .25, true)[1]); ok("on frappe par-dessus", not w().separe(g, g + Vector2(0, 1)))
	J.moi.p = Monde.centre(o); J.moi.a = PI; outil("marteau"); J._recharge = 0; var b0: int = J.P.inv.bois; J.agir(); ok("démontée et rendue", w().brut(e) == "" and J.P.inv.bois == b0 + 1 and not w().enclos(Monde.centre(o)))
	for c in range(9).map(func(i): return Vector2i(i % 3, i / 3)): for v in Monde.COTES: if not Rect2i(0, 0, 3, 3).has_point(c + v): J.moi.p = Monde.centre(o + c); outil("porte" if c == Vector2i(0, 0) and v == Vector2i.UP else "mur"); J.murer(Monde.arete(o + c, v))
	ok("clôtures changées en murs : maison finie", w().brut(o + Monde.DESSUS) == "toit"); await att(.1)
	# anciennes parties : un enclos simple, puis 300 dessins au hasard, avec des murs et des rochers
	var ancien := func(F: Dictionary) -> Monde:
		var m := Monde.new(4242); for y in range(-3, 10): for x in range(-3, 10): m.modifs[o + Vector2i(x, y)] = [0, "", 0.0]
		for c in F: m.modifs[c] = [0 if c.x < Monde.BORD_H.x else 6, F[c], 0.0]
		var d := m.exporter(); return Monde.importer(d)
	var F := {}; for i in 7: for c in [Vector2i(i, 0), Vector2i(i, 6), Vector2i(0, i), Vector2i(6, i)]: F[o + c] = "portillon" if c == Vector2i(3, 6) else "cloture"
	var m: Monde = ancien.call(F); var B := m.modifs.values().filter(func(v): return v[1] in Donnees.CLOTURES); ok("ancien enclos repris : 24 clôtures, 1 portillon", B.size() == 24 and B.filter(func(v): return v[1] == "portillon").size() == 1 and m.pre(o + Vector2i(3, 3)).size() == 36 and m.modifs.keys().all(func(c): return c.x >= Monde.BORD_H.x or not m.modifs[c][1] in Donnees.CLOTURES)); ok("relu une seconde fois : rien ne bouge", Monde.importer(m.exporter()).exporter().hash() == m.exporter().hash())
	var rates_ := 0; var nb := 0; var perdus := 0; var R := RandomNumberGenerator.new(); R.seed = 5
	for i in 300:
		F = {}; for y in 7: for x in 7: if R.randf() < .45: F[o + Vector2i(x, y)] = ["cloture", "cloture", "cloture", "portillon", "rocher"][R.randi() % 5]
		for j in 4: F[Monde.arete(o + Vector2i(R.randi() % 7, R.randi() % 7), Monde.COTES[R.randi() % 4])] = "mur"
		var vieux := Monde.new(4242); for y in range(-3, 10): for x in range(-3, 10): vieux.poser(o + Vector2i(x, y), 0, "")
		for c in F: vieux.poser(c, 0 if c.x < Monde.BORD_H.x else 6, F[c])
		m = ancien.call(F); for y in 7: for x in 7: var c := o + Vector2i(x, y); if not vieux.solide(Monde.centre(c), true) and vieux.enclos(Monde.centre(c)): nb += 1; rates_ += int(not m.enclos(Monde.centre(c)))
		if F.values().has("cloture") and not m.modifs.values().any(func(v): return v[1] in Donnees.CLOTURES): perdus += 1
		for c in F: if c.x >= Monde.BORD_H.x and m.brut(c) != "mur": perdus += 1
	ok("300 vieux dessins : %d cases d'enclos, %d ouverte(s), %d pertes" % [nb, rates_, perdus], nb > 300 and rates_ == 0 and perdus == 0)
	w().modifs = avant; for D in [w().hauts, w().aretes, w().socles, w().feux, w().lampes, w()._blocs]: D.clear()
	J.rendu.charger(w()); J.P.inv = inv; J.P.n.erase("toit"); J._spawn = 0; outil("epee"); J.ui.panneau.visible = false; J.ui.rafraichir(); J.moi.p = w().depart
## Images : colombages, clôtures en pente, ancienne clôture, réglage
func photos_colombages() -> void:
	J.entrer("Stroller"); J._spawn = 999; J.P.q = 30; J.changer_langue(); w().t = 60; Ciel.forcee = 0
	for y in range(-9, 9): for x in range(-9, 9): if w().sol(V(x, y)) != 1: w().poser(V(x, y), w().sol(V(x, y)), "")
	var o := V(-5, -5); for i in 6: for c in [[Vector2i(i, 0), Vector2i.UP], [Vector2i(0, mini(i, 4)), Vector2i.LEFT], [Vector2i(5, mini(i, 4)), Vector2i.RIGHT], [Vector2i(i, 4), Vector2i.DOWN]]: w().poser(Monde.arete(o + c[0], c[1]), 6, "porte" if i == 2 and c[1] == Vector2i.DOWN else "fenetre" if i % 2 else "mur", 0 if i == 2 and c[1] == Vector2i.DOWN else 2)
	J._finir(w().piece(o), true); J.P.inv = {"bois": 900, "pierre": 900}; J._monter_etage(w().maison(o)); J.P.inv = {"bois": 84}; _pre(V(2, -4), Vector2i(5, 4), 2); for i in 3: w().poser(V(-4 + i, 4), 2, "navet", w().t - 80)
	_pre(V(-5, 3), Vector2i(5, 3), 2); J.moi.p = w().depart + Vector2(1, 1.5); J.ui.f_dire.visible = false; J.ui._msg = 0; await att(1.5); J.ui.f_dire.visible = false; await photo("c_dehors")
	J.rendu.horizon = true; J.moi.p = Monde.centre(V(-1, 2)); J.moi.a = PI; await att(2); await photo("c_pres"); J.rendu.horizon = false
	var P := w().depart; var pire := 0.0   # un enclos sur une vraie pente
	for y in range(-40, 40, 3): for x in range(-40, 40, 3): var c := V(x, y); if range(36).all(func(i): return w().sol(c + Vector2i(i % 6, i / 6)) == 0) and absf(J.rendu._sommet(c) - J.rendu._sommet(c + Vector2i(5, 5))) > pire: pire = absf(J.rendu._sommet(c) - J.rendu._sommet(c + Vector2i(5, 5))); P = Vector2(c)
	var q := Vector2i(P); for i in 36: w().poser(q + Vector2i(i % 6, i / 6), 0, "")
	_pre(q, Vector2i(5, 4), 2); J.moi.p = P + Vector2(2.5, 5.5); await att(2.5); await photo("c_pente")
	J.ui.ouvrir_teintes("mur"); while J.rendu._a_photographier: await process_frame
	await photo("c_murs"); J.ui.ouvrir_batir(); while J.rendu._a_photographier: await process_frame
	J.ui.panneau.get_child(0).scroll_vertical = 9999; await photo("c_batir"); J.ui.ouvrir_sac(true, "partie"); await photo("c_reglages"); J.ui.panneau.visible = false
## Rapidité du jour et de la nuit : réglage, horloge, sauvegarde, réseau
func rythme() -> void:
	if not J.actif: J.entrer("Essai")
	var R := Donnees.RYTHMES; var t0 := w().t; ok("rythmes traduits, normal au départ", R.all(func(x): return Langue.EN.has(x[0])) and w().rythme == 0 and w().vitesse() == 1)
	for i in R.size():
		w().t = 60; J.set_process(false); for n in 50: J._process(.02)
		ok("%s : %.2f s par seconde" % [R[i][0], w().t - 60], absf(w().t - 60 - R[i][1]) < .01); var copie := Monde.importer(bytes_to_var(var_to_bytes(w().exporter()))); ok("rythme sauvé", copie.rythme == i)
		J.ui.ouvrir_sac(true, "partie"); var b: Button = J.ui.panneau.find_child("rythme", true, false); ok("bouton à jour", b.text == R[i][0] and not b.disabled); b.pressed.emit(); J.set_process(true); await process_frame
	ok("retour au premier", w().rythme == 0); var vieux := w().exporter(); vieux.erase("rythme"); ok("monde d'avant : rythme normal", Monde.importer(vieux).rythme == 0); vieux.rythme = 99; ok("numéro abîmé corrigé", Monde.importer(vieux).rythme < R.size())
	J._recu("rythme", 2, 5); ok("un invité ne règle pas l'heure", w().rythme == 0); J.ui.panneau.visible = false; w().t = t0
## Arc-en-ciel : pluie et soleil ensemble, de jour seulement ; images du menu Bâtir
func _eclaircie() -> void:
	Ciel.forcee = 2; for i in 60: w().t = 60 + i * Ciel.TRANCHE; if Ciel.eclaircie(w()): return
func arcs() -> void:
	if not J.actif: J.entrer("Essai")
	var t0 := w().t; var f0 := Ciel.forcee; J.moi.p = w().depart; _eclaircie(); var C := J.rendu.ciel; var P3 := Vector3(w().depart.x, 1, w().depart.y)
	ok("soleil et pluie, nom traduit", Ciel.eclaircie(w()) and Ciel.nom(w()) == "Éclaircie" and Langue.EN.has("Éclaircie"))
	for i in 200: C.maj(w(), 1, .1, P3, 0)
	ok("arc-en-ciel visible", C._arc.visible and C.arc == 1 and C._pluie.visible); C.maj(w(), 1, .1, P3, 0, true); ok("caché sous un toit", not C._arc.visible)
	Ciel.forcee = 0; C.maj(w(), 1, .1, P3, 0); ok("il s'attarde après la pluie", C._arc.visible)
	for i in 200: C.maj(w(), 1, .1, P3, 0)
	ok("puis il s'en va", not C._arc.visible); Ciel.forcee = 3
	for i in 200: C.maj(w(), 1, .1, P3, 0)
	ok("pas pendant l'orage", not C._arc.visible); Ciel.forcee = 2; w().t = floorf(w().t / Donnees.JOUR) * Donnees.JOUR + 240; ok("pas la nuit", not Ciel.eclaircie(w()))
	Ciel.forcee = -1; var n := 0; for i in 2000: w().t = i * 35.0; if Ciel.eclaircie(w()): n += 1
	ok("ni rare ni banal (%.1f %% du temps)" % (n / 20.0), n > 60 and n < 300); Ciel.forcee = f0; w().t = t0
	var vides := []
	for o in Donnees.TOOLS:
		if not o.has("cat"): continue
		for te in (Donnees.TEINTES[o.teintes].size() if o.has("teintes") else 1): if Rendu.maquette(o.id, te, 0, 0).is_empty(): vides.append([o.id, te])
	ok("chaque pièce a son image %s" % [vides], vides.is_empty()); J.ui.ouvrir_teintes("porte"); ok("portes : une image par couleur", J.ui.panneau.find_child("t_5", true, false).icon is ImageTexture and J.ui.panneau.find_child("t_5", true, false).icon != J.ui.panneau.find_child("t_0", true, false).icon); J.ui.panneau.visible = false
func photos_arcs() -> void:
	J.entrer("Stroller"); J._spawn = 999; J.P.q = 30; J.P.inv = {"bois": 84, "pierre": 40, "graine": 20, "poudre": 9, "navet": 4}; J.ui.f_dire.visible = false; J.changer_langue(); J._ici = 0; J.ui._msg = 0; _eclaircie(); J.moi.p = w().depart + Vector2(0, 1); await att(4); J.ui.f_dire.visible = false; await photo("a_loin")
	J.rendu.horizon = true; J.moi.a = 0; J.rendu.quart = 2; J.rendu.suivi = -.45; await att(2.5); await photo("a_pres"); J.rendu.horizon = false
## Ciel : aube, crépuscule, aurore, étoiles filantes, vus de loin et de près
func ciels() -> void:
	if not J.actif: J.entrer("Essai")
	var t0 := w().t; var f0 := Ciel.forcee; var C := J.rendu.ciel; var P3 := Vector3(w().depart.x, 1, w().depart.y); var ev = Evenements.force; Evenements.force = ""; Ciel.forcee = 0
	var voir := func(t: float, loin := 0.0, abri := false): w().t = t; for i in 200: C.maj(w(), 1, .1, P3, loin, abri)
	var j := Donnees.JOUR; voir.call(j + 190); ok("rayons au couchant", C._rais.visible and C.etat.feu > .9); voir.call(j + 190, 0, true); ok("pas sous un toit", not C._rais.visible); voir.call(j + 100); ok("ni rayons ni étoiles à midi", not C._rais.visible and not C._file.visible and not C._voiles.visible)
	voir.call(j * 2 + 4); ok("rayons à l'aube", C._rais.visible); voir.call(j * 2 + 250); ok("aurore la troisième nuit, avec son nom", C._voiles.visible and Ciel.nom(w()) == "Aurore boréale" and C._pluie_e < .1); voir.call(j * 2 + 250, 1); ok("dans le ciel en vue proche", C._voiles.visible and C._file.visible)
	Evenements.force = "etoiles"; voir.call(j * 2 + 250); ok("pluie d'étoiles", C._file.visible and C._pluie_e > .9); Evenements.force = "lune"; voir.call(j * 2 + 250); ok("pas d'aurore sous la lune rousse", not C._voiles.visible); Evenements.force = ""
	Ciel.forcee = 3; voir.call(j * 2 + 250); ok("rien sous l'orage", not C._file.visible); var n := 0; var g := w().graine
	for i in 300: w().graine = i; w().t = j * (3 + i) + 250; n += int(Ciel.boreale(w()))
	w().graine = g; ok("aurores : %d nuits sur 300" % n, n > 65 and n < 130); var saut := 0.0; for i in 3000: saut = maxf(saut, absf(Ciel.feu(i * .1) - Ciel.feu(fmod(i * .1 + .1, j))))
	ok("lueur sans à-coup (%.3f)" % saut, saut < .02); Evenements.force = ev; Ciel.forcee = f0; w().t = t0; C.maj(w(), 1, 9, P3, 0)
func photos_ciel() -> void:
	J.entrer("Stroller"); J._spawn = 999; J.P.q = 30; J.changer_langue(); J._ici = 0; J._ev = "x"; J._veille = 9999; Evenements.force = ""; Evenements.force_passant = ""; Ciel.forcee = 0; J.betes.clear(); w().rythme = 3; var j := Donnees.JOUR; var eau = Evenements.coin(w(), "eau", 0); J.moi.p = eau[0] if eau else w().depart
	for k in [["aube", j * 2 + 5, 0.0], ["soir", j + 197, PI], ["nuit", j + 250, PI], ["aurore", j * 2 + 250, PI], ["etoiles", j + 250, PI]]:
		if OS.get_cmdline_user_args().size() > 1 and not k[0] in OS.get_cmdline_user_args(): continue   # « photos_ciel soir » : une seule scène
		Evenements.force = k[0] if k[0] == "etoiles" else ""; w().t = k[1]; J.rendu.horizon = false; J.rendu.quart = 0; await att(3); J.ui.f_dire.visible = false; J.betes.clear(); await photo("c_" + k[0]); w().t = k[1]; J.rendu.horizon = true; J.rendu.suivi = -PI / 4 + (-.75 if k[0] == "aube" else .75 if k[0] == "soir" else .93 if k[0] == "nuit" else 0.0); J.moi.a = PI; await att(3); J.ui.f_dire.visible = false; J.betes.clear(); await photo("c_%s_pres" % k[0])
		print(k[0], " triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " appels ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
## Les cinq zooms et l'icône de rotation
func photos_zoom() -> void:
	J.entrer("Stroller"); J._spawn = 999; J.P.q = 30; J._ici = 0; J._ev = "x"; J._veille = 9999; Ciel.forcee = 0; w().t = 90; J.ui.f_dire.visible = false
	for i in Donnees.ZOOMS.size(): J.P.zoom = i; J._reglages(); await att(1.5); J.ui.f_dire.visible = false; J.betes.clear(); J.ui.b_tourne.visible = i == 2; await photo("z_%d" % i)
	J.changer_langue(); J.ui.b_tourne.visible = true; J.ui.ouvrir_sac(true, "partie"); await photo("z_menu"); J.ui.panneau.visible = false; root.size = Vector2i(800, 360); await att(1.5); J.ui.f_dire.visible = false; await photo("z_couche")
## Images du menu Bâtir
func photos_images() -> void:
	J.entrer("Stroller"); J._spawn = 999; J.P.q = 30; J.P.inv = {"bois": 84, "pierre": 40, "graine": 20, "poudre": 9, "navet": 4}; J.changer_langue()
	var pret := func(): while J.rendu._a_photographier: await process_frame
	J.P.recents = ["porte", "mur", "lit"]
	for r in ["recents"] + Donnees.RAYONS.keys(): J.ui.ouvrir_batir(r); await pret.call(); J.ui.f_dire.visible = false; await photo("a_batir_" + r)
	root.size = Vector2i(1600, 720); J.ui.ouvrir_batir("maison"); await pret.call(); await photo("a_batir_couche"); root.size = Vector2i(720, 1440)
	for k in ["mur", "porte", "fenetre", "toit", "etage"]: J.ui.ouvrir_teintes(k); await pret.call(); await photo("a_" + k)
	J.ui.panneau.visible = false
## Un petit village pour les captures
func photos_batir() -> void:
	var dessin := func(n: String): print("  ", n, " : triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " appels ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	J.entrer("Stroller"); J._spawn = 999; J.P.q = 14; J.P.inv = {"bois": 84, "pierre": 40, "graine": 20, "poudre": 9, "navet": 4}; w().t = 60; Ciel.forcee = 0; var H := Monde.DESSUS
	for y in range(-9, 8): for x in range(-9, 9): if w().sol(V(x, y)) != 1 and not w().objet(V(x, y)) in ["", "fleur"]: w().poser(V(x, y), w().sol(V(x, y)), "")
	J.P.inv.bois = 2000; J.P.inv.pierre = 2000; J.moi.p = w().depart + Vector2(-.5, 2); await att(2); await RenderingServer.frame_post_draw; dessin.call("sans maison")
	var maison := func(o: Vector2i, l: int, h: int, etages: int, mur: int, toit: int, forme: int, porte: int):
		J.P.teintes = {"mur": mur, "fenetre": mur, "porte": porte, "toit": toit, "forme": forme, "etage": 2}
		for x in l: for y in h: for v in Monde.COTES:
			if Rect2i(0, 0, l, h).has_point(Vector2i(x, y) + v): continue
			var c := o + Vector2i(x, y); J.moi.p = Monde.centre(c); outil("fenetre" if (x + y) % 2 == 1 else "mur"); if v == Vector2i.DOWN and x == l / 2: outil("porte")
			J.murer(Monde.arete(c, v))
		J.moi.p = Monde.centre(o)
		for i in etages - 1: outil("etage"); J.construire(o)
	maison.call(V(-7, -6), 6, 5, 2, 2, 2, 2, 0); maison.call(V(3, -5), 5, 4, 1, 3, 1, 0, 4); maison.call(V(-8, 3), 4, 4, 1, 1, 0, 1, 1); J.P.inv.bois = 84; J.P.inv.pierre = 40
	var g := V(-7, -6); w().poser(g + Vector2i(1, 2), 4, "escalier"); w().poser(g + Vector2i(1, 2) + H, 6, "tremie")
	for c in [[1, 1, "etagere", 0], [3, 1, "lanterne", 0], [4, 1, "trophee", 2], [3, 3, "table", 0], [4, 3, "chaise", 1 + 16 * 3], [2, 1, "plante", 0]]: w().poser(g + Vector2i(c[0], c[1]), Monde.sol_bati(0, 1 if c[0] > 2 else 0), c[2], c[3])
	for c in [[4, 1, "lit", 1], [2, 1, "banniere", 4], [4, 3, "lanterne", 0], [3, 3, "", 0], [3, 2, "", 0], [4, 2, "", 0]]: w().poser(g + Vector2i(c[0], c[1]) + H, Monde.sol_bati(2, 2 if c[0] > 2 else 0), c[2], c[3])
	w().poser(V(0, 0), 0, "lanterne"); w().poser(V(-2, 1), 0, "banniere", 1); w().poser(V(2, 1), 0, "banniere", 0); w().poser(V(1, 4), 0, "feu")
	J.moi.p = w().depart + Vector2(-.5, 2); J.ui.f_dire.visible = false; J.ui.rafraichir(); await att(2); await photo("b_dehors"); dessin.call("avec 3 maisons")
	var haut := func() -> Array: return J.rendu._blocs.values().filter(func(b): return b.etages.has(1) and b.etages[1].has("dedans")).map(func(b): return b.etages[1].dedans.is_visible_in_tree())
	ok("meubles de l'étage pas dessinés vus du dehors", haut.call() and not true in haut.call()); J.moi.p = Monde.centre(g + Vector2i(2, 3)); await att(.5); await photo("b_dedans"); ok("ni vus du rez-de-chaussée", not true in haut.call()); J.moi.p = Monde.centre(g + Vector2i(2, 2) + H); await att(.5); await photo("b_etage"); ok("dessinés quand on y est", true in haut.call()); var mm := Monde.arete(g + H, Vector2i.LEFT); var mk: Array = w().modifs[mm]; w().poser(mm, 6, ""); await att(.1); ok("mur ouvert : la pièce se voit du dehors", not J.rendu._blocs.values().any(func(b): return b.closes.values().has(true))); w().poser(mm, mk[0], mk[1], mk[2])
	J.moi.p = w().depart + Vector2(-.5, 2); w().t = 245; await att(2.5); await photo("b_nuit"); J.rendu.horizon = true; J.moi.p = Monde.centre(V(0, 6)); w().t = 190; await att(2); await photo("b_soir"); J.rendu.horizon = false; J.changer_langue(); J.ui.ouvrir_batir(); await photo("b_menu"); J.ui.ouvrir_teintes("mur"); await photo("b_teintes")
	print("triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " appels ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
## Compétences, endurance, esquive, transformation et charge
func heros() -> void:
	ok("pouvoir gagné sur le boss", J.P.pouvoirs == ["sanglier"] and J.P.pouvoir == "sanglier" and J.ui.b_pouvoir.visible); ok("bûcheron pratiqué", J.P.xp.get("bucheron", 0) >= 3 and J.P.xp.get("epeiste", 0) > 0 and J.P.xp.get("coureur", 0) > 0)
	J.P.xp = {}; J.pratiquer("fermier", 8); ok("niveau 1", J.niveau("fermier") == 1); J.pratiquer("fermier", -5); ok("niveau jamais perdu", J.niveau("fermier") == 1); J.pratiquer("fermier", 9999); ok("niveau maximum", J.niveau("fermier") == 10)
	J.betes.clear(); J.moi.p = w().depart; J.moi.souffle = J.souffle_max(); J.moi.inv = 0; J.moi.pv = 100; await att(.1); var p0: Vector2 = J.moi.p; J.ui.stick_v = Vector2(0, 1); J.esquiver(); J._blesser(30, p0); ok("esquive : rien ne blesse", J.moi.pv == 100 and J.moi.souffle < 80); J.ui.stick_v = Vector2.ZERO; await att(.5); ok("esquive : bond (%.1f)" % p0.distance_to(J.moi.p), p0.distance_to(J.moi.p) > 1.8 and J.moi.roule == 0)
	J.moi.souffle = 5; J.esquiver(); ok("à bout de souffle", J.moi.roule == 0); await att(1.5); ok("le souffle revient", J.moi.souffle > 15)
	J.transformer(); await att(.3); ok("transformé", J.moi.forme == "sanglier" and J.rendu._persos[J.moi.id].animal != null and J.rendu.rafale > .05)
	J.moi.p = w().depart; J.moi.a = 0; J.moi.souffle = 100; J._recharge = 0; var b := Betes.nouvelle("kobold", J.moi.p + Vector2(0, 2.5)); J.betes.append(b); J._spawn = 9; J.agir(); await att(.4); ok("charge : monstre renversé", b.hp == 4 and b.s == 4 and b.p.y > w().depart.y + 3); J.betes.clear()
	var a := trouver("arbre"); pres(a); J.moi.p.y += .5; J._recharge = 0; J.moi.souffle = 100; await att(.1); J._recharge = 0; J.moi.a = PI; J.moi.fonce = 0; J.moi.roule = 0; J.agir(); await att(.6); ok("charge : arbre abattu", w().objet(a) == "souche")
	J.choisir(0); ok("outil : reprend sa forme", J.moi.forme == ""); J._recharge = 0; await att(.1); ok("modèle humain", J.rendu._persos[J.moi.id].animal == null)
	J.transformer(); J.moi.inv = 0; J.moi.pv = 1; J._blesser(5, Vector2.ZERO); ok("tombé : forme perdue", J.moi.forme == ""); J.moi.ko = .01; await att(.1)
	J.P.pouvoirs = []; J.P.pouvoir = ""; J.P.inv.defense = 1; J.sauver(); J._lire(); ok("ancienne partie : pouvoir rendu", J.P.pouvoirs == ["sanglier"]); J.ui.ouvrir_sac(); await att(.1); J.ui.panneau.visible = false
## Case de ce genre dans la Forêt-Noire, accessible par le sud
func au_nord(k: String) -> Vector2i:
	for r in range(4, 90): for x in range(-r, r + 1): for y in [-r, r]: var c: Vector2i = w().rune + Vector2i(x, y); if w().biome(Vector2(c)) == 1 and w().objet(c) == k and w().libre(Monde.centre(c) + Vector2(0, .95), .25): return c
	return Vector2i(-1, -1)
## Suit un boss pendant d secondes de jeu, sans afficher ; renvoie les états vus. bouge = le joueur s'écarte des cercles
func suivre_boss(m: Betes.Bete, d: float, fuit := false) -> Dictionary:
	var vus := {"touche": 0}; var J1: Array[Vector2] = [J.moi.p]; var L: Array[Betes.Bete] = [m]; var vu := -1; var cap := Vector2.ZERO
	var ecart := func(p: Vector2, v: Vector2, o: Vector2) -> float: return w().bouger(p, v * 2.9, .25)[0].distance_to(o)
	while d > 0:
		d -= .03
		if fuit and m.s in [2, 7, 8]:   # le meilleur des douze chemins, comme un joueur qui contourne les arbres
			var o := m.p if m.s == 7 else m.cible() if m.s == 8 else m.p + m.d * 4; if m.s != vu: cap = range(12).map(func(i): return Vector2.from_angle(i * TAU / 12)).reduce(func(x, y): return x if ecart.call(J1[0], x, o) > ecart.call(J1[0], y, o) else y)
			J1[0] = w().bouger(J1[0], cap * 3.7 * .03, .25)[0]
		if fuit and m.s in [11, 12]:   # sortir du souffle par le côté
			var o := Vector2(cos(m.a), -sin(m.a)); if m.s != vu: cap = o if ecart.call(J1[0], o, J1[0]) > ecart.call(J1[0], -o, J1[0]) - .01 and (J1[0] - m.p).dot(o) >= 0 else -o
			J1[0] = w().bouger(J1[0], cap * 3.7 * .03, .25)[0]
		vu = m.s
		var avant := m.s; var n := Betes.simuler(w(), L, J1, .03); vus.appel = vus.get("appel", 0) + n.size(); if m.s != avant: vus[m.s] = vus.get(m.s, 0) + 1; if m.blesse(J1[0]): vus.touche += 1
		elif m.blesse(J1[0]) and m.s == 3: vus.touche += 1
	return vus
## Forêt-Noire : plantes, hérisson, schrat, Krampus, Roi des Aulnes, deux pouvoirs
func foret() -> void:
	if not J.actif: J.entrer("Essai")
	J.ui.panneau.visible = false; J._spawn = 999; J.betes.clear(); w().animaux.clear(); w().boss1 = true; w().vaincus.clear(); J.moi.ko = 0.0; J.moi.pv = 100; J.moi.forme = ""; J.P.epee = 2; J.P.equip = {}; J.P.plat = ""; J.P.pouvoirs = ["sanglier"]; J.P.pouvoir = "sanglier"; J.P.inv = {"oeuf": 2, "lait": 2, "pierre": 30, "poudre": 30, "bois": 30}; outil("epee"); w().t = ceilf(w().t / 300) * 300 + 30
	var nb := {}; for y in range(-60, 0): for x in range(-60, 60): var o: String = w().objet(w().rune + Vector2i(x, y)); nb[o] = nb.get(o, 0) + 1
	print("  forêt, 7200 cases : ", nb); ok("aulnes et myrtilles présents", nb.get("aulne", 0) > 30 and nb.get("myrtillier", 0) > 20 and nb.sapin > nb.aulne)
	var a := au_nord("aulne"); pres(a); outil("hache"); await frapper(4); outil("epee"); ok("aulne coupé", w().objet(a) == "souche3" and J.P.inv.get("aulne", 0) > 0); w().t += 301; ok("aulne repoussé", w().objet(a) == "aulne")
	var b := au_nord("myrtillier"); pres(b); J.moi.a = PI; J._coup_decor(b, 1); ok("myrtilles cueillies", w().objet(b) == "myrtillier_nu" and J.P.inv.get("myrtille", 0) > 0); J.P.inv.myrtille = 30; J.P.inv.aulne = 30
	J.moi.p = w().depart; var c := vide(); J.moi.p = Monde.centre(c) + Vector2(0, 1.2); outil("myrtillier"); J.construire(c); ok("myrtillier planté, pas encore mûr", w().objet(c) == "myrtillier_nu"); w().t += 241; ok("myrtillier mûr", w().objet(c) == "myrtillier"); w().poser(c, 0, "")
	J.moi.pv = 30; var my: int = J.P.inv.get("myrtille", 0); J.utiliser_objet("myrtille"); ok("myrtilles crues : pas mangées", J.moi.pv == 30 and J.P.inv.get("myrtille", 0) == my); for r in Donnees.RECETTES: if r.img == "i_tarte" or (r.img == "plastron3"): J.P.equip.plastron = maxi(2, J.possede("plastron")); J.fabriquer(r)
	ok("tarte et plastron d'aulne", J.P.inv.get("tarte", 0) == 1 and J.P.equip.plastron == 3 and J.bonus("pare") == .5); J.utiliser_objet("tarte"); ok("tarte dégustée", J.P.plat == "tarte"); J.P.plat = ""; await att(.1); ok("plastron visible", J.tenue() & 3 == 3 if J.P.habit == "tunique" else true); J.P.equip = {}
	var h := Animaux.nouvel("herisson", J.moi.p + Vector2(1, 0)); w().animaux.append(h); J.offrir(h); h.s = 0; J.offrir(h); ok("hérisson apprivoisé", h.ami()); await att(.2); w().animaux.clear(); outil("epee")
	# schrat : bondit ; un joueur discret n'est pas vu
	J.moi.p = w().depart; var s := Betes.nouvelle("schrat", J.moi.p + Vector2(0, 4)); var v := suivre_boss(s, 4); ok("schrat bondit et touche", v.has(3) and v.touche > 0)
	s = Betes.nouvelle("schrat", J.moi.p + Vector2(0, 4)); s.c = 99; var L1: Array[Betes.Bete] = [s]; var J1: Array[Vector2] = [J.moi.p]; Betes.simuler(w(), L1, J1, .03, [.35]); var cache := s.s == 0; Betes.simuler(w(), L1, J1, .03, [1.0]); ok("discret : pas vu, sinon vu", cache and s.s == 1)
	# Krampus, dans chaque mine du nord
	J.moi.p = Monde.centre(w().rune) + Vector2(0, 1.2); J._utiliser(w().rune); ok("la pierre demande la cloche", J.betes.is_empty() and J.P.inv.myrtille > 9)
	var mines := range(4, 8); ok("quatre mines au nord", mines.all(func(i): return w().biome(w().plan(i).depart) == 1))
	for i in mines:
		var q := w().plan(i); J.betes.clear(); J.moi.p = Monde.centre(q.coffre) + Vector2(0, 1.2); J._utiliser(q.coffre); var bon: bool = J.betes.size() == 1 and J.betes[0].k == "krampus" and w().libre(J.betes[0].p, .4, true) and w().objet(q.coffre) == "coffre"; if not bon: ok("Krampus dans la mine %d" % i, false); continue
		if i == mines[0]: J.betes[0].hp = 30; v = suivre_boss(J.betes[0], 25); print("  Krampus, joueur immobile : ", v); ok("Krampus : bondit ou tape, touche, appelle", (v.has(3) or v.has(7)) and v.touche > 0 and v.appel > 0); ok("Krampus reste dans la mine", w().libre(J.betes[0].p, .3, true)); v = suivre_boss(Betes.nouvelle("krampus", w().depart + Vector2(0, 5)), .1); J.moi.p = w().depart; var z := suivre_boss(Betes.nouvelle("krampus", J.moi.p + Vector2(0, 5)), 25); var e := suivre_boss(Betes.nouvelle("krampus", J.moi.p + Vector2(0, 5)), 25, true); print("  immobile ", z, " esquive ", e); ok("Krampus : on peut esquiver", e.touche < z.touche / 2.0)
	ok("Krampus arrivé devant chaque coffre", J.betes.size() == 1); J.moi.p = J.betes[0].p + Vector2(0, 2); await att(.2); for i in 12: if J.betes: J.frapper(J.betes[0].id, 8, Vector2.UP)
	ok("Krampus vaincu : cloche et bond", w().vaincus.has("krampus") and J.P.inv.get("cloche", 0) == 1 and J.P.pouvoir == "bouc"); J.betes.clear(); var q1 := w().plan(mines[3]); J.moi.p = Monde.centre(q1.coffre) + Vector2(0, 1.2); J._utiliser(q1.coffre); ok("son coffre s'ouvre ensuite", w().objet(q1.coffre) == "coffre_ouvert")
	# bond du bouc
	J.moi.p = w().depart; J.moi.a = 0; J.betes.clear(); J.moi.souffle = 100; J._recharge = 0; J.transformer(); await att(.1); ok("transformé en bouc", J.moi.forme == "bouc" and J.rendu._persos[J.moi.id].animal != null); var k1 := Betes.nouvelle("kobold", J.moi.p + Vector2(0, 2)); var k2 := Betes.nouvelle("kobold", J.moi.p + Vector2(1.2, 4.2)); J.betes.append_array([k1, k2]); J._recharge = 0; J.agir(); J._spawn = 999; await att(.7); print("  bond : ", J.moi.p - w().depart, " ", k1.hp, " ", k2.hp); ok("bond : frappe en retombant", k2.hp == 3 and J.moi.fonce == 0); J.transformer(); J.betes.clear()
	# Roi des Aulnes
	J.moi.p = Monde.centre(w().rune) + Vector2(0, 1.2); J.P.inv.aulne = 2; J._utiliser(w().rune); ok("offrande incomplète", J.betes.is_empty() and J.P.inv.aulne == 2); J.P.inv.aulne = 3; J._utiliser(w().rune); ok("le roi arrive", J.betes.size() == 1 and J.betes[0].k == "roi" and J.P.inv.aulne == 0); await att(.2)
	var r: Betes.Bete = J.betes[0]; r.hp = 40; v = suivre_boss(r, 40); print("  roi, joueur immobile : ", v); ok("roi : brume, cercle, reflets", v.has(5) and v.has(6) and v.appel > 0 and v.touche > 0); r.s = 5; var hp := r.hp; J.frapper(r.id, 3, Vector2.UP); ok("intouchable dans la brume", r.hp == hp); r.s = 4
	var z := suivre_boss(Betes.nouvelle("roi", J.moi.p + Vector2(0, 5)), 40); var e := suivre_boss(Betes.nouvelle("roi", J.moi.p + Vector2(0, 5)), 40, true); print("  immobile ", z, " esquive ", e); ok("roi : file tout droit, et on peut esquiver", e.has(3) and e.touche < z.touche / 2.0)
	r.s = 4; r.c = 9; J.betes.append(Betes.nouvelle("reflet", r.p)); J.moi.p = r.p + Vector2(0, 2.5); for i in 20: J.frapper(r.id, 8, Vector2.UP)
	ok("roi vaincu : couronne, brume, reflets partis", w().vaincus.has("roi") and J.P.inv.get("couronne", 0) == 1 and J.P.pouvoir == "brume" and J.betes.is_empty()); J._utiliser(w().rune); ok("il ne revient pas", J.betes.is_empty())
	await ombre()
	J.choisir_pouvoir("bouc"); ok("on change de pouvoir", J.P.pouvoir == "bouc" and J.P.pouvoirs.size() == 3); var x := Monde.importer(bytes_to_var(var_to_bytes(w().exporter()))); ok("victoires gardées", x.vaincus.keys() == ["krampus", "roi"]); var y := w().exporter(); y.erase("vaincus"); ok("ancien monde repris", Monde.importer(y).vaincus.is_empty())
	y.vaincus = ["bois", 3, "korrigan"]; ok("fausses victoires refusées", Monde.importer(y).vaincus.is_empty()); J.moi.p = w().depart
## Case de ce genre dans le marais
func ombre() -> void:
	if not J.actif: J.entrer("Essai")
	var eus: Array = J.P.pouvoirs; J.betes.clear(); J._spawn = 999; J.P.pouvoirs = ["brume"]; J.P.pouvoir = "brume"; J.moi.forme = ""; J.moi.inv = 999.0; J.ui.panneau.visible = false; J.betes.clear()
	for k in ["arbre", "rocher"]:
		var a := trouver(k); var c := Monde.centre(a); J.moi.p = c + Vector2(0, 1.3); await att(.1); var s0: float = J.moi.souffle; J._recharge = 0; J.transformer(); ok("ombre : transformé d'un toucher, sans fatigue, loin des regards", J.moi.forme == "brume" and J.moi.souffle >= s0 and J._discrets() == [.35])
		J.moi.a = PI; J.rendu.quart = 0; J.rendu.lacet = PI / 4; J.ui.stick_v = Vector2(0, -1).rotated(PI / 4); var dedans := false; var fin := Time.get_ticks_msec() + 2500
		while Time.get_ticks_msec() < fin and J.moi.p.y > c.y: await process_frame; dedans = dedans or w().solide(J.moi.p)
		ok("ombre : entre dans " + k, dedans and J.moi.p.y <= c.y); J.ui.stick_v = Vector2.ZERO; J.moi.p = c; J.sauver(); ok("sauvé à côté de " + k, w().libre(J._mien.p, .25) and J._mien.p.distance_to(c) < 2)
		J._recharge = 0; J.agir(); ok("gros bouton : redevient humain, à côté de " + k, J.moi.forme == "" and w().libre(J.moi.p, .25) and J.moi.p.distance_to(c) < 3.1 and w().objet(a) == k)
		J._recharge = 0; J.transformer(); J._recharge = 0; J._toucher(J.rendu.ecran(J.moi.p + Vector2(.5, 0), 0)); ok("toucher le sol ne change rien", J.moi.forme == "brume"); J._recharge = 0; J.transformer()
	var c2 := vide(); w().poser(c2, 0, "mur"); w().ombre = true; ok("les murs et l'eau arrêtent une ombre, les monstres ne passent pas", w().solide(Monde.centre(c2)) and not w().solide(Monde.centre(trouver("arbre"))) and w().solide(Monde.centre(trouver("arbre")), true)); w().ombre = false; w().poser(c2, 0, "")
	J.moi.inv = 0.0; J._spawn = 0.0; J.P.pouvoirs = eus; J.moi.p = w().depart
func au_marais(k: String) -> Vector2i:
	for r in range(4, 90): for x in range(-r, r + 1): for y in [-r, r]: var c: Vector2i = w().isba + Vector2i(x, y); if w().biome(Vector2(c)) == 2 and w().objet(c) == k and w().libre(Monde.centre(c) + Vector2(0, .95), .25): return c
	return Vector2i(-1, -1)
## Marais slave : passage, plantes, grue, monstres, Vodianoï, grenouille qui nage, maison à pattes de poule, Baba Yaga, fioles, anciens mondes
func marais() -> void:
	if not J.actif: J.entrer("Essai")
	J.ui.panneau.visible = false; J._spawn = 999; J.betes.clear(); w().animaux.clear(); w().boss1 = true; w().vaincus.clear(); w().habite = false; J.moi.ko = 0.0; J.moi.pv = 100; J.moi.forme = ""; J.P.epee = 2; J.P.equip = {}; J.P.plat = ""; J.P.pouvoirs = ["sanglier"]; J.P.pouvoir = "sanglier"; J.P.inv = {"lait": 2, "laine": 5, "pierre": 30, "poudre": 30, "bois": 30}; outil("epee"); w().t = ceilf(w().t / 300) * 300 + 30
	var W := w(); ok("passage fermé, puis ouvert par le roi", W.objet(W.porte2) == "portail2" and not W.libre(Monde.centre(W.porte2), .25)); W.vaincus = {"krampus": true, "roi": true}; ok("ronces ouvertes", W.libre(Monde.centre(W.porte2), .25))
	var nb := {}; for y in range(-40, 30): for x in range(-50, 50): var c := W.isba + Vector2i(x, y); if W.biome(Vector2(c)) == 2: var o: String = W.objet(c) if W.sol(c) != 1 or W.objet(c) else "eau"; nb[o] = nb.get(o, 0) + 1
	print("  marais, 7000 cases : ", nb); ok("saules, roseaux, canneberges, nénuphars", ["saule", "roseau", "canneberge", "nenuphar", "eau", "aulne"].all(func(k): return nb.get(k, 0) > 15))
	var a := au_marais("saule"); pres(a); outil("hache"); await frapper(4); outil("epee"); ok("saule coupé", W.objet(a) == "souche4")
	var b := au_marais("roseau"); pres(b); J._coup_decor(b, 1); ok("roseau cueilli", W.objet(b) == "roseau_nu" and J.P.inv.get("roseau", 0) > 0 and J.P.n.get("roseau", 0) > 0); W.t += 201; ok("roseau repoussé", W.objet(b) == "roseau")
	b = au_marais("canneberge"); pres(b); J._coup_decor(b, 1); ok("canneberges cueillies", W.objet(b) == "canneberge_nu" and J.P.inv.get("canneberge", 0) > 0); J.P.inv.canneberge = 30; J.P.inv.roseau = 30; J.P.inv.plume = 5
	J.moi.p = W.depart; var c := vide(); J.moi.p = Monde.centre(c) + Vector2(0, 1.2); outil("canneberge"); J.construire(c); W.t += 241; ok("canneberge plantée puis mûre", W.objet(c) == "canneberge"); W.poser(c, 0, ""); outil("epee")
	J.P.equip.sabots = 1; for r in Donnees.RECETTES: if r.img in ["i_kissel", "i_philtre", "bottes"]: J.fabriquer(r)
	ok("kissel, philtre et bottes", J.P.inv.get("kissel", 0) == 1 and J.P.inv.get("philtre", 0) == 1 and J.P.equip.sabots == 2 and is_equal_approx(J.bonus("vite"), .2)); J.utiliser_objet("philtre"); ok("philtre bu", J.P.plat == "philtre" and is_equal_approx(J.bonus("vite"), .45)); J.P.plat = ""; await att(.1); J.P.equip = {}
	var h := Animaux.nouvel("grue", J.moi.p + Vector2(1, 0)); W.animaux.append(h); J.offrir(h); h.s = 0; J.offrir(h); ok("grue apprivoisée", h.ami()); await att(.2); W.animaux.clear()
	# monstres
	J.moi.p = W.depart; for k in ["kikimora", "bolotnik", "drekavac"]: var v := suivre_boss(Betes.nouvelle(k, J.moi.p + Vector2(0, 3.4)), 8); print("  ", k, " ", v); ok(k + " attaque et touche", v.touche > 0 and v.has(6 if k == "drekavac" else 3))
	var bo := Betes.nouvelle("bolotnik", J.moi.p + Vector2(0, 9)); var p0 := bo.p; suivre_boss(bo, 6); ok("bolotnik attend dans la boue", bo.p == p0 and bo.s == 0)
	# Vodianoï, gardien des deux kourganes
	J.P.inv.roseau = 30; J.moi.p = Monde.centre(W.isba) + Vector2(0, 2.4); J._utiliser(W.isba); ok("la maison demande la tasse", J.betes.is_empty() and J.P.inv.roseau == 30)
	for i in [8, 9]: var q := W.plan(i); J.betes.clear(); J.moi.p = Monde.centre(q.coffre) + Vector2(0, 1.2); J._utiliser(q.coffre); ok("Vodianoï au kourgane %d" % i, W.biome(J.moi.p) == 2 and J.betes.size() == 1 and J.betes[0].k == "vodianoi" and W.libre(J.betes[0].p, .4, true) and W.objet(q.coffre) == "coffre")
	J.betes[0].hp = 40; var v := suivre_boss(J.betes[0], 25); ok("Vodianoï touche, appelle %s" % v, v.touche > 0 and v.appel > 0 and W.libre(J.betes[0].p, .3, true)); J.moi.p = W.depart
	for k in ["vodianoi", "hutte", "yaga"]: var im := suivre_boss(Betes.nouvelle(k, J.moi.p + Vector2(0, 5)), 40); var es := suivre_boss(Betes.nouvelle(k, J.moi.p + Vector2(0, 5)), 40, true); ok("%s : immobile %s, esquive %s" % [k, im, es], im.touche > 0 and es.touche < im.touche / 2.0 and (k == "yaga" or es[3] > es[4] - es.get(7, 0)))
	J.moi.p = J.betes[0].p + Vector2(0, 2); await att(.2); J.moi.pv = 100; for i in 30: if J.betes: J.frapper(J.betes[0].id, 8, Vector2.UP)
	ok("Vodianoï vaincu : tasse et grenouille", W.vaincus.has("vodianoi") and J.P.inv.get("tasse", 0) == 1 and J.P.pouvoir == "grenouille"); J.betes.clear(); J._utiliser(W.plan(9).coffre); ok("coffre du kourgane", W.objet(W.plan(9).coffre) == "coffre_ouvert")
	# la grenouille traverse un étang ; l'humain non
	var rive := Vector2i.ZERO; for r in range(5, 60): for x in range(-r, r): var q := W.isba + Vector2i(x, -r); if not rive and W.sol(q) == 0 and W.libre(Monde.centre(q), .25) and range(1, 4).all(func(i): return W.sol(q + Vector2i(i, 0)) == 1): rive = q
	J.moi.p = Monde.centre(rive); J.moi.souffle = 100; J.moi.inv = 99; J.ui.stick_v = Vector2(1, 0).rotated(J.rendu.lacet); await att(.5); J.ui.stick_v = Vector2.ZERO; ok("à pied, l'eau arrête", W.sol(Monde.case_de(J.moi.p)) != 1)
	J.moi.p = Monde.centre(rive); J._recharge = 0; J.transformer(); await att(.1); J.ui.stick_v = Vector2(1, 0).rotated(J.rendu.lacet); await att(.4); J.ui.stick_v = Vector2.ZERO; await att(.1); ok("la grenouille nage", J.moi.forme == "grenouille" and W.sol(Monde.case_de(J.moi.p)) == 1 and J.rendu.altitude(J.moi.p) > -.3 and not W.nage)
	J.transformer(); J.choisir(0); ok("pas de retour en pleine eau", J.moi.forme == "grenouille"); ok("sauvée au bord", W.sol(Monde.case_de(J._carnet().p)) != 1); J.moi.p = Monde.centre(rive); J._recharge = 0; J.transformer(); ok("retour sur la rive", J.moi.forme == ""); J.moi.inv = 0
	# maison, puis Baba Yaga
	J.moi.p = Monde.centre(W.isba) + Vector2(0, 2.4); J.moi.a = PI; ok("la maison se touche", J._viser(J.devant(.7)) != null and W.solide(Monde.centre(W.isba + Vector2i(1, 1)))); J.P.inv.roseau = 2; J._utiliser(W.isba + Vector2i(0, 1)); ok("offrande incomplète", J.betes.is_empty()); J.P.inv.roseau = 3; J._utiliser(W.isba + Vector2i(0, 1)); ok("la maison se lève", J.betes.size() == 1 and J.betes[0].k == "hutte" and W.isba_levee() and W.libre(Monde.centre(W.isba + Vector2i(1, 1)), .25) and J.P.inv.roseau == 0)
	J.betes.clear(); J._spawn = .01; await att(.1); ok("combat abandonné : elle se rassoit", not W.isba_levee() and W.objet(W.isba) == "isba"); J._spawn = 999; J.betes.clear(); J.P.inv.merge({"roseau": 9, "canneberge": 9}, true); J._utiliser(W.isba); await att(.2); J.moi.inv = 99
	for i in 14: J.frapper(J.betes[0].id, 8, Vector2.UP); if J.betes[0].k == "yaga": break
	ok("Baba Yaga sort de la maison", J.betes.size() == 1 and J.betes[0].k == "yaga" and not W.vaincus.has("hutte") and not W.vaincus.has("yaga")); await att(.3); var y: Betes.Bete = J.betes[0]; y.a = 0; y.s = 9; ok("fiole : touche là où elle tombe", y.blesse(y.p + Vector2(0, 4)) and not y.blesse(y.p)); await att(.1); y.s = 4; y.c = 9; for i in 20: if J.betes: J.frapper(y.id, 8, Vector2.UP)
	ok("Baba Yaga vaincue : pilon et sorcière", W.vaincus.has("yaga") and J.P.inv.get("pilon", 0) == 1 and J.P.pouvoir == "sorciere" and J.betes.is_empty()); J._spawn = .01; await att(.1); J._spawn = 999; J.betes.clear(); ok("la maison se rassoit", W.objet(W.isba) == "isba"); J._utiliser(W.isba); ok("sa table de magie est ouverte", J.ui.panneau.visible and J.ui.panneau.get_meta("etabli") == "magie"); J.ui.panneau.visible = false
	# fiole de la sorcière : frappe à distance, et soigne si elle touche
	J.moi.p = W.depart; J.moi.a = 0; J.moi.souffle = 100; J._recharge = 0; J.moi.pv = 50; J.transformer(); await att(.1); var k1 := Betes.nouvelle("kobold", J.moi.p + Vector2(0, 3.5)); k1.s = 4; k1.c = 9; J.betes = [k1] as Array[Betes.Bete]; J._recharge = 0; J.agir(); await att(.5); ok("fiole lancée, touchée, soignée", k1.hp == 3 and J.moi.pv == 60 and J.moi.p.distance_to(W.depart) < .1); J.betes.clear(); J._recharge = 0; J.moi.souffle = 100; J.agir(); await att(.5); ok("fiole dans le vide : pas de soin", J.moi.pv == 60); J._recharge = 0; J.transformer()
	# sauvegarde et anciens mondes
	var z := Monde.importer(bytes_to_var(var_to_bytes(W.exporter()))); ok("victoires gardées", z.vaincus.size() == 4 and not z.habite); var vieux := Monde.new(4242); var site := Vector2i.ZERO
	for r in range(12, 60): for x in range(-r, r): var q := vieux.isba + Vector2i(x, -r); if not site and vieux.sol(q) == 1 and vieux.terre(q): site = q
	var s3 := {"v": 3, "graine": 4242, "t": 50.0, "boss1": true, "vaincus": [], "modifs": {site: [4, "lit", 0.0]}}; var m3 := Monde.importer(s3); var autour := 0; for dy in range(-6, 7): for dx in range(-6, 7): autour += int(m3.sol(site + Vector2i(dx, dy)) == 1 and m3.terre(site + Vector2i(dx, dy)))
	ok("maison déjà dans le marais : au sec, passage ouvert", m3.habite and autour == 0 and m3.objet(site) == "lit" and m3.objet(m3.porte2) == ""); var m4 := Monde.importer(m3.exporter()); ok("et cela reste vrai ensuite", m4.habite and m4.secs.size() == m3.secs.size() and m4.sol(site + Vector2i(1, 1)) != 1); s3.modifs = {Monde.case_de(vieux.depart): [4, "lit", 0.0]}; ok("maison au village : marais fermé", not Monde.importer(s3).habite); J.moi.p = W.depart
func aux_monts(k: String) -> Vector2i:
	for r in range(6, 110): for x in range(-r, r + 1): for y in [-r, r]: var c: Vector2i = w().ygg + Vector2i(x, y); if c.y < -12 and w().objet(c) == k and w().libre(Monde.centre(c) + Vector2(0, .95), .25): return c
	return Vector2i(-1, -1)
## Un long morceau de lac gelé, à traverser vers l'est
func lac() -> Vector2i:
	for r in range(6, 130): for x in range(-r, r + 1): for y in [-r, r]: var c: Vector2i = w().ygg + Vector2i(x, y); if c.y < -12 and range(-1, 7).all(func(i): return w().sol(c + Vector2i(i, 0)) == 7 and w().libre(Monde.centre(c + Vector2i(i, 0)), .25)): return c
	return Vector2i(-1, -1)
## Monts gelés : drakkar, glace, plantes, renne, monstres, Garm, Nidhogg, deux pouvoirs
func monts() -> void:
	if not J.actif: J.entrer("Essai")
	J.ui.panneau.visible = false; J._spawn = 999; J.betes.clear(); w().animaux.clear(); w().boss1 = true; w().vaincus = {"krampus": true, "roi": true, "vodianoi": true}; J.moi.ko = 0.0; J.moi.pv = 100; J.moi.inv = 0; J.moi.forme = ""; J.P.epee = 2; J.P.equip = {}; J.P.plat = ""; J.P.xp = {}; J.P.pouvoirs = ["sanglier"]; J.P.pouvoir = "sanglier"; J.P.inv = {"lait": 1, "laine": 9, "pierre": 40, "poudre": 30, "bois": 40}; outil("epee"); w().t = ceilf(w().t / 300) * 300 + 30
	var W := w(); var A := W.quais[0]; var B := W.quais[1]; J.moi.p = Monde.centre(A) + Vector2(0, 1.4); J.moi.a = PI; ok("drakkar en mer, à portée du rivage", W.objet(A) == "drakkar" and W.sol(A) == 1 and W.libre(J.moi.p, .25) and J._viser(J.devant(.8)) != null); J._utiliser(A); ok("drakkar fermé avant Baba Yaga", J.moi.p.y > 0)
	W.vaincus["yaga"] = true; J._utiliser(A + Vector2i(1, 0)); ok("traversée", J.moi.p.y < 0 and W.libre(J.moi.p, .25) and W.biome(J.moi.p) == 3 and J.P.n.has("drakkar") and W.lieu(J.moi.p) == "Les Monts gelés"); await att(.3); J._utiliser(B); ok("et retour", J.moi.p.y > 0 and W.libre(J.moi.p, .25)); J._utiliser(A); await att(.1)
	var nb := {}; for y in range(-60, 60): for x in range(-60, 60): var c := W.ygg + Vector2i(x, y); var s := W.sol(c); var o: String = W.objet(c) if W.objet(c) else "glace" if s == 7 else "eau" if s == 1 else ""; nb[o] = nb.get(o, 0) + 1
	print("  monts, 14400 cases : ", nb); ok("neige, glace, pics et plantes", ["epicea", "bouleau", "cristal", "plaquebiere", "pic", "glace", "rocher"].all(func(k): return nb.get(k, 0) > 15))
	var a := aux_monts("epicea"); pres(a); outil("hache"); await frapper(4); ok("épicéa coupé", W.objet(a) == "souche5"); W.t += 261; ok("épicéa repoussé", W.objet(a) == "epicea"); a = aux_monts("bouleau"); pres(a); await frapper(3); ok("bouleau coupé", W.objet(a) == "souche6")
	a = aux_monts("cristal"); pres(a); outil("pioche"); await frapper(4); outil("epee"); ok("cristal de givre", W.objet(a) == "eclats_givre" and J.P.inv.get("givre", 0) > 0 and J.P.n.get("givre", 0) > 0); a = aux_monts("plaquebiere"); pres(a); J._coup_decor(a, 1); ok("plaquebières cueillies", W.objet(a) == "plaquebiere_nu" and J.P.inv.get("plaquebiere", 0) > 0); J.P.inv.givre = 40; J.P.inv.plaquebiere = 30; J.P.inv.ramure = 3
	# la glace glisse, sauf avec des crampons ou des griffes
	var l := lac(); ok("grand lac gelé", l.y < 0); var glisse_ := func() -> float: J.moi.p = Monde.centre(l); J._glisse = Vector2.ZERO; J.ui.stick_v = Vector2(1, 0).rotated(J.rendu.lacet); await att(.6); J.ui.stick_v = Vector2.ZERO; await process_frame; await process_frame; var x0: float = J.moi.p.x; await att(.5); return J.moi.p.x - x0
	var g1: float = await glisse_.call(); J.P.equip.sabots = 3; var g2: float = await glisse_.call(); J.P.equip = {}; ok("la glace glisse (%.2f), pas avec des crampons (%.2f)" % [g1, g2], g1 > .25 and absf(g2) < .05); ok("lac plat", absf(J.rendu.altitude(Monde.centre(l + Vector2i(2, 0))) - .02) < .03)
	outil("sol"); J.construire(l); outil("houe"); J.construire(l); ok("ni plancher ni labour sur la glace", W.sol(l) == 7)
	# bâtir dans la neige : sol, mur, étage
	a = aux_monts("rocher"); var o1 := a; for r in range(1, 40): for x in range(-r, r): var q := W.ygg + Vector2i(x, 14 + r); if o1 == a and range(3).all(func(i): return range(4).all(func(j): return W.objet(q + Vector2i(i, j)) == "" and W.sol(q + Vector2i(i, j)) == 0)): o1 = q
	J.moi.p = Monde.centre(o1) + Vector2(1, 3); outil("sol"); J.construire(o1); ok("plancher dans la neige", W.sol(o1) == 4); W.poser(o1 + Monde.DESSUS, 4, "lit"); ok("étage au nord", Monde.niveau_c(o1 + Monde.DESSUS) == 1 and Monde.au_sol_c(o1 + Monde.DESSUS) == o1 and W.objet(o1 + Monde.DESSUS) == "lit" and W.hauts.has(Monde.bloc_de(o1)) and W.objet(o1) == "")
	var ex := Monde.importer(bytes_to_var(var_to_bytes(W.exporter()))); ok("maison du nord sauvée", ex.sol(o1) == 4 and ex.objet(o1 + Monde.DESSUS) == "lit" and ex.hauts.has(Monde.bloc_de(o1))); await att(.2); W.poser(o1 + Monde.DESSUS, 6, ""); W.poser(o1, 0, "")
	outil("plaquebiere"); J.construire(o1); W.t += 241; ok("plaquebière plantée puis mûre", W.objet(o1) == "plaquebiere"); W.poser(o1, 0, ""); outil("epee")
	# fabrications
	J.P.equip = {"casque": 2, "sabots": 2}; for r in Donnees.RECETTES: if r.img in ["epee3", "casque3", "bottes3", "i_creme"]: J.P.epee = maxi(J.P.epee, 2); J.fabriquer(r)
	ok("lame, casque, bottes, crème", J.P.epee == 3 and J.P.equip.casque == 3 and J.P.equip.sabots == 3 and is_equal_approx(J.bonus("vite"), .25) and is_equal_approx(J.bonus("pare"), .25) and J.P.inv.get("creme", 0) == 1); await att(.1); ok("lame vue en main, tenue visible", Donnees.LAMES[J.moi.epee] == "epee3" and J.tenue() & 63 == (3 << 2 | 3 << 4) if J.P.habit == "tunique" and not J.P.armure_vue else Donnees.LAMES[J.moi.epee] == "epee3")
	J.P.equip = {}; J.P.epee = 2; var h := Animaux.nouvel("renne", J.moi.p + Vector2(1, 0)); W.animaux.append(h); for i in 3: h.s = 0; h.repas = -999; J.offrir(h)
	ok("renne apprivoisé", h.ami()); await att(.2); W.animaux.clear()
	# monstres
	J.moi.p = W.depart; for k in ["draugr", "troll", "mara"]: var v := suivre_boss(Betes.nouvelle(k, J.moi.p + Vector2(0, 3.4)), 8); print("  ", k, " ", v); ok(k + " attaque et touche", v.touche > 0)
	W.t = ceilf(W.t / 300) * 300 + 30; J.moi.p = Monde.centre(o1) + Vector2(3, 3); var tr_ := Betes.nouvelle("troll", Monde.centre(o1)); J.betes = [tr_] as Array[Betes.Bete]; J._petrifier(); ok("troll changé en pierre au lever du jour", J.betes.is_empty() and W.objet(o1) == "troll_pierre"); pres(o1); outil("pioche"); await frapper(5); outil("epee"); ok("et sa pierre se casse", W.objet(o1) == ""); var t0 := W.t; W.t = floorf(W.t / 300) * 300 + 250; J.betes = [tr_] as Array[Betes.Bete]; J._petrifier(); ok("la nuit, il reste troll", J.betes.size() == 1); J.betes.clear(); W.t = t0
	# Garm, gardien des deux tertres
	J.moi.p = Monde.centre(W.ygg) + Vector2(0, 2.4); J._utiliser(W.ygg); ok("Yggdrasil demande le collier", J.betes.is_empty() and J.P.inv.givre > 9)
	for i in [10, 11]: var q := W.plan(i); J.betes.clear(); J.moi.p = Monde.centre(W.entrees[i]) + Vector2(0, 1.2); J._utiliser(W.entrees[i]); ok("descente au tertre %d" % i, W.lieu(J.moi.p) == "Tertre des draugar"); J.betes.clear(); J.moi.p = Monde.centre(q.coffre) + Vector2(0, 1.2); J._utiliser(q.coffre); ok("Garm au tertre %d" % i, W.biome(J.moi.p) == 3 and J.betes.size() == 1 and J.betes[0].k == "garm" and W.libre(J.betes[0].p, .4, true) and W.objet(q.coffre) == "coffre")
	J.betes[0].hp = 40; var v := suivre_boss(J.betes[0], 25); ok("Garm touche, appelle, reste dans le tertre %s" % v, v.touche > 0 and v.appel > 0 and W.libre(J.betes[0].p, .3, true)); J.moi.p = W.depart
	for k in ["garm", "nidhogg"]: var im := suivre_boss(Betes.nouvelle(k, J.moi.p + Vector2(0, 5)), 40); var es := suivre_boss(Betes.nouvelle(k, J.moi.p + Vector2(0, 5)), 40, true); ok("%s : immobile %s, esquive %s" % [k, im, es], im.touche > 3 and es.touche < im.touche / 2.0 and (k == "garm" or im.has(12)))
	J.moi.p = J.betes[0].p + Vector2(0, 2); await att(.2); J.moi.pv = 100; for i in 30: if J.betes: J.frapper(J.betes[0].id, 8, Vector2.UP)
	ok("Garm vaincu : collier et loup", W.vaincus.has("garm") and J.P.inv.get("collier", 0) == 1 and J.P.pouvoir == "loup"); J.betes.clear(); J._utiliser(W.plan(11).coffre); ok("coffre du tertre", W.objet(W.plan(11).coffre) == "coffre_ouvert")
	J.moi.p = Monde.centre(l); J.moi.souffle = 100; J.moi.inv = 99; J._recharge = 0; J.transformer(); await att(.1); ok("le loup ne glisse pas", J.moi.forme == "loup" and J._accroche()); J.moi.a = PI / 2; J._recharge = 0; J.agir(); await att(.6); ok("charge du loup", J.moi.p.x > l.x + 3.5 and J.moi.souffle > 75); J.transformer(); J.moi.inv = 0
	# Nidhogg
	J.moi.p = Monde.centre(W.ygg) + Vector2(0, 2.4); J.moi.a = PI; ok("Yggdrasil se touche", J._viser(J.devant(.7)) != null and W.solide(Monde.centre(W.ygg + Vector2i(1, 1)))); J.P.inv.givre = 2; J._utiliser(W.ygg + Vector2i(0, 1)); ok("offrande incomplète", J.betes.is_empty()); J.P.inv.givre = 3; var pl: int = J.P.inv.plaquebiere; J._utiliser(W.ygg + Vector2i(0, 1)); ok("Nidhogg arrive", J.betes.size() == 1 and J.betes[0].k == "nidhogg" and J.P.inv.givre == 0 and J.P.inv.plaquebiere == pl - 3)
	var n: Betes.Bete = J.betes[0]; n.a = 0; n.s = 12; ok("souffle : devant oui, derrière et de côté non", n.blesse(n.p + Vector2(.5, 4)) and not n.blesse(n.p + Vector2(0, -3)) and not n.blesse(n.p + Vector2(4, 2)) and not n.blesse(n.p + Vector2(0, 7))); n.s = 11; n.c = .2; J.moi.inv = 99; await att(.5); ok("il souffle à l'écran", n.s != 11); n.s = 4; n.c = 9; for i in 40: if J.betes: J.frapper(n.id, 8, Vector2.UP)
	ok("Nidhogg vaincu : écaille et dragon", W.vaincus.has("nidhogg") and J.P.inv.get("ecaille", 0) == 1 and J.P.pouvoir == "dragon" and J.betes.is_empty()); J.moi.pv = 30; J._utiliser(W.ygg); ok("Yggdrasil soigne, le dragon ne revient pas", J.moi.pv == J.pv_max() and J.betes.is_empty()); ok("objectifs atteints", range(25, 29).all(func(i): return i == 26 or J.objectif_atteint(i)))
	# souffle du dragon : gèle devant, pas derrière
	J.moi.p = W.depart; J.moi.a = 0; J.moi.souffle = 100; J._recharge = 0; J.transformer(); await att(.1); var k1 := Betes.nouvelle("schrat", J.moi.p + Vector2(0, 3)); var k2 := Betes.nouvelle("schrat", J.moi.p + Vector2(0, -3)); for k in [k1, k2]: k.s = 4; k.c = 9
	J.betes = [k1, k2] as Array[Betes.Bete]; J._recharge = 0; J.agir(); await att(.6); ok("souffle du dragon : gelé devant", J.moi.forme == "dragon" and k1.s == 10 and k1.hp == k1.maxi - 4 and k2.hp == k2.maxi and not k1.blesse(k1.p)); var pg := k1.p; await att(1); ok("il reste gelé, puis bouge", k1.p == pg and k1.s == 10); await att(2.2); ok("dégelé", k1.s != 10); J.betes.clear(); J.transformer()
	var z := Monde.importer(bytes_to_var(var_to_bytes(W.exporter()))); ok("victoires gardées", z.vaincus.size() == 6); J.moi.p = Monde.centre(W.quais[1]) - Vector2(0, 3); J.sauver(); var ps: Vector2 = J.moi.p; J._lire(); ok("partie reprise au nord", J.moi.p.distance_to(ps) < 1)
	J.ui.ouvrir_carte(); await att(.6); var c0: Carte = J.ui.panneau.find_child("carte", true, false); ok("carte des monts", c0.mil.y < 0 and c0._teinte(512, -200) == Carte.TEINTES[4]); c0.voir_monde(); await att(.5); ok("carte : île du nord", c0.mil.y < -200); J.ui.panneau.visible = false; J.moi.p = w().depart; J.moi.inv = 0
func photos_monts() -> void:
	J.entrer("Stroller"); J._spawn = 999; J.P.q = 27; w().boss1 = true; w().vaincus = {"krampus": true, "roi": true, "vodianoi": true, "yaga": true}; w().t = 60; Ciel.forcee = 0; var fige := func(): J.moi.pv = 100; J.ui.f_dire.visible = false; for m in J.betes: m.s = 4; m.c = 99
	J.moi.p = Monde.centre(w().quais[1]) + Vector2(0, -1.6); J.moi.a = .6; for k in [["draugr", 2, -1.0], ["lievre_blanc", -.8, 1.2]]: var m := Betes.nouvelle(k[0], J.moi.p + Vector2(k[1], k[2])); m.a = .8; J.betes.append(m)
	for i in 2: var h := Animaux.nouvel("renne", J.moi.p + Vector2(-1.6 - i, -1.6 + i)); h.prive = 2; w().animaux.append(h)
	for i in 14: J.rendu.trace(J.moi.p + Vector2(-.3 * i, -.35 * i), -2.4)
	fige.call(); await att(4); fige.call(); await photo("n_quai"); print("triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " appels ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	J.betes.clear(); w().animaux.clear(); J.moi.p = Monde.centre(lac()); await att(2); fige.call(); await photo("n_lac"); J.rendu.horizon = true; await att(2); fige.call(); await photo("n_horizon"); w().t = 245; await att(2.5); await photo("n_aurore"); J.rendu.horizon = false; for k in [["troll", 1.6, -.6], ["mara", -1.4, -.8]]: var m := Betes.nouvelle(k[0], J.moi.p + Vector2(k[1], k[2])); m.a = .7; J.betes.append(m)
	fige.call(); await att(2); fige.call(); await photo("n_nuit"); J.betes.clear(); w().t = 60; J.moi.p = Monde.centre(w().ygg) + Vector2(1, 4.5); var n := Betes.nouvelle("nidhogg", J.moi.p + Vector2(-2.5, -1.0)); n.a = .9; J.betes.append(n); await att(2); fige.call(); n.s = 11; await photo("n_nidhogg"); n.s = 12; n.c = 99; J.rendu.souffle(n.p, n.a, 6); await att(.1); J.betes.clear()
	J.P.pouvoirs = ["loup", "dragon"]; for f in ["loup", "dragon"]: J.moi.forme = ""; J.P.pouvoir = f; J.transformer(); J.rendu.horizon = true; J.moi.a = J.rendu.lacet + .7; await att(1.5); J.ui.f_dire.visible = false; await photo("n_" + f)
	J.moi.forme = ""; J.rendu.horizon = false; J.P.equip = {"casque": 3, "sabots": 3}; J.P.epee = 3; J.P.armure_vue = true; J.moi.p = Monde.centre(w().plan(10).coffre) + Vector2(0, 2); await att(1); var k := Betes.nouvelle("garm", J.moi.p + Vector2(1.5, -.3)); k.a = .7; J.betes.append(k); fige.call(); await att(1); J.moi.a = J.rendu.lacet; await photo("n_garm"); J.betes.clear()
	J.moi.p = Monde.centre(w().ygg) + Vector2(0, 4); J.ui.ouvrir_carte(); await att(2); await photo("n_carte"); J.ui.panneau.find_child("carte", true, false).voir_monde(); await att(1.5); await photo("n_monde"); J.changer_langue(); J.P.inv = {}; for i in ["givre", "plaquebiere", "ramure", "collier", "ecaille", "creme"]: J.P.inv[i] = 3
	J.ui.ouvrir_sac(true); await photo("n_sac"); J.ui.panneau.visible = false; J.moi.p = Monde.centre(w().quais[0]) + Vector2(0, 2); await att(2); J.ui.f_dire.visible = false; await photo("n_drakkar")
func photos_marais() -> void:
	J.entrer("Stroller"); J._spawn = 999; J.P.q = 22; w().boss1 = true; w().vaincus = {"krampus": true, "roi": true}; w().t = 60; Ciel.forcee = 0; var rive := Vector2i.ZERO
	for r in range(12, 60): for x in range(-r, r): var q := w().isba + Vector2i(x, r - 24); if not rive and w().sol(q) == 0 and w().libre(Monde.centre(q), .25) and range(1, 4).all(func(i): return w().sol(q + Vector2i(i, -2)) == 1): rive = q
	J.moi.p = Monde.centre(rive); J.moi.a = .6; for k in [["kikimora", 1.9, .6], ["bolotnik", -.3, 2.0], ["drekavac", -2, .8]]: var m := Betes.nouvelle(k[0], J.moi.p + Vector2(k[1], k[2])); m.a = .8; J.betes.append(m)
	for i in 2: var h := Animaux.nouvel("grue", J.moi.p + Vector2(-1.4 - i, -.8 + i)); h.prive = 2; w().animaux.append(h)
	var fige := func(): J.moi.pv = 100; J.ui.f_dire.visible = false; for m in J.betes: m.s = 4; m.c = 99
	fige.call(); await att(4); fige.call(); await photo("m_jour"); print("triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " appels ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	J.rendu.horizon = true; await att(2); fige.call(); await photo("m_horizon"); J.rendu.horizon = false; J.betes.clear(); w().animaux.clear(); J.moi.p = Monde.centre(w().isba) + Vector2(1.5, 4); w().t = 245; await att(2.5); await photo("m_isba_nuit"); w().t = 60
	w().poser(w().isba, 0, "isba_vide"); J.moi.p = Monde.centre(w().isba) + Vector2(0, 3); J.betes.append(Betes.nouvelle("hutte", J.moi.p + Vector2(0, -3))); J.betes[0].a = .7; fige.call(); await att(1.5); J.betes[0].s = 7; await photo("m_hutte")
	J.betes.clear(); J.betes.append(Betes.nouvelle("yaga", J.moi.p + Vector2(-.5, -3))); J.betes[0].a = .5; fige.call(); await att(1.5); J.betes[0].s = 8; await photo("m_yaga"); J.betes.clear()
	J.P.pouvoirs = ["sanglier", "bouc", "brume", "grenouille", "sorciere"]; for f in ["grenouille", "sorciere"]: J.moi.forme = ""; J.P.pouvoir = f; J.transformer(); J.rendu.horizon = true; J.moi.a = J.rendu.lacet + .7; await att(1.5); J.ui.f_dire.visible = false; await photo("m_" + f)
	J.moi.forme = ""; J.rendu.horizon = false; J.moi.p = Monde.centre(w().plan(8).coffre) + Vector2(0, 2); await att(1); var k := Betes.nouvelle("vodianoi", J.moi.p + Vector2(1.5, -.3)); k.a = .7; J.betes.append(k); fige.call(); await att(1); k.s = 7; J.moi.pv = 100; J.ui.f_dire.visible = false; await photo("m_vodianoi"); J.betes.clear()
	J.moi.p = Monde.centre(w().isba) + Vector2(0, 4); J.ui.ouvrir_carte(); await att(2); await photo("m_carte"); J.changer_langue(); J.P.inv = {}; for n in ["roseau", "canneberge", "plume", "tasse", "pilon", "kissel", "philtre", "bois"]: J.P.inv[n] = 3
	J.ui.ouvrir_sac(true); await photo("m_sac")
func photos_foret() -> void:
	J.entrer("Stroller"); J._spawn = 999; J.P.q = 19; w().boss1 = true; w().t = 60; Ciel.forcee = 0; J.ui.f_dire.visible = false; var a := au_nord("aulne"); J.moi.p = Monde.centre(a) + Vector2(0, 2); J.moi.a = .6
	J.betes.append(Betes.nouvelle("schrat", J.moi.p + Vector2(2.2, .5))); J.betes[0].c = 99; var h := Animaux.nouvel("herisson", J.moi.p + Vector2(-1.5, .6)); h.prive = 2; w().animaux.append(h); await att(4)
	var fige := func(): for m in J.betes: m.s = 4; m.c = 99
	fige.call(); await photo("f_jour"); print("triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " appels ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)); J.rendu.horizon = true; await att(2); await photo("f_horizon"); J.rendu.horizon = false; w().t = 245; await att(2.5); await photo("f_nuit")
	J.betes.clear(); w().t = 60; J.moi.p = Monde.centre(w().rune) + Vector2(0, 3); var r := Betes.nouvelle("roi", J.moi.p + Vector2(2, -1.5)); r.a = .7; J.betes.append(r); J.betes.append(Betes.nouvelle("reflet", J.moi.p + Vector2(-2.5, -1))); await att(2); r.s = 7; r.c = 99; J.betes[1].s = 4; J.betes[1].c = 99; J.moi.pv = 100; J.ui.f_dire.visible = false; await photo("f_roi")
	J.betes.clear(); J.P.pouvoirs = ["sanglier", "bouc", "brume"]; for f in ["bouc", "brume"]: J.moi.forme = ""; J.P.pouvoir = f; J.transformer(); J.rendu.horizon = true; J.moi.a = J.rendu.lacet + .7; await att(1.5); await photo("f_" + f)
	J.moi.forme = ""; J.rendu.horizon = false; var i: int = 4; J.moi.p = Monde.centre(w().plan(i).coffre) + Vector2(0, 2); await att(1); var k := Betes.nouvelle("krampus", J.moi.p + Vector2(1.5, -.3)); k.a = .7; J.betes.append(k); await att(1); k.s = 7; k.c = 99; J.moi.pv = 100; J.ui.f_dire.visible = false; await photo("f_krampus")
	J.changer_langue(); J.P.inv = {}; for n in ["aulne", "myrtille", "cloche", "couronne", "tarte", "bois"]: J.P.inv[n] = 3
	J.ui.ouvrir_sac(true); await photo("f_sac")
## Carte : zone, monde, un doigt, deux doigts
func carte() -> void:
	J.moi.p = w().depart; J.ui.ouvrir_carte(); await att(1); var c: Carte = J.ui.panneau.find_child("carte", true, false); var vu := w()._blocs.size(); var m := c.get_global_rect().get_center(); var d := Vector2(50, 0)
	ok("carte : zone autour du joueur", c.k == Carte.ZONE and c.mil.distance_to(J.moi.p) < 1 and not c._manque and c._ile_y == c._ile.get_height())
	var juste := true; for i in 200: var q := Vector2i(c.mil) + Vector2i(randi() % 100 - 50, randi() % 100 - 50); var coul := c._im.get_pixel(posmod(q.x, 256), posmod(q.y, 256)); if coul.a < 1 or (w().sol(q) == 1) != coul.is_equal_approx(Color(Carte.TEINTES[0].to_html())): juste = false
	ok("carte : détail fidèle au monde", juste)
	var p0 := c.mil; doigt(0, m, true); glisse(0, m + d); var tenu := c.vers() * p0; ok("carte : un doigt déplace", tenu.distance_to(c.size / 2 + d) < 1); doigt(0, m, false)
	var p1 := c.mil; doigt(0, m - d, true); doigt(1, m + d, true); glisse(0, m - d * 2); glisse(1, m + d * 2); ok("carte : deux doigts zooment sur place", is_equal_approx(c.k, Carte.ZONE * 2) and c.mil.distance_to(p1) < .1); doigt(0, m, false); doigt(1, m, false)
	glisse(0, m); ok("carte : doigts levés", c._doigts.is_empty() and c.mil.distance_to(p1) < .1)
	var mc := J.ui.mini_; J.ui.panneau.visible = false; await att(1); ok("mini-carte : autour du joueur", mc.mil == mc.ou(J.moi.p) and not mc._manque and mc._faits.size() >= 9); var bm := Monde.case_de(J.moi.p) + Vector2i(4, 2); var ms := w().sol(bm); var mo := w().brut(bm); var mm := w().modifs.duplicate(true); w().poser(bm, 4, "mur"); await att(.3); ok("mini-carte : mur posé visible", mc._im.get_pixel(posmod(bm.x, 256), posmod(bm.y, 256)).is_equal_approx(Carte.OBJETS.mur)); w().poser(bm, ms, mo); w().modifs = mm
	var pj: Vector2 = J.moi.p; for lieu in [Monde.centre(w().quais[1]) + Vector2(0, -12), Vector2(5, 500), w().plan(0).depart, pj]: J.moi.p = lieu; await att(1.2); ok("mini-carte : suit le voyage en %s" % lieu, mc.mil == mc.ou(lieu) and not mc._manque)
	var pire := 0; var tot := 0; for i in 200: J.moi.p = pj + Vector2(i * .5, 0); mc._t = 1; var d0 := Time.get_ticks_usec(); mc._process(0); d0 = Time.get_ticks_usec() - d0; pire = maxi(pire, d0); tot += d0
	print("  mini-carte en marchant 100 cases : moyenne %d µs, pire %d µs, dix fois par seconde" % [tot / 200, pire]); J.moi.p = pj; await att(.5)
	doigt(0, J.ui.b_carte.get_global_rect().get_center(), true); doigt(0, J.ui.b_carte.get_global_rect().get_center(), false); await process_frame; ok("toucher la mini-carte ouvre la grande", J.ui.panneau.visible and J.ui.panneau.find_child("carte", true, false) != null); await att(.5); c = J.ui.panneau.find_child("carte", true, false)
	c.voir_monde(); await att(.6); ok("carte : monde entier", is_equal_approx(c.k, Carte.LOIN) and c.mil.distance_to(Vector2(512, 512)) < 1); for i in 9: c.zoomer(1.6); await att(.4)
	ok("carte : zoom limité", is_equal_approx(c.k, Carte.PRES)); c.voir_zone(); await att(.6); ok("carte : retour à la zone", is_equal_approx(c.k, Carte.ZONE) and c.mil.distance_to(J.moi.p) < 1)
	var b := Monde.case_de(J.moi.p) + Vector2i(3, 3); var av := w().modifs.duplicate(true); var s0 := w().sol(b); var o0 := w().brut(b); w().poser(b, 4, "mur"); await att(.1); ok("carte : mur posé visible", c._im.get_pixel(b.x % 256, b.y % 256).is_equal_approx(Carte.OBJETS.mur)); w().poser(b, s0, o0); w().modifs = av
## Captures de la carte, debout puis couché
func photos_carte() -> void:
	J.entrer("Stroller"); w().t = 60; J.moi.p = w().depart + Vector2(3, 4); await att(.5)
	for x in 5: for y in 4: w().poser(V(x - 6, y - 4), 4, "mur" if x in [0, 4] or y in [0, 3] else "", 0)
	for x in 5: for y in 2: w().poser(V(3 + x, y), 2, "navet", w().t)
	var jaune := func(c: Carte, p: Vector2) -> bool: return root.get_texture().get_image().get_pixelv(Vector2i(root.get_screen_transform() * c.get_global_transform_with_canvas() * (c.vers() * c.ou(p)))).is_equal_approx(Interface.OR)
	J.ui.f_dire.visible = false; var lit := w().depart + Vector2(10, -6); var ici: Vector2 = J.moi.p; J.moi.p = J.chez_moi() + Vector2(3, 4); await att(1); await photo("c_sans_lit"); ok("mini-carte : sans lit, jaune au départ", jaune.call(J.ui.mini_, w().accueil())); J.moi.p = ici; await att(1)
	J.P.lit = lit + Vector2(Monde.DESSUS); J.moi.p.x += .2; await att(.5); await photo("c_lit"); ok("mini-carte : jaune sur le lit, même à l'étage", jaune.call(J.ui.mini_, lit) and not jaune.call(J.ui.mini_, w().depart))
	J.ui.ouvrir_carte(); await photo("c_zone"); var c: Carte = J.ui.panneau.find_child("carte", true, false); ok("carte : jaune sur le lit", jaune.call(c, lit) and not jaune.call(c, w().depart)); c.zoomer(3); await att(.5); await photo("c_pres"); c.voir_monde(); await att(1); await photo("c_monde")
	root.size = Vector2i(1600, 720); await att(.3); await photo("c_couche")
## Chaque menu long défile au doigt, même quand le doigt part d'un bouton, sans déclencher ce bouton ; un simple appui marche toujours
func menus() -> void:
	if not J.actif: J.entrer("Essai")
	var avant: Dictionary = J.P.inv.duplicate(); J.P.inv = {"bois": 200, "pierre": 200, "navet": 9, "poudre": 60, "graine": 20}; J.ui.rafraichir(); await process_frame
	var L := {"Bâtir": J.ui.ouvrir_batir, "couleurs": J.ui.ouvrir_teintes.bind("toit"), "sac": J.ui.ouvrir_sac.bind(true, "partie"), "inventaire": J.ui.ouvrir_sac.bind(true, "objets"), "outils": J.ui.ouvrir_outils.bind(0), "annonces": J.ui.ouvrir_annonces}
	for k in Donnees.ETABLIS: L[k] = J.ui.ouvrir_etabli.bind(k)
	var taille := root.size; root.size = Vector2i(800, 360); await process_frame   # téléphone couché : les menus dépassent plus vite
	for n in L:
		L[n].call(); for i in 3: await process_frame
		var sc: ScrollContainer = J.ui.panneau.get_child(-1); var reste := sc.get_v_scroll_bar().max_value - sc.get_v_scroll_bar().page
		if reste < 40: print("       ", n, " : tient à l'écran"); continue
		var bs := sc.find_children("*", "Button", true, false).filter(func(b): return b.get_global_rect().get_center().y > sc.size.y * .4 and b.get_global_rect().end.y < sc.size.y - 20); var clics := [0]; for b in bs: b.pressed.connect(func(): clics[0] += 1)
		var p: Vector2 = bs[-1].get_global_rect().get_center() if bs else Vector2(sc.size.x / 2, sc.size.y * .8); doigt(0, p, true); await process_frame
		for i in 10: p.y -= 15; glisse(0, p, Vector2(0, -15)); await process_frame
		var y := sc.scroll_vertical; doigt(0, p, false); await process_frame; ok("%s : défile au doigt (%d)" % [n, y], y > minf(reste, 150) - 30 and clics[0] == 0 and J.ui.panneau.visible and is_instance_valid(sc))
	J.ui.ouvrir_etabli("cuisine"); for i in 3: await process_frame
	var f: ScrollContainer = J.ui.panneau.get_child(-1); f.scroll_vertical = 60; var y0 := f.scroll_vertical; J.ui.rafraichir(); await process_frame; await process_frame; ok("menu rafraîchi : garde sa place (%d)" % y0, y0 > 0 and J.ui.panneau.get_child(-1).scroll_vertical == y0)
	J.ui.ouvrir_batir("maison"); for i in 3: await process_frame
	var t: Button = J.ui.panneau.get_child(-1).find_child("b_mur", true, false); var m := t.get_global_rect().get_center(); doigt(0, m, true); await process_frame; glisse(0, m + Vector2(2, 3), Vector2(2, 3)); await process_frame; doigt(0, m + Vector2(2, 3), false); for i in 3: await process_frame
	ok("un appui un peu tremblant choisit toujours", J.ui.panneau.find_child("t_1", true, false) != null); J.ui.panneau.visible = false; J.P.inv = avant; J.ui.rafraichir(); root.size = taille; await process_frame
## Accueil : plusieurs personnages, chacun son sac, ses objectifs et son lit ; anciennes parties gardées
func persos() -> void:
	if J.actif: J.sortir()
	var B := func(n: String) -> Button: return J.ui.accueil.find_child(n, true, false)
	var appuyer := func(n: String): B.call(n).pressed.emit()
	var vider := func(): for f in ["persos", "mondes"]: if DirAccess.dir_exists_absolute("user://" + f): for y in DirAccess.get_files_at("user://" + f): DirAccess.remove_absolute("user://%s/%s" % [f, y])
	vider.call()
	# une partie de la 0.19, avec un deuxième monde rangé
	var P0: Dictionary = J.P.duplicate(true); var W0 := w(); var V1 := Monde.new(77); V1.poser(Vector2i(600, 600), 4, ""); var m1 := V1.exporter(); m1.merge({"q": 5, "n": {"bois": 9}, "lit": V1.depart, "p": V1.depart + Vector2(1, 0)}); Jeu._ranger(Jeu.MONDES, 77, m1)
	var W := Monde.new(4242); W.poser(Vector2i(600, 600), 4, ""); var m0 := W.exporter(); m0.merge({"q": 12, "n": {"bois": 30}, "lit": W.depart, "p": W.depart + Vector2(0, 1)})
	var j := Jeu.neuf(); j.erase("id"); j.merge({"nom": "Ancien", "c": 3, "inv": {"bois": 55}, "epee": 2, "q": 12, "n": {"bois": 30}, "lit": W.depart, "fr": true, "muet": true, "bois": Donnees.A_MAIN.duplicate()}, true)
	var x := FileAccess.open(Jeu.FICHIER, FileAccess.WRITE); x.store_var({"joueur": j, "monde": m0, "p": m0.p}); x.close(); J._lire(); J._ouvrir(); J._reglages()
	ok("partie de la 0.19 reprise", J.P.id == 1 and J.P.inv.bois == 55 and J.P.q == 12 and J.P.lit == W.depart and J.moi.p == m0.p and J.persos().size() == 1); J.ui.aller("persos"); ok("un personnage à choisir", B.call("p_1").text.contains("Ancien"))
	appuyer.call("p_1"); ok("puis ses deux mondes", J.ui._vue == "monde" and B.call("m_4242").text.contains("13") and B.call("m_77").text.contains("6"))
	# nouveau personnage dans le même monde
	J.ui.reculer(); appuyer.call("nouveau"); J.ui.nom.text = " Bois "; appuyer.call("c_4"); J.changer_langue(); ok("changer de langue garde le prénom écrit", J.ui.nom.text == " Bois "); J.changer_langue(); appuyer.call("valider"); var id2: int = J.P.id
	ok("nouveau départ : gourdin, sac vide, premier objectif", id2 != 1 and J.P.nom == "Bois" and J.P.c == 4 and J.P.q == 0 and J.P.inv == {"graine": 5} and J.possede("hache") < 0 and J.P.lit == null and w().graine == 4242 and w().sol(Vector2i(600, 600)) == 4 and J.P.fr)
	appuyer.call("jouer"); ok("en jeu, gourdin en main", J.actif and Donnees.TOOLS[J.outil].id == "gourdin"); J.P.inv.bois = 3; J.P.q = 2; J.P.lit = w().depart + Vector2(2, 0); J.moi.p = w().depart + Vector2(0, 2); var ou: Vector2 = J.moi.p; J.sortir(); ok("quitter mène au choix du personnage", J.ui._vue == "persos" and J.ui.accueil.visible and B.call("p_%d" % id2) != null)
	J._lire(); J._ouvrir(); ok("relu : toujours lui", J.P.id == id2 and J.P.q == 2 and J.moi.p == ou)
	# il change de monde, puis l'ancien revient là où il était
	J.ui.aller("monde"); appuyer.call("m_77"); ok("autre monde : rien fait encore", w().graine == 77 and J.P.q == 0 and J.P.inv.bois == 3); J.ui.aller("persos"); appuyer.call("p_1")
	ok("l'ancien retrouve sac, monde, lit et place", J.P.id == 1 and J.P.inv.bois == 55 and J.P.epee == 2 and w().graine == 4242 and J.P.q == 12 and J.P.lit == W.depart and J.moi.p == m0.p and Donnees.TOOLS[J.outil].id != "gourdin")
	J.ui.aller("monde"); appuyer.call("m_77"); ok("et son objectif dans son autre monde", J.P.q == 5 and J.P.n.bois == 9 and J.moi.p == m1.p); J._lire(); J._ouvrir(); ok("relu", J.P.id == 1 and w().graine == 77 and J.P.q == 5)
	J.ui.aller("persos"); appuyer.call("p_%d" % id2); ok("le nouveau revient dans le monde 77", w().graine == 77 and J.P.q == 0 and J.P.inv.bois == 3); appuyer.call("m_4242"); ok("et à son objectif du 4242", J.P.q == 2 and J.moi.p == ou)
	# code, recherche abandonnée, fiche, suppression
	appuyer.call("code"); var ch: LineEdit = J.ui.accueil.find_child("champ", true, false); ch.text = "dragn lion koala"; appuyer.call("y_aller"); ch.text = Codes.ecrire(99); appuyer.call("y_aller"); ok("monde par son code", w().graine == 99 and B.call("m_99") != null)
	appuyer.call("hasard"); ok("monde au hasard, liste repliée", not w().graine in [77, 99, 4242] and B.call("tous") != null); appuyer.call("tous"); ok("liste dépliée", J.ui._ordre.all(func(g): return B.call("m_%d" % g) != null))
	J.rejoindre("Bois", "nulle part"); J.ui.reculer(); ok("revenir arrête la recherche", not J._attend and J.reseau._ecoute == null)
	J.ui.aller("monde"); appuyer.call("modifier"); J.ui.nom.text = "Aulne"; appuyer.call("valider"); ok("renommé", J.P.nom == "Aulne" and J.P.id == id2); appuyer.call("modifier"); appuyer.call("supprimer"); ok("supprimer demande deux appuis", J.P.id == id2); appuyer.call("supprimer"); ok("supprimé, l'autre est intact", J.P.id == 1 and J.persos().size() == 1 and J.P.inv.bois == 55)
	J.ui.aller("monde"); appuyer.call("m_4242"); ok("son monde aussi", J.P.q == 12 and not w().modifs.is_empty())
	# appui long sur un monde : confirmation, puis plus rien de lui
	var autre: int = J.P.id + 50; Jeu._ranger(Jeu.PERSOS, autre, {"joueur": J.P, "monde": 77}); J.ui.aller("persos"); J.ui.aller("monde"); J.ui._tous = true; J.ui.aller("monde"); var avant := J.mondes().size(); await att(.1)
	await _appui(B.call("m_77"), .2); ok("appui court : on y va", w().graine == 77 and J.ui._sup == -1); appuyer.call("m_4242"); await att(.1); await _appui(B.call("m_77"), .6); ok("appui long : on demande d'abord", w().graine == 4242 and B.call("supprimer_monde") != null and 77 in J.mondes())
	appuyer.call("garder"); ok("gardé", B.call("supprimer_monde") == null and 77 in J.mondes()); J.ui._sup = 77; J.ui.aller("monde"); appuyer.call("supprimer_monde"); ok("supprimé, les autres restent", not 77 in J.mondes() and J.mondes().size() == avant - 1 and B.call("m_77") == null and w().graine == 4242 and J.P.q == 12 and J.avance(77) == 0)
	ok("un personnage n'y retourne pas tout seul", not Jeu._relire(Jeu.PERSOS + str(autre)).has("monde")); DirAccess.remove_absolute(Jeu.PERSOS + str(autre))
	J.ui._sup = 4242; J.ui.aller("monde"); appuyer.call("supprimer_monde"); ok("le monde ouvert aussi : on passe à un autre, le sac suit", w().graine != 4242 and not 4242 in J.mondes() and J.P.inv.bois == 55); J._lire(); J._ouvrir(); ok("relu", w().graine != 4242 and J.P.inv.bois == 55)
	for i in 9: J.supprimer_monde(w().graine)
	ok("le dernier : un monde tout neuf", J.mondes().size() == 1 and J.P.q == 0 and w().modifs.is_empty() and J.supprimer_monde(123456) == false)
	J.ui._ouvrir_atelier(false); for i in 2: appuyer.call("supprimer")
	ok("plus personne : on en crée un", J.ui._vue == "heros" and J.ui._creer and B.call("supprimer") == null and not J.ui.reculer()); appuyer.call("valider"); ok("sans prénom", J.P.nom == J.tr("Promeneur") and J.ui._vue == "monde")
	vider.call(); J.P = P0; J.w = W0; J._carnets = {}; J._avances = {}; J._reglages(); J.rendu.charger(W0); J.entrer("Essai"); J.moi.p = w().depart
## Le téléphone tourne pendant qu'un menu est ouvert ; aucun bouton ne sort de l'écran ni n'en recouvre un autre
func tourner() -> void:
	if not J.actif: J.entrer("Essai")
	var taille := root.size; var avant: Dictionary = J.P.inv.duplicate(); J.P.inv = {"navet": 3, "bois": 200, "pierre": 50, "laine": 2, "poudre": 9, "petale": 4}; var pv: Array = J.P.pouvoirs; var po: String = J.P.pouvoir; J.P.pouvoirs = ["sanglier"]; J.P.pouvoir = "sanglier"; J.ui.panneau.visible = false; J.ui.rafraichir()
	for t in [Vector2i(360, 720), Vector2i(360, 800), Vector2i(640, 360), Vector2i(800, 360), Vector2i(480, 360)]:
		root.size = t; await process_frame; var e := Rect2(Vector2.ZERO, t); var B: Array = J.ui.touches.filter(func(b): return b.is_visible_in_tree() and not b in J.ui.outils); var faux := []
		var O: Array = J.ui.outils; var col: bool = O.all(func(b): return b.global_position.x == O[0].global_position.x); ok("outils %s" % ("en colonne à gauche" if t.x > t.y else "en bas"), col == (t.x > t.y) and (not col or O[0].global_position.x < 20))
		for b in O: for q in [J.ui.vie, J.ui.l_quete, J.ui.res, J.ui.boss, J.ui.f_dire, J.ui.b_tourne] + B: if Rect2(b.global_position, b.size).intersects(Rect2(q.global_position, q.size.max(Vector2(130, 20)) if q in [J.ui.vie, J.ui.res] else q.size)): faux.append([b.name, "sur", q])
		for b in B: if Rect2(J.ui.b_tourne.position, J.ui.b_tourne.size).grow(-4).intersects(Rect2(b.global_position, b.size)): faux.append(["icône", b.name])
		for b in B + J.ui.outils: if not e.encloses(Rect2(b.global_position, b.size)): faux.append(b.name)
		for i in B.size(): for j in i: if B[i].position.distance_to(B[j].position) < 200 and (B[i].position + B[i].size / 2).distance_to(B[j].position + B[j].size / 2) < (B[i].size.x + B[j].size.x) / 2: faux.append([B[i].name, B[j].name])
		for n in ["sac", "heros", "partie", "outils", "fiche", "batir", "teintes", "etabli", "vestiaire", "persos", "atelier", "monde"]:
			var accueil: bool = n in ["persos", "atelier", "monde"]; J.ui.accueil.visible = accueil; J.ui.panneau.visible = not accueil
			match n:
				"sac": J.ui.ouvrir_sac(true, "objets")
				"heros", "partie": J.ui.ouvrir_sac(true, n)
				"outils": J.ui.ouvrir_outils(0)
				"fiche": J.ui.ouvrir_fiche("hache")
				"batir": J.ui.ouvrir_batir()
				"teintes": J.ui.ouvrir_teintes("toit")
				"etabli": J.ui.ouvrir_etabli("cuisine")
				"vestiaire": J.ui.ouvrir_vestiaire(true)
				"atelier": J.ui._ouvrir_atelier(false)
				"persos", "monde": J.ui.aller(n)
			for sens in [t, Vector2i(t.y, t.x), t]: root.size = sens; for i in 3: await process_frame
			var l: float = (J.ui.accueil if accueil else J.ui.panneau).get_child(-1).get_child(0).get_child(0).size.x; if l > t.x: faux.append([n, l])
		J.ui.panneau.visible = false; J.ui.accueil.visible = false; ok("écran %s : tout est à sa place %s" % [t, faux], faux.is_empty())
	root.size = Vector2i(800, 360); J.ui.accueil.visible = true; J.ui.aller("monde"); for i in 3: await process_frame
	J.ui.accueil.get_child(0).ensure_control_visible(J.ui.village); await process_frame; J.ui.village.grab_focus(); J.ui.decaler(200); var vu := J.ui.village.get_global_rect().end.y; J.ui.decaler(200); ok("le champ reste au-dessus du clavier", vu <= 160 and J.ui.village.get_global_rect().end.y == vu); J.ui.decaler(0); ok("clavier fermé : page remise", J.ui.accueil.position.y == 0); J.ui.village.release_focus(); J.ui.accueil.visible = false
	# icône grise de rotation : téléphone penché, droit, à plat, retourné
	var U := J.ui; root.size = Vector2i(360, 720); await process_frame; U.pencher(Vector3(9.8, 0, 0), .1); U.pencher(Vector3(9.8, 0, 0), .5); ok("icône : attend la rotation automatique", not U.b_tourne.visible); U.pencher(Vector3(9.8, 0, 0), 1); ok("icône de rotation", U.b_tourne.visible and U._vers == DisplayServer.SCREEN_LANDSCAPE)
	U.b_tourne.pressed.emit(); ok("appui : elle s'en va, réglage automatique gardé", not U.b_tourne.visible and J.P.ecran == 0); U.pencher(Vector3(9.8, 0, 0), 1); ok("elle ne revient pas aussitôt", not U.b_tourne.visible); U.pencher(Vector3(0, 9.8, 0), .1)
	for a in [Vector3(0, 9.8, 0), Vector3(0, 1, 9.7), Vector3(0, -9.8, 0), Vector3.ZERO]: for i in 3: U.pencher(a, 1); ok("pas d'icône : %s" % a, not U.b_tourne.visible)
	for i in 3: U.pencher(Vector3(-9.8, 0, 0), 1)
	ok("couché de l'autre côté", U.b_tourne.visible and U._vers == DisplayServer.SCREEN_REVERSE_LANDSCAPE); for i in 8: U.pencher(Vector3(-9.8, 0, 0), 1)
	ok("elle s'en va seule", not U.b_tourne.visible); root.size = Vector2i(800, 360); await process_frame; for i in 3: U.pencher(Vector3(9.8, 0, 0), 1)
	ok("remettre debout", U.b_tourne.visible and U._vers == DisplayServer.SCREEN_PORTRAIT); J.P.ecran = 2; J._ecran = 2; U.b_tourne.pressed.emit(); ok("le réglage suit", J.P.ecran == 1); J.P.ecran = 0; J._reglages(); U.pencher(Vector3.ZERO, 1)
	# zoom
	for i in Donnees.ZOOMS.size(): J.P.zoom = i; J._reglages(); await att(.9); var R := J.rendu; ok("%s (%.1f)" % [Donnees.ZOOMS[i][0], R.cam.position.distance_to(Vector3(J.moi.p.x, 0, J.moi.p.y))], absf(R._zoom - Donnees.ZOOMS[i][1]) < .02 and Langue.EN.has(Donnees.ZOOMS[i][0]))
	J.ui.ouvrir_sac(true, "partie"); var z: Control = J.ui.panneau.find_child("zoom", true, false); ok("zoom au plus loin : plus de +", z.get_child(2).disabled and not z.get_child(0).disabled); for i in 2: z.get_child(0).pressed.emit()
	ok("zoom remis", J.P.zoom == 2 and z.get_child(1).text == "Zoom : normal"); J.ui.panneau.visible = false; J.P.zoom = 77; J._reglages(); ok("zoom abîmé corrigé", J.P.zoom == 4); J.P.zoom = 2; J._reglages()
	for i in 3: J.changer_ecran()
	ok("sens de l'écran : trois choix", J.P.ecran == 0 and Interface.ECRANS.all(func(x): return Langue.EN.has(x))); J.P.inv = avant; J.P.pouvoirs = pv; J.P.pouvoir = po; J.ui.rafraichir(); root.size = taille; await process_frame
## Bouton retour du téléphone : menu, sauvegarder, puis deuxième appui pour quitter
func retour() -> void:
	var appui := func(): J.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	if J.actif: J.sortir()
	appui.call(); ok("accueil : demande un deuxième appui", J.ui.l_etat.visible and J.ui.l_etat.text == Jeu.ENCORE); J.ui.aller("monde"); appui.call(); ok("retour : du monde au personnage", J.ui.accueil.visible and J.ui._vue == "persos"); J.ui._ouvrir_atelier(false); appui.call(); ok("retour : de la fiche au monde", J.ui._vue == "monde"); J.entrer("Essai")
	var bouton := func(t: String): for bt in J.ui.panneau.find_children("*", "Button", true, false): if J.tr(bt.text) == t and not bt.is_queued_for_deletion(): bt.pressed.emit()
	var ecrit := func(): return FileAccess.open(Jeu.FICHIER, FileAccess.READ).get_var().joueur.inv.get("bois", 0)
	J.ui.panneau.visible = false; J.ui.ouvrir_sac(); appui.call(); ok("retour ferme le sac", J.actif and not J.ui.panneau.visible); appui.call(); ok("retour ouvre le menu", J.actif and J.ui.panneau.visible)
	J.P.inv.bois = 71; bouton.call("Save"); ok("menu : sauvegardé", ecrit.call() == 71 and J.actif and not J.ui.panneau.visible and J.ui.l_dire.text == "Game saved.")
	appui.call(); bouton.call("Resume"); ok("menu : reprendre", J.actif and not J.ui.panneau.visible); appui.call(); J.P.inv.bois = 72; appui.call(); ok("deux retours : sauvegarde et quitte", ecrit.call() == 72 and not J.actif)
## Vêtements : fleurs, couture, teinture, armure cachée ou montrée, copains, sauvegarde
func habits() -> void:
	if not J.actif: J.entrer("Essai")
	J.ui.panneau.visible = false; J._spawn = 999; J.betes.clear(); J.moi.ko = 0.0; J.moi.forme = ""; outil("epee"); J.P.vetements = {}; J.P.habit = "tunique"; J.P.bonnet = "pointu"; J.P.equip = {}; J.P.inv = {"bois": 60, "graine": 9}; J.moi.p = w().depart; var U := J.ui
	var bouton := func(n: String) -> Button:
		for b in U.panneau.find_children(n, "Button", true, false): if not b.is_queued_for_deletion(): return b
		return null
	var clic := func(n: String):
		var b: Button = bouton.call(n); if b and not b.disabled: b.pressed.emit()
		await process_frame; await process_frame
	var noms := Donnees.HABITS.keys() + Donnees.BONNETS.keys(); var unique := {}; for k in noms: unique[k] = 1
	ok("listes : noms uniques, numéros transmissibles", unique.size() == noms.size() and Donnees.HABITS.size() <= 32 and Donnees.BONNETS.size() <= 32 and Donnees.TEINTURES.size() <= 15); ok("vêtements traduits", (Donnees.HABITS.values() + Donnees.BONNETS.values()).all(func(x): return Langue.EN.has(x.n)))
	var c := vide(); w().poser(c, 0, "fleur"); pres(c); await frapper(1); ok("fleur cueillie", J.P.inv.get("petale", 0) > 0 and w().brut(c) == "tige"); w().t += 250; ok("elle repousse", w().objet(c) == "fleur"); w().poser(c, 0, ""); await _maison(V(-3, -3)); c = V(-2, -2); pres(c)
	outil("metier"); J.construire(c); ok("métier posé", w().objet(c) == "metier"); outil("epee"); J._recharge = 0; J.agir(); await process_frame; await process_frame; ok("vestiaire ouvert", U._vest != null and bouton.call("v_lapin") != null)
	await clic.call("v_lapin"); ok("essayé, pas porté", J.P.bonnet == "pointu" and U._essai.bonnet == "lapin" and bouton.call("coudre").disabled and U._mannequin.m[1].mesh == Modeles.maillage("tete>b_lapin", Donnees.BONNETS.lapin.c)); J.coudre("bonnet", "lapin"); ok("sans laine, rien", not J.P.vetements.has("lapin"))
	J.P.inv.merge({"laine": 99, "petale": 4, "bois": 60, "pierre": 20, "graine": 20, "poudre": 9, "oeuf": 2, "lait": 2, "champignon": 2, "etoile": 5}, true); U.rafraichir(); await process_frame; await process_frame; await clic.call("coudre"); ok("bonnet lapin cousu et porté", J.P.bonnet == "lapin" and J.P.inv.laine == 97 and J.P.n.couture == 1)
	await clic.call("c_5"); ok("teint", J.teinture("lapin") == 5 and J.P.inv.petale == 2); await clic.call("c_5"); ok("même teinte : gratuit", J.P.inv.petale == 2); await att(.1); var R: Dictionary = J.rendu._persos[J.moi.id]; ok("visible sur la tête", R.tete.mesh == Modeles.maillage("tete>b_lapin", Donnees.TEINTURES[4]))
	await clic.call("c_0"); ok("couleur d'origine offerte", J.teinture("lapin") == 0 and J.P.inv.petale == 2); J.P.inv.petale = 20
	for g in Jeu.GARDE_ROBE:
		await clic.call("o_" + g); for k in Jeu.GARDE_ROBE[g]: J.P.inv.petale = 9; await clic.call("v_" + k); await clic.call("coudre")
	ok("tout cousu par les vrais boutons", noms.all(func(k): return J.a_vetement("habit" if Donnees.HABITS.has(k) else "bonnet", k)) and J.P.habit == "cape" and J.P.bonnet == "etoile")
	J.P.habit = "pyjama_raye"; J.P.bonnet = "ours"; J.P.equip = {"plastron": 2, "casque": 1, "sabots": 1}; ok("armure cachée, qui protège encore", J.tenue() & 63 == 0 and J.bonus("pare") > .4); U.rafraichir(); await process_frame; await process_frame; await clic.call("armure"); ok("armure montrée", J.P.armure_vue and J.tenue() & 63 == 2 | 1 << 2 | 1 << 4); J.P.armure_vue = false
	J.P.bonnet = "pointu"; ok("casque visible si aucun bonnet choisi", J.tenue() >> 2 & 3 == 1); J.P.bonnet = "ours"; J.P.vetements.ours = 3; await att(.1); var eq: int = J.moi.equip; J.P.pouvoirs = ["sanglier"]; J.P.pouvoir = "sanglier"; U.panneau.visible = false; J.transformer(); await att(.1); ok("bonnet sur le sanglier", R.animal.bonnet.mesh == Modeles.maillage("b_ours", Donnees.TEINTURES[2])); J.transformer()
	for x in [-1, 1 << 40, 0x7fffffff]: Rendu.mailles_habit(x, "#ffffff")
	ok("nombre reçu abîmé : sans danger", true); J.sauver(); J.P.habit = "tunique"; J.P.vetements = {}; J._lire(); J.rendu.charger(w()); ok("vêtements sauvés", J.P.habit == "pyjama_raye" and J.P.vetements.ours == 3 and J.tenue() == eq)
	U.ouvrir_sac(false, "heros"); await clic.call("vestiaire"); ok("depuis le sac : se changer seulement", U._vest != null and bouton.call("v_renard") != null and bouton.call("c_1") == null); await clic.call("v_renard"); ok("changé", J.P.bonnet == "renard"); U.panneau.visible = false; await att(.1); ok("mannequin au repos", U._mannequin.v.render_target_update_mode == SubViewport.UPDATE_DISABLED); J._spawn = 0
## Défilé : tous les vêtements, de face puis de dos, puis les écrans
func photos_habits() -> void:
	var dessin := func(n: String): print("  ", n, " : triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " appels ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	J.entrer("Stroller"); J._spawn = 999; J.P.q = 18; w().t = 60; Ciel.forcee = 0; J.P.inv = {"laine": 7, "petale": 6, "bois": 20, "pierre": 9, "navet": 3, "lait": 1}
	for y in range(-9, 9): for x in range(-9, 10): if w().sol(V(x, y)) != 1 and w().objet(V(x, y)) != "": w().poser(V(x, y), 0, "")
	J.P.c = 1; w().poser(V(4, 1), 0, "metier"); J.moi.p = w().depart + Vector2(0, 1.5); J.ui.f_dire.visible = false; J.ui.rafraichir(); await photo("v_seul"); dessin.call("seul"); var H := Donnees.HABITS.keys(); var B := Donnees.BONNETS.keys(); var D := Vector2(1, 1).normalized(); var L := Vector2(1, -1).normalized(); J.rendu.cam.fov = 13
	for i in 14: J.P.vetements = {}; J.autres[i + 2] = {"id": i + 2, "nom": "", "c": i % 6, "p": w().depart + L * (i % 5 - 2) * 1.15 + D * (i / 5 - 1) * 1.5, "a": PI / 4, "epee": 0, "equip": J.tenue(H[i % 10], B[i]), "marche": false, "coup": 0.0, "touche": false, "ko": false, "forme": "", "roule": 0.0, "fonce": 0.0}
	J.moi.p = w().depart + Vector2(3, 3); await photo("v_face"); dessin.call("avec 14 copains"); for j in J.autres.values(): j.a = PI * 1.25
	await photo("v_dos"); J.autres.clear(); J.P.vetements = {"lapin": 13, "nuit": 0, "ours": 0, "pyjama_raye": 0, "pyjama_etoile": 0, "sanglier": 0}; J.P.habit = "pyjama_etoile"; J.P.bonnet = "sanglier"; J.P.equip = {"casque": 1}; J.rendu.cam.fov = 24; J.changer_langue()
	J.ui.ouvrir_vestiaire(true); await photo("v_metier"); J.ui._onglet = "habit"; J.ui._essayer("habit", "robe"); await photo("v_tenues"); J.ui.ouvrir_vestiaire(false); await photo("v_sac"); J.ui.panneau.visible = false; J.P.pouvoirs = ["sanglier"]; J.P.pouvoir = "sanglier"; J.P.bonnet = "lapin"; J.transformer(); J.rendu.horizon = true; J.moi.a = .6; await att(2); J.ui.f_dire.visible = false; await photo("v_forme")
	root.size = Vector2i(1600, 720); J.ui.ouvrir_vestiaire(true); await photo("v_couche")
## Barre de cinq cases, appui long, inventaire, et outils qui évoluent
func outils() -> void:
	if not J.actif: J.entrer("Essai")
	J.ui.panneau.visible = false; J._spawn = 999; J.betes.clear(); w().animaux.clear(); J.moi.ko = 0.0; J.moi.forme = ""; var eq: Dictionary = J.P.equip; var ep: int = J.P.epee; var inv: Dictionary = J.P.inv; var xp: Dictionary = J.P.xp; var t0: float = w().t; J.P.equip = {}; J.P.epee = 0; J.P.inv = {"graine": 30}; J.P.barre = Donnees.BARRE_OUTILLEE.duplicate(); J.P.piece = ""; outil("epee"); J.ui.rafraichir()
	var C := func(i: int) -> Vector2: return J.ui.outils[i].get_global_rect().get_center()
	var id := func() -> String: return Donnees.TOOLS[J.outil].id
	ok("cinq cases", J.ui.outils.size() == 5); doigt(0, C.call(0), true); doigt(0, C.call(0), false); ok("appui court : hache en main", id.call() == "hache"); await att(.1); ok("hache de bois visible", Donnees.LAMES[J.moi.epee] == "hache0")
	doigt(0, C.call(1), true); glisse(0, C.call(1) + Vector2(60, 0), Vector2(60, 0)); await att(.6); doigt(0, C.call(1) + Vector2(60, 0), false); ok("doigt parti : rien", id.call() == "hache" and not J.ui.panneau.visible)
	doigt(0, C.call(1), true); await att(.25); ok("pas encore long", not J.ui.panneau.visible); await att(.35); ok("appui long : choix d'outil", J.ui.panneau.visible and bouton("c_graine") != null and bouton("c_baton").disabled and J._barre < 0); doigt(0, C.call(1), false); await process_frame
	bouton("c_graine").pressed.emit(); ok("outil rangé et pris", J.P.barre[1] == "graine" and id.call() == "graine" and not J.ui.panneau.visible); J.ranger_outil(0, "graine"); ok("échange de cases", J.P.barre[0] == "graine" and J.P.barre[1] == "hache" and J.P.barre.size() == 5)
	J.P.piece = "mur"; J.sauver(); J.P.barre = []; J.P.piece = ""; J._lire(); ok("barre sauvée", J.P.barre[0] == "graine" and J.P.piece == "mur"); J.P.barre = ["epee", "epee", 3, "x", "houe"]; J.P.piece = "x"; J.sauver(); J._lire(); ok("barre abîmée : remise à neuf", J.P.barre == Donnees.BARRE_OUTILLEE and J.P.piece == ""); J._ouvrir(); J.betes.clear()
	# case Bâtir
	J.ui._rayon = "meuble"; J.toucher_case(4); ok("Bâtir : le menu", J.ui.panneau.visible and bouton("b_lit") != null); J.choisir_piece("table"); ok("pièce en main", id.call() == "table"); J.toucher_case(0); J.toucher_case(4); ok("Bâtir reprend la pièce", id.call() == "table" and not J.ui.panneau.visible); J.toucher_case(4); ok("retoucher : le menu", J.ui.panneau.visible); await process_frame; bouton("demonter").pressed.emit(); ok("démonter", id.call() == "marteau"); J.choisir_piece("mur"); J.toucher_case(4); ok("retoucher : couleurs", J.ui.panneau.visible and J.ui.panneau.find_child("t_1", true, false) != null); J.ui.panneau.visible = false
	# bon outil, niveaux
	for k in [["hache", "arbre", "souche"], ["pioche", "rocher", "gravats"]]:
		for n in 4:
			var a := trouver(k[1]); pres(a); J.P.equip = {k[0]: n}; J.P.inv = {}; J._coups.clear(); outil("epee"); await frapper(2); ok("l'épée n'abat pas : " + k[1], w().objet(a) == k[1] and not J._coups.has(a)); outil(k[0]); var hp: int = Donnees.OBJ[k[1]].hp; var coups := ceili(hp / float(n + 1)); await frapper(coups - 1); var tient: bool = w().objet(a) == k[1]; await frapper(1); ok("%s niveau %d : %d coups, butin" % [k[0], n, coups], tient and w().objet(a) == k[2] and J.P.inv.values()[0] >= 2 + n)
	outil("epee"); J.ui._msg = 0; J.ui.f_dire.visible = false; var r := trouver("arbre"); pres(r); await frapper(1); ok("le jeu dit quel outil prendre", J.ui.l_dire.text == J.tr("Il faut ta %s : touche-la, en bas.") % "axe")
	# houe : laboure, sème, récolte ; la zone grandit
	var o := V(-3, 4); var avant: Dictionary = w().modifs.duplicate(true); outil("houe"); J.P.equip = {}; J.P.inv = {"graine": 30}
	var sol := func(t: int, k: String) -> int:
		var q := 0
		for y in range(-5, 6): for x in range(-5, 6): if w().sol(o + Vector2i(x, y)) == t and w().objet(o + Vector2i(x, y)) == k: q += 1
		return q
	for n in 4:
		for y in range(-5, 6): for x in range(-5, 6): w().poser(o + Vector2i(x, y), 0, "")
		J.P.equip.houe = n; J.moi.p = Monde.centre(o) + Vector2(0, .95); J.moi.a = PI
		var g0: int = J.P.inv.graine; await frapper(1); var l: int = sol.call(2, ""); await frapper(1); var s: int = sol.call(2, "navet"); var att_: int = [1, 3, 6, 9][n]; var g1: int = J.P.inv.graine; w().t += 80; await frapper(1); ok("houe %d : %d cases labourées, semées, récoltées (%d, %d, %d, %d, %d)" % [n, att_, l, s, g0 - g1, sol.call(2, ""), J.P.inv.get("navet", 0)], l == att_ and s == att_ and g0 - g1 == att_ and sol.call(2, "") == att_ and J.P.inv.navet >= att_)
	w().poser(o, 0, "malle"); outil("houe"); await frapper(1); ok("la houe ouvre les coffres", w().objet(o) == "malle_ouverte"); var m := Betes.nouvelle("kobold", J.devant(.7)); J.betes.append(m); await frapper(1); ok("la houe se défend", m.hp == m.maxi - 1); J.betes.clear()
	# combat : la hache frappe aussi fort, moins vite ; bâton de givre
	J.P.equip = {"hache": 2, "baton": 3}; outil("hache"); m = Betes.nouvelle("kobold", J.devant(.7)); J.betes.append(m); J.P.xp = {}; await frapper(1); ok("hache contre monstre", m.hp == m.maxi - 3 and J._recharge > .4); J.betes.clear(); J.rendu.charger(w())
	outil("baton"); J.moi.p = w().depart; J.moi.a = 0.0; J.moi.souffle = 100.0; m = Betes.nouvelle("kobold", J.moi.p + Vector2(0, 3)); J.betes.append(m); J._sort = 0; await frapper(1); await att(.5); ok("bâton de givre : 5 dégâts", m.hp == m.maxi - 5); J.betes.clear()
	await gourdin()
	# fiches et modèles
	for f in Donnees.MAINS: J.ui.ouvrir_fiche(f); var M: Dictionary = Donnees.MAINS[f]; ok("fiche, modèles, recettes : " + f, M.img.size() == (1 if f == "gourdin" else 4) and M.img.all(func(x): return x == "" or (x in Donnees.LAMES and J.ui.img.has(x))) and (f == "gourdin" or [1, 2, 3].all(func(n): return Donnees.recette(f, n).img == M.img[n])))
	J.P.inv = {"bois": 3, "potion": 1, "cloche": 1}; J.ui.panneau.visible = false; J.ui.ouvrir_sac(); ok("inventaire à part", bouton("f_hache") != null and bouton("o_plats") != null and J.ui.panneau.find_child("vol_bruits", true, false) == null); bouton("p_partie").pressed.emit(); await process_frame; ok("page des réglages", J.ui.panneau.find_child("vol_bruits", true, false) != null); J.ui.ouvrir_sac(true, "heros"); await process_frame; ok("page du héros", bouton("vestiaire") != null); J.ui.panneau.visible = false
	w().modifs = avant; w()._blocs.clear(); J.rendu.charger(w()); J.P.equip = eq; J.P.epee = ep; J.P.inv = inv; J.P.xp = xp; w().t = t0; J.P.piece = ""; J._spawn = 0; outil("epee"); J.ui.rafraichir()
## Armes, outils et armures : des objets à part, qui s'usent et se réparent
func usure() -> void:
	if not J.actif: J.entrer("Essai")
	J.ui.panneau.visible = false; J._spawn = 999; J.betes.clear(); J.moi.forme = ""; J.moi.ko = 0.0; var P0: Dictionary = J.P.duplicate(true); J.P.merge({"equip": {}, "usure": {}, "epee": 0, "bois": Donnees.A_MAIN.duplicate(), "inv": {"givre": 90, "aulne": 90, "poudre": 90, "pierre": 300, "bois": 300, "defense": 2}, "xp": {}, "plat": ""}, true)
	ok("pièces : chiffres pour chacune", Donnees.RECETTES.filter(func(r): return r.has("f")).all(func(r): return Donnees.SOLIDITE[r.f][r.niv] > 0 and Donnees.pieces(r.f).any(func(x): return x.niv == r.niv)))
	J.fabriquer(Donnees.recette("hache", 3)); ok("hache de givre sans passer par les autres", J.possede("hache") == 3); J.fabriquer(Donnees.recette("hache", 1)); ok("hache de pierre en plus : la meilleure reste en main", J.possede("hache") == 3 and J.a_piece("hache", 1) and not J.a_piece("hache", 2)); var b0: int = J.P.inv.pierre; J.fabriquer(Donnees.recette("hache", 1)); ok("pas deux fois la même", J.P.inv.pierre == b0)
	J.ui.ouvrir_sac(false, "objets"); ok("trois haches dans le sac", bouton("f_hache") != null and bouton("f_hache_0") != null and bouton("f_hache_1") != null); J.ui.ouvrir_fiche("hache"); bouton("t_1").pressed.emit(); await process_frame; await process_frame; ok("on change de hache", J.possede("hache") == 1 and J.a_piece("hache", 3) and bouton("t_3") != null and bouton("t_1") == null); J.ui.panneau.visible = false
	outil("hache"); var S: int = Donnees.SOLIDITE.hache[1]; J.P.usure.hache1 = S - 2; for i in 2: var a := trouver("arbre"); pres(a); await frapper(1)
	ok("usée coup après coup, puis cassée", J.casse("hache") and J.P.usure.hache1 == S and J.valeur("hache", "force") == 1 and J.valeur("hache", "plus") == 0 and J.valeur("hache", "img") == "hache"); await process_frame; ok("barre d'usure en bas", J.ui.outils[J.P.barre.find("hache")].usure == 1.0)
	var ar := trouver("arbre"); pres(ar); J._coups.clear(); await frapper(1); ok("cassée : elle frappe comme un gourdin", J._recharge > .6 and J._coups.get(ar) == 1 and J.P.usure.hache1 == S); J._coups.clear()
	J.ui.ouvrir_etabli("armurerie"); ok("pas à l'armurerie", bouton("q_hache") == null); J.ui.panneau.visible = false; J.ui.ouvrir_etabli("forge"); ok("réparation : un quart du prix", J.prix_reparer(Donnees.recette("hache", 1)) == {"bois": 1, "pierre": 2}); b0 = J.P.inv.pierre; bouton("q_hache").pressed.emit(); await process_frame; await process_frame; ok("réparée à la forge", J.usure("hache", 1) == 0 and J.P.inv.pierre == b0 - 2 and bouton("q_hache") == null and J.valeur("hache", "force") == 2); J.ui.panneau.visible = false
	J.fabriquer(Donnees.recette("casque", 2)); J.fabriquer(Donnees.recette("plastron", 1)); ok("armure sur soi", is_equal_approx(J.bonus("pare"), .45)); J.P.usure.casque2 = Donnees.SOLIDITE.casque[2] - 1; J.moi.pv = 100; J.moi.inv = 0; J._blesser(20, J.moi.p + Vector2.UP); ok("un coup reçu l'use", J.casse("casque") and J.P.usure.plastron1 == 1 and is_equal_approx(J.bonus("pare"), .25)); ok("le trophée du boss n'est pas redemandé", not J.prix_reparer(Donnees.recette("casque", 2)).has("defense")); J.moi.rec = Vector2.ZERO
	J.ui.ouvrir_fiche("plastron"); bouton("t_1").pressed.emit(); await process_frame; await process_frame; ok("armure enlevée, toujours à soi", J.possede("plastron") == 0 and J.a_piece("plastron", 1) and J.bonus("pare") == 0); J.equiper("plastron", 1); J.ui.panneau.visible = false
	J.fabriquer(Donnees.recette("baton", 1)); J.P.usure.baton1 = Donnees.SOLIDITE.baton[1]; outil("baton"); J.moi.souffle = 100.0; J._sort = 0; J._recharge = 0; J.agir(); ok("bâton cassé : pas de sort, pas de fatigue", J.rendu._traits.is_empty() and J.moi.souffle == 100.0)
	outil("gourdin"); for i in 3: J.user("gourdin"); J.user("houe")
	ok("gourdin et houe de bois : jamais usés", not J.P.usure.has("gourdin0") and not J.P.usure.has("houe0")); J.P.usure.epee0 = 30; J.ui.ouvrir_sac(false, "objets"); ok("outil de bois : réparé dans le sac", bouton("q_epee0") != null); bouton("q_epee0").pressed.emit(); ok("comme neuf", J.usure("epee", 0) == 0); J.ui.panneau.visible = false
	J.P.usure.merge({"x": 1, "hache9": 2, 3: 4, "hache2": "a"}); J.sauver(); var eq: Dictionary = J.P.equip.duplicate(); J.P.usure = {}; J.P.equip = {}; J._lire(); ok("sauvé, sans les erreurs %s" % J.P.usure, J.P.equip == eq and J.P.usure.has("hache3") and J.P.usure.has("casque2") and not J.P.usure.has("x") and not J.P.usure.has("hache9") and not J.P.usure.has("hache2"))
	J.P.usure = {}; J.P.equip = {"hache": 2}; ok("partie d'avant : équipement gardé, comme neuf", J.a_piece("hache", 2) and J.usure("hache", 2) == 0); J.equiper("hache", 0); J.equiper("hache", 2); ok("et gardé en changeant", J.possede("hache") == 2); J.P = P0; J._ouvrir(); J.betes.clear(); J._spawn = 0; outil("epee"); J.ui.rafraichir()
func photos_usure() -> void:
	J.entrer("Stroller"); J._spawn = 999; J.P.q = 30; J.changer_langue(); J._ev = "x"; J._veille = 9999; w().t = 60; J.P.inv = {"givre": 9, "aulne": 9, "poudre": 9, "pierre": 50, "bois": 50}; J.P.usure = {"hache1": 60, "hache3": 20, "epee1": 130, "casque1": 40, "plastron1": 10, "pioche1": 0}; J.P.equip = {"hache": 1, "pioche": 1, "casque": 1, "plastron": 1}; J.P.epee = 1; outil("hache"); J.ui.rafraichir(); await att(1); J.ui.f_dire.visible = false; await photo("u_jeu")
	J.ui.ouvrir_sac(false, "objets"); await photo("u_sac"); J.ui.ouvrir_fiche("hache"); await photo("u_fiche"); J.ui.ouvrir_etabli("forge"); await photo("u_forge")
## Argent : ce que chaque marchand reprend, prix, achats, et personne ne s'enrichit en revendant au même
func argent() -> void:
	if not J.actif: J.entrer("Essai")
	var P0: Dictionary = J.P.duplicate(true); var d0: String = w().difficulte; J._spawn = 999; J.betes.clear(); J.moi.ko = 0.0; J.P.merge({"equip": {}, "usure": {}, "epee": 0, "bois": Donnees.A_MAIN.duplicate(), "inv": {}, "vetements": {}}, true); var E := Donnees.ETALS
	ok("chaque marchand reprend des objets qui ont un prix", E.values().all(func(x): return x.achete.size() > 0 and x.achete.all(func(k): return Donnees.ITEMS.has(k) and J.valeur_de(k) >= 1))); ok("pas les trophées des boss, ni les glands", ["defense", "couronne", "pilon", "gland"].all(func(k): return J.valeur_de(k) == 0 and E.values().all(func(x): return not k in x.achete)))
	for d in Donnees.DIFFICULTES:
		w().difficulte = d; var faux := []
		for g in E: for b in 4: for o in E[g].trocs: if o.get("b", b) == b: var p := ceili(J.valeur_de(o.donne[0]) * Donnees.VENTE * o.donne[1]); if p <= 0 or p <= o.donne[1] * J.prix_vente(o.donne[0]): faux.append(o)
		for r in Donnees.RECETTES:
			if r.has("f"): if J.prix_piece(r) * 2 >= J._tarif(r.cost).gland: faux.append(r.n)
			if r.has("f"): continue
			var achat := 0; for k in r.cost: achat += J.cout(r.cost)[k] * Donnees.VALEURS[k] * Donnees.VENTE
			if r.donne[1] * J.prix_vente(r.donne[0]) > achat: faux.append(r.n)
		ok("%s : acheter puis revendre ne rapporte rien %s" % [d, faux], faux.is_empty())
	w().difficulte = d0; J.P.inv = {"navet": 10, "bois": 50, "soupe": 1}; J.ui._vend = false; J.ui.ouvrir_troc("vivres", 0); bouton("v_vendre").pressed.emit(); await process_frame; await process_frame; ok("onglet Vendre : seulement ce qui l'intéresse", bouton("v1_navet") != null and bouton("v1_bois") == null and bouton("v1_soupe") == null)
	bouton("v1_navet").pressed.emit(); await process_frame; await process_frame; ok("un navet vendu", J.glands() == 3 and J.P.inv.navet == 9); bouton("vt_navet").pressed.emit(); await process_frame; await process_frame; ok("tous vendus", J.glands() == 30 and J.P.inv.navet == 0 and bouton("v1_navet") == null); J.vendre("bois", 5, "vivres"); ok("le bois, non", J.glands() == 30 and J.P.inv.bois == 50)
	bouton("v_acheter").pressed.emit(); await process_frame; await process_frame; var o: Dictionary = J.offres("vivres", 0)[0]; J.P.inv = {"gland": o.cost.gland}; J.troquer(o, "vivres", 0); ok("acheté avec des glands", J.glands() == 0 and J.P.inv[o.donne[0]] == mini(o.donne[1], 10)); J.troquer(o, "vivres", 0); ok("pas à crédit", J.P.inv[o.donne[0]] == mini(o.donne[1], 10)); J.ui.panneau.visible = false
	J.P.equip = {"hache": 2}; J.P.usure = {"hache1": 0, "hache2": 0, "plastron1": 0}; J.P.inv = {}; var F := J.pieces_a_vendre("armes").map(func(r): return r.img); ok("armes : ce qu'on n'a pas en main %s" % [F], "hache" in F and not "hache2" in F and not "plastron1" in F and J.pieces_a_vendre("armures").size() == 1 and J.pieces_a_vendre("vivres").is_empty())
	var r1: Dictionary = Donnees.recette("hache", 1); var neuf := J.prix_piece(r1); J.P.usure.hache1 = 100; ok("usée, elle vaut moins", J.prix_piece(r1) < neuf); J.ui._vend = true; J.ui.ouvrir_troc("armes", 5); bouton("vp_hache").pressed.emit(); await process_frame; await process_frame; ok("hache vendue", not J.a_piece("hache", 1) and J.a_piece("hache", 2) and J.glands() > 0); J.vendre_piece(Donnees.recette("hache", 2), "armes"); ok("pas celle en main", J.a_piece("hache", 2)); J.vendre_piece(Donnees.recette("epee", 0), "armes"); ok("ni l'épée de bois en main", J.a_piece("epee", 0))
	J.ui.panneau.visible = false; J.ui._vend = false; var ca := V(2, 2); w().bahuts[ca] = true; J.P.inv = {"gland": 12, "bois": 3}; J.tout_ranger(ca); J.ranger_au_coffre(ca, "gland"); ok("les glands restent sur soi", J.glands() == 12 and J.P.inv.bois == 0); w().bahuts.erase(ca); w().reserves.erase(ca); J.P = P0; J._spawn = 0; J.ui.rafraichir()
func photos_argent() -> void:
	J.entrer("Stroller"); J._spawn = 999; J.P.q = 30; J.changer_langue(); J._ev = "x"; J._veille = 9999; w().t = 60; J.P.inv = {"gland": 124, "navet": 7, "oeuf": 1, "lait": 3, "gibier": 10, "pierre": 30}; J.P.usure = {"hache1": 60, "epee1": 0}; J.P.equip = {"hache": 3}; J.ui.ouvrir_troc("vivres", 0); await photo("m_acheter"); J.ui._vend = true; J.ui.ouvrir_troc("vivres", 0); await photo("m_vendre"); J.ui.ouvrir_troc("armes", 5); await photo("m_armes"); J.ui.panneau.visible = false; J.ui.ouvrir_sac(false, "objets"); await photo("m_sac")
## Nouveau joueur : le gourdin fait tout, puis les outils de bois se fabriquent dans le sac
func gourdin() -> void:
	var P0: Dictionary = J.P.duplicate(true); var id := func() -> String: return Donnees.TOOLS[J.outil].id
	J.P.bois = []; J.P.epee = 0; J.P.equip = {}; J.P.inv = {"graine": 5}; J.P.barre = Donnees.BARRE.duplicate(); J.P.q = 0; J.P.xp = {}; J.outil = 0; J.entrer("Essai"); J._spawn = 999; ok("départ gourdin en main, sans hache, pioche ni épée", id.call() == "gourdin" and Donnees.A_MAIN.all(func(f): return J.possede(f) < 0))
	J.P.q = 2; J.ui.rafraichir(); await att(.1); ok("gourdin visible", Donnees.LAMES[J.moi.epee] == "gourdin" and J.ui.img.has("gourdin"))
	for k in [["arbre", "souche", "bois"], ["rocher", "gravats", "pierre"]]:
		var a := trouver(k[0]); pres(a); J._coups.clear(); var hp: int = Donnees.OBJ[k[0]].hp; await frapper(hp - 1); var tient: bool = w().objet(a) == k[0] and J._recharge > .6; await frapper(1); ok("gourdin : %s en %d coups lents" % [k[0], hp], tient and w().objet(a) == k[1] and J.P.inv.get(k[2], 0) >= 2)
	J.moi.p = w().depart; var m := Betes.nouvelle("korrigan", J.devant(.7)); J.betes.append(m); await frapper(1); ok("gourdin contre monstre : 1 dégât, lent", m.hp == m.maxi - 1 and J._recharge > .6); J.betes.clear()
	J.ui.ouvrir_outils(0); ok("outils pas encore faits : grisés", bouton("c_hache").disabled and bouton("c_epee").disabled and not bouton("c_gourdin").disabled and not bouton("c_houe").disabled)
	J.P.inv = {"bois": 13, "pierre": 20}; J.ui.panneau.visible = false; J.ui.ouvrir_sac(false, "objets"); ok("pas de hache dans le sac", bouton("f_hache") == null and bouton("f_gourdin") != null)
	for r in ["hache0", "pioche0", "epee0"]: bouton("r_" + r).pressed.emit(); await process_frame; await process_frame
	ok("trois outils faits à la main", Donnees.A_MAIN.all(func(f): return J.possede(f) == 0) and J.P.inv.bois == 0 and bouton("r_hache0") == null and bouton("f_hache") != null); ok("rangés en bas, sans trou", J.P.barre == ["epee", "houe", "pioche", "hache", "batir"] and id.call() == "epee")
	J.sauver(); J.P.bois = []; J._lire(); ok("outils de bois sauvés", J.P.bois.size() == 3); J._ouvrir(); J.betes.clear(); J.ui.panneau.visible = false
	var x := FileAccess.open(Jeu.FICHIER, FileAccess.READ); var d: Dictionary = x.get_var(); x.close(); d.joueur.erase("bois"); d.joueur.erase("barre"); d.joueur.equip = {"hache": 2}; x = FileAccess.open(Jeu.FICHIER, FileAccess.WRITE); x.store_var(d); x.close(); J.P.bois = []; J.P.barre = Donnees.BARRE.duplicate(); J._lire()
	ok("partie d'avant la 0.19 : outils et barre gardés", J.possede("hache") == 2 and J.possede("pioche") == 0 and J.possede("epee") == 0 and J.P.barre == Donnees.BARRE_OUTILLEE); J._ouvrir(); J.betes.clear(); J.P.equip = {}
	J.P.bois = []; J.P.inv = {"bois": 9, "pierre": 20}; J.fabriquer(Donnees.recette("epee", 1)); ok("épée de pierre sans passer par le bois", J.possede("epee") == 1); J.P.barre = Donnees.BARRE_OUTILLEE.duplicate()
	var r := trouver("arbre"); pres(r); outil("epee"); J.ui._msg = 0; J.ui.f_dire.visible = false; await frapper(1); ok("sans hache : le jeu parle du gourdin et du sac", J.ui.l_dire.text == J.tr("Prends ton gourdin, ou fabrique le bon outil dans ton sac.")); J.fabriquer(Donnees.recette("epee", 0)); ok("pas de retour au bois", J.possede("epee") == 1)
	J.P = P0; J._coups.clear(); J.ui.rafraichir()
## Images de la barre, du sac, des outils et de leurs niveaux
func photos_outils() -> void:
	J.P.bois = []; J.P.barre = Donnees.BARRE.duplicate(); J.P.inv = {"bois": 9, "graine": 5}; J.changer_langue(); J.entrer("Stroller"); J._spawn = 999; Ciel.forcee = 0; w().t = 60; J.moi.p = w().depart + Vector2(0, 2); J.moi.a = .8; J.ui.f_dire.visible = false; J.ui._msg = 0; J.rendu.horizon = true; await att(2); await photo("g_jeu"); J.rendu.horizon = false; J.ui.ouvrir_sac(false, "objets"); await photo("g_sac"); J.ui.ouvrir_outils(1); await photo("g_choix"); J.ui.panneau.visible = false; J.changer_langue(); J.P.bois = Donnees.A_MAIN.duplicate(); J.P.barre = Donnees.BARRE_OUTILLEE.duplicate()
	J.entrer("Stroller"); J._spawn = 999; J.P.q = 30; J.P.inv = {"bois": 84, "pierre": 40, "graine": 20, "poudre": 9, "navet": 4, "potion": 2, "soupe": 1, "aulne": 3, "cloche": 1, "etoile": 2}; w().t = 60; Ciel.forcee = 0; J.changer_langue(); J.P.epee = 1; J.P.equip = {"hache": 2, "pioche": 1, "houe": 3}; J.P.piece = "mur"; outil("hache"); J.ui.rafraichir()
	J.moi.p = w().depart + Vector2(0, 2); J.moi.a = .8; J.ui.f_dire.visible = false; J.ui._msg = 0; await att(1); await photo("o_jeu"); J.ui.ouvrir_outils(1); await photo("o_choix"); J.ui.ouvrir_sac(true, "objets"); await photo("o_sac"); J.ui.ouvrir_sac(true, "heros"); await photo("o_heros"); J.ui.ouvrir_sac(true, "partie"); await photo("o_partie"); J.ui.ouvrir_batir(); await att(1); await photo("o_batir")
	for f in Donnees.MAINS: J.ui.ouvrir_fiche(f); await photo("o_" + f)
	J.ui.panneau.visible = false; for y in range(-1, 9): for x in range(-5, 6): w().poser(V(x, y), 0, "")
	J.P.equip.houe = 3; outil("houe"); J.moi.p = Monde.centre(V(0, 5)); J.moi.a = PI; J.agir(); await att(.5); J._recharge = 0; J.agir(); w().t += 30; await att(.8); J.ui.f_dire.visible = false; await photo("o_houe")
	J.rendu.horizon = true; J.moi.a = .6; J.moi.p = Monde.centre(V(0, 6)); var L := ["hache0", "hache", "hache2", "hache3", "houe2", "baton2", "baton3", "marteau", "pioche2"]
	for i in L.size(): J.autres[i + 2] = {"id": i + 2, "nom": "", "c": i % 6, "p": J.moi.p + Vector2(i % 3 - 1, -1 - i / 3) * 1.3, "a": .6, "epee": Donnees.LAMES.find(L[i]), "equip": 0, "marche": false, "coup": 0.0, "touche": false, "ko": false, "forme": "", "roule": 0.0, "fonce": 0.0}
	await att(2); await photo("o_mains"); J.autres.clear(); J.rendu.horizon = false; root.size = Vector2i(1600, 720); await att(.3); await photo("o_couche"); J.ui.ouvrir_sac(true, "objets"); await photo("o_couche_sac"); J.ui.ouvrir_outils(0); await photo("o_couche_choix")
## Établis : pose, ouverture, recettes, effets de l'équipement, objets à utiliser
func etablis() -> void:
	if not J.actif: J.entrer("Essai")
	J.ui.panneau.visible = false; J.betes.clear(); J.moi.ko = 0.0; J.moi.pv = 100; J.moi.forme = ""; J.P.epee = 0; J.P.equip = {}; J.moi.p = w().depart; await att(.1)
	J.P.inv = {"bois": 200, "pierre": 200, "navet": 9, "poudre": 60, "defense": 1, "graine": 20}; J.ui.rafraichir(); await _maison(V(-9, -6)); var dedans := V(-8, -5); var dehors := vide(); var c := dehors
	var rec := func(n: String): for r in Donnees.RECETTES: if r.n == n: return r
	for k in Donnees.ETABLIS:
		c = dedans if Donnees.outil(k).has("dedans") else dehors; w().poser(c, w().sol(c), "", 0); pres(c); outil(k); J._recharge = 0; var b0: int = J.P.inv.bois; J.construire(c); ok("posé : " + k, w().objet(c) == k and J.P.inv.bois < b0 and not J.ui.panneau.visible)
		outil("epee"); await att(.4); pres(c); doigt(1, J.ui.b_agir.get_global_rect().get_center(), true); await process_frame; ok("ouvert au doigt : " + k, J.ui.panneau.visible and J.ui.panneau.get_meta("etabli") == k); await att(.1)
		doigt(1, J.ui.b_agir.get_global_rect().get_center(), false); J.ui.panneau.visible = false; await att(.5); ok("ne se rouvre pas tout seul", not J.ui.panneau.visible and J._agir < 0 and J._tenus.is_empty())
		J.ui.ouvrir_etabli(k); await process_frame
		for i in 9:   # on fabrique tout par les vrais boutons
			var faits := false
			for b in J.ui.panneau.find_children("r_*", "Button", true, false): if not b.is_queued_for_deletion() and not b.disabled and not (b.name.begins_with("r_i_") and i > 0): b.pressed.emit(); faits = true; break
			await process_frame; if not faits: break
		J.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST); ok("retour ferme l'établi", J.actif and not J.ui.panneau.visible)
	ok("tout l'équipement fabriqué", J.P.epee == 2 and J.P.equip == {"hache": 1, "pioche": 1, "houe": 2, "plastron": 2, "casque": 2, "sabots": 1, "baton": 1}); var i0: int = J.P.inv.bois; J.fabriquer(rec.call("Hache de pierre")); ok("pas de double achat", J.P.inv.bois == i0)
	J.P.inv.bois = 0; J.P.equip.erase("hache"); J.fabriquer(rec.call("Hache de pierre")); ok("sans matériaux, rien", not J.P.equip.has("hache")); J.P.equip.hache = 1
	w().poser(c, 0, "", 0); await att(.1); ok("armure visible", J.rendu._persos[J.moi.id].corps.mesh == Modeles.maillage("corps>plastron2", Modeles.COULEURS[J.P.c]) and J.rendu._persos[J.moi.id].jg.mesh == Modeles.maillage("jambe>sabot", Modeles.COULEURS[J.P.c])); ok("pare 60 %", is_equal_approx(J.bonus("pare"), .6)); J.moi.pv = 100
	J.moi.inv = 0; J._blesser(10, J.moi.p + Vector2.UP); ok("coup de 10 : 4 points de vie perdus", J.moi.pv == 96); J.moi.rec = Vector2.ZERO
	# bâton
	outil("baton"); J.moi.p = w().depart; J.moi.a = 0.0; J.moi.souffle = 100.0; J.betes.clear(); var m := Betes.nouvelle("kobold", J.moi.p + Vector2(.6, 4)); J.betes.append(m); J._recharge = 0; J._sort = 0; J.agir(); ok("trait lancé, endurance dépensée", J.rendu._traits.size() == 1 and J.moi.souffle < 90); J._recharge = 0; J.agir(); ok("un sort à la fois", J.rendu._traits.size() == 1); await att(.5); ok("touché de loin", m.hp == m.maxi - 3 and J.rendu._traits.is_empty())
	J.betes.clear(); m = Betes.nouvelle("kobold", J.moi.p + Vector2(0, 4)); J.betes.append(m); for x in range(-2, 3): w().poser(Monde.case_de(J.moi.p) + Vector2i(x, 2), 0, "mur"); 
	J.moi.a = 0.0; J._recharge = 0; J._sort = 0; J.agir(); await att(.5); ok("un mur arrête le sort", m.hp == m.maxi); for x in range(-2, 3): w().poser(Monde.case_de(J.moi.p) + Vector2i(x, 2), 0, ""); 
	# potion, pierre, marche, sauvegarde
	J.betes.clear(); outil("epee"); J.P.inv.potion = 1; J.P.inv.retour = 1; J.moi.pv = J.pv_max(); J.utiliser_objet("potion"); ok("potion gardée si en forme", J.P.inv.potion == 1); J.moi.pv = 30; J.utiliser_objet("potion"); ok("potion", J.moi.pv == J.pv_max() and J.P.inv.potion == 0)
	J._utiliser(w().entrees[0]); ok("au donjon", Monde.sous_terre(J.moi.p)); J.utiliser_objet("retour"); ok("pierre de retour", J.moi.p == J.chez_moi() and J.P.inv.retour == 0); J.sauver(); J.P.equip = {}; J._lire(); ok("équipement sauvé", J.P.equip.plastron == 2)
## Animaux : confiance, produits, enclos, naissance, compagnon, gibier, sauvegarde
func animaux() -> void:
	if not J.actif: J.entrer("Essai")
	J.rendu.charger(w()); J.ui.panneau.visible = false; J._spawn = 999; J.betes.clear(); w().animaux.clear(); J.moi.ko = 0.0; J.moi.pv = 100; J.moi.forme = ""; outil("epee"); var inv: Dictionary = J.P.inv.duplicate(); var avant: Dictionary = w().modifs.duplicate(true); w().t = ceilf(w().t / 300) * 300 + 30
	var o := V(-3, -3); for y in range(-2, 9): for x in range(-2, 9): w().poser(o + Vector2i(x, y), 0, "")
	J.P.inv = {"navet": 20, "graine": 5, "gibier": 5, "bois": 50}; var m := Animaux.nouvel("mouton", Monde.centre(o + Vector2i(3, 3))); w().animaux.append(m); J.moi.p = m.p + Vector2(0, 1.2); J.moi.a = PI; await att(.3)
	ok("animal dessiné en 3 lots", J.rendu._lots.mouton[0].visible_instance_count == 1 and J.rendu._lots.mouton[2].visible_instance_count == 4)
	J.moi.p = m.p + Vector2(0, 4); var d0: float = m.p.distance_to(J.moi.p); await att(1.5); ok("curieux, il s'approche (%.1f)" % m.p.distance_to(J.moi.p), m.p.distance_to(J.moi.p) < d0 - .7)
	J.moi.p = m.p + Vector2(0, 1); J.moi.a = PI; J._recharge = 0; J.agir(); ok("nourri : confiance", m.prive == 1 and J.P.inv.navet == 19 and m.s == 3); J._recharge = 0; J.agir(); ok("patience pendant qu'il mange", J.P.inv.navet == 19); m.c = 0; m.s = 0; J.soigner(m); ok("apprivoisé et nommé", m.ami() and m.nom != "" and J.P.n.ami == 1)
	m.c = 0; m.s = 0; J.soigner(m); ok("nourri", m.repas >= 0 and not m.pret(w().t)); w().t += 160; J.P.inv.erase("laine"); ok("laine prête", m.pret(w().t)); J.soigner(m); ok("laine ramassée", J.P.inv.laine in [1, 2] and m.repas < 0)
	# enclos
	m.p = Monde.centre(o + Vector2i(3, 3)); m.base = m.p; ok("pas encore un enclos", not w().enclos(m.p))
	_pre(o, Vector2i(7, 7), 3)
	ok("enclos fermé", w().enclos(m.p)); J.P.inv.laine = 0; m.repas = w().t - 200; J.demander(m.id, "prendre"); ok("enclos : deux fois plus", J.P.inv.laine in [2, 4]); J.moi.p = Monde.centre(o + Vector2i(3, 8)); var sorti := false; var V0 := Vector2(.05, 1)
	for a in 16: var q := Monde.centre(o + Vector2i(3, 3)); for i in 60: q = w().bouger(q, Vector2.from_angle(a * TAU / 16) * .12, .25, true)[0]; if not Rect2(Vector2(o), Vector2(7, 7)).has_point(q): sorti = true
	ok("aucune fuite de l'enclos", not sorti); var q := Monde.centre(o + Vector2i(3, 5)); for i in 30: q = w().bouger(q, Vector2(0, .1), .25)[0]
	ok("le joueur passe le portillon", q.y > o.y + 7)
	# naissance
	var n := Animaux.nouvel("mouton", m.p + Vector2(1, 0)); n.prive = 2; n.nom = "Una"; w().animaux.append(n); m.s = 0; J.offrir(m); J.offrir(n); var b: Animaux.Animal = w().animaux[-1]; ok("un petit est né", w().animaux.size() == 3 and b.age(w().t) < .01 and not b.faim(w().t) and J.P.n.petit == 1); m.s = 0; n.s = 0; m.repas = -1; J.offrir(m); ok("pas deux d'affilée", w().animaux.size() == 3); w().t += 300; ok("il grandit", b.age(w().t) > .999)
	# herbe broutée tout seul
	m.repas = -1.0; var h := Monde.case_de(m.p); w().poser(h, 0, "herbe"); m.s = 0; m.c = 0; J._paitre(.2); ok("broute seul", m.repas >= 0 and w().brut(h) == "tonte")
	# suivre, franchir le portillon, rejoindre un étage ou un donjon
	J.moi.p = m.p + Vector2(0, 1); J.ui.ouvrir_animal(m); await process_frame; J.ui.panneau.find_child("nom", true, false).text_submitted.emit("Flocon"); ok("renommé", m.nom == "Flocon"); J.ui.panneau.find_child("suivre", true, false).pressed.emit(); ok("il me suit", m.suit == 1 and not J.ui.panneau.visible)
	J.moi.p = Monde.centre(o + Vector2i(3, 8)) + Vector2(0, 1); await att(3); ok("sorti par le portillon ou retrouvé (%.1f)" % m.p.distance_to(J.moi.p), m.p.distance_to(J.moi.p) < 2.5); J._voyager(w().plan(0).depart); await att(.3); ok("suit au donjon", Monde.sous_terre(m.p) and m.p.distance_to(J.moi.p) < 2.5); J.moi.p = w().depart; await att(.3); ok("et en revient", m.p.distance_to(J.moi.p) < 2.5)
	var copie := Monde.importer(bytes_to_var(var_to_bytes(w().exporter()))); ok("animaux sauvés", copie.animaux.size() == 3 and copie.animaux[0].nom == "Flocon" and copie.animaux[0].suit == 1); ok("fiche abîmée refusée", Animaux.lire([1, "dragon"]) == null and Animaux.lire(m.fiche().map(func(x): return NAN if x is float else x)) == null)
	# le renard mord, le gibier fuit
	w().animaux.clear(); var r := Animaux.nouvel("renard", J.moi.p + Vector2(1, 0)); r.prive = 2; r.suit = 1; w().animaux.append(r); var k := Betes.nouvelle("kobold", r.p + Vector2(.8, 0)); J.betes.append(k); await att(.2); ok("le renard mord", k.hp < k.maxi); J.betes.clear(); r.suit = 0
	J.demander(r.id, "liberer"); ok("rendu à la liberté", not r.ami() and w().exporter().animaux.is_empty()); w().animaux.clear()
	for y in 8: for x in 8: for b_ in [Vector2i.ZERO, Monde.BORD_H, Monde.BORD_V]: w().poser(o + Vector2i(x, y) + b_, 6 if b_.x else 0, "")
	var l := Betes.nouvelle("lievre", J.moi.p + Vector2(0, -1.5)); J.betes.append(l); var l0: float = l.p.distance_to(J.moi.p); await att(1); ok("le lièvre se sauve", l.p.distance_to(J.moi.p) > l0 + .8); var g0: int = J.P.inv.gibier; J.frapper(l.id, 2, Vector2.UP); ok("gibier", J.P.inv.gibier == g0 + 1); J.betes.clear()
	J.moi.pv = 40; J.P.inv.lait = 1; J.utiliser_objet("lait"); ok("lait cru : pas bu", J.moi.pv == 40 and J.P.inv.lait == 1)
	var venus := 0; for i in 400: w().animaux.clear(); venus += int(Animaux.apparaitre(w(), [J.moi.p] as Array[Vector2]).size() > 0)
	ok("des animaux viennent au village (%d/400)" % venus, venus > 20); w().animaux.clear(); w().modifs = avant; w()._blocs.clear(); J.rendu.charger(w()); J.P.inv = inv; J._spawn = 0; J.moi.pv = 100; J.ui.panneau.visible = false; J.ui.rafraichir()
## Cuisine, effets des plats, champignons, portails
func cuisine() -> void:
	if not J.actif: J.entrer("Essai")
	J.rendu.charger(w()); J.ui.panneau.visible = false; J._spawn = 999; J.betes.clear(); w().animaux.clear(); J.moi.ko = 0.0; J.moi.forme = ""; outil("epee"); var inv: Dictionary = J.P.inv.duplicate(); var avant: Dictionary = w().modifs.duplicate(true); J.P.equip = {}; J.P.epee = 0
	var o := V(-3, -3); for y in range(-2, 9): for x in range(-2, 9): w().poser(o + Vector2i(x, y), 0, "")
	J.P.inv = {"bois": 50, "pierre": 50, "poudre": 20}; w().poser(o, 0, "champi"); pres(o); await frapper(1); ok("champignon cueilli", J.P.inv.get("champignon", 0) == 1 and w().brut(o) == "mousse"); w().t += 310; ok("il repousse", w().objet(o) == "champi"); w().poser(o, 0, "")
	var c := o + Vector2i(2, 2); pres(c); outil("cuisine"); J.construire(c); ok("cuisine posée", w().objet(c) == "cuisine"); outil("epee"); J._recharge = 0; J.agir(); ok("cuisine ouverte", J.ui.panneau.visible and J.ui.panneau.get_meta("etabli") == "cuisine")
	J.P.inv.merge({"navet": 9, "lait": 5, "oeuf": 5, "champignon": 5, "gibier": 2, "graine": 5, "oreille": 2, "queue": 1, "aile": 1, "flamme": 1, "myrtille": 4, "canneberge": 4, "plaquebiere": 4, "girolle": 4, "cepe": 2, "luisant": 2}, true); J.P.inv.champignon = 9; J.P.inv.lait = 6; J.P.inv.gibier = 3; J.P.inv.navet = 12; J.ui.ouvrir_etabli("cuisine"); await process_frame
	for p in Donnees.PLATS:
		if p == "philtre" or p.begins_with("tourte_") or p.ends_with("_grille"): continue   # philtre : à la table de magie ; grillades : sur un feu
		var b: Button = null; for x in J.ui.panneau.find_children("r_i_" + p, "Button", true, false): if not x.is_queued_for_deletion(): b = x
		if b: b.pressed.emit()
		await process_frame; ok("cuisiné : " + p, J.P.inv.get(p, 0) == 1)
	var s0 := J.souffle_max(); J.P.xp = {}; J.P.gouts = []; J.moi.pv = 20; J.utiliser_objet("soupe"); ok("soupe : vie, souffle, premier goût", J.moi.pv == 80 and J.pv_max() == 123 and J.P.gouts == ["soupe"] and J.souffle_max() == s0 + 40); J.utiliser_objet("ragout"); ok("un seul effet à la fois", J.P.plat == "ragout" and J.souffle_max() == s0 and J.bonus("force") == 1 and J.pv_max() == 136 and J.moi.pv == 136)
	var k := Betes.nouvelle("kobold", J.devant(.8)); J.betes.append(k); J.P.xp = {}; J._recharge = 0; J.agir(); ok("frappe plus fort", k.hp == k.maxi - 2); J.betes.clear(); J.utiliser_objet("crepes"); J.moi.pv = 30; J._digerer(12.1); ok("crêpes : vie qui revient", J.moi.pv == 40); J.sauver(); var tp: float = J.P.plat_t; J.P.plat = ""; J._lire(); ok("plat sauvé", J.P.plat == "crepes" and J.P.plat_t == tp); J.rendu.charger(w()); J._digerer(400); ok("l'effet passe", J.P.plat == "" and J.bonus("vite") == 0)
	# portails
	J.P.teintes.passage = 1; J.P.inv.pierre = 50; J.P.inv.poudre = 30; var a := o + Vector2i(5, 2); pres(a); outil("passage"); J.construire(a); ok("portail posé", w().passages == {a: 1}); var p0: Vector2 = J.moi.p; J._utiliser(a); ok("seul : on reste", J.moi.p == p0)
	var loin := o + Vector2i(40, 0); for i in 40: if w().sol(loin) != 0 or not w().libre(Monde.centre(loin) + Vector2(0, 1.1), .25): loin.x += 1
	w().poser(loin, 0, "passage", 2); J._utiliser(a); ok("couleurs différentes : pas reliés", J.moi.p == p0); w().poser(loin, 0, "passage", 1); var m := Animaux.nouvel("vache", J.moi.p + Vector2(1, 0)); m.prive = 3; m.suit = 1; w().animaux.append(m); var n := Animaux.nouvel("poule", J.moi.p + Vector2(-1, 0)); n.prive = 2; w().animaux.append(n)
	J._utiliser(a); await att(.3); ok("traversé avec la vache, pas la poule", J.moi.p.distance_to(Monde.centre(loin)) < 2 and m.p.distance_to(J.moi.p) < 2.5 and n.p.distance_to(p0) < 4); J._utiliser(loin); ok("et retour", J.moi.p.distance_to(Monde.centre(a)) < 2)
	var copie := Monde.importer(w().exporter()); ok("portails relus", copie.passages.size() == 2); outil("marteau"); J.construire(a); ok("portail démonté", w().passages.size() == 1 and w().objet(a) == "")
	w().animaux.clear(); w().modifs = avant; w().passages.clear(); w()._blocs.clear(); J.rendu.charger(w()); J.P.inv = inv; J.P.teintes = {}; J._spawn = 0; outil("epee"); J.moi.pv = 100; J.ui.rafraichir()
## Feu, grillades, guérison, maximum de vie, onglets du sac
func repas() -> void:
	if not J.actif: J.entrer("Essai")
	J.rendu.charger(w()); J.ui.panneau.visible = false; J._spawn = 999; J.betes.clear(); J.moi.ko = 0.0; J.moi.forme = ""; outil("epee"); var inv: Dictionary = J.P.inv; var xp: Dictionary = J.P.xp; var gouts: Array = J.P.gouts; var avant: Dictionary = w().modifs.duplicate(true); J.P.xp = {}; J.P.gouts = []; J.P.plat = ""; J.P.inv = {"navet": 2, "champignon": 2, "gibier": 1, "bois": 3, "pierre": 3}
	var c := V(-3, -3); for y in range(-3, 4): for x in range(-3, 4): w().poser(c + Vector2i(x, y), 0, "")
	J.ui.rafraichir(); J.moi.pv = 50; J.manger(); ok("navets crus : rien à manger", J.moi.pv == 50 and J.P.inv.navet == 2 and not J.ui.b_manger.visible)
	pres(c); outil("feu"); J.construire(c); ok("feu posé", w().objet(c) == "feu"); outil("epee"); await frapper(1); ok("le feu s'ouvre", J.ui.panneau.visible and J.ui.panneau.get_meta("etabli") == "feu")
	for k in ["navet_grille", "champignon_grille", "gibier_grille"]: bouton("r_i_" + k).pressed.emit(); await process_frame; await process_frame; ok("grillé : " + k, J.P.inv.get(k, 0) == 1)
	J.ui.panneau.visible = false; J.P.plat = "ragout"; J.P.plat_t = 100.0; J.moi.pv = 20; ok("bouton du repas", J.ui.b_manger.visible and J.en_cas() == "champignon_grille"); J.manger(); ok("grillade : rend 30, garde l'effet en cours", J.moi.pv == 50 and J.P.plat == "ragout" and J.P.gouts == ["champignon_grille"] and J.pv_max() == 133)
	J._digerer(200); ok("effet passé : le maximum redescend", J.pv_max() == 103 and J.moi.pv == 50); J.P.xp = {"fermier": 9999.0}; ok("les compétences montent la vie", J.pv_max() == 113)
	J.P.inv.navet_grille = 2; J.moi.pv = J.pv_max(); J.utiliser_objet("navet_grille"); ok("premier goût, même en forme", J.pv_max() == 116 and J.P.inv.navet_grille == 1); J.moi.pv = J.pv_max(); J.utiliser_objet("navet_grille"); ok("puis gardé si en forme", J.P.inv.navet_grille == 1)
	J.sauver(); J.P.gouts = []; J._lire(); J._ouvrir(); ok("goûts sauvés", J.P.gouts.size() == 2); J.betes.clear(); J._spawn = 999
	J.moi.p = Monde.centre(c) + Vector2(0, 1.5); J.moi.pv = 50; J._calme = 0; J._se_reposer(4); ok("blessé depuis peu : pas de repos", J.moi.pv == 50); J._calme = 9; for i in 100: J._se_reposer(.05)
	ok("près du feu : 3 par seconde", J.moi.pv in [64, 65]); J.moi.p += Vector2(0, 40); J.moi.pv = 50; for i in 100: J._se_reposer(.05)
	ok("loin : plus lentement", J.moi.pv == 52); J.moi.p = w().depart; J.moi.inv = 0; J.moi.pv = 50; J.P.equip = {}; J._blesser(Donnees.MOBS.korrigan.dmg, J.moi.p + Vector2.UP); ok("un korrigan : 10 points de vie", J.moi.pv == 40 and J._calme == 0)
	for k in Donnees.ITEMS: J.P.inv[k] = 2
	for o in Interface.POCHES: J.ui._poche = o; J.ui.panneau.visible = false; J.ui.ouvrir_sac(); await process_frame; ok("onglet " + o + " : " + ", ".join(Donnees.ITEMS.keys().filter(func(k): return Interface.poche(k) == o)), J.ui.panneau.find_children("*", "PanelContainer", true, false).size() > 1 or o == "outils")
	J.ui._poche = "outils"; J.ui.panneau.visible = false; w().modifs = avant; w().feux.clear(); w()._blocs.clear(); J.rendu.charger(w()); J.P.inv = inv; J.P.xp = xp; J.P.gouts = gouts; J.P.plat = ""; J._spawn = 0; J.moi.pv = 100; J.ui.rafraichir()
func photos_repas() -> void:
	J.persos(); J.changer_langue(); J.P.q = 7; J.entrer("Jibey"); J._spawn = 1e9; w().t = 60; for k in Donnees.ITEMS: J.P.inv[k] = 3
	J.P.gouts = ["soupe", "navet_grille"]; J.P.xp = {"fermier": 40.0, "epeiste": 30.0}; J.P.plat = "ragout"; J.P.plat_t = 250.0; J.moi.pv = 96; w().poser(V(1, 2), 0, "feu"); J.moi.p = Monde.centre(V(0, 2)); J.ui.rafraichir(); await att(1); J.ui.f_dire.visible = false; await photo("v_jeu")
	J.ui.ouvrir_etabli("feu"); await photo("v_feu"); for o in Interface.POCHES: J.ui._poche = o; J.ui.panneau.visible = false; J.ui.ouvrir_sac(); await photo("v_" + o)
	J.ui.ouvrir_sac(true, "heros"); await photo("v_heros")
## Cinq difficultés : ennemis, prix, guérison, butin, réglage, sauvegarde
func difficultes() -> void:
	if not J.actif: J.entrer("Essai")
	J.rendu.charger(w()); J.ui.panneau.visible = false; J._spawn = 999; J.betes.clear(); w().animaux.clear(); var inv: Dictionary = J.P.inv; var eq: Dictionary = J.P.equip; var ep: int = J.P.epee; var t0: float = w().t; var b1: bool = w().boss1; J.P.equip = {}; J.P.plat = ""; J.moi.forme = ""; var K := Donnees.DIFFICULTES.keys(); var r := Donnees.recette("plastron", 1); var c2 := Donnees.recette("casque", 2)
	ok("normal au départ : rien ne change", w().difficulte == "normal" and J.cout(r.cost) == r.cost and K.size() == 5 and Donnees.DIFFICULTES.values().all(func(D): return Langue.EN.has(D.n)))
	var vies := []; var coups := []; var prix := []; var monstres := []
	for k in K:
		w().difficulte = k; J.moi.p = w().depart; J.betes.clear(); w().boss1 = false; J._appeler_boss("twrch"); vies.append(J.betes[0].maxi); J.betes.clear()
		var m := Betes.nouvelle("kobold", J.moi.p); m.s = 3; J.betes = [m] as Array[Betes.Bete]; J.moi.pv = 100; J.moi.inv = 0; J.moi.roule = 0.0; J.set_process(false); J._process(.001); J.set_process(true); coups.append(100 - J.moi.pv); J.betes.clear(); J.moi.rec = Vector2.ZERO
		J.P.inv = J.cout(r.cost).duplicate(); prix.append(J.P.inv.bois); J.P.equip = {}; J.P.usure = {}; J.fabriquer(r); ok(k + " : fabriqué au juste prix", J.possede("plastron") == 1 and J.P.inv.bois == 0); J.P.equip = {}; ok("  une seule défense demandée", J.cout(c2.cost).defense == 1)
		for x in Donnees.RECETTES: if not J.cout(x.cost).values().all(func(n): return n >= 1): ok("  prix nul : " + x.n, false)
		var L: Array[Betes.Bete] = []; w().t = 250; for i in 900: Betes.apparaitre(w(), L, [Monde.centre(w().plan(0).depart)] as Array[Vector2])
		monstres.append(L.size()); ok("  gardée avec le monde", Monde.importer(bytes_to_var(var_to_bytes(w().exporter()))).difficulte == k); for g in ["armures", "habits"]: if Donnees.ETALS.has(g): ok("  boutique %s" % g, J.offres(g, 5) == J.offres(g, 5))
	var monte := func(T: Array) -> bool: return range(4).all(func(i): return T[i] < T[i + 1])
	print("  ", vies, coups, prix, monstres); ok("tout monte avec la difficulté", monte.call(vies) and monte.call(coups) and monte.call(prix) and monte.call(monstres)); ok("normal : comme avant", vies[2] == 50 and coups[2] == 20 and prix[2] == 15 and monstres[2] == 5)
	var vieux := w().exporter(); vieux.erase("difficulte"); ok("monde d'avant : normal", Monde.importer(vieux).difficulte == "normal"); vieux.difficulte = "zut"; ok("abîmée : normal", Monde.importer(vieux).difficulte == "normal")
	w().difficulte = "normal"; J._recu("difficulte", "facile", 5); ok("un invité ne la règle pas", w().difficulte == "normal"); J.ui.ouvrir_sac(true, "partie"); var q: Control = J.ui.panneau.find_child("difficulte", true, false); q.find_child("plus", true, false).pressed.emit(); ok("bouton +", w().difficulte == "difficile"); J.changer_difficulte(1); J.changer_difficulte(1); ok("s'arrête au bout", w().difficulte == "tres_difficile"); await process_frame
	J.ui.panneau.visible = false; J._lire(); ok("sauvée tout de suite", w().difficulte == "tres_difficile"); w().difficulte = "normal"; w().boss1 = b1; w().t = t0; J._ouvrir(); J.P.inv = inv; J.P.equip = eq; J.P.epee = ep; J._spawn = 0; J.betes.clear(); J.moi.inv = 0.0; J.moi.pv = 100; J.moi.p = w().depart; J.ui.rafraichir()
func photos_difficulte() -> void:
	J.persos(); J.P.nom = "Jibey"; J.changer_langue(); J.ui.aller("monde"); await photo("w_accueil"); w().difficulte = "difficile"; J.entrer("Jibey"); J._spawn = 1e9; w().t = 60; J.ui.ouvrir_sac(false, "partie"); await photo("w_partie"); J.P.inv = {"bois": 30, "pierre": 10}; J.ui.ouvrir_etabli("armurerie"); await photo("w_prix")
## Champignons : cueillir, poser devant chez soi, reprendre, manger, s'éclairer ; et où ils poussent
func champignons() -> void:
	if not J.actif: J.entrer("Essai")
	J.rendu.charger(w()); J.ui.panneau.visible = false; J._spawn = 999; J.betes.clear(); w().animaux.clear(); J.moi.ko = 0.0; J.moi.forme = ""; var inv: Dictionary = J.P.inv.duplicate(); var avant: Dictionary = w().modifs.duplicate(true); var lampes := w().lampes.duplicate()
	var o := V(-3, -3); for y in range(-1, 3): for x in range(-1, 3): w().poser(o + Vector2i(x, y), 0, "")
	for k in Donnees.CHAMPIS:
		var it: String = Donnees.CHAMPIS[k][0]; J.P.inv = {it: 2}; pres(o); outil(k); J.construire(o); ok("posé : " + k, w().objet(o) == k and J.P.inv[it] == 0)
		await att(.1); outil("epee"); await frapper(1); ok("  cueilli", J.P.inv[it] == 1 and w().brut(o) == Donnees.CHAMPIS[k][1]); w().t += 370; ok("  il repousse", w().objet(o) == k)
		ok("  gardé avec le monde", Monde.importer(w().exporter()).objet(o) == k); outil("marteau"); J.construire(o); ok("  enlevé au marteau", J.P.inv[it] == 2 and w().brut(o) == "")
		J.moi.pv = 1; J.utiliser_objet(it); ok("  cru : pas mangé", J.moi.pv == 1 and J.P.inv[it] == 2)
	J.P.inv = {"bois": 2, "luisant": 3, "champignon": 2}; outil("lampion"); J.construire(o); ok("lampe champignon", w().lampes.has(o)); outil("marteau"); J.construire(o); ok("  reprise entière", not w().lampes.has(o) and J.P.inv.luisant == 3 and J.P.inv.bois == 2)
	outil("tabouret"); J.construire(o); ok("tabouret", w().objet(o) == "tabouret" and w().solide(Monde.centre(o)))
	J.P.inv = {"luisante": 1}; J.utiliser_objet("luisante"); await att(2); ok("soupe luisante : on éclaire plus loin", J.bonus("lueur") == 1 and J.rendu.lueur > .8); J.P.plat = ""; J.P.plat_t = 0.0
	# où ils poussent : chacun a son pays, et la prairie en a un peu
	var vus := {}
	for g in 3:
		var m := Monde.new(100 + g)
		for L in [["prairie", 600, 800], ["foret", 340, 460], ["marais", 130, 260]]:
			for y in range(L[1], L[2], 2): for x in range(380, 640): var k := m.brut(Vector2i(x, y)); if Donnees.CHAMPIS.has(k): var b: String = ["prairie", "foret", "marais"][m.biome(Vector2(x, y))]; var D: Dictionary = vus.get_or_add(b, {}); D[k] = D.get(k, 0) + 1
		for i in Monde.NB_DONJONS: for k in m.plan(i).o.values(): if Donnees.CHAMPIS.has(k): var D: Dictionary = vus.get_or_add("donjon", {}); D[k] = D.get(k, 0) + 1
	print("  ", vus); ok("prairie : des champignons, pas de girolles", vus.prairie.get("champi", 0) > 30 and not vus.prairie.has("girolle")); ok("forêt : trois sortes", vus.foret.size() == 3); ok("marais et donjons : luisants", vus.marais.has("luisant") and vus.donjon.has("luisant") and vus.donjon.has("champi"))
	w().modifs = avant; w().lampes = lampes; w()._blocs.clear(); J.rendu.charger(w()); J.P.inv = inv; J._spawn = 0; outil("epee"); J.moi.pv = 100; J.ui.rafraichir()
func photos_champignons() -> void:
	J.entrer("Stroller"); J._spawn = 999; J.P.q = 16; J._ev = "x"; J._veille = 9999; Evenements.force = ""; Evenements.force_passant = ""; Ciel.forcee = 0; w().t = 60; J.P.inv = {"champignon": 6, "girolle": 5, "cepe": 4, "luisant": 7, "bois": 20, "navet": 3, "lait": 2, "gibier": 2, "poelee": 1, "veloute": 1, "brochette": 1, "luisante": 1}; J.ui.f_dire.visible = false
	for y in range(-7, 8): for x in range(-7, 9): if w().sol(V(x, y)) != 1: w().poser(V(x, y), 0, "")
	var o := V(-2, -4)
	for i in 4: for c in [[Vector2i(i, 0), Vector2i.UP], [Vector2i(i, 2), Vector2i.DOWN]]: w().poser(Monde.arete(o + c[0], c[1]), 6, "porte" if i == 1 and c[1] == Vector2i.DOWN else "fenetre" if i == 3 else "mur", 0)
	for i in 3: w().poser(Monde.arete(o + Vector2i(0, i), Vector2i.LEFT), 6, "mur", 0); w().poser(Monde.arete(o + Vector2i(3, i), Vector2i.RIGHT), 6, "mur", 0)
	J._finir(w().piece(o), true); var L := ["champi", "girolle", "bolet", "luisant"]
	for i in 4: w().poser(V(-3 + i, 1), 0, L[i]); w().poser(V(1 + i, 1), 0, L[i]); w().poser(V(3, -3 + i), 0, L[i]); w().poser(V(-3 + i, 3), 0, "tabouret", i)
	w().poser(V(2, 3), 0, "lampion"); w().poser(V(-4, 1), 0, "lampion"); J.moi.p = Monde.centre(V(0, 2)); J.moi.a = .6; J.rendu.charger(w()); J.ui.rafraichir(); await att(2); J.ui.f_dire.visible = false; await photo("m_jour")
	w().t = 250; J.ui.f_dire.visible = false; await photo("m_nuit"); J.P.plat = "luisante"; J.P.plat_t = 200.0; await att(3); J.ui.f_dire.visible = false; await photo("m_lueur"); J.P.plat = ""; J.changer_langue(); J.ui.ouvrir_etabli("cuisine"); await photo("m_cuisine"); J.ui.ouvrir_sac(true); await photo("m_sac"); J.ui.ouvrir_batir(); await att(2); await photo("m_batir")
	J.ui.panneau.visible = false; J.changer_langue(); J.ui.ouvrir_batir("deco"); await att(3); await photo("m_deco")
	J.ui.ouvrir_etabli("cuisine"); await process_frame; await process_frame; (J.ui.panneau.get_child(0) as ScrollContainer).scroll_vertical = 1500; await photo("m_plats"); J.ui.panneau.visible = false
	for i in Monde.NB_DONJONS: var q := w().plan(i); var ici := Vector2i.ZERO; for c in q.o: if q.o[c] == "luisant" and w().libre(Monde.centre(Monde.origine(i) + c) + Vector2(1, 1), .25): ici = Monde.origine(i) + c; if ici: J.moi.p = Monde.centre(ici) + Vector2(1, 1); break
	J.ui.f_dire.visible = false; J.betes.clear(); await photo("m_donjon"); J.P.plat = "luisante"; await att(3); J.betes.clear(); await photo("m_donjon2"); J.P.plat = ""; w().t = 260; J.moi.p = Monde.centre(w().isba) + Vector2(3, 9); await att(3); J.ui.f_dire.visible = false; await photo("m_marais")
## Fleurs : planter, attendre, cueillir, enlever ; champs de la prairie et belles de nuit sauvages
func fleurs() -> void:
	if not J.actif: J.entrer("Essai")
	J.rendu.charger(w()); J.ui.panneau.visible = false; J._spawn = 999; J.betes.clear(); w().animaux.clear(); J.moi.ko = 0.0; J.moi.forme = ""; var inv: Dictionary = J.P.inv.duplicate(); var avant: Dictionary = w().modifs.duplicate(true)
	var o := V(-3, -3); for y in range(-1, 3): for x in range(-1, 3): w().poser(o + Vector2i(x, y), 0, "")
	for k in Donnees.FLEURS:
		J.P.inv = {"petale": 2}; pres(o); outil(k); J.construire(o); var juste: bool = w().objet(o) == "tige_" + k and J.P.inv.petale == 0; w().t += Donnees.GERME - 5; juste = juste and w().objet(o) == "tige_" + k; w().t += 10; ok("plantée, puis fleurie : " + k, juste and w().objet(o) == k)
		await att(.05); outil("epee"); await frapper(1); juste = w().brut(o) == "tige_" + k and J.P.inv.petale == (J.P.inv.petale if k in Donnees.PRES else 1); w().t += 250; juste = juste and w().objet(o) == k and Monde.importer(w().exporter()).objet(o) == k; J.P.inv.petale = 0; outil("marteau"); J.construire(o); ok("  cueillie, repousse, gardée, enlevée", juste and J.P.inv.petale == 1 and w().brut(o) == "")
	w().poser(o, 0, "tulipe"); J.P.inv = {"bois": 9}; outil("table"); J.construire(o); ok("on bâtit par-dessus", w().objet(o) == "table")
	for g in 4:
		var m := Monde.new(200 + g); var D := {}; var pres_ := 0; var hors := 0
		for y in range(480, 900, 2): for x in range(300, 720): var c := Vector2i(x, y); var k := m.brut(c); if k in Donnees.FLEURS: D[k] = D.get(k, 0) + 1; if m.biome(Monde.centre(c)) or m.sol(c) or m.village(Monde.centre(c)) >= 0: hors += 1
		for y in range(-8, 9): for x in range(-8, 9): if m.brut(Monde.case_de(m.champ) + Vector2i(x, y)) == "marguerite": pres_ += 1
		print("  ", D, " près du départ : ", pres_); ok("champs dans la prairie seulement", hors == 0 and Donnees.PRES.all(func(k): return D.get(k, 0) > 20) and D.get("belle", 0) > 5)
	w().modifs = avant; w()._blocs.clear(); J.rendu.charger(w()); J.P.inv = inv; J._spawn = 0; outil("epee"); J.moi.pv = 100; J.ui.rafraichir()
func photos_fleurs() -> void:
	J.entrer("Stroller"); J._spawn = 999; J.P.q = 16; J._ev = "x"; J._veille = 9999; Evenements.force = ""; Evenements.force_passant = ""; Ciel.forcee = 0; w().t = 60; J.P.inv = {"petale": 20, "graine": 20, "bois": 20}; J.ui.f_dire.visible = false
	for y in range(-7, 8): for x in range(-7, 9): if w().sol(V(x, y)) != 1: w().poser(V(x, y), 0, "")
	for i in 12: for j in 2: w().poser(V(-3 + i % 6 + (j if i < 6 else 0) * 0, -2 + i / 6 * 3 + j), 0, Donnees.FLEURS[i])
	w().poser(V(3, -1), 0, "tige_lys", w().t); J.moi.p = Monde.centre(V(0, 0)) + Vector2(-.5, 0); J.P.zoom = 0; J._reglages(); J.rendu.charger(w()); J.ui.rafraichir(); await att(2.5); J.ui.f_dire.visible = false; await photo("f_jour")
	w().t = 250; J.ui.f_dire.visible = false; await photo("f_nuit"); w().t = 60; J.changer_langue(); J.ui.ouvrir_batir("jardin"); await att(3); (J.ui.panneau.get_child(-1) as ScrollContainer).scroll_vertical = 400; await photo("f_menu"); J.ui.panneau.visible = false; J.changer_langue()
	J.P.zoom = 2; J._reglages(); J.moi.p = w().champ; await att(3); J.ui.f_dire.visible = false; await photo("f_champ")
	for k in ["coquelicot", "bleuet", "belle"]:
		var b := Vector2i.ZERO; var n := 0
		for y in range(480, 860, 8): for x in range(200, 820, 8):
			var s := 0; for j in range(-6, 7, 3): for i in range(-6, 7, 3): if w().brut(Vector2i(x + i, y + j)) == k: s += 1
			if s > n: n = s; b = Vector2i(x, y)
		J.moi.p = Monde.centre(b); J.betes.clear(); w().t = 250 if k == "belle" else 60; await att(3); J.ui.f_dire.visible = false; await photo("f_" + k)
## Cases atteignables à pied depuis a ; casse = en abattant ce qui se casse, sauf un mur fissuré
func atteint(m: Monde, a: Vector2i, casse: bool, n := 6000) -> Dictionary:
	var vu := {a: true}; var f := [a]; var i := 0
	while i < f.size() and f.size() < n:
		for v in Monde.COTES: var q: Vector2i = f[i] + v; var k := m.objet(q); if not vu.has(q) and m.sol(q) != 1 and (not m.solide(Monde.centre(q)) or (casse and k != "" and k != "fissure" and Donnees.OBJ[k].has("hp"))): vu[q] = true; f.append(q)
		i += 1
	return vu
func touche(vu: Dictionary, c: Vector2i) -> bool: return Monde.COTES.any(func(v): return vu.has(c + v))
func tresors() -> void:
	if not J.actif: J.entrer("Essai")
	J.ui.panneau.visible = false; J._spawn = 999; J.betes.clear(); J.moi.ko = 0.0; J.moi.forme = ""; var inv: Dictionary = J.P.inv.duplicate(); var avant: Dictionary = w().modifs.duplicate(true); J.P.n.erase("croix"); J.P.inv = {}
	# coffre moussu : caché, ouvert une seule fois, compté, gardé
	var c := w().cachettes[0]; pres(c); J.moi.a = PI; outil("epee"); var n: int = J.P.n.get("cachette", 0); await frapper(1); ok("coffre moussu ouvert", w().objet(c) == "coffre_mousse_ouvert" and J.P.inv.get("etoile", 0) >= 1 and J.P.inv.size() >= 3 and J.P.n.cachette == n + 1 and J.objectif_atteint(31))
	w().t += 400; var w2 := Monde.importer(w().exporter()); ok("  il ne revient pas, les autres ne bougent pas", w().objet(c) == "" and w2.objet(c) == "" and w2.cachettes == w().cachettes and Monde.new(4242).cachettes == w().cachettes)
	var D := {}; for i in 400: for l in J._contenu(w().cachettes[1], "coffre_mousse"): D[l[0]] = D.get(l[0], 0) + 1
	ok("  parfois une carte ou une relique %s" % D, D.get("carte", 0) in range(70, 190) and D.get(Donnees.RELIQUES[0], 0) in range(60, 145) and D.etoile == 400)
	# donjon : coffret, mur fissuré, salle secrète, jarre
	var p := w().plan(0); J.moi.p = p.depart; J.P.inv = {}; var s: Vector2i = p.secret; var co: Vector2i = p.coffrets[0]; J.moi.p = Monde.centre(co) + Vector2(0, 1); J._utiliser(co); ok("coffret ouvert", w().objet(co) == "coffret_ouvert" and J.P.inv.size() >= 2); w().t += 901; ok("  il se remplit", w().objet(co) == "coffret")
	for i in Monde.NB_DONJONS: if w().plan(i).secret != Vector2i.ZERO: p = w().plan(i); s = p.secret; break
	var ici := Vector2i.ZERO; for v in Monde.COTES: if w().sol(p.fissure + v) == 5 and touche(atteint(w(), Monde.case_de(p.depart), true), p.fissure) and atteint(w(), Monde.case_de(p.depart), true).has(p.fissure + v): ici = v
	J.moi.p = Monde.centre(p.fissure) + Vector2(ici) * .95; J.moi.a = atan2(-ici.x, -ici.y); J.P.n.erase("fissure"); J._lueur = 3; J.ui.f_dire.visible = false; J._flairer(); ok("courant d'air signalé", J.P.n.has("fissure"))
	outil("gourdin"); await frapper(6); ok("mur fissuré cassé au gourdin", w().objet(p.fissure) == "" and w().sol(p.fissure) == 5 and touche(atteint(w(), Monde.case_de(p.depart), true), s))
	var k := Betes.nouvelle("korrigan", Monde.centre(s) + Vector2(2, 0)); J.betes.append(k); J.P.inv = {}; J.moi.p = Monde.centre(s) + Vector2(0, 1); J._utiliser(s); ok("  gardé tant qu'un monstre est là", w().objet(s) == "coffret"); J.betes.clear(); J._utiliser(s); ok("salle secrète : une carte au trésor", J.P.inv.get("carte", 0) == 1 and J.P.inv.get("etoile", 0) >= 2)
	var ja := Vector2i.ZERO; for q in w().plan(0).o: if w().plan(0).o[q] == "jarre": ja = Monde.origine(0) + q
	if ja != Vector2i.ZERO: J.moi.p = Monde.centre(ja) + Vector2(0, .95); J.moi.a = PI; outil("epee"); w().poser(ja, 5, "jarre"); await frapper(1); ok("jarre cassée", w().brut(ja) == "tessons")
	# carte au trésor
	var x := J.croix(); var e := Monde.centre(w().entrees[Monde.num_donjon(Monde.centre(s))]); ok("croix près du donjon, dans le même pays (%d cases)" % Monde.centre(x).distance_to(e), x != Vector2i.ZERO and Monde.centre(x).distance_to(e) < 200 and w().biome(Monde.centre(x)) == w().biome(Monde.centre(s)) and J.croix() == x)
	J.utiliser_objet("carte"); ok("  la carte s'ouvre, et reste dans le sac", J.ui.panneau.visible and J.P.inv.carte == 1); await att(.5); J.ui.panneau.visible = false; J.sauver(); J._lire(); ok("  croix gardée", J.croix() == x)
	J.P.inv.carte = 1; J.betes.clear(); J.moi.p = Monde.centre(x) + Vector2(0, .95); J.moi.a = PI; outil("houe"); await frapper(1); ok("coffre déterré", w().objet(x) == "coffre_terre" and J.P.inv.carte == 0 and J.croix() == Vector2i.ZERO)
	var re: String = Donnees.RELIQUES[w().biome(Monde.centre(x))]; await frapper(1); ok("trésor ouvert : " + re, w().objet(x) == "coffre_terre_ouvert" and J.P.inv.get(re, 0) == 1)
	J.moi.p = w().depart; var o := vide(); J.moi.p = Monde.centre(o) + Vector2(0, 1.2)
	for r in Donnees.RELIQUES: J.P.inv[r] = 1; outil(r); J.construire(o); ok("posé : " + r, w().objet(o) == r and J.P.inv[r] == 0); outil("marteau"); J.construire(o); ok("  repris", J.P.inv[r] == 1 and w().objet(o) == "")
	J.P.inv = {"carte": 1}; J.P.n.croix = "abc"; ok("croix abîmée : refaite", J.croix() is Vector2i and J.croix() != Vector2i.ZERO)
	w().modifs = avant; w()._blocs.clear(); J.rendu.charger(w()); J.P.inv = inv; J.P.n.erase("croix"); J._spawn = 0; outil("epee"); J.moi.p = w().depart; J.ui.rafraichir()
## Beaucoup de graines : cachettes et salles secrètes
func caches() -> void:
	var g0 := int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 0; var sec := 0; var cof := 0; var nb := 0
	for g in range(g0, g0 + 6):
		var d := Time.get_ticks_usec(); var m := Monde.new(g * 7919 + 1); var t0 := (Time.get_ticks_usec() - d) / 1000; d = Time.get_ticks_usec(); m.cachettes.clear(); m._cacher(); var t1 := (Time.get_ticks_usec() - d) / 1000; m = Monde.new(g * 7919 + 1)
		var B := [0, 0, 0, 0]; var loin := []
		for c in m.cachettes:
			B[m.biome(Monde.centre(c))] += 1; var vu := atteint(m, c + Vector2i.DOWN, true, 2500); if m.objet(c) != "coffre_mousse" or not vu.keys().any(func(q): return m.sol(q) == 3): loin.append(c)
		ok("graine %d : cachettes %s, loin d'un chemin %s (monde %d ms, dont %d)" % [g, B, loin, t0, t1], B[0] == 6 and B[1] == 6 and B[2] >= 4 and B[3] == 6 and loin.is_empty())
		var faux := []
		for i in Monde.NB_DONJONS:
			var p := m.plan(i); var vu := atteint(m, Monde.case_de(p.depart), true); nb += 1; cof += p.coffrets.size()
			if p.coffrets.is_empty() or not p.coffrets.all(func(c): return m.objet(c) == "coffret" and touche(vu, c)) or not touche(vu, p.coffre): faux.append([i, "coffrets"])
			if p.secret == Vector2i.ZERO: continue
			sec += 1; if touche(vu, p.secret) or not touche(vu, p.fissure): faux.append([i, "ouverte"])
			if p.voile.is_empty() or p.voile.keys().any(func(l): var c: Vector2i = Monde.origine(i) + l; return m.sol(c) != 6 or m.objet(c) != ""): faux.append([i, "visible"])
			m.poser(p.fissure, 5, ""); if not touche(atteint(m, Monde.case_de(p.depart), true), p.secret) or m.objet(p.secret) != "coffret": faux.append([i, "murée"])
			m._blocs.clear(); if m.objet(p.secret) != "coffret" or m.sol(p.secret) != 5: faux.append([i, "oubliée"])
		ok("  donjons %s" % [faux], faux.is_empty())
	ok("salles secrètes : %d sur %d, coffrets %d" % [sec, nb, cof], sec > nb * .8)
func photos_tresors() -> void:
	J.entrer("Stroller"); J._spawn = 999; J.P.q = 31; J._ev = "x"; J._veille = 9999; Evenements.force = ""; Evenements.force_passant = ""; Ciel.forcee = 0; w().t = 60; J.P.inv = {"carte": 1, "torque": 1, "coucou": 1, "matriochka": 1, "corne_boire": 1, "etoile": 4, "bois": 20}
	var faire := func(n: String, p: Vector2, s := 2.0): J.moi.p = p; J.betes.clear(); await att(s); J.betes.clear(); J.ui.f_dire.visible = false; await photo(n)
	for b in 4: var c := w().cachettes[b * 6 + 1]; w().vaincus.yaga = true; await faire.call("t_bois%d" % b, Monde.centre(c) + Vector2(1.6, 1.8))
	J.moi.p = w().depart; var x := J.croix(); await faire.call("t_croix", Monde.centre(x) + Vector2(1.5, 1.5)); J._deterrer(x); await faire.call("t_terre", J.moi.p)
	var p := w().plan(0); for i in Monde.NB_DONJONS: if w().plan(i).secret != Vector2i.ZERO: p = w().plan(i); break
	var f: Vector2i = p.fissure; var vu := atteint(w(), Monde.case_de(p.depart), true); var v := Vector2i.ZERO; for k in Monde.COTES: if vu.has(f + k): v = k
	await faire.call("t_fissure", Monde.centre(f) + Vector2(v) * 1.5); w().poser(f, 5, ""); await faire.call("t_secret", Monde.centre(p.secret) + Vector2(0, 1.3)); await faire.call("t_coffret", Monde.centre(p.coffrets[0]) + Vector2(0, 1.5))
	J.P.inv.carte = 1; J.moi.p = w().depart; var o := V(-2, -1); for y in range(-2, 4): for i in range(-3, 8): w().poser(V(i - 2, y), 0, "")
	for i in 4: w().poser(o + Vector2i(i, 0), 0, Donnees.RELIQUES[i])
	await faire.call("t_reliques", Monde.centre(V(0, 1))); J.changer_langue(); J.ui.ouvrir_sac(true, "objets"); await photo("t_sac"); J.utiliser_objet("carte"); await att(2); await photo("t_carte"); J.ui.panneau.visible = false
func photos_cuisine() -> void:
	J.entrer("Stroller"); J._spawn = 999; J.P.q = 16; w().t = 60; Ciel.forcee = 0; J.P.inv = {"navet": 6, "graine": 9, "gibier": 2, "lait": 2, "oeuf": 4, "champignon": 3, "bois": 20, "oreille": 2, "queue": 1, "aile": 1, "flamme": 2}; J.ui.f_dire.visible = false
	for y in range(-7, 8): for x in range(-7, 9): if w().sol(V(x, y)) != 1 and not w().objet(V(x, y)) in ["", "fleur"]: w().poser(V(x, y), w().sol(V(x, y)), "")
	for i in 6: w().poser(V(-4 + i * 2, -3), 0, "passage", i)
	w().poser(V(-1, 0), 0, "cuisine"); J.P.plat = "ragout"; J.P.plat_t = 200; J.moi.p = Monde.centre(V(0, 1)); var m := Animaux.nouvel("vache", J.moi.p + Vector2(1.3, .3)); m.prive = 3; m.suit = 1; m.nom = "Bruna"; m.repas = w().t; w().animaux.append(m); J.ui.rafraichir(); await photo("k_jour"); w().t = 245; await photo("k_nuit")
	J.changer_langue(); J.ui.ouvrir_etabli("cuisine"); await photo("k_menu"); for p in Donnees.PLATS: if not p.begins_with("tourte_"): J.P.inv[p] = 1
	J.ui.ouvrir_sac(true); await photo("k_sac")
## Images et coût d'affichage d'un troupeau
func photos_animaux() -> void:
	var dessin := func(n: String): print("  ", n, " : triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " appels ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	J.entrer("Stroller"); J._spawn = 999; J.P.q = 15; J.P.inv = {"navet": 6, "graine": 9, "gibier": 2, "laine": 3, "lait": 2, "oeuf": 4, "bois": 20}; w().t = 60; Ciel.forcee = 0
	for y in range(-9, 8): for x in range(-9, 9): if w().sol(V(x, y)) != 1 and not w().objet(V(x, y)) in ["", "fleur"]: w().poser(V(x, y), w().sol(V(x, y)), "")
	var o := V(-4, -5); _pre(o, Vector2i(9, 7), 4)
	J.moi.p = Monde.centre(o + Vector2i(5, 7)); J.moi.a = PI; J.ui.rafraichir(); J.ui.f_dire.visible = false; await photo("a_sans"); dessin.call("sans animaux")
	var i := 0
	for k in ["mouton", "vache", "poule", "mouton", "vache", "poule", "mouton", "vache"]: var m := Animaux.nouvel(k, Monde.centre(o + Vector2i(1 + i % 4 * 2, 1 + i / 4 * 3))); m.prive = 3; m.nom = Donnees.NOMS[i]; m.a = [.6, -.5, 1.2, .1, .9, -.8, .3, .7][i]; m.repas = w().t if i % 3 else w().t - 400; m.s = [0, 2, 0, 1, 0, 2, 4, 0][i]; m.c = 99; m.ne = w().t - 20 if i in [5, 6] else Animaux.ADULTE; m.base = m.p; m.d = Vector2(.01, 0); w().animaux.append(m); i += 1
	var r := Animaux.nouvel("renard", J.moi.p + Vector2(1.3, .3)); r.prive = 2; r.nom = "Saga"; r.suit = 1; r.repas = w().t; w().animaux.append(r); J.betes.append(Betes.nouvelle("lievre", J.moi.p + Vector2(-3, 2))); J.betes.append(Betes.nouvelle("cerf", J.moi.p + Vector2(4, 3))); J.betes.map(func(b): b.s = 9)
	await photo("a_enclos"); dessin.call("avec 9 animaux"); J.rendu.horizon = true; J.moi.p = Monde.centre(o + Vector2i(4, 5)); J.moi.a = PI; await photo("a_pres"); J.rendu.horizon = false; J.changer_langue(); J.ui.ouvrir_animal(w().animaux[1]); await photo("a_fiche"); J.ui.panneau.visible = false
	for n in 24: var m := Animaux.nouvel(["mouton", "vache", "poule"][n % 3], Monde.centre(o + Vector2i(1 + n % 7, 1 + n / 7))); m.prive = 3; w().animaux.append(m)
	await photo("a_foule"); dessin.call("avec 33 animaux")
## Images des établis, des menus et de la tenue
func photos_etablis() -> void:
	await att(1); J.entrer("Stroller"); J.P.inv = {"bois": 30, "pierre": 24, "navet": 5, "poudre": 9, "graine": 6, "potion": 2, "retour": 1}; w().t = 60; var d := Monde.case_de(w().depart); J.moi.p = w().depart + Vector2(0, 1); J.moi.a = .8; var i := 0
	for k in Donnees.ETABLIS: w().poser(d + Vector2i(-2 + i * 2, -1), 4, k); i += 1
	J.P.equip = {"plastron": 1, "casque": 1, "sabots": 1}; J.ui.rafraichir(); J.rendu.cam.fov = 12; await photo("etablis")
	J.P.equip = {"plastron": 2, "casque": 2, "sabots": 1, "baton": 1}; J.P.epee = 1; outil("baton"); J.ui.rafraichir(); J.rendu.horizon = true; J.rendu.quart = 0; J.moi.p = w().depart + Vector2(2, 2); J.moi.a = PI / 4; await att(1); await photo("etablis_pres"); J.rendu.horizon = false
	J.ranger_outil(1, "baton"); await att(1); await photo("etablis_barre"); J.P.equip = {}; J.P.epee = 0; J.changer_langue()
	for k in Donnees.ETABLIS: J.ui.ouvrir_etabli(k); await photo("menu_" + k)
	J.ui.panneau.visible = false; J.ui.ouvrir_sac(); await photo("sac_etablis")
## Plusieurs graines : lieux atteignables à pied, donjons faisables, temps de fabrication. Option : première graine
## Chemins du nord où l'on ne peut pas marcher d'un bout à l'autre
func barrees(m: Monde) -> Array:
	var L := []
	for r in range(3, m.route_nord):
		for p in m.routes[r]:
			var q := Vector2(roundi(p.x), roundi(p.y)) + Vector2.ONE
			if not m.libre(q, .25) and q.distance_to(Vector2(m.isba)) > 7 and q.distance_to(Vector2(m.autel)) > 7 and q.distance_to(Vector2(m.rune)) > 4 and m.entrees.all(func(e): return q.distance_to(Vector2(e)) > 3) and not L.has(r): L.append(r)
	return L
func mondes() -> void:
	var g0 := int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 0
	for g in range(g0, g0 + 5):
		var d := Time.get_ticks_usec(); var m := Monde.new(Codes.NB - 1 if g == 0 else g * 7919 + 1); var t1 := Time.get_ticks_usec(); var n := Monde.TAILLE / 4; var vu := {}; var pile := [Vector2i(m.depart) / 4]; vu[pile[0]] = true
		while pile:
			var c: Vector2i = pile.pop_back()
			for s in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]: var q: Vector2i = c + s; if not vu.has(q) and (m._imposes.has(q * 4) or m.clairs.any(func(l): return l[0].distance_to(Vector2(q * 4)) < l[2]) or m.terre(q * 4)): vu[q] = true; pile.append(q)
		var hors := range(10).filter(func(i): return not vu.has(m.entrees[i] / 4)); print("  graine ", m.graine, " ", Codes.ecrire(m.graine), " init ", (t1 - d) / 1000, " ms, terre ", vu.size() * 100 / (n * n), " %")
		ok("donjons atteignables %s" % [hors], hors.is_empty() and vu.has(m.autel / 4)); var bon := true
		for i in Monde.NB_DONJONS:
			var p := m.plan(i); var v2 := {Monde.case_de(p.depart): true}; var f := v2.keys(); var atteint := false
			while f:
				var c: Vector2i = f.pop_back()
				for s in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]: var q: Vector2i = c + s; if q == p.coffre: atteint = true
				for s in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]: var q: Vector2i = c + s; if not v2.has(q) and not m.solide(Monde.centre(q)): v2[q] = true; f.append(q)
			if not atteint: bon = false
		ok("routes hors des ronces", range(5, m.route_nord - 1).all(func(i): return Array(m.routes[i]).all(func(p): return (p.y > m.front(int(p.x)) + 2) == (i < 8))))
		# monts : tout se rejoint à pied depuis le drakkar, sans traverser de mer, et l'île ne touche pas le bord
		var dep := m.quais[1] - Vector2i(0, 2); var v3 := {dep / 2: true}; var f3 := [dep]; var glace := 0; var terre := 0
		while f3:
			var c: Vector2i = f3.pop_back(); terre += 1; glace += int(m.sol(c) == 7)
			for s in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]: var q: Vector2i = c + s * 2; if not v3.has(q / 2) and m.sol(q) != 1 and m.sol(q - s) != 1 and not m.solide(Monde.centre(q)) and not m.solide(Monde.centre(q - s)): v3[q / 2] = true; f3.append(q)
		var buts := [m.ygg + Vector2i(0, 3), m.entrees[10] + Vector2i(0, 2), m.entrees[11] + Vector2i(0, 2)]; var manque := buts.filter(func(b): return not range(-1, 2).any(func(x): return range(-1, 2).any(func(y): return v3.has((b + Vector2i(x, y)) / 2))))
		var froides := range(m.route_nord, m.routes.size()).filter(func(r): return Array(m.routes[r]).any(func(p): return m.sol(Vector2i(roundi(p.x), roundi(p.y))) == 1 and m.quais.all(func(z): return p.distance_to(Vector2(z)) > 5)))
		ok("monts : %d cases, glace %d %%, ygg %s, manque %s, routes dans l'eau %s" % [terre * 4, glace * 100 / maxi(1, terre), m.ygg, manque, froides], manque.is_empty() and froides.is_empty() and terre > 10000 and glace * 100 / terre in range(3, 40))
		ok("drakkars à quai %s" % [m.quais], m.objet(m.quais[0]) == "drakkar" and m.objet(m.quais[1]) == "drakkar" and m.libre(Monde.centre(m.quais[0]) + Vector2(0, 1.6), .25) and m.libre(Monde.centre(m.quais[1]) - Vector2(0, 1.6), .25))
		# marais : zones, mines laissées à la forêt, chemins praticables une fois le passage ouvert, et fermés avant
		var mines := range(4, 8).filter(func(i): return m.biome(Monde.centre(m.entrees[i])) == 1).size(); var ecart: Array = range(4, 10).map(func(i): return m.front2(m.entrees[i].x) - m.entrees[i].y)
		m.boss1 = true; var ferme := barrees(m); m.vaincus.roi = true; var ouvert := barrees(m)
		var eau := 0; for y in range(-30, 30): for x in range(-30, 30): eau += int(m.sol(m.isba + Vector2i(x, y)) == 1)
		ok("marais : %d mines en forêt, écart %s, isba %s, routes fermées %s puis %s, eau %d %%" % [mines, ecart, m.isba, ferme, ouvert, eau / 36], mines >= 1 and ecart.all(func(e): return absi(e) > 12) and ferme == [3] and ouvert.is_empty() and m.objet(m.isba) == "isba" and range(8, 10).all(func(i): return m.biome(Monde.centre(m.entrees[i])) == 2))
		ok("coffres atteignables", bon and range(Monde.NB_DONJONS).all(func(i): return m.libre(Monde.centre(m.entrees[i]) + Vector2(0, 1.4), .25)))
func vitesse() -> void:
	J.entrer("x"); var m := Monde.new(4242); var d := Time.get_ticks_usec(); for i in 64: m._bloc(Vector2i(20 + i % 8, 30 + i / 8))
	print("  bloc ", (Time.get_ticks_usec() - d) / 64, " µs")
	var oi := Monde.bloc_de(m.isba) - Vector2i(4, 4); d = Time.get_ticks_usec(); for i in 64: m._bloc(oi + Vector2i(i % 8, i / 8))
	print("  bloc du marais ", (Time.get_ticks_usec() - d) / 64, " µs"); d = Time.get_ticks_usec(); for i in 20: J.rendu._haut(oi + Vector2i(i % 5, i / 5))
	print("  relief du marais ", (Time.get_ticks_usec() - d) / 20, " µs"); d = Time.get_ticks_usec(); for i in 20: J.rendu._remplir(oi + Vector2i(i % 5, i / 5))
	print("  bloc du marais affiché ", (Time.get_ticks_usec() - d) / 20, " µs")
	oi = Monde.bloc_de(m.ygg) - Vector2i(4, 4); d = Time.get_ticks_usec(); for i in 64: m._bloc(oi + Vector2i(i % 8, i / 8))
	print("  bloc des monts ", (Time.get_ticks_usec() - d) / 64, " µs"); for y in range(-1, 6): for x in range(-1, 7): w()._bloc(oi + Vector2i(x, y))
	d = Time.get_ticks_usec(); for i in 20: J.rendu._haut(oi + Vector2i(i % 5, i / 5))
	print("  relief des monts ", (Time.get_ticks_usec() - d) / 20, " µs"); d = Time.get_ticks_usec(); for i in 20: J.rendu._remplir(oi + Vector2i(i % 5, i / 5))
	print("  bloc des monts affiché ", (Time.get_ticks_usec() - d) / 20, " µs")
	for y in range(-1, 6): for x in range(-1, 7): w()._bloc(Vector2i(20 + x, 30 + y))
	d = Time.get_ticks_usec(); for i in 20: J.rendu._haut(Vector2i(20 + i % 5, 30 + i / 5))
	print("  bloc relief ", (Time.get_ticks_usec() - d) / 20, " µs"); d = Time.get_ticks_usec(); for i in 20: J.rendu._terrain(Vector2i(20 + i % 5, 30 + i / 5)).free()
	print("  bloc terrain ", (Time.get_ticks_usec() - d) / 20, " µs"); d = Time.get_ticks_usec(); for i in 20: J.rendu._remplir(Vector2i(20 + i % 5, 30 + i / 5))
	print("  bloc affiché ", (Time.get_ticks_usec() - d) / 20, " µs"); var pire := 0.0; var total := 0.0
	for i in 300: J.moi.p = w().depart + Vector2(0, i * .5); d = Time.get_ticks_usec(); await process_frame; var x := (Time.get_ticks_usec() - d) / 1000.0; if i > 30: pire = maxf(pire, x); total += x
	var o := Monde.case_de(w().depart) + Vector2i(-3, -3); J.moi.p = w().depart; await att(.5); var L: Array[Vector2i] = []; for y in 6: for x in 6: L.append(o + Vector2i(x, y))
	d = Time.get_ticks_usec(); J._finir(L, true); await process_frame; print("  finir une maison de 36 cases ", (Time.get_ticks_usec() - d) / 1000.0, " ms")
	d = Time.get_ticks_usec(); for i in 20: J.rendu._remplir(Monde.bloc_de(o)); 
	print("  bloc avec maison et toit ", (Time.get_ticks_usec() - d) / 20, " µs"); d = Time.get_ticks_usec(); for i in 20: J.rendu._remplir(Monde.bloc_de(o), false)
	print("  le même, toit gardé ", (Time.get_ticks_usec() - d) / 20, " µs")
	for n in 24: var z := Animaux.nouvel(["mouton", "vache", "poule"][n % 3], J.moi.p + Vector2(n % 6, n / 6)); z.prive = 3; w().animaux.append(z)
	d = Time.get_ticks_usec(); for i in 200: J._paitre(.016)
	print("  24 animaux, vie ", (Time.get_ticks_usec() - d) / 200, " µs par image"); d = Time.get_ticks_usec(); for i in 200: J.rendu._troupeau(J.moi.p, .016)
	print("  24 animaux, affichage ", (Time.get_ticks_usec() - d) / 200, " µs par image")
	print("  course : image moyenne %.1f ms, pire %.1f ms" % [total / 270, pire])
func hote() -> void:
	w().poser(V(5, 7), 0, "bahut"); w().fixer(V(5, 7), "bois", 30); w().poser(V(5, 11), 0, "pose"); w().fixer(V(5, 11), "bois", 12); w().fixer(V(5, 11), "hache2:7", 1); J.heberger("Hote", "Mon Village"); ok("village ouvert", J.reseau.en_ligne()); J.moi.p = w().depart; w().t = 30; var am := Animaux.nouvel("mouton", Vector2(V(2, 3))); am.prive = 2; am.nom = "Flocon"; am.repas = 0; w().t = 200; w().animaux.append(am); var sv := Animaux.nouvel("poule", Vector2(V(3, 4))); w().animaux.append(sv); await att(7); ok("invité vu", J.autres.size() == 1); var vus := [0]; J.reseau.recu.connect(func(s, _d, _de): if s == "sort": vus[0] += 1)
	var c := vide(); J.P.inv.bois = 50; J.moi.p = Monde.centre(c) + Vector2(0, 1.2); outil("mur"); J.murer(Monde.arete(c, Vector2i.UP)); var k := Betes.nouvelle("korrigan", Vector2(V(4, 2))); J.betes.append(k); await att(5); ok("coffre partagé : ce que l'invité y a fait %s" % w().reserves, w().reserves.get(V(5, 7)) == {"pierre": 12}); ok("par terre : l'invité a repris un tas et posé le sien", w().objet(V(5, 11)) == "" and not w().reserves.has(V(5, 11)) and w().reserves.values().has({"poudre": 3})); ok("porte de l'invité reçue", w().objet(V(-3, 7)) == "porte"); ok("trésor partagé par l'invité", J.P.inv.get("etoile", 0) > 0 and w().objet(V(2, 6)) == "coffre_mousse_ouvert"); ok("monstre frappé par l'invité", k.hp < k.maxi); ok("tenue de l'invité reçue", J.autres.values().any(func(j): return j.equip == (6 << 6 | 4 << 11 | 4 << 15 | 2 << 20) and j.epee == 5)); ok("sort de l'invité vu", J.rendu._traits.size() > 0 or vus[0] > 0); var F := {}; var f0 := Time.get_ticks_msec(); while Time.get_ticks_msec() - f0 < 9000 and not (F.has("sanglier") and F.has(1)):
		await process_frame
		for j in J.autres.values():
			F[j.forme] = true; F[j.geste] = true
	ok("animal de l'hôte nommé, suivi et sauvage nourri par l'invité", am.nom == "Nuage" and am.suit > 1 and am.repas < 0 and sv.prive == 1 and am.p.distance_to(J.autres.values()[0].p) < 4)
	ok("transformation et esquive de l'invité vues", F.has("sanglier") and F.has(1))
	w().boss1 = true; var fin := Time.get_ticks_msec() + 6000; while Time.get_ticks_msec() < fin and not J.betes.any(func(m): return m.k == "roi"): await process_frame
	ok("boss réveillé par l'invité", J.betes.any(func(m): return m.k == "roi")); await att(.6); for m in J.betes.duplicate(): if m.k == "roi": m.s = 4; for n in 40: J.frapper(m.id, 8, Vector2.UP)
	ok("roi vaincu chez l'hôte", w().vaincus.has("roi")); await att(1)
	w().vaincus.vodianoi = true; J.moi.pv = 50; J.moi.inv = 99; fin = Time.get_ticks_msec() + 6000; while Time.get_ticks_msec() < fin and not J.betes.any(func(m): return m.k == "hutte"): await process_frame
	ok("maison levée par l'invité", J.betes.any(func(m): return m.k == "hutte") and w().isba_levee()); J.moi.p = Monde.centre(w().isba) + Vector2(3, 5); J.moi.pv = 50; await att(.5); for m in J.betes.duplicate(): if m.k == "hutte": for n in 40: J.frapper(m.id, 8, Vector2.UP)
	for m in J.betes: m.s = 4; m.c = 99
	await att(1.6); ok("fiole de l'invité : touche et soigne l'hôte", J.moi.pv in [60, 61] and J.betes.any(func(m): return m.k == "yaga" and m.hp < m.maxi)); for m in J.betes.duplicate(): for n in 60: J.frapper(m.id, 8, Vector2.UP)
	ok("Baba Yaga vaincue", w().vaincus.has("yaga")); J._spawn = 0; await att(1); J._spawn = 999; J.betes.clear(); var ge := Betes.nouvelle("schrat", Monde.centre(w().quais[1]) + Vector2(0, -5)); ge.s = 4; ge.c = 30; J.betes.append(ge); J.moi.p = ge.p + Vector2(4, 0); var so := [0]; J.reseau.recu.connect(func(s, _d, _de): if s == "souffle": so[0] += 1)
	fin = Time.get_ticks_msec() + 8000; while Time.get_ticks_msec() < fin and ge.s != 10: await process_frame
	ok("souffle de l'invité au nord : monstre gelé chez l'hôte", ge.s == 10 and so[0] > 0 and J.autres.values()[0].forme == "dragon" and J.autres.values()[0].p.y < 0); await att(1)
func invite() -> void:
	await att(2); J.rejoindre("Invite", "mon village"); await att(3.5); ok("monde reçu", J.actif and not J.reseau.hote() and J.w.graine == 4242); ok("arrivé au village", w().village(J.moi.p) == 0); J.moi.p = w().depart; await att(.3)
	ok("coffre de l'hôte reçu", w().bahuts.has(V(5, 7)) and w().reserves.get(V(5, 7)) == {"bois": 30}); J.P.inv.bois = 99; J._deplacer(V(5, 7), "bois", -20); J._deplacer(V(5, 7), "pierre", 12); J.reseau.envoyer("depot", [V(5, 7), "bois", -99], 1); J.P.inv.navet = 0; J.P.inv.poudre = 3; J._ramasser(V(5, 11)); ok("hache de l'hôte ramassée", J.P.inv.bois == 111 and J.possede("hache") == 2 and J.P.usure.get("hache2") == 7); J.poser_objet("poudre", 3); J.reseau.envoyer("depot", [V(5, 9), "navet", 4], 1); J.reseau.envoyer("depot", [V(5, 7), "faux", 4], 1)
	await att(3); ok("coffre : l'hôte compte, et rend ce qui n'a pas pu se faire %s" % J.P.inv, J.P.inv.bois == 22 and J.P.inv.navet == 4 and w().reserves.get(V(5, 7)) == {"pierre": 12}); ok("tas vidé : disparu", w().objet(V(5, 11)) == "" and w().reserves.values().has({"poudre": 3})); ok("hôte vu", J.autres.has(1)); ok("mur de l'hôte reçu", w().modifs.values().any(func(m): return "mur" in m)); ok("monstre vu", J.betes.size() > 0); J.poser(V(-3, 7), 0, "porte"); J.poser(V(2, 6), 0, "coffre_mousse"); J._utiliser(V(2, 6)); ok("coffre ouvert par l'invité", J.P.inv.get("etoile", 0) > 0 and w().objet(V(2, 6)) == "coffre_mousse_ouvert"); J.P.equip = {"plastron": 2, "casque": 1, "sabots": 1, "baton": 1}; outil("baton"); J.agir(); J.P.vetements = {"robe": 4, "lapin": 2}; J.P.habit = "robe"; J.P.bonnet = "lapin"
	var A := w().animaux.filter(func(m): return m.ami()); var S := w().animaux.filter(func(m): return not m.ami() and m.k == "poule"); ok("animaux de l'hôte vus", A.size() == 1 and A[0].nom == "Flocon" and S.size() > 0); var nl: int = J.P.inv.get("laine", 0); J.demander(A[0].id, "prendre"); J.P.inv.graine = 5; J.offrir(S[0]); await att(.4)
	ok("laine reçue, confiance vue", J.P.inv.get("laine", 0) > nl and S[0].prive == 1); J.demander(A[0].id, "suivre"); J.demander(A[0].id, "nommer", "Nuage"); await att(.3); ok("fiche à jour", A[0].nom == "Nuage" and A[0].suit == J.moi.id)
	for m in J.betes: J.reseau.envoyer("frappe", [m.id, 1, Vector2.UP], 1)
	await att(4); J.P.pouvoirs = ["sanglier"]; J.P.pouvoir = "sanglier"; J.transformer(); await att(.5); J.esquiver(); await att(1.5)
	J.moi.p = Monde.centre(w().rune) + Vector2(0, 5); await att(.4); J._reveiller("roi"); await att(.4); ok("boss vu par l'invité", J.betes.any(func(m): return m.k == "roi")); await att(1.6); ok("victoire partagée", w().vaincus.has("roi"))
	J.P.pouvoirs = ["sorciere"]; J.choisir_pouvoir("sorciere"); await att(.5); J.transformer(); J.moi.p = Monde.centre(w().isba) + Vector2(0, 5); J.moi.inv = 99; await att(.4); J._reveiller("hutte"); await att(.4); ok("maison debout vue par l'invité", J.betes.any(func(m): return m.k == "hutte") and w().isba_levee())
	var f2 := Time.get_ticks_msec() + 3000; while Time.get_ticks_msec() < f2 and not J.betes.any(func(m): return m.k == "yaga"): await process_frame
	var ya: Betes.Bete = null; for m in J.betes: if m.k == "yaga": ya = m
	ok("Baba Yaga vue par l'invité", ya != null); await att(.3); if ya: J.moi.p = ya.p + Vector2(0, 3.5); J.moi.a = PI
	J._recharge = 0; J.agir(); await att(2); ok("fin du combat partagée", w().vaincus.has("yaga") and w().objet(w().isba) == "isba")
	if J.moi.forme: J._recharge = 0; J.transformer()
	J.P.pouvoirs = ["dragon"]; J.choisir_pouvoir("dragon"); J.moi.p = Monde.centre(w().quais[0]) + Vector2(0, 1.4); J._utiliser(w().quais[0]); ok("l'invité prend le drakkar", J.moi.p.y < 0); await att(1); var gel: Betes.Bete = null; for m in J.betes: if m.k == "schrat": gel = m
	ok("monstre du nord vu", gel != null); if gel: J.moi.p = gel.p + Vector2(0, 3); J.moi.a = PI; J._recharge = 0; J.transformer(); await att(.4); J.moi.souffle = 100; J._recharge = 0; J.agir(); await att(.8); ok("gel vu par l'invité", J.betes.any(func(m): return m.s == 10))
## Serveur permanent : lance un vrai serveur à côté, y entre, le coupe et y revient
var _pid := 0
func lancer_serveur(d: String) -> void:
	var moi := OS.get_environment("XDG_DATA_HOME"); OS.set_environment("XDG_DATA_HOME", d); _pid = OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--log-file", d + "/journal.txt", "--", "serveur"]); OS.set_environment("XDG_DATA_HOME", moi); await att(4)
func jusque(f: Callable, s: float) -> bool:
	var fin := Time.get_ticks_msec() + s * 1000; while Time.get_ticks_msec() < fin and not f.call(): await process_frame
	return f.call()
func permanent() -> void:
	var d := "/tmp/essai-serveur"; OS.execute("rm", ["-rf", d]); var u := d + "/godot/app_userdata/A Northern Stroll"; DirAccess.make_dir_recursive_absolute(u)
	var C := ConfigFile.new(); C.set_value("serveur", "mot", "troll qui dort"); C.set_value("serveur", "port", 24700); C.set_value("serveur", "monde", Codes.ecrire(77)); C.save(u + "/serveur.cfg"); await lancer_serveur(d)
	if DirAccess.dir_exists_absolute("user://copies"): for f in DirAccess.get_files_at("user://copies"): DirAccess.remove_absolute("user://copies/" + f)
	w().poser(Vector2i(600, 600), 4, ""); J.P.q = 7; J.P.n = {"bois": 30}; J.P.lit = w().depart + Vector2(3, 0); J.moi.p = w().depart + Vector2(0, 2); var chez: Vector2 = J.moi.p; var lit: Vector2 = J.P.lit
	var a_moi := func(): return not J.actif and not J.invite and w().graine == 4242 and w().sol(Vector2i(600, 600)) == 4 and J.P.q == 7 and J.P.n.get("bois") == 30 and J.P.lit == lit and J.moi.p == chez
	J.ui.aller("monde"); var B := func(n: String): return J.ui.accueil.find_child(n, true, false)
	B.call("s_ajouter").pressed.emit(); B.call("s_adresse").text = "pas une adresse"; B.call("s_garder").pressed.emit(); ok("mauvaise adresse refusée", J.P.serveurs.is_empty())
	B.call("s_adresse").text = "127.0.0.1:24700"; B.call("s_mot").text = "autre chose"; B.call("s_nom").text = "Chez nous"; B.call("s_garder").pressed.emit(); ok("serveur dans la liste", J.P.serveurs.size() == 1 and B.call("s_0").text == "Chez nous")
	B.call("s_0").pressed.emit(); ok("mauvais mot de passe refusé", await jusque(func(): return J.ui.l_etat.text == "Mauvais mot de passe.", 6) and a_moi.call()); await att(4); ok("et pas de nouvel essai", not J._attend and J._reprise <= 0)
	J.garder_serveur(0, "Chez nous", "127.0.0.1:24700", "troll qui dort"); J.ui.aller("monde"); B.call("s_0").pressed.emit(); ok("entré", await jusque(func(): return J.actif, 6) and w().graine == 77 and J.invite and J.permanent)
	ok("nouveau venu : au village, premier objectif", J.P.q == 0 and J.P.lit == null and J.moi.p == w().accueil()); J.moi.p = w().depart; await att(3); ok("personne d'autre : le serveur n'a pas de personnage", J.autres.is_empty())
	var t: float = w().t; J.betes.clear(); w().t = 205; ok("monstres et animaux du serveur", await jusque(func(): return J.betes.size() + w().animaux.size() > 0, 15)); await att(.5); ok("l'heure vient du serveur", absf(w().t - t) < 40)
	J.changer_rythme(); ok("rythme changé depuis un téléphone", await jusque(func(): return w().rythme == 1, 3)); J.changer_difficulte(1); ok("difficulté aussi", await jusque(func(): return w().difficulte == "difficile", 3)); var c := vide(); J.poser(c, 4, "lit"); J.moi.p = Monde.centre(c) + Vector2(0, 1); J._utiliser(c); J.poser(c + Vector2i(0, -1), 4, "bahut"); J._deplacer(c + Vector2i(0, -1), "bois", 70); J.P.q = 4; var ici: Vector2 = J.moi.p; await att(.5); J.sauver(); await att(1)
	var relu = Jeu._relire(Jeu.FICHIER); ok("fermé en pleine visite : ma partie reste la mienne", relu.joueur.q == 7 and relu.joueur.lit == lit and relu.monde.graine == 4242)
	J.sortir("monde"); ok("rentré chez moi", a_moi.call()); await att(1); J.ui.aller("monde"); B.call("s_0").pressed.emit(); await jusque(func(): return J.actif, 6)
	ok("retrouve place, lit et objectif", J.actif and J.P.q == 4 and J.P.lit == ici and J.moi.p.distance_to(ici) < .3 and w().objet(c) == "lit" and w().rythme == 1); await att(11)
	OS.kill(_pid); ok("serveur tombé : chez moi, rien de perdu", await jusque(func(): return not J.actif, 40) and a_moi.call()); await lancer_serveur(d); ok("il revient : on y retourne seul, coffre gardé", await jusque(func(): return J.actif, 30) and w().reserves.get(c + Vector2i(0, -1)) == {"bois": 70} and w().objet(c) == "lit" and J.P.q == 4 and J.P.lit == ici)
	J.sortir("monde"); ok("sortir arrête les essais", J._reprise <= 0 and a_moi.call()); ok("sauvegarde du jour", DirAccess.get_files_at(u + "/sauvegardes").size() == 1)
	ok("copie ouverte sur le téléphone", J.a_copie(0) and J.ouvrir_copie(0) and w().graine == 77 and w().objet(c) == "lit" and J.P.q == 4); OS.kill(_pid)
func photo(n: String) -> void:
	RenderingServer.render_loop_enabled = false; await att(.8); RenderingServer.render_loop_enabled = true; for i in 3: await process_frame   # rien n'est dessiné pendant l'attente ; à retirer si le jeu utilise un jour des particules de la carte graphique
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("user://%s.png" % n)
## Images de la page de téléchargement, dans les deux langues (`outils/page/vues.sh`) : gourdin, village, aurore
func photos_page() -> void:
	J.P.bois = []; J.P.barre = Donnees.BARRE.duplicate(); J.P.inv = {"bois": 6, "graine": 5}; J.entrer("Stroller"); J._spawn = 999; J._ici = 0; J._ev = "x"; J._veille = 9999; Evenements.force = ""; Evenements.force_passant = ""; Ciel.forcee = 0
	var j := Donnees.JOUR; var eau = Evenements.coin(w(), "eau", 0); var vil := w().villages[0]
	for k in [["gourdin", 60.0, w().depart + Vector2(0, 2), .8, true, 0.0], ["village", j + 60.0, Monde.centre(vil.c) + Vector2(0, 2.4), .8, false, 0.0], ["aurore", j * 2 + 250, eau[0] if eau else w().depart, PI, true, -PI / 4]]:
		w().t = k[1]; J.moi.p = k[2]; J.moi.a = k[3]; J.rendu.horizon = k[4]; J.rendu.suivi = k[5]; J.P.q = 0 if k[0] == "gourdin" else 30; J.ui.rafraichir(); RenderingServer.render_loop_enabled = false; await att(3)   # photo() dessine de nouveau
		for l in ["en", "fr"]: J.ui.f_dire.visible = false; J.ui._msg = 0; J.betes.clear(); await photo("page_%s_%s" % [k[0], l]); J.changer_langue()
## Accueil debout puis couché : personnages, création, mondes
func photos_persos() -> void:
	J.persos(); J.P.merge({"id": 1, "nom": "Jibey", "c": 1, "q": 12, "epee": 1, "fr": true, "muet": true}, true); J.P.equip = {"plastron": 2, "casque": 1, "sabots": 1}; J._reglages(); w().poser(V(1, 3), 0, "feu", 0); w().t = 60; J._mien = J._carnet(); J.creer_perso("Maïa", 5); J.P.merge({"q": 3, "habit": "robe", "bonnet": "lapin", "vetements": {"robe": 4, "lapin": 2}}, true); J.changer_monde(77); J.P.q = 1; J.creer_perso("Olaf", 3)
	for t in [Vector2i(720, 1440), Vector2i(1600, 720)]:
		root.size = t; var s: String = "d" if t.x < t.y else "c"; J.ui.aller("persos"); await att(4); await photo("h_persos_" + s); J.ui._ouvrir_atelier(true); J.ui.nom.text = "Sven"; await photo("h_creer_" + s); J.ui.reculer(); J.ui.aller("monde"); await photo("h_monde_" + s)
func photos() -> void:
	await att(1); await photo("accueil"); J.entrer("Stroller"); J.P.inv.merge({"bois": 60, "pierre": 40, "navet": 5, "poudre": 9}, true)
	w().t = 60; J.moi.p = w().depart + Vector2(0, 1); var o := V(-3, -4)
	for y in 4: for x in 5:
		var c := o + Vector2i(x, y); var bord := x == 0 or x == 4 or y == 0 or y == 3; w().poser(c, 4, ("porte" if x == 2 and y == 3 else "mur") if bord else "lit" if x == 1 and y == 1 else "", 0)
	for x in 5: for y in 2: w().poser(V(3 + x, y), 2, "navet", w().t - 25 * x)
	w().poser(V(1, 3), 0, "feu", 0); J.betes.append(Betes.nouvelle("korrigan", Vector2(V(4, 4)))); J.ui.rafraichir()
	await photo("jour"); var a := trouver("arbre"); pres(a); outil("hache"); await frapper(1); await att(.15); await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("user://arbre.png")
	J.moi.p = Monde.centre(w().entrees[0]) + Vector2(0, 2); await photo("entree"); J._utiliser(w().entrees[0]); await att(.7); await photo("donjon"); J.moi.p = Monde.centre(w().plan(0).coffre) + Vector2(0, 2); J.P.image = 1; J._qualite(); await photo("coffre"); J.rendu.horizon = true; await att(1); await photo("pres_donjon"); J.rendu.horizon = false; await att(1); J.ui.ouvrir_carte(); await att(4); await photo("carte"); J.ui.panneau.visible = false
	J.moi.p = w().depart + Vector2(40, 60); await photo("loin"); J.rendu.horizon = true; J.moi.p = Monde.centre(w().entrees[0]) + Vector2(2, 5); await att(1.2); await photo("pres_ile"); J.rendu.horizon = false; await att(1); J.moi.p = Vector2(w().depart.x - 7, w().front(int(w().depart.x)) + 6); await photo("frontiere")
	J.moi.p = w().depart + Vector2(0, 1); J.P.image = 0; J._qualite(); await photo("leger"); J.P.image = 3; J._qualite(); J.rendu.horizon = true; w().t = 196; await att(1.5); await photo("soir"); J.rendu.horizon = false; w().t = 250; Ciel.forcee = 3; await att(3); await photo("nuit"); J.ui.ouvrir_sac(); await photo("sac"); J.ui.ouvrir_menu(); await photo("menu")
	print("triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " appels ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
## Le jeu et tous ses menus, téléphone couché ; « photos_couche 720 1600 » : debout
func photos_couche() -> void:
	var A := OS.get_cmdline_user_args(); root.size = Vector2i(int(A[1]), int(A[2])) if A.size() > 2 else Vector2i(1600, 720); await process_frame; await photo("p_accueil"); J.entrer("Stroller"); w().t = 60; J.moi.p = w().depart + Vector2(0, 1); J.P.inv.merge({"bois": 60, "pierre": 40, "navet": 5, "poudre": 9, "laine": 3, "petale": 9}, true); J.P.pouvoirs = ["sanglier"]; J.P.pouvoir = "sanglier"; J.P.plat = Donnees.PLATS.keys()[0]; J.P.plat_t = 200.0
	J.betes.append(Betes.nouvelle("twrch", J.moi.p + Vector2(-3, -5))); J.ui.rafraichir(); J.ui.dire("Code copié. Un copain qui l’écrit aura la même île.", 9); await photo("p_jeu"); J.betes.clear(); J.ui.f_dire.visible = false
	var L := {"menu": J.ui.ouvrir_menu, "sac": J.ui.ouvrir_sac.bind(true), "batir": J.ui.ouvrir_batir, "teintes": J.ui.ouvrir_teintes.bind("toit"), "cuisine": J.ui.ouvrir_etabli.bind("cuisine"), "metier": J.ui.ouvrir_etabli.bind("metier"), "carte": J.ui.ouvrir_carte}
	for n in L: L[n].call(); await photo("p_" + n)
	J.ui.panneau.visible = false
func photos_heros() -> void:
	J.entrer("Stroller"); w().t = 60; J.moi.p = w().depart + Vector2(0, 1); J.P.pouvoirs = ["sanglier"]; J.P.pouvoir = "sanglier"; J.P.q = 10; J.P.xp = {"bucheron": 60.0, "coureur": 20.0}; J.ui.rafraichir(); await att(3)
	J.transformer(); await att(.35); await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("user://h_transforme.png"); J.rendu.horizon = true; J.moi.a = .6; J._spawn = 99; await att(2); J.ui.f_dire.visible = false; await photo("h_sanglier")
	J.ui.ouvrir_sac(); await process_frame; await process_frame; J.ui.panneau.get_child(0).scroll_vertical = 330; await photo("h_sac")
func doigt(i: int, p: Vector2, bas: bool) -> void: var e := InputEventScreenTouch.new(); e.index = i; e.pressed = bas; e.position = root.get_screen_transform() * p; Input.parse_input_event(e); Input.flush_buffered_events()
func glisse(i: int, p: Vector2, r := Vector2.ZERO) -> void: var e := InputEventScreenDrag.new(); e.index = i; e.relative = root.get_screen_transform().basis_xform(r); e.position = root.get_screen_transform() * p; Input.parse_input_event(e); Input.flush_buffered_events()
func icone() -> void:
	J.rendu.icones({"k": "korrigan"}); var v: SubViewport = J.rendu.get_child(-1); v.size = Vector2i(512, 512); v.get_child(0).look_at_from_position(Vector3(.6, 1.2, 4), Vector3.ZERO); v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; await att(.5); v.get_texture().get_image().save_png("user://icone.png")
## Coût de chaque scène chargée, chiffres de l'ordinateur d'essai : triangles et appels de dessin (sous xvfb-run), puis temps de calcul du jeu par image, moyen et pire.
## Une seule scène : mesures prairie (ou maison, animaux, recolte, foret, marais, monts, horizon, donjon, boss, marche)
## Le coin de prairie le plus fleuri du monde
func _plein_champ() -> Vector2:
	var b := Vector2.ZERO; var n := -1
	for y in range(480, 860, 12): for x in range(200, 820, 12):
		var s := 0; for j in range(-20, 21, 5): for i in range(-20, 21, 5): if w().brut(Vector2i(x + i, y + j)) in Donnees.PRES: s += 1
		if s > n: n = s; b = Vector2(x + .5, y + .5)
	return b
func mesures() -> void:
	J.entrer("Stroller"); J.ui.f_dire.visible = false; J.P.q = 28; w().boss1 = true; w().vaincus = {"krampus": true, "roi": true, "vodianoi": true, "yaga": true}; w().t = 60; Ciel.forcee = 0; var d0 := w().depart; var H := Monde.DESSUS
	var vi: Villages.Village = w().villages[5]; var lieux := {"ville": Monde.centre(vi.c) + Vector2(1.5, 2.5), "village": Monde.centre(w().villages[1].c) + Vector2(0, 2), "prairie": d0, "champ": _plein_champ(), "maison": d0, "animaux": d0, "recolte": d0 + Vector2(60, 60), "foret": Monde.centre(w().rune) + Vector2(0, 14), "marais": Monde.centre(w().isba) + Vector2(3, 9), "monts": Monde.centre(w().quais[1]) + Vector2(0, -12), "horizon": Monde.centre(w().rune) + Vector2(0, 14), "donjon": w().plan(4).depart, "boss": Monde.centre(w().ygg) + Vector2(1, 5), "marche": Monde.centre(w().rune) + Vector2(0, 14)}
	var A := OS.get_cmdline_user_args(); if "zoom" in A: J.P.zoom = 4; J._reglages()
	for n in lieux:
		if lieux.keys().any(func(l): return l in A) and not n in A: continue
		J.betes.clear(); w().animaux.clear(); J.moi.p = lieux[n]; J.rendu.horizon = n == "horizon"; J._spawn = 1e9; J.set_process(true)
		if n == "maison":
			J.P.inv.merge({"bois": 9000, "pierre": 9000}, true); var o := V(-3, -4)
			for i in 6: for c in [[Vector2i(i, 0), Vector2i.UP], [Vector2i(0, i), Vector2i.LEFT], [Vector2i(5, i), Vector2i.RIGHT], [Vector2i(i, 5), Vector2i.DOWN]]: w().poser(o + c[0], 0, ""); w().poser(Monde.arete(o + c[0], c[1]), 6, "porte" if i == 2 and c[1] == Vector2i.DOWN else "fenetre" if i % 2 else "mur", 1)
			J._finir(w().piece(o), true); J._monter_etage(w().maison(o)); var L := ["table", "chaise", "etagere", "plante", "lanterne", "banniere", "lit", "forge", "cuisine", "metier"]
			for i in L.size(): for e in [Vector2i.ZERO, H]: var c: Vector2i = o + Vector2i(i % 5, i / 5 * 3 + 1) + e; w().poser(c, w().sol(c), L[i], 0)
			J.moi.p = Monde.centre(o + Vector2i(2, 2)) + Vector2(0, .4)
		if n == "animaux": for i in 24: var z := Animaux.nouvel(Donnees.ANIMAUX.keys()[i % 7], J.moi.p + Vector2(i % 6 - 3, i / 6 + 1)); z.prive = 3; w().animaux.append(z)
		if n == "boss": J.betes.append(Betes.nouvelle("nidhogg", J.moi.p + Vector2(0, -3))); J.betes.append(Betes.nouvelle("troll", J.moi.p + Vector2(3, 1))); J.betes.append(Betes.nouvelle("draugr", J.moi.p + Vector2(-3, 1)))
		if n == "recolte":   # une touffe coupée dans chaque bloc autour du joueur
			for b in range(-2, 3): for a in range(-2, 3): var k := Monde.bloc_de(Monde.case_de(J.moi.p)) * 16 + Vector2i(a, b) * 16; for i in 256: var c := k + Vector2i(i & 15, i >> 4); if w().brut(c) == "herbe": w().poser(c, 0, "tonte", w().t); break
		var R := RenderingServer; R.render_loop_enabled = false; for i in 45: J.moi.inv = 9; await process_frame   # rien n'est dessiné pendant l'attente ; à retirer si le jeu utilise un jour des particules de la carte graphique
		if DisplayServer.get_name() != "headless": R.render_loop_enabled = true; for i in 2: await R.frame_post_draw
		R.render_loop_enabled = false
		var I := []; for g in [R.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, R.VIEWPORT_RENDER_INFO_TYPE_SHADOW]: for q in [R.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME, R.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME]: I.append(R.viewport_get_render_info(root.get_viewport_rid(), g, q))
		if "detail" in A: detail()
		J.set_process(false); var T := []; var pas := Vector2(0, -.1) if n == "marche" else Vector2.ZERO
		for i in 480: J.moi.inv = 9; J.moi.pv = 100; J.moi.p += pas; var d := Time.get_ticks_usec(); J._process(.0167); T.append(Time.get_ticks_usec() - d); if i % 8 == 0: await process_frame
		var som: int = T.reduce(func(a, b): return a + b); T.sort(); print("%-9s image : %6d triangles %3d appels, ombres : %6d et %3d  |  calcul moyen %5d µs, 1 image sur 100 : %6d µs, pire %6d µs" % ([n] + I + [som / T.size(), T[-5], T[-1]]))
	RenderingServer.render_loop_enabled = true
## Triangles par modèle dans les blocs affichés (ajouter « detail » à mesures)
func detail() -> void:
	var D := {}; for b in J.rendu._blocs.values(): for m in b.lots.values(): if m.visible: var k: String = b.lots.find_key(m); var f: int = m.multimesh.mesh.surface_get_array_len(0) / 3; var e: Array = D.get_or_add(k, [0, f]); e[0] += m.multimesh.instance_count
	var L := D.keys(); L.sort_custom(func(x, y): return D[x][0] * D[x][1] > D[y][0] * D[y][1]); print("   ", ", ".join(L.slice(0, 9).map(func(k): return "%s %d x %d" % [k, D[k][0], D[k][1]])))
## Toute l'histoire, du premier arbre à Nidhogg, par les vraies actions du jeu ; la partie est sauvée puis relue à chaque étape
func progression() -> void:
	J.P.bois = []; J.P.barre = Donnees.BARRE.duplicate(); J.entrer("Essai"); J._spawn = 1e9; await histoire()
func histoire() -> void:
	var riche := func(): for k in Donnees.ITEMS: J.P.inv[k] = maxi(J.P.inv.get(k, 0), 300)
	var tape := func(k: String, compte: String, n: int): for i in 40:
		if J.P.n.get(compte, 0) >= n: break
		var c := proche(k); if c.x < -9000: break
		J.moi.p = Monde.centre(c) + Vector2(0, .95); J.moi.a = PI; J._coup_decor(c, 9)
	var bat := func(id: String, c: Vector2i, te := 0): w().poser(c, w().sol(c) if Donnees.outil(id).has("dedans") else 0, ""); J.P.teintes[id] = te; outil(id); J.moi.p = Monde.centre(c) + Vector2(0, 1.1); J.construire(c); return w().objet(c) == id
	var tue := func(k: String):
		for i in 300: await process_frame; if J.betes.any(func(m): return m.k == k): break
		ok("  %s est venu" % k, J.betes.any(func(m): return m.k == k)); for i in 90: for m in J.betes.duplicate(): if m.k == k: J.moi.pv = 100; J.moi.ko = 0.0; J.moi.p = m.p + Vector2(0, 2); J._toucher_bete(m, 4, Vector2.UP); await process_frame
	var fouille := func(a: int, b: int, boss: String):
		for i in range(a, b): if w().biome(Monde.centre(w().plan(i).coffre)) == (3 if a == 10 else a / 4):
			var e := w().entrees[i]; J.moi.p = Monde.centre(e) + Vector2(0, 1.2); J.betes.clear(); J._utiliser(e); ok("  descente %d" % i, Monde.sous_terre(J.moi.p)); var c: Vector2i = w().plan(i).coffre; J.moi.p = Monde.centre(c) + Vector2(0, 1.2)
			if w().objet(c) != "coffre": w().t += 1000
			J._utiliser(c); if boss: await tue.call(boss); J.betes.clear(); J.moi.p = Monde.centre(c) + Vector2(0, 1.2); J._utiliser(c)
			ok("  coffre ouvert", w().objet(c) == "coffre_ouvert"); J._utiliser(w().plan(i).sortie); ok("  dehors", not Monde.sous_terre(J.moi.p) and w().libre(J.moi.p, .25)); break
	var g := V(0, 0); var garde := -1; var chez := V(8, 8)
	while J.P.q < Donnees.QUETES.size() - 1 and garde != J.P.q:
		garde = J.P.q; riche.call(); J.moi.pv = 100; J.moi.ko = 0.0; J.moi.inv = 0; J.ui.panneau.visible = false; if J.moi.forme: J.moi.forme = ""
		var c := V(-4, 6)
		match garde:
			0: await tape.call("arbre", "bois", 8)
			1: w().poser(c, 0, ""); outil("houe"); J.moi.p = Monde.centre(c) + Vector2(0, 1); J.construire(c)
			2: for i in 3: var q := c + Vector2i(i, 0); w().poser(q, 2, ""); outil("graine"); J.moi.p = Monde.centre(q) + Vector2(0, 1); J.construire(q)
			3: for i in 4: var q := V(3 + i, 5); w().poser(q, 0, ""); J.moi.p = Monde.centre(q); outil("mur"); J.murer(Monde.arete(q, Vector2i.UP))
			4: bat.call("feu", c)
			5: bat.call("lit", c + Vector2i(0, 2)); J._utiliser(c + Vector2i(0, 2))
			6: await _maison(chez); bat.call("forge", chez); J._utiliser(chez); for r in Donnees.RECETTES: if r.get("f") == "epee": J.fabriquer(r)
			7: for i in 3: var q := c + Vector2i(i, 0); w().poser(q, 2, "navet", w().t - 900); J.moi.p = Monde.centre(q) + Vector2(0, 1); J._utiliser(q)
			8: J.moi.p = Monde.centre(w().autel) + Vector2(0, 1.2); J._utiliser(w().autel)
			9: if not J.betes.any(func(m): return m.k == "twrch"): J.moi.p = Monde.centre(w().autel) + Vector2(0, 1.2); J._utiliser(w().autel)
		if garde == 9: await tue.call("twrch")
		match garde:
			10: J.moi.p = w().depart; J.transformer()
			11, 21: J.moi.p = Monde.centre(w().rune) + Vector2(0, 1.2); J._utiliser(w().rune)
			13: bat.call("armurerie", chez + Vector2i(1, 0)); bat.call("magie", chez + Vector2i(2, 0))
			14: var o := V(-2, -9); for x in range(-1, 6): for y in range(-1, 6): w().poser(o + Vector2i(x, y), 0, "")
			15: for i in 9: var a := Animaux.nouvel("poule", J.moi.p + Vector2(.8, 0)); w().animaux.append(a); for n in 9: a.s = 0; a.repas = -1.0; J.offrir(a)
			16: for r in Donnees.RECETTES: if r.chez == "cuisine": J.fabriquer(r); break
			17: bat.call("passage", V(5, 8)); bat.call("passage", V(9, 8)); J._utiliser(V(5, 8))
			18: J.coudre("bonnet", "ours" if Donnees.BONNETS.has("ours") else Donnees.BONNETS.keys()[3])
			19: tape.call("aulne", "aulne", 5)
			22: tape.call("roseau", "roseau", 5)
			24: J.moi.p = Monde.centre(w().isba) + Vector2(0, 2.2); J._utiliser(w().isba)
			25: J.moi.p = Monde.centre(w().quais[0]) + Vector2(0, 1.6); J._utiliser(w().quais[0]); ok("  sur les monts", w().biome(J.moi.p) == 3 and w().libre(J.moi.p, .25))
			26: tape.call("cristal", "givre", 5)
			28: J.moi.p = Monde.centre(w().ygg) + Vector2(0, 2.2); J._utiliser(w().ygg)
			29:
				bat.call("tableau", V(0, 3)); J._utiliser(V(0, 3))
				for a in Evenements.annonces(w()):
					if a.has("bat"): J.carnet_annonces().n[a.id] = 9
					J.rendre_annonce(a)
			30:
				var o: Dictionary = J.offres("vivres", 0)[0]; J.P.inv.merge(o.cost, true); J.troquer(o, "vivres", 0)
				J.ui.panneau.visible = false
			31:
				var cm := w().cachettes[0]; J.moi.p = Monde.centre(cm) + Vector2(0, 1.2); J._utiliser(cm)
			32:
				var o: Dictionary = J.offres("aubergiste", 5)[0]; J.P.inv.merge(o.cost, true); J.troquer(o, "aubergiste", 5)
		if garde == 33: bat.call("bahut", chez + Vector2i(2, 2)); J.P.inv.navet = 3; J.ranger_au_coffre(chez + Vector2i(2, 2), "navet")
		match garde:
			12: await fouille.call(0, 4, "")
			14:
				var o := V(-2, -9); for i in 4: for b in [[Vector2i(i, 0), Vector2i.UP], [Vector2i(0, i), Vector2i.LEFT], [Vector2i(3, i), Vector2i.RIGHT], [Vector2i(i, 3), Vector2i.DOWN]]: J.moi.p = Monde.centre(o + b[0]); outil("porte" if i == 3 and b[1] == Vector2i.DOWN else "mur"); J.murer(Monde.arete(o + b[0], b[1]))
				outil("etage"); J.moi.p = Monde.centre(o + Vector2i(1, 1)); J.construire(o + Vector2i(1, 1)); J.moi.p = Monde.centre(o + Vector2i(1, 2)); J.moi.a = PI; outil("escalier"); J.construire(o + Vector2i(1, 1))
			20: await fouille.call(4, 8, "krampus")
			21: await tue.call("roi")
			23: await fouille.call(8, 10, "vodianoi")
			24: await tue.call("hutte"); await tue.call("yaga")
			27: await fouille.call(10, 12, "garm")
			28: await tue.call("nidhogg")
		outil("epee"); await att(.15); ok("%d. %s" % [garde, Donnees.QUETES[garde]], J.P.q > garde)
		J.betes.clear(); J.sauver(); var h := w().exporter().hash(); var q0: int = J.P.q; J._lire(); J._ouvrir(); ok("  sauvé et relu", w().exporter().hash() == h and J.P.q == q0)
	ok("histoire finie", J.P.q == Donnees.QUETES.size() - 1 and w().vaincus.size() >= 5)
func proche(k: String) -> Vector2i:
	var c0 := {"arbre": w().depart, "aulne": Monde.centre(w().rune), "roseau": Monde.centre(w().isba), "cristal": Monde.centre(w().ygg)}[k] as Vector2; for r in range(3, 70): for i in range(-r, r + 1): for v in [Vector2i(i, -r), Vector2i(i, r), Vector2i(-r, i), Vector2i(r, i)]: if w().objet(Monde.case_de(c0) + v) == k: return Monde.case_de(c0) + v
	return Vector2i(-9999, 0)

## Le choix du monde, avec la fiche d'un serveur, debout puis couché
func photos_serveur() -> void:
	J.P.merge({"nom": "Jibey", "fr": true, "muet": true, "serveurs": [{"nom": "Chez nous", "adresse": "51.38.12.7", "mot": "troll qui dort"}]}, true); J._reglages()
	for t in [Vector2i(720, 1440), Vector2i(1600, 720)]: root.size = t; J.ui.aller("monde"); J.ui._ouvrir_serveur(0); await att(2); J.ui.accueil.get_child(0).scroll_vertical = 2000; await photo("s_" + ("d" if t.x < t.y else "c")); J.ui._ouvrir_serveur(0)

## Sens des outils : au repos, en haut, puis à l'impact, le fer regarde devant
func photos_fer() -> void:
	J.entrer("Stroller"); J._spawn = 999; Ciel.forcee = 0; w().t = 60; J.ui.f_dire.visible = false; J.ui._msg = 0; J.P.q = 30; J.rendu.horizon = false; J.moi.p = w().depart + Vector2(0, 2); for y in range(-3, 9): for x in range(-5, 6): w().poser(V(x, y), 0, "")
	var L := ["hache0", "hache3", "pioche", "houe1", "marteau", "epee1"]; var K := [0.0, .97, .45, .03]
	for a in L.size(): for b in K.size(): J.autres[a * 4 + b + 2] = {"id": a * 4 + b + 2, "nom": "", "c": a, "p": J.moi.p + Vector2((b - 1.5) * 2.0, (2.5 - a) * 2.2), "a": PI / 2, "epee": Donnees.LAMES.find(L[a]), "equip": 0, "marche": false, "coup": K[b], "touche": false, "ko": false, "forme": "", "roule": 0.0, "fonce": 0.0}
	J.set_process(false); J.ui.hud.visible = false; root.size = Vector2i(1000, 1300); var cam: Camera3D = root.get_camera_3d(); var c := Vector3(J.moi.p.x, .6, J.moi.p.y)
	for i in 20: for id in J.autres: J.rendu._joueur(J.autres[id], .016); await process_frame
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.keep_aspect = Camera3D.KEEP_WIDTH; cam.size = 8.5; cam.near = .1; cam.far = 90; cam.global_position = c + Vector3(0, 18, -18); cam.look_at(c); await photo("fer")
## Commencer dans un village : de la place devant l'entrée, de quoi récolter et bâtir tout près. accueil 0 : douze graines à partir de ce numéro
func accueil() -> void:
	var g0 := int(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 0
	for g in range(g0, g0 + 12):
		var m := Monde.new(g * 7919 + 1); var V := m.villages[0]; var d := m.accueil(); var n := {}; var chantier := 99.0
		var P := a_pied(m, Monde.case_de(d), 40)
		for q in P:
			if m.village(Monde.centre(q)) >= 0: continue
			var loin := Vector2(q - V.c).length()
			for v in Monde.COTES: var o := m.brut(q + v); if o in ["arbre", "rocher", "herbe"]: n.get_or_add(o, {})[q + v] = true
			if loin < chantier and range(-3, 4).all(func(x): return range(-3, 4).all(func(y): var z: Vector2i = q + Vector2i(x, y); return m.sol(z) == 0 and not m.solide(Monde.centre(z)) and m.village(Monde.centre(z)) < 0)): chantier = loin
		var pres: float = n.get("arbre", {}).keys().map(func(q): return Vector2(q - V.c).length()).reduce(func(a, b): return minf(a, b), 99.0)
		ok("graine %d : départ à %s, libre ; à pied, 40 pas : %s ; arbre à %.0f, place pour une maison à %.0f, autel à %.0f" % [m.graine, V.nom, n.keys().map(func(k): return [k, n[k].size()]), pres, chantier, d.distance_to(Monde.centre(m.autel))], m.village(d) == 0 and m.libre(d, .3) and n.get("arbre", {}).size() >= 12 and n.get("rocher", {}).size() >= 6 and n.get("herbe", {}).size() >= 20 and pres < 30 and chantier < 28)
	var x := Monde.new(4242).exporter(); var a := Monde.importer(bytes_to_var(var_to_bytes(x))); ok("départ gardé dans la sauvegarde", a.natal and a.accueil() == Monde.new(4242).accueil() and a.village(a.accueil()) == 0)
	x.erase("natal"); var b := Monde.importer(x); ok("ancien monde : toujours la clairière", b.accueil() == b.depart); x.natal = 3; ok("donnée abîmée refusée", not Monde.importer(x).natal)
	J.w = Monde.new(4242); J.P.lit = null; J._placer(null); ok("nouveau monde : on arrive au village, on s'y réveille", J.w.village(J.moi.p) == 0 and J.chez_moi() == J.w.accueil())
	var h = Evenements.halte(J.w); var c = Evenements.coin(J.w, "", 1.7); ok("colporteur et passants : au village", h != null and c != null and h.distance_to(J.w.accueil()) < 8 and c[0].distance_to(J.w.accueil()) < 16)
func photos_accueil() -> void:
	J.entrer("Stroller"); J._placer(null); J._spawn = 999; Ciel.forcee = 0; w().t = 60; await att(4); await photo("ac_1"); await att(7); await photo("ac_2")
