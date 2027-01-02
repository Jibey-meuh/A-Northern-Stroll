class_name Jeu extends Node
## LE JEU : joueur, actions, commandes tactiles, coopération, sauvegarde. Rendu dans rendu.gd, contenu dans donnees.gd.

const FICHIER := "user://northern_stroll.save"
const ENCORE := "Appuie encore sur retour pour quitter."
const MONDES := "user://mondes/"   ## les autres mondes du joueur, un fichier par graine
var w: Monde; var rendu := Rendu.new(); var ui := Interface.new(); var son := Son.new(); var reseau := Reseau.new()
const PERSOS := "user://persos/"   ## les autres personnages du joueur, un fichier par numéro
const APPAREIL := ["eco", "muet", "ambiance", "bruits", "fr", "image", "ecran", "zoom", "barre_vue", "serveurs"]   ## réglages du téléphone, les mêmes pour tous les personnages
## Un personnage tout neuf : ce qui lui appartient et le suit d'un village à l'autre
static func neuf() -> Dictionary: return {"id": 1, "nom": "", "c": 0, "inv": {"graine": 5}, "epee": 0, "equip": {}, "usure": {}, "q": 0, "n": {}, "lit": null, "eco": false, "muet": false, "ambiance": 5, "bruits": 5, "fr": false, "image": 3, "ecran": 0, "zoom": 2, "xp": {}, "pouvoirs": [], "pouvoir": "", "recents": ["mur", "sol", "porte", "toit"], "barre": Donnees.BARRE.duplicate(), "piece": "", "barre_vue": false, "teintes": {}, "plat": "", "plat_t": 0.0, "vetements": {}, "habit": "tunique", "bonnet": "pointu", "armure_vue": false, "bois": [], "gouts": [], "serveurs": [], "jeton": ""}   ## serveurs = adresses des serveurs permanents {nom, adresse, mot}, jeton = nombre secret qui fait reconnaître ce personnage chez les autres ; id = numéro du personnage (1 : celui d'avant la 0.22), q, n et lit = ses objectifs et son lit dans le monde ouvert, bois = outils de bois fabriqués, gouts = plats déjà goûtés, vetements = vêtements cousus et leur teinture, habit et bonnet = portés, plat = plat dont l'effet dure encore plat_t secondes, recents = dernières pièces construites, barre = outils des cases du bas, piece = pièce de la case Bâtir, barre_vue = sait que l'appui long change un outil, teintes = dernier choix de matière de chaque pièce
var P := neuf()
var _carnets := {}   ## dans le monde ouvert, ce qu'y a laissé chaque personnage : numéro -> {q, n, lit, p}
var _visiteurs := {}   ## dans le monde ouvert, ce qu'y a laissé chaque invité : jeton -> {q, n, lit, p}
var _jetons := {}   ## invités présents : numéro du réseau -> jeton
var serveur: Serveur   ## ce jeu est un serveur permanent, sans écran ni joueur
var relu := false   ## la sauvegarde a bien été relue au démarrage
var invite := false   ## on joue dans le monde d'un autre
var permanent := false   ## et ce monde est sur un serveur permanent
var _chez := {}; var _reprise := 0.0; var _essais := 0   ## _chez = serveur où l'on joue ; _reprise = secondes avant d'y retourner après une coupure
var _avances := {}   ## mondes rangés : graine -> {numéro du personnage: objectif}, lu une seule fois
var _ecran := 0   ## sens de l'écran déjà demandé au téléphone
var moi := {"id": 1, "p": Vector2.ZERO, "a": .8, "pv": Donnees.VIE.base, "marche": false, "coup": 0.0, "touche": false, "ko": 0.0, "c": 0, "epee": 0, "equip": 0, "inv": 0.0, "rec": Vector2.ZERO, "nb": 0, "forme": "", "roule": 0.0, "fonce": 0.0, "souffle": Donnees.ENDURANCE}   ## forme = transformation en cours, roule et fonce = temps restant d'esquive ou de charge, souffle = endurance
var autres := {}; var betes: Array[Betes.Bete] = []; var outil := 0; var actif := false; var nom_village := ""
var _recharge := 0.0; var _sort := 0.0; var _son_pose := 0.0; var _coups := {}; var _stick := -1; var _bouge := false; var _agir := -1; var _barre := -1; var _barre_dx := Vector2.ZERO; var _barre_h := 0; var _barre_t: Interface.Touche; var _tenus := {}
var _mes_t := 0.0; var _mes_n := 0; var _lent := 0; var _t := 0.0; var _spawn := 0.0; var _envoi := 0.0; var _sauve := 0.0; var _mien: Dictionary; var _attend := false; var _frole := Vector2i.ZERO; var _repos := 0.0; var _renverses := {}; var _repete := false; var _troupeau := 0.0; var _cri := 5.0; var _regal := 0.0

func _ready() -> void:
	if "serveur" in OS.get_cmdline_user_args(): serveur = Serveur.new()
	get_tree().set_auto_accept_quit(false); _lire(); if possede("epee") < 0: outil = Donnees.TOOLS.find(Donnees.outil("gourdin"))
	Langue.choisir(P.fr); add_child(rendu); add_child(son); reseau.name = "Reseau"; add_child(reseau); add_child(ui); ui.preparer(self); _reglages(); ui.rafraichir()
	_ouvrir(); rendu.ramasse.connect(func(_k): son.jouer("ploc")); rendu.pas.connect(_pas); rendu.bulle.connect(func(p): son.jouer("glouglou", 1, moi.p.distance_to(p)))
	reseau.recu.connect(_recu); reseau.parti.connect(_parti); reseau.bienvenue.connect(func(): reseau.envoyer("bonjour", _jeton(), 1)); reseau.coupe.connect(_coupe); reseau.trouve.connect(func(_a): ui.etat("Village trouvé, on arrive…"))
	if serveur: serveur.ouvrir(self)

# ---------- sauvegarde ----------
## Relit un personnage sauvé, même par une ancienne version
func _relire_perso(j) -> Dictionary:
	var Q := neuf(); if not j is Dictionary: return Q
	for k in Q: if j.has(k) and (Q[k] == null or typeof(j[k]) == typeof(Q[k])): Q[k] = j[k]
	if not j.has("bois"):   # avant la 0.19, ces outils étaient offerts
		Q.bois = Donnees.A_MAIN.duplicate(); if not j.has("barre"): Q.barre = Donnees.BARRE_OUTILLEE.duplicate()
	for f in Donnees.FORMES: if Q.inv.get(Donnees.FORMES[f].preuve, 0) > 0 and not f in Q.pouvoirs: Q.pouvoirs.append(f); Q.pouvoir = f   # boss vaincu avant la 0.4
	var U := {}; for k in Q.usure: if k is String and Q.usure[k] is int and Donnees.SOLIDITE.has(k.left(-1)) and k.right(1) in ["0", "1", "2", "3"]: U[k] = maxi(0, Q.usure[k])
	Q.usure = U; var G := {}; for k in Q.gouts: if k is String and k in Donnees.a_gouter(): G[k] = true
	Q.gouts = G.keys(); Q.recents = Q.recents.filter(func(i): return i is String and Donnees.outil(i).has("cat"))
	var vus := {}; for i in Q.barre: if i is String and i in Donnees.CASES: vus[i] = true
	if Q.barre.size() != Donnees.BARRE.size() or vus.size() != Q.barre.size(): Q.barre = (Donnees.BARRE_OUTILLEE if Q.bois.size() >= Donnees.A_MAIN.size() else Donnees.BARRE).duplicate()
	if Q.piece != "marteau" and not Donnees.outil(Q.piece).has("cat"): Q.piece = ""
	Q.serveurs = Q.serveurs.filter(func(S): return S is Dictionary and ["nom", "adresse", "mot"].all(func(c): return S.get(c) is String))
	for g in GARDE_ROBE: if not GARDE_ROBE[g].has(Q[g]): Q[g] = GARDE_ROBE[g].keys()[0]
	return Q
## Ce que chaque personnage a laissé dans un monde sauvé. Avant la 0.22 il n'y avait qu'un personnage, le numéro 1
static func _lire_carnets(d) -> Dictionary:
	var R := {}; if not d is Dictionary: return R
	var C = d.get("carnets")
	if not C is Dictionary: C = {1: {"q": d.get("q"), "n": d.get("n"), "lit": d.get("lit"), "p": d.get("p")}} if d.has("q") else {}
	for i in C: if i is int and C[i] is Dictionary: R[i] = C[i]
	return R
static func _lire_visiteurs(d) -> Dictionary:
	var R := {}; if d is Dictionary and d.get("visiteurs") is Dictionary: for i in d.visiteurs: if i is String and d.visiteurs[i] is Dictionary: R[i] = d.visiteurs[i]
	return R
func _ouvrir_carnet(c: Dictionary) -> void:
	var q = c.get("q"); var n = c.get("n"); var l = c.get("lit"); P.q = clampi(q, 0, Donnees.QUETES.size() - 1) if q is int else 0; P.n = n if n is Dictionary else {}; P.lit = l if l is Vector2 else null; _placer(c.get("p"))
static func _relire(f: String) -> Variant: var x := FileAccess.open(f, FileAccess.READ) if FileAccess.file_exists(f) else null; return x.get_var() if x else null
## Écrit un fichier en entier, ou laisse l'ancien intact
static func _ranger(dossier: String, nom: int, d: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(dossier); var f := dossier + str(nom); var x := FileAccess.open(f + ".tmp", FileAccess.WRITE); if not x: return false
	x.store_var(d); var faute := x.get_error(); x.close(); return faute == OK and DirAccess.rename_absolute(f + ".tmp", f) == OK
func _lire() -> void:
	var d = null; for f in [FICHIER, FICHIER + ".avant"]: if d == null and FileAccess.file_exists(f): var x := FileAccess.open(f, FileAccess.READ); d = x.get_var() if x else null; if not d is Dictionary: d = null
	if d: P = _relire_perso(d.get("joueur"))
	w = Monde.importer(d.get("monde")) if d else null; _carnets = _lire_carnets(d.get("monde")) if w else {}; _visiteurs = _lire_visiteurs(d.get("monde")) if w else {}
	relu = w != null
	if not w: w = Monde.new(randi() % Codes.NB)
	elif d.monde.get("v") == 1 and P.lit is Vector2: P.lit += w.depart - Monde.centre(Monde.VIEUX_DEPART)   # le village a déménagé sur la grande île
	_placer(d.get("p") if d else null); moi.pv = pv_max()
func _ouvrir() -> void: rendu.charger(w); if w.ancien: _moderniser()
## Remet le joueur où il était, sinon au village
func _placer(p) -> void: var q = _pres_de(p) if p is Vector2 and p.is_finite() else null; moi.p = q if q != null else w.accueil()
## Le point libre le plus proche de p, à 3 cases au plus et du même côté des murs, ou null
func _pres_de(p: Vector2):
	if w.libre(p, .25): return p
	for r in range(1, 11): for i in 16: var q := p + Vector2.from_angle(i * TAU / 16) * r * .3; if w.libre(q, .25) and not w.separe(p, q): return q
	return null
## Là où il faut retrouver le joueur : ni dans l'eau, ni dans un arbre
func _au_sec() -> Vector2: return moi.p if _rive == Vector2.ZERO or (w.sol(Monde.case_de(moi.p)) != 1 and w.libre(moi.p, .25)) else _rive
## Le monde ouvert, avec ce que chaque personnage y a laissé : objectifs, lit, position
func _carnet() -> Dictionary:
	if serveur: var s := w.exporter(); s.visiteurs = _visiteurs; return s
	var m := w.exporter(); var p := _au_sec(); _carnets[P.id] = {"q": P.q, "n": P.n, "lit": P.lit, "p": p}
	m.merge({"carnets": _carnets.duplicate(), "visiteurs": _visiteurs, "p": p}); return m
## Passe à un autre monde. Le monde quitté est gardé : reprendre son code le rouvre tel quel. Le sac et l'épée suivent le joueur.
func changer_monde(g: int) -> bool:
	_renoncer(); if g == w.graine: return true
	var m := _carnet(); if w.modifs or _carnets.values().any(func(c): return c.get("q") is int and c.q > 0): if not _ranger(MONDES, w.graine, m): return false   # un monde où rien n'a encore été fait n'encombre pas la liste
	var d = null; var f := MONDES + str(g); if FileAccess.file_exists(f): d = _relire(f); if not Monde.importer(d): return false
	_avances.erase(w.graine); w = Monde.importer(d) if d else Monde.new(g); _carnets = _lire_carnets(d); _visiteurs = _lire_visiteurs(d)
	betes.clear(); _coups.clear(); _rive = Vector2.ZERO; _ouvrir_carnet(_carnets.get(P.id, {})); _ouvrir(); _mien = _carnet(); _ecrire(); return true
## Objectif atteint par ce personnage dans un monde (0 : il n'y a encore rien fait)
func avance(g: int) -> int:
	if g == w.graine: return P.q
	if not _avances.has(g): _avances[g] = {}; var C := _lire_carnets(_relire(MONDES + str(g))); for i in C: if C[i].get("q") is int: _avances[g][i] = C[i].q
	return _avances[g].get(P.id, 0)
func mondes() -> Array:
	var L := [w.graine]; if not DirAccess.dir_exists_absolute(MONDES): return L
	for f in DirAccess.get_files_at(MONDES): if f.is_valid_int() and int(f) != w.graine: L.append(int(f))
	return L
## Efface un monde pour toujours, avec ce que tous les personnages y ont laissé. Si c'est le monde ouvert, on passe d'abord à un autre, ou à un nouveau
func supprimer_monde(g: int) -> bool:
	_renoncer(); if actif or not g in mondes(): return false
	if g == w.graine:
		for x in mondes().slice(1) + [(g + 1 + randi() % (Codes.NB - 1)) % Codes.NB]: if changer_monde(x): break
	if g == w.graine: return false
	_avances.erase(g); var f := MONDES + str(g); if FileAccess.file_exists(f) and DirAccess.remove_absolute(f) != OK: return false
	if DirAccess.dir_exists_absolute(PERSOS): for p in DirAccess.get_files_at(PERSOS):   # un personnage resté là-bas n'y retourne pas tout seul
		if not p.is_valid_int(): continue
		var d = _relire(PERSOS + p); if d is Dictionary and d.get("monde") == g: d.erase("monde"); _ranger(PERSOS, int(p), d)
	return true
# ---------- personnages ----------
## Tous les personnages, du plus ancien au plus récent. Celui qui joue est dans la sauvegarde, les autres ont chacun leur fichier
func persos() -> Array:
	var L := [P] if P.nom else []; if not DirAccess.dir_exists_absolute(PERSOS): return L
	for f in DirAccess.get_files_at(PERSOS):
		if not f.is_valid_int() or (int(f) == P.id and P.nom): continue
		var d = _relire(PERSOS + f); if d is Dictionary and d.get("joueur") is Dictionary: var Q := _relire_perso(d.joueur); Q.id = int(f); L.append(Q)
	L.sort_custom(func(a, b): return a.id < b.id); return L
## Tenue d'un personnage qui ne joue pas
func tenue_de(Q: Dictionary) -> int: var moi_meme := P; P = Q; var t := tenue(Q.habit, Q.bonnet); P = moi_meme; return t
## Prend un autre personnage, et rouvre le dernier monde où il était. Celui qu'on quitte est rangé d'abord
func choisir_perso(id: int, ranger := true) -> bool:
	_renoncer(); if id == P.id and P.nom: return true
	var d = _relire(PERSOS + str(id)); if not d is Dictionary or not d.get("joueur") is Dictionary: return false
	if ranger and not _ranger_perso(): return false
	_incarner(_relire_perso(d.joueur), id); var g = d.get("monde")
	if not (g is int and g >= 0 and g < Codes.NB and g != w.graine and changer_monde(g)): _mien = _carnet(); _ecrire()
	return true
func creer_perso(nom: String, c: int) -> bool:
	_renoncer(); if not _ranger_perso(): return false
	var id := int(Time.get_unix_time_from_system()); for Q in persos(): id = maxi(id, Q.id + 1)
	var N := neuf(); N.nom = _nommer(nom); N.c = c; _incarner(N, id); _mien = _carnet(); return _ecrire()
func modifier_perso(nom: String, c: int) -> bool: P.nom = _nommer(nom); P.c = c; _mien = _carnet(); return _ecrire()
## Retire pour toujours le personnage qui joue. Ses mondes restent
func supprimer_perso() -> bool:
	_renoncer(); var id: int = P.id; var L := persos().filter(func(Q): return Q.id != id); _carnets.erase(id)
	if L: if not choisir_perso(L[0].id, false): return false
	if not L: _incarner(neuf(), int(Time.get_unix_time_from_system())); _mien = _carnet(); if not _ecrire(): return false
	_carnets.erase(id); if FileAccess.file_exists(PERSOS + str(id)): DirAccess.remove_absolute(PERSOS + str(id))
	return true
func _nommer(nom: String) -> String: return nom.strip_edges().left(14) if nom.strip_edges() else tr("Promeneur")
func _ranger_perso() -> bool:
	if not P.nom: return true
	_carnet(); return _ranger(PERSOS, P.id, {"joueur": P, "monde": w.graine})
func _incarner(Q: Dictionary, id: int) -> void:
	for k in APPAREIL: Q[k] = P[k]
	Q.id = id; P = Q; betes.clear(); _coups.clear(); _rive = Vector2.ZERO; moi.merge({"pv": pv_max(), "ko": 0.0, "forme": "", "roule": 0.0, "fonce": 0.0, "rec": Vector2.ZERO, "souffle": souffle_max()}, true)
	outil = 0 if possede("epee") >= 0 else Donnees.TOOLS.find(Donnees.outil("gourdin")); _ouvrir_carnet(_carnets.get(id, {}))
## Arrête de chercher le village d'un copain
func _renoncer() -> void: _chez = {}; _reprise = 0; if _attend: _attend = false; reseau.quitter(); ui.etat("")
func sauver() -> bool:
	if not actif: return false
	if invite: reseau.envoyer("carnet", {"q": P.q, "n": P.n, "lit": P.lit}, 1)
	else: _mien = _carnet()
	return _ecrire()
## Vrai si la partie est bien écrite ; sinon l'ancienne sauvegarde reste en place
func _ecrire() -> bool:
	var x := FileAccess.open(FICHIER + ".tmp", FileAccess.WRITE); if not x: return false
	var J := P.duplicate(); var C = _mien.get("carnets", {}).get(P.id)   # en visite, ses objectifs et son lit sont ceux de l'autre monde : on garde les siens
	if C is Dictionary: for k in ["q", "n", "lit"]: J[k] = C.get(k)
	x.store_var({"joueur": J, "monde": _mien, "p": _mien.get("p")}); var faute := x.get_error(); x.close(); if faute != OK: return false
	var d := DirAccess.open("user://"); if FileAccess.file_exists(FICHIER): d.rename(FICHIER, FICHIER + ".avant")
	return d.rename(FICHIER + ".tmp", FICHIER) == OK
## Sauvegarde, prévient les copains et ferme. `actif` passe à faux d'abord : un invité ne doit pas enregistrer le monde de son hôte comme le sien
func quitter_jeu() -> void: sauver(); _copier(); actif = false; reseau.quitter(); get_tree().quit()
func _notification(n: int) -> void:
	if n == NOTIFICATION_APPLICATION_PAUSED or n == NOTIFICATION_WM_CLOSE_REQUEST: sauver(); if n == NOTIFICATION_WM_CLOSE_REQUEST: get_tree().quit()
	if n == NOTIFICATION_WM_GO_BACK_REQUEST:
		if ui.panneau.visible and ui.panneau.get_meta("menu", false): quitter_jeu()   # deuxième appui
		elif ui.panneau.visible: ui.panneau.visible = false
		elif actif: ui.ouvrir_menu()
		elif ui.reculer(): pass   # page précédente de l'accueil
		elif ui.l_etat.text == ENCORE: get_tree().quit()
		else: ui.etat(ENCORE)   # à l'accueil aussi, il faut deux appuis
func _reglages() -> void: Engine.max_fps = 30 if P.eco else 60; son.muet = P.muet; son.vol_ambiance = clampi(P.ambiance, 0, 5) / 5.0; son.vol_bruits = clampi(P.bruits, 0, 5) / 5.0; Langue.choisir(P.fr); _qualite(); _tourner(); P.zoom = clampi(P.zoom, 0, Donnees.ZOOMS.size() - 1); rendu.zoom = Donnees.ZOOMS[P.zoom][1]
func _qualite() -> void:
	P.image = clampi(P.image, 0, 3); var v := get_viewport(); v.msaa_3d = Viewport.MSAA_2X if P.image == 3 else Viewport.MSAA_DISABLED; v.scaling_3d_scale = [.55, .7, .85, 1.0][P.image]; rendu.ciel.soleil.shadow_enabled = P.image > 0
## Sens de l'écran : 0 suit le téléphone (et son verrou de rotation), 1 reste debout, 2 reste couché même si la rotation est verrouillée
func _tourner() -> void:
	P.ecran = clampi(P.ecran, 0, 2); if P.ecran == _ecran: return
	_ecran = P.ecran; if OS.has_feature("mobile"): DisplayServer.screen_set_orientation([DisplayServer.SCREEN_SENSOR, DisplayServer.SCREEN_SENSOR_PORTRAIT, DisplayServer.SCREEN_SENSOR_LANDSCAPE][_ecran])
func changer_ecran() -> void: P.ecran = (P.ecran + 1) % 3; _reglages(); ui.rafraichir(); sauver()
## Icône grise de rotation : tourne l'image vers ce sens, même si le téléphone verrouille la rotation. Le réglage « Écran » suit, sauf s'il est automatique
func tourner_vers(sens: int) -> void:
	if P.ecran: P.ecran = 1 if sens == DisplayServer.SCREEN_PORTRAIT else 2; _ecran = P.ecran; ui.rafraichir(); sauver()
	if OS.has_feature("mobile"): DisplayServer.screen_set_orientation(sens)
func changer_zoom(de: int) -> void: P.zoom += de; _reglages()
func changer_image() -> void: P.image = (P.image + 1) % 4; _reglages(); ui.rafraichir()
## Téléphone peu puissant : si le jeu rame 10 s de suite, l'image se simplifie toute seule
func _surveiller(dt: float) -> void:
	_mes_t += dt; _mes_n += 1
	if _mes_t < 5: return
	_lent = _lent + 1 if _mes_n / _mes_t < Engine.max_fps * .8 else 0; _mes_t = 0.0; _mes_n = 0
	if _lent >= 2 and P.image > 0: _lent = 0; P.image -= 1; _qualite()
func changer_langue() -> void: P.fr = not P.fr; son.jouer("clic"); _reglages(); ui.rafraichir(); for b in ui.touches: b.queue_redraw()
## Niveau de difficulté voisin (de = -1 ou 1), pour tout le monde. À l'accueil, c'est celui du monde choisi
func changer_difficulte(de: int) -> void:
	var K := Donnees.DIFFICULTES.keys(); var k: String = K[clampi(K.find(w.difficulte) + de, 0, K.size() - 1)]; if k == w.difficulte: return
	if permanent: reseau.envoyer("difficulte", k, 1); return
	if not reseau.hote(): return
	w.difficulte = k; reseau.envoyer("difficulte", k); ui.rafraichir()
	if actif: sauver()
	else: _mien = _carnet(); _ecrire()
## Ce qu'il faut vraiment pour fabriquer, selon la difficulté. Au moins 1, et jamais plus d'un souvenir de boss : il n'y en a qu'un
func cout(c: Dictionary) -> Dictionary:
	var f := w.defi("cout"); if f == 1: return c
	var R := {}; for k in c: R[k] = c[k] if Donnees.FORMES.values().any(func(F): return F.preuve == k) else maxi(1, roundi(c[k] * f))
	return R
## Rapidité du jour et de la nuit : l'hôte choisit, pour tout le monde
func changer_rythme() -> void:
	if permanent: reseau.envoyer("rythme", (w.rythme + 1) % Donnees.RYTHMES.size(), 1); return
	if not reseau.hote(): return
	w.rythme = (w.rythme + 1) % Donnees.RYTHMES.size(); reseau.envoyer("rythme", w.rythme); ui.rafraichir(); sauver()
func changer_eco() -> void: P.eco = not P.eco; _reglages(); ui.rafraichir()
func changer_son() -> void: P.muet = not P.muet; _reglages(); ui.rafraichir()
## Volume « ambiance » ou « bruits », de 0 à 5 ; un petit son fait entendre le résultat
func changer_volume(cle: String, de: int) -> void: P.muet = false; P[cle] = clampi(P[cle] + de, 0, 5); _reglages(); son.jouer("oiseau" if cle == "ambiance" else "pose")

# ---------- sac ----------
var sans_fond := false   ## pour les essais : un sac sans limite
static func limite(k: String) -> int: return Donnees.SAC.get(k, Donnees.SAC_RESTE)
## Coffres assez proches pour qu'on y puise et qu'on y range, le plus près d'abord
func coffres_pres() -> Array:
	if w.bahuts.is_empty() or serveur: return []
	var ici := Monde.au_sol(moi.p); var loin := func(c: Vector2i) -> float: return Monde.centre(Monde.au_sol_c(c)).distance_to(ici)
	var L := w.bahuts.keys().filter(func(c): return loin.call(c) < Donnees.PORTEE_COFFRE); if L.size() > 1: L.sort_custom(func(a, b): return loin.call(a) < loin.call(b))
	return L
## Ce qu'on a : dans le sac, et dans les coffres tout proches
func avoir(k: String) -> int:
	var n: int = P.inv.get(k, 0); for c in coffres_pres(): n += w.reserves.get(c, {}).get(k, 0)
	return n
func peut(c: Dictionary) -> bool: return c.keys().all(func(k): return P.inv.get(k, 0) >= c[k] or avoir(k) >= c[k])
## Prend dans le sac d'abord, puis dans les coffres proches
func payer(c: Dictionary) -> void:
	for k in c:
		var n: int = mini(c[k], P.inv.get(k, 0)); P.inv[k] = P.inv.get(k, 0) - n; n = c[k] - n; if n <= 0: continue
		for x in coffres_pres(): var q: int = mini(n, w.reserves.get(x, {}).get(k, 0)); if q: _deplacer(x, k, -q); n -= q
## Place libre dans le sac pour cet objet
func _place(k: String) -> int: var R := Donnees.piece(k); return int(not a_piece(R.r.f, R.r.niv)) if R else 1000000 if sans_fond else maxi(0, limite(k) - P.inv.get(k, 0))
## Met dans le sac, puis dans un coffre proche. Renvoie [dans le sac, dans le coffre]
func _garder_objet(k: String, n: int) -> Array:
	var a := mini(n, _place(k)); if a: P.inv[k] = P.inv.get(k, 0) + a
	if a == n: return [a, 0]
	var L := coffres_pres(); if L: _deplacer(L[0], k, n - a)
	return [a, n - a if L else 0]
## Vrai s'il y a la place pour ce qu'on va recevoir, une fois le prix payé ; sinon on le dit
func _tient(G: Dictionary, prix := {}) -> bool:
	if sans_fond or coffres_pres(): return true
	for k in G:
		if P.inv.get(k, 0) - prix.get(k, 0) + G[k] <= maxi(limite(k), P.inv.get(k, 0)): continue   # un vieux sac trop plein peut encore changer une pièce contre une autre
		ui.panneau.visible = false; ui.dire(tr("Ton sac est plein : %d %s au plus. Range le reste dans un coffre.") % [limite(k), tr(Donnees.ITEMS[k]).to_lower()], 2.5); return false
	return true
## Pièce démontée ou changée : le bois et la pierre en trop se perdent, mais un objet plus rare attend qu'il y ait la place
func _repris(G: Dictionary, prix := {}) -> bool:
	var R := {}; for k in G: if not Donnees.SAC.has(k): R[k] = G[k]
	return _tient(R, prix)
# ---------- coffres de la maison : leur contenu est dans Monde.reserves, et c'est l'hôte qui compte ----------
## n > 0 : on ajoute, n < 0 : on retire. Chez un invité, le coffre change tout de suite, puis l'hôte confirme
func _deplacer(c: Vector2i, k: String, n: int) -> void:
	w.mettre(c, k, n)
	if reseau.hote(): reseau.envoyer("reserve", [c, k, w.reserves.get(c, {}).get(k, 0)]); _tas_vide(c)
	else: reseau.envoyer("depot", [c, k, n], 1)
## Hôte : ce qu'un invité range ou prend. Ce qui n'a pas pu se faire (coffre parti, objet pris par un autre au même instant) lui est compté en retour
func _depot(c: Vector2i, k: String, n: int, de: int) -> void:
	var fait := w.mettre(c, k, n) if n < 0 or w.bahuts.has(c) or w.objet(c) == "pose" else 0
	reseau.envoyer("reserve", [c, k, w.reserves.get(c, {}).get(k, 0)]); if fait != n: reseau.envoyer("trop", [k, n - fait], de)
	_tas_vide(c); _revoir_coffre()
func _revoir_coffre() -> void: if ui.panneau.visible and ui.panneau.get_meta("coffre", false): ui.rafraichir()
## Du sac au coffre (tout ce qu'on a), ou du coffre au sac (ce qui tient) ; combien : pas plus que ce nombre
func ranger_au_coffre(c: Vector2i, k: String, combien := 1000000) -> void:
	var n := mini(combien, _a_donner(k)); if n <= 0 or k == Donnees.MONNAIE or not w.bahuts.has(c) or moi.ko: return
	_ajouter(k, -n); _deplacer(c, k, n); son.jouer("pose"); compter("range"); ui.rafraichir(); sauver()
func prendre_au_coffre(c: Vector2i, k: String, combien := 1000000) -> void:
	var n := mini(combien, mini(_place(k), w.reserves.get(c, {}).get(k, 0))); if not w.bahuts.has(c) or moi.ko: return
	if n <= 0: son.jouer("vent"); return
	_deplacer(c, k, -n); _ajouter(k, n); son.jouer("ploc"); ui.rafraichir(); sauver()
## Tout, sauf ce qui sert en chemin : repas, potions, pierres de retour et cartes
func tout_ranger(c: Vector2i) -> void:
	if not w.bahuts.has(c) or moi.ko: return
	for k in P.inv: if P.inv[k] > 0 and not k in Donnees.USAGES and k != Donnees.MONNAIE: _deplacer(c, k, P.inv[k]); P.inv[k] = 0
	son.jouer("pose"); son.jouer("ploc"); compter("range"); ui.rafraichir(); sauver()
# ---------- objets posés par terre : une case « pose », dont le contenu est rangé comme celui d'un coffre ----------
## Ce qu'on peut ranger ou poser : tout ce qu'on a d'un objet, ou une pièce d'équipement qu'on n'a ni en main ni sur soi
func _a_donner(k: String) -> int: var R := Donnees.piece(k); return int(a_piece(R.r.f, R.r.niv) and possede(R.r.f) != R.r.niv and k == cle_piece(R.r)) if R else P.inv.get(k, 0)
func cle_piece(r: Dictionary) -> String: return "%s%d:%d" % [r.f, r.niv, P.usure.get(r.f + str(r.niv), 0)]
## Pièces qu'on peut ranger dans un coffre ou poser
func pieces_libres() -> Array: return Donnees.RECETTES.filter(func(r): return r.has("f") and a_piece(r.f, r.niv) and possede(r.f) != r.niv)
## Ajoute au sac, ou en retire si n < 0 ; une pièce garde son usure
func _ajouter(k: String, n: int) -> void:
	var R := Donnees.piece(k); if R.is_empty(): P.inv[k] = maxi(0, P.inv.get(k, 0) + n); return
	var f: String = R.r.f; var niv: int = R.r.niv; var u := f + str(niv)
	if n > 0:
		if a_piece(f, niv): return
		var neuf: bool = f in Donnees.A_MAIN and possede(f) < 0; if niv == 0: P.bois.append(f)
		if niv or R.u: P.usure[u] = R.u
		if niv > possede(f) and R.u < Donnees.SOLIDITE[f][niv]: equiper(f, niv)
		if neuf: _ranger_neuf(f)
		return
	if possede(f) == niv: if f == "epee": P.epee = 0
	if possede(f) == niv: P.equip.erase(f)
	P.usure.erase(u); if niv == 0: P.bois.erase(f)
	if possede(Donnees.TOOLS[outil].id) < 0: outil = Donnees.TOOLS.find(Donnees.outil("gourdin"))
## Hôte : un tas dont on a tout pris disparaît
func _tas_vide(c: Vector2i) -> void: if w.brut(c) == "pose" and not w.reserves.has(c): poser(c, w.sol(c), "")
## Case où poser cet objet : un tas du même objet, sinon la case libre la plus proche, devant soi d'abord. null si tout est pris
func _ou_poser(k: String):
	var f := devant(1); var L: Array[Vector2i] = []; var c0 := Monde.case_de(moi.p)
	if w.village(moi.p) >= 0: ui.dire("Pas dans un village : on marcherait dessus.", 2); return null
	for y in range(-2, 3): for x in range(-2, 3):
		var c := c0 + Vector2i(x, y); var p := Monde.centre(c); if w.separe(moi.p, p): continue
		if w.objet(c) == "pose" and w.reserves.get(c, {}).keys() == [k]: return c
		if w.objet(c) == "" and not w.sol(c) in [1, 2, 6] and not w.solide(p) and w.village(p) < 0: L.append(c)
	if L.is_empty(): ui.dire("Il n’y a pas de place ici.", 1.5); return null
	L.sort_custom(func(a, b): return Monde.centre(a).distance_squared_to(f) < Monde.centre(b).distance_squared_to(f))
	for c in L: if w._bloc(Monde.bloc_de(c)).o.count("pose") < Donnees.TAS: return c
	ui.dire("Il y a déjà beaucoup d’objets par terre ici. Un coffre en garderait plus.", 2.5); return null
func poser_objet(k: String, n: int) -> void:
	n = mini(n, _a_donner(k)); if moi.ko or n <= 0: return
	ui.panneau.visible = false; var c = _ou_poser(k); if c == null: return
	if w.objet(c) != "pose": poser(c, w.sol(c), "pose")
	_ajouter(k, -n); _deplacer(c, k, n); rendu.reagir(c, "rebond"); son.jouer("pose"); compter("pose"); ui.rafraichir(); sauver()
## Reprend tout ce qui tient dans le sac ; le reste attend par terre
func _ramasser(c: Vector2i) -> void:
	var D: Dictionary = w.reserves.get(c, {}).duplicate(); var p := Monde.centre(c); var i := 0; if moi.ko: return
	if D.is_empty(): if reseau.hote(): _tas_vide(c)
	for k in D:
		var n := mini(_place(k), D[k]); var nom := tr(Donnees.nom_objet(k))
		if n <= 0: son.jouer("vent"); if not _repete: ui.dire(tr("Tu as déjà cette pièce : %s.") % nom if ":" in k else tr("Sac plein : %s") % nom, 2)
		if n <= 0: continue
		_deplacer(c, k, -n); _ajouter(k, n); if not ":" in k: rendu.butin(k, p, n)
		ui.flotter("+%d %s" % [n, nom], moi.p + Vector2(0, -.01 * i)); i += 1
	if i: son.jouer("ploc"); ui.rafraichir(); sauver()
func compter(k: String, n := 1) -> void: P.n[k] = P.n.get(k, 0) + n
func gagner(k: String, n: int, de: Vector2, rang := 0) -> void:
	if n <= 0: return
	var G := _garder_objet(k, n); var eu: int = G[0] + G[1]; var ou: Vector2 = moi.p + Vector2(0, -.01 * rang)
	if eu: rendu.butin(k, de, eu); ui.flotter("+%d %s" % [eu, tr(Donnees.ITEMS[k])] + (" " + tr("(au coffre)") if G[1] else ""), ou)
	if eu < n: ui.flotter(tr("Sac plein : %s") % tr(Donnees.ITEMS[k]), ou, ui.ROSE); _remarquer("sac", "Ton sac est plein : 50 bois, 50 pierres, et 10 de chaque autre objet. Pose un coffre dans ta maison pour garder le reste.")
	ui.rafraichir()
func choisir(i: int) -> void:
	if moi.forme != "": transformer(); if moi.forme != "": return   # prendre un outil rend sa forme au joueur
	var O: Dictionary = Donnees.TOOLS[i]; son.jouer("clic")
	if O.id == "batir": _lacher(); ui.ouvrir_batir(); return
	if i == outil and O.has("teintes"): _lacher(); ui.ouvrir_teintes(O.id); return   # retoucher la pièce choisie : ses couleurs
	outil = i; ui.rafraichir()
func prendre(id: String) -> void: choisir(Donnees.TOOLS.find(Donnees.outil(id)))
## Case de la barre du bas. La case Bâtir reprend la dernière pièce ; la retoucher ouvre ses couleurs, ou le menu
func toucher_case(i: int) -> void:
	var id: String = P.barre[i]; var en_main: String = Donnees.TOOLS[outil].id
	if id == "batir" and P.piece and (P.piece != en_main or Donnees.outil(P.piece).has("teintes")): id = P.piece
	prendre(id)
## Appui long : met un outil dans une case. S'il était déjà dans la barre, les deux échangent leur place
func ranger_outil(i: int, id: String) -> void:
	var j: int = P.barre.find(id); if j >= 0: P.barre[j] = P.barre[i]
	P.barre[i] = id; ui.panneau.visible = false; ui.rafraichir(); ui.outils[i].e = .6; sauver(); prendre(id)
func changer_case(i: int) -> void: _lacher(); P.barre_vue = true; son.jouer("pose"); ui.ouvrir_outils(i)
## Pièce choisie dans le menu Bâtir (ou « marteau » pour démonter) : elle prend place dans la case Bâtir
func choisir_piece(id: String, te := -1) -> void:
	if te >= 0: P.teintes[id] = te
	P.piece = id; if Donnees.outil(id).has("cat"): P.recents.erase(id); P.recents.push_front(id); P.recents = P.recents.slice(0, 6)
	if moi.forme != "": transformer(); if moi.forme != "": ui.panneau.visible = false; return
	outil = Donnees.TOOLS.find(Donnees.outil(id)); ui.panneau.visible = false; ui.rafraichir(); if Donnees.TOOLS[outil].has("d"): ui.dire(Donnees.TOOLS[outil].d, 2.5)
## Chaque arme, outil ou armure est un objet à part. P.epee et P.equip disent laquelle on a en main ou sur soi ; P.usure, celles qu'on garde, « genre + niveau » -> coups déjà donnés ; P.bois, celles en bois
## Niveau de la pièce en main ou portée : 0 = aucune. Hache, pioche, épée : 0 = en bois, -1 = pas encore
func possede(f: String) -> int: var n: int = P.epee if f == "epee" else int(P.equip.get(f, 0)); return -1 if n == 0 and f in Donnees.A_MAIN and not f in P.bois else n
func a_piece(f: String, niv: int) -> bool: return P.usure.has(f + str(niv)) or possede(f) == niv if niv else Donnees.MAINS.has(f) and Donnees.MAINS[f].n != "" and (not f in Donnees.A_MAIN or f in P.bois)
## On fabrique la pièce qu'on veut, dans n'importe quel ordre, en un seul exemplaire
func a_faire(r: Dictionary) -> bool: return not a_piece(r.f, r.niv)
## Prend en main, ou met sur soi, une pièce qu'on possède ; niv = 0 enlève une armure
func equiper(f: String, niv: int) -> void:
	if moi.ko or possede(f) == niv or not (a_piece(f, niv) or (niv == 0 and Donnees.ARMURES.has(f))): return
	var n := possede(f); if n > 0: P.usure.get_or_add(f + str(n), 0)
	if f == "epee": P.epee = niv
	elif niv: P.equip[f] = niv
	else: P.equip.erase(f)
	son.jouer("pose"); ui.rafraichir(); sauver()
## Nouvelle pièce, faite ou achetée : on la prend tout de suite si elle est meilleure que celle qu'on a
func _recevoir(r: Dictionary) -> void:
	var neuf: bool = r.f in Donnees.A_MAIN and possede(r.f) < 0; if r.niv: P.usure[r.f + str(r.niv)] = 0
	else: P.bois.append(r.f); P.usure.erase(r.f + "0")
	if r.niv > possede(r.f) or casse(r.f): equiper(r.f, r.niv)
	if neuf: _ranger_neuf(r.f)
# ---------- usure ----------
## Part déjà usée, de 0 (neuve) à 1 (cassée)
func usure(f: String, niv: int) -> float:
	var S: int = Donnees.SOLIDITE[f][niv] if niv >= 0 and Donnees.SOLIDITE.has(f) else 0; return minf(1, P.usure.get(f + str(niv), 0) / float(S)) if S else 0.0
func casse(f: String) -> bool: return usure(f, possede(f)) >= 1
## La pièce en main ou portée a servi une fois de plus
func user(f: String) -> void:
	var n := possede(f); if n < 0 or not Donnees.SOLIDITE[f][n]: return
	var avant := usure(f, n); if avant >= 1: return
	var k := f + str(n); P.usure[k] = P.usure.get(k, 0) + 1; var u := usure(f, n); var r := Donnees.recette(f, n); var ou: String = tr("dans ton sac") if r.chez == "main" else tr(Donnees.ETABLIS[r.chez].n).to_lower()
	if u >= 1: son.jouer("craque", .7); rendu.poussiere("poussiere", moi.p, 1); ui.dire(tr("Cassé : %s. À réparer : %s.") % [tr(r.n), ou], 4)
	elif u >= .8 and avant < .8: ui.dire(tr("Bientôt cassé : %s. À réparer : %s.") % [tr(r.n), ou], 3.5)
	if u >= 1 or int(u * 20) != int(avant * 20): ui.rafraichir()
## Un quart du prix si la pièce est cassée, moins si elle est moins usée
func prix_reparer(r: Dictionary) -> Dictionary:
	var C := cout(r.cost); var R := {}; for k in C: if not k in Donnees.SANS_REPARER: R[k] = maxi(1, ceili(C[k] * Donnees.REPARER * usure(r.f, r.niv)))
	return R
func reparer(r: Dictionary) -> void:
	if moi.ko or not a_piece(r.f, r.niv) or usure(r.f, r.niv) <= 0 or not peut(prix_reparer(r)): return
	payer(prix_reparer(r)); P.usure[r.f + str(r.niv)] = 0; son.jouer("sort" if r.chez == "magie" else "enclume" if r.chez == "forge" else "pose"); rendu.poussiere("etoiles", moi.p, 1); compter("repare"); ui.dire(tr("%s : comme neuf !") % tr(r.n), 1.5); ui.rafraichir(); sauver()
## Pièces abîmées qui se réparent à cet établi
func a_reparer(chez: String) -> Array: return Donnees.RECETTES.filter(func(r): return r.chez == chez and r.has("f") and a_piece(r.f, r.niv) and usure(r.f, r.niv) > 0)
## Ce que l'équipement porté ajoute : "pare" ou "vite"
func bonus(cle: String) -> float:
	var s := 0.0; for r in Donnees.RECETTES: if r.has(cle) and possede(r.f) == r.niv and not casse(r.f): s += r[cle]
	if Donnees.PLATS.has(P.plat): s += Donnees.PLATS[P.plat].get(cle, 0)
	return s
# ---------- vêtements ----------
const GARDE_ROBE := {"habit": Donnees.HABITS, "bonnet": Donnees.BONNETS}
## Tenue visible par les copains, en un seul nombre. Armure : plastron et casque sur 2 bits, sabots sur 2 ; habit sur 5 et sa teinture sur 4, puis pareil pour le bonnet.
## Un vêtement choisi cache la pièce d'armure qu'il recouvre (elle protège toujours), sauf si le joueur préfère montrer son armure.
func tenue(habit: String = P.habit, bonnet: String = P.bonnet) -> int:
	var a := clampi(possede("plastron"), 0, 3); var c := clampi(possede("casque"), 0, 3); var s := clampi(possede("sabots"), 0, 3)
	if habit != "tunique": if P.armure_vue and a: habit = "tunique"
	if habit != "tunique": a = 0; if Donnees.HABITS[habit].has("jambe") and not P.armure_vue: s = 0
	if bonnet != "pointu": if P.armure_vue and c: bonnet = "pointu"
	if bonnet != "pointu": c = 0
	return a | c << 2 | s << 4 | Donnees.HABITS.keys().find(habit) << 6 | teinture(habit) << 11 | Donnees.BONNETS.keys().find(bonnet) << 15 | teinture(bonnet) << 20
func teinture(k: String) -> int: return clampi(int(P.vetements.get(k, 0)), 0, Donnees.TEINTURES.size())
func a_vetement(genre: String, k: String) -> bool: return P.vetements.has(k) or not GARDE_ROBE[genre][k].has("cost")
## genre : habit ou bonnet
func porter(genre: String, k: String) -> void:
	if a_vetement(genre, k) and P[genre] != k: P[genre] = k; ui.rafraichir(); sauver()
func coudre(genre: String, k: String) -> void:
	if moi.ko or a_vetement(genre, k) or not peut(cout(GARDE_ROBE[genre][k].cost)): return
	payer(cout(GARDE_ROBE[genre][k].cost)); P.vetements[k] = 0; P[genre] = k; compter("couture"); _tisser(); son.jouer("quete"); rendu.poussiere("etoiles", moi.p, 1); ui.rafraichir(); sauver()
## Teint un vêtement ; n = 0 lui rend sa couleur d'origine, gratuitement
func teindre(genre: String, k: String, n: int) -> void:
	if moi.ko or not a_vetement(genre, k) or n == teinture(k) or n < 0 or n > Donnees.TEINTURES.size() or (n and not peut(Donnees.PRIX_TEINTURE)): return
	if n: payer(Donnees.PRIX_TEINTURE)
	P.vetements[k] = n; son.jouer("ploc", .8); son.jouer("cueille", .7); ui.rafraichir(); sauver()
func _tisser() -> void: for i in 4: get_tree().create_timer(i * .11).timeout.connect(son.jouer.bind("tisse", 1.0 if i % 2 else 1.25))
func changer_armure_vue() -> void: P.armure_vue = not P.armure_vue; ui.rafraichir()
func fabriquer(r: Dictionary) -> void:
	if moi.ko or not peut(cout(r.cost)) or (r.has("f") and not a_faire(r)): return
	if r.has("donne") and not _tient({r.donne[0]: r.donne[1]}, cout(r.cost)): return
	payer(cout(r.cost)); son.jouer({"main": "pose", "forge": "enclume", "armurerie": "pose", "magie": "sort", "cuisine": "mijote", "feu": "mijote"}[r.chez]); son.jouer("quete"); rendu.poussiere("etoiles", moi.p, 1)
	if r.chez == "cuisine": compter("plat")
	if r.has("donne"): _garder_objet(r.donne[0], r.donne[1])
	else: _recevoir(r)
	ui.dire(tr("%s : c’est fabriqué !") % tr(r.n) + (" " + tr("Appuie longtemps sur un outil, en bas, pour le prendre.") if r.get("f", "") in Donnees.MAINS and not r.f in P.barre else ""), 2); ui.rafraichir(); sauver()
## Un premier outil se range tout seul en bas, à la place d'une case qu'on retrouve ailleurs
func _ranger_neuf(f: String) -> void:
	if f in P.barre: return
	for k in Donnees.CEDENT:
		var i: int = P.barre.find(k); if i < 0: continue
		P.barre[i] = f; ui.outils[i].e = .6; if Donnees.TOOLS[outil].id == k: outil = Donnees.TOOLS.find(Donnees.outil(f))
		return
## Plat, potion, pierre ou carte, depuis le sac. Les ingrédients crus ne se mangent pas
func utiliser_objet(k: String) -> void:
	if moi.ko or not k in Donnees.USAGES or P.inv.get(k, 0) < 1: return
	if k == "carte": ui.ouvrir_carte(); var x := croix(); if x != Vector2i.ZERO: ui.panneau.find_child("carte", true, false).montrer(Monde.centre(x))
	if k == "carte": return
	if (k == "potion" or (Donnees.PLATS.has(k) and not Donnees.PLATS[k].has("t") and not _nouveau(k))) and moi.pv >= pv_max(): ui.panneau.visible = false; ui.dire("Tu es déjà en pleine forme.", 1.5); return
	payer({k: 1}); ui.panneau.visible = false
	if Donnees.PLATS.has(k): _deguster(k)
	elif k == "tourte": _deguster(Donnees.PLATS.keys().filter(func(x): return x.begins_with("tourte_")).pick_random())
	match k:
		"potion": moi.pv = pv_max(); son.jouer("cueille"); rendu.poussiere("coeurs", moi.p, 1.1); ui.dire("Tous tes points de vie sont revenus.", 1.5)
		"retour": _voyager(chez_moi()); rendu.poussiere("magie", moi.p, .6); ui.dire("Te revoilà à la maison.", 1.5)
	ui.rafraichir(); sauver()
# ---------- points de vie ----------
func pv_max() -> int:
	var n := 0; for k in Donnees.COMPETENCES: n += niveau(k)
	return Donnees.VIE.base + Donnees.VIE.gout * P.gouts.size() + Donnees.VIE.niveau * n + int(bonus("max"))
func soigner_moi(n: int) -> void: if moi.pv < pv_max() and not moi.ko: moi.pv = clampi(moi.pv + n, 1, pv_max()); rendu.poussiere("coeurs", moi.p, 1.1)
## Plat jamais goûté : il augmente la vie pour toujours
func _nouveau(k: String) -> bool: return not k in P.gouts and k in Donnees.a_gouter()
## Ce que fait un plat, en toutes lettres
func effet_plat(k: String) -> String:
	var D: Dictionary = Donnees.PLATS[k]; var L := []; if D.pv > 0: L.append(tr("Rend %d PV") % D.pv)
	for e in [["max", "+%d PV au maximum", 1], ["vie", "%d PV toutes les %d secondes", 0], ["force", "+%d dégât par coup", 1], ["vite", "%d %% plus rapide", 100], ["pare", "évite %d %% des dégâts", 100], ["souffle", "+%d d’endurance", 1]]:
		if D.has(e[0]): L.append(tr(e[1]) % ([Donnees.SOIN, int(D.vie)] if e[0] == "vie" else roundi(D[e[0]] * e[2])))
	if D.has("lueur"): L.append(tr("éclaire loin dans le noir"))
	return ", ".join(L)
## Ce que fait une recette : son texte, ou l'effet du plat
func effet(r: Dictionary) -> String: return tr(r.d) if r.has("d") else effet_plat(r.donne[0])
## Un plat rend des points de vie, puis son effet remplace celui du plat d'avant. Une simple grillade n'y touche pas
func _deguster(k: String) -> void:
	var D: Dictionary = Donnees.PLATS[k]; var neuf := _nouveau(k); if neuf: P.gouts.append(k)
	if D.has("t"): P.plat = k; P.plat_t = D.t; _regal = D.get("vie", 0.0)
	moi.pv = clampi(moi.pv + D.pv, 1, pv_max()); if D.has("souffle"): moi.souffle = souffle_max()
	son.jouer("croque"); get_tree().create_timer(.2).timeout.connect(son.jouer.bind("croque", 1.2)); rendu.poussiere("coeurs" if D.pv >= 0 else "poussiere", moi.p, 1.1); compter("repas"); if D.has("d"): ui.dire(D.d, 3)
	for r in Donnees.RECETTES: if r.get("donne", [""])[0] == k: ui.dire(tr(r.n) + ". " + effet(r) + "." + (" " + tr("Premier goût : +%d PV pour toujours !") % Donnees.VIE.gout if neuf else ""), 3.5 if neuf else 2.5)
func _digerer(dt: float) -> void:
	if not Donnees.PLATS.has(P.plat): return
	P.plat_t -= dt; var v: float = Donnees.PLATS[P.plat].get("vie", 0.0)
	if v > 0:
		_regal -= dt
		if _regal <= 0: _regal = v; soigner_moi(Donnees.SOIN)
	if P.plat_t <= 0: P.plat = ""; P.plat_t = 0.0; moi.pv = mini(moi.pv, pv_max()); ui.flotter(tr("L’effet du plat est passé"), moi.p)
var _calme := 0.0; var _guerit := 0.0   ## secondes depuis la dernière blessure ; part de point de vie déjà guérie
## Sans monstre aux trousses, on guérit tout seul, plus vite près d'un feu
func _se_reposer(dt: float) -> void:
	_calme += dt; if _calme < Donnees.REPOS.calme or moi.ko or moi.pv >= pv_max(): _guerit = 0.0; return
	_guerit += dt * (Donnees.REPOS.feu if w.feu_proche(moi.p, Donnees.REPOS.pres) != null else Donnees.REPOS.seul) * w.defi("repos"); if _guerit >= 1: moi.pv += 1; _guerit -= 1
## Là où le joueur se réveille : son lit dans son propre monde, sinon le village
func chez_moi() -> Vector2: return P.lit if P.lit is Vector2 else w.accueil()
## Ce que mange le bouton du repas : une grillade d'abord, sinon le plat le plus simple du sac ; "" s'il n'y a rien
func en_cas() -> String:
	var mieux := ""; var prix := 1e9
	for k in Donnees.a_gouter(): if P.inv.get(k, 0) > 0: var D: Dictionary = Donnees.PLATS[k]; var v: int = D.pv + (1000 if D.has("t") else 0); if v < prix: prix = v; mieux = k
	return mieux
func manger() -> void:
	var k := en_cas(); if moi.ko or k == "": return
	if moi.pv >= pv_max() and not _nouveau(k) and (P.plat != "" or not Donnees.PLATS[k].has("t")): ui.dire("Tu n’as pas faim.", 1.2); return
	payer({k: 1}); _deguster(k); ui.rafraichir()

# ---------- compétences et pouvoirs ----------
func niveau(k: String) -> int:
	var n := 0; while n < Donnees.NIVEAU_MAX and P.xp.get(k, 0.0) >= Donnees.seuil(n + 1): n += 1
	return n
func pratiquer(k: String, n: float) -> void:
	var avant := niveau(k); P.xp[k] = clampf(P.xp.get(k, 0.0) + n, Donnees.seuil(avant) if avant else 0.0, Donnees.seuil(Donnees.NIVEAU_MAX))   # on ne perd jamais un niveau
	if niveau(k) > avant: son.jouer("quete", 1.2); rendu.poussiere("etoiles", moi.p, 1.2); ui.flotter(tr("%s : niveau %d") % [tr(Donnees.COMPETENCES[k].n), avant + 1], moi.p, ui.OR); ui.rafraichir()
func chance(k: String, par_niveau: float) -> bool: return randf() < niveau(k) * par_niveau
func souffle_max() -> float: return Donnees.ENDURANCE + bonus("souffle") + 5 * niveau("coureur")
## Dépense de l'endurance, ou prévient qu'il n'y en a plus assez
func _souffler(n: float) -> bool:
	if moi.souffle < n: _recharge = .7; son.jouer("vent", .7); ui.flotter(tr("À bout de souffle"), moi.p, Color("9fe3a1")); return false
	moi.souffle -= n; _repos = .7; return true
## Roulade dans le sens de la marche ; rien ne blesse pendant ce temps
func esquiver() -> void:
	if not actif or moi.ko or moi.roule > 0 or moi.fonce > 0 or not _souffler(Donnees.ESQUIVE.cout): return
	if _direction().length() > .12: var v := _direction().rotated(-rendu.lacet); moi.a = atan2(v.x, v.y)
	moi.roule = Donnees.ESQUIVE.t; moi.rec = Vector2.ZERO; son.jouer("esquive"); rendu.poussiere("poussiere", moi.p, .1); pratiquer("coureur", 1)
## Prend ou quitte la transformation choisie
func transformer() -> void:
	if not actif or moi.ko or moi.roule > 0 or moi.fonce > 0 or (moi.forme == "" and not P.pouvoir in P.pouvoirs): return
	if w.sol(Monde.case_de(moi.p)) == 1: ui.dire("Regagne d’abord la terre ferme.", 1.5); return   # une grenouille en pleine eau
	moi.forme = P.pouvoir if moi.forme == "" else ""; _recharge = .4
	if moi.forme == "": var q = _pres_de(moi.p); moi.p = q if q != null else _rive if _rive else w.accueil()   # une ombre qui était dans un arbre
	if moi.forme: compter("forme")
	_effet_forme(moi.p); ui.rafraichir()
func choisir_pouvoir(k: String) -> void:
	if moi.forme != "": transformer(); if moi.forme != "": return
	P.pouvoir = k; ui.rafraichir()
## Un tourbillon de feuilles, une rafale, et une onde qui secoue les arbres de proche en proche
const FEUILLUS := ["arbre", "sapin", "aulne", "saule", "myrtillier", "canneberge", "roseau", "herbe", "epicea", "bouleau", "plaquebiere"]
func _effet_forme(p: Vector2) -> void:
	var loin: float = moi.p.distance_to(p); if loin > 20: return
	son.jouer("forme", 1, loin); rendu.poussiere("tourbillon", p, .3)
	if Monde.sous_terre(p): return
	rendu.rafale = .3; var c0 := Monde.case_de(p); son.jouer("feuilles", .7, loin)
	for y in range(-6, 7): for x in range(-6, 7): var c := c0 + Vector2i(x, y); var d := Vector2(x, y).length(); if d < 6.5 and w.objet(c) in FEUILLUS + ["fleur"]: rendu.reagir(c, "coup", signf(x + .1) * (1.3 - d * .12), d * .06)
func _gagner_pouvoir(boss: String) -> void:
	for f in Donnees.FORMES:
		if Donnees.FORMES[f].boss != boss or f in P.pouvoirs: continue
		P.pouvoirs.append(f); P.pouvoir = f; ui.rafraichir(); sauver()
		get_tree().create_timer(8).timeout.connect(func(): if actif: son.jouer("forme"); ui.dire(Donnees.FORMES[f].aide, 5))
## Même transformé, on peut dormir, ouvrir un coffre ou un établi, tant qu'aucun monstre n'est près
func _servir() -> bool:
	var c = _viser(devant(.7)); if c == null or not w.objet(c) in ["lit", "autel", "rune", "isba", "isba_bord", "ygg", "ygg_bord", "drakkar", "drakkar_bord", "entree", "sortie", "coffre", "forge", "armurerie", "magie", "cuisine", "metier", "feu", "passage", "tableau", "coffret", "coffre_mousse", "coffre_terre", "bahut", "pose"] or betes.any(func(m): return m.p.distance_to(moi.p) < 5): return false
	_recharge = .6; _utiliser(c); return true
func _charger() -> void:
	if _servir(): return
	if not Donnees.FORMES[moi.forme].has("charge"):   # une ombre ne frappe pas : le gros bouton la fait redevenir elle-même
		if not _repete: transformer()
		return
	var C: Dictionary = Donnees.FORMES[moi.forme].charge; if not _souffler(C.cout): return
	moi.fonce = C.t; _recharge = C.t + .25; _renverses.clear(); moi.rec = Vector2.ZERO; if C.has("fiole"): rendu.fiole(moi.p, devant(C.fiole), C.t); reseau.envoyer("fiole", [moi.p, devant(C.fiole)])
	if C.has("souffle"): _souffle(moi.p, moi.a, C.souffle); reseau.envoyer("souffle", [moi.p, moi.a]); return
	son.jouer("charge" if moi.forme == "sanglier" else "esquive"); rendu.poussiere("poussiere", moi.p, .1)
## Avance pendant une esquive ou une charge. La charge renverse les monstres et abat ce qu'elle percute
func _elan(dt: float) -> void:
	var charge: bool = moi.fonce > 0; var C: Dictionary = Donnees.FORMES[moi.forme].charge if charge else Donnees.ESQUIVE; var u: Vector2 = devant(1) - moi.p; var p0: Vector2 = moi.p
	var r := w.bouger(moi.p, u * C.v * dt, .25); moi.p = r[0]; moi.marche = charge; _fouler(u.x)
	if not charge: moi.roule = maxf(0, moi.roule - dt); return
	moi.fonce = maxf(0, moi.fonce - dt)
	if C.has("onde") or C.has("souffle"):
		if moi.fonce == 0: _retomber(C)
		return
	for m in betes.duplicate(): if not _renverses.has(m.id) and m.p.distance_to(moi.p) < m.def().r + .75: _renverses[m.id] = true; son.jouer("coup", .7); _toucher_bete(m, C.dmg, (u + (m.p - moi.p).normalized()).normalized() * 2)
	if r[1]: return
	var c := Monde.case_de(p0 + u * .75); var k := w.objet(c)
	if k != "" and Donnees.OBJ[k].has("hp") and Donnees.OBJ[k].has("solid"): _coup_decor(c, C.dmg); moi.fonce = 0.0; moi.rec = -u * 4
	elif moi.p.distance_to(p0) < C.v * dt * .3: moi.fonce = 0.0

## Fin d'un bond, ou fiole qui éclate : tout ce qui est autour reçoit le choc
func _retomber(C: Dictionary) -> void:
	if C.has("souffle"):   # un vecteur de longueur 3 veut dire « gelé » (voir frapper)
		for m in betes.duplicate(): if Betes.dans_souffle(moi.p, moi.a, C.souffle + m.def().r, m.p) and not w.separe(moi.p, m.p): _toucher_bete(m, C.dmg, (m.p - moi.p).normalized() * 3)
		return
	var p: Vector2 = devant(C.fiole) if C.has("fiole") else moi.p; var c0 := Monde.case_de(p); var touche := false
	if C.has("fiole"): _eclater(p, C.onde)
	else: _choc(p, C.onde)
	for m in betes.duplicate(): if m.p.distance_to(p) < C.onde + m.def().r and not m.brume() and not w.separe(moi.p, m.p): touche = touche or not m.def().has("fuit"); _toucher_bete(m, C.dmg, (m.p - p).normalized() * 2)
	if C.has("fiole"):
		if touche: _vapeur(moi.p); reseau.envoyer("vapeur", moi.p)
		return
	for y in range(-1, 2): for x in range(-1, 2): var c := c0 + Vector2i(x, y); var k := w.objet(c); if k != "" and Donnees.OBJ[k].has("hp") and Donnees.OBJ[k].has("solid"): _coup_decor(c, C.dmg)
const VAPEUR := 5.0   ## distance à laquelle la fiole soigne
## La vapeur d'une fiole qui a touché rend quelques points de vie à ceux qui sont près de celui qui l'a lancée
func _vapeur(p: Vector2) -> void:
	if moi.p.distance_to(p) <= VAPEUR: soigner_moi(Donnees.SOIN)
func _souffle(p: Vector2, a: float, l: float) -> void:
	var loin: float = moi.p.distance_to(p); if loin > 20: return
	son.jouer("givre", 1, loin); rendu.souffle(p, a, l)
func _eclater(p: Vector2, r: float) -> void:
	var loin: float = moi.p.distance_to(p); if loin > 20: return
	son.jouer("fiole", 1, loin); rendu.onde(p, r, Color(.62, .95, .5, .6)); rendu.poussiere("potion", p, .4)
## Le sol tremble : poussière en rond, feuilles qui bougent
func _choc(p: Vector2, r: float) -> void:
	var loin: float = moi.p.distance_to(p); if loin > 20: return
	son.jouer("craque", .6, loin); rendu.onde(p, r); var c0 := Monde.case_de(p); if not Monde.sous_terre(p): rendu.rafale = .2
	for y in range(-3, 4): for x in range(-3, 4): var c := c0 + Vector2i(x, y); if w.objet(c) in FEUILLUS: rendu.reagir(c, "coup", signf(x + .1), Vector2(x, y).length() * .05)
## Un boss change d'état : chacun l'entend et le voit, chez l'hôte comme chez ses copains
func _geste_boss(m: Betes.Bete) -> void:
	var loin: float = moi.p.distance_to(m.p); if loin > 20: return
	match m.s:
		6:
			if m.k == "drekavac": son.jouer("cri", 1, loin); rendu.onde(m.p, m.def().onde, Color(.8, .85, 1, .6))
			else: _choc(m.p, m.def().onde)
		8: son.jouer("esquive", .8, loin); rendu.fiole(m.p, m.cible(), .95)
		9: _eclater(m.cible(), m.def().onde)
		11: son.jouer("esquive", .5, loin)
		12: _souffle(m.p, m.a, m.def().souffle)
		5: if m.brume(): son.jouer("passage", .6, loin); rendu.poussiere("brume", m.p, .8)
		7: son.jouer({"krampus": "cloche", "vodianoi": "coa", "drekavac": "renifle", "hutte": "craque", "troll": "renifle", "garm": "hurle"}.get(m.k, "forme"), .6 if m.k in ["vodianoi", "troll"] else 1.0, loin); rendu.poussiere("brume", m.p, .8)

# ---------- monde partagé ----------
func poser(c: Vector2i, s: int, o: String, d := 0.0) -> void: w.poser(c, s, o, d); reseau.envoyer("case", [c, s, o, d]); if o != "" and Donnees.OBJ[o].has("built") or o == "navet": rendu.reagir(c, "rebond")
## Tous les joueurs présents ; sur un serveur, il n'y a que des invités
func presents() -> Array: return autres.values() if serveur else [moi] + autres.values()
func joueurs() -> Array[Vector2]:
	var L: Array[Vector2] = []; for j in presents(): if not j.ko: L.append(j.p)
	return L
## Dans le même ordre que joueurs() : part de la vue normale qu'ont les monstres sur chacun
func _discrets() -> Array: return presents().filter(func(j): return not j.ko).map(func(j): return Donnees.FORMES[j.forme].get("discret", 1.0) if j.forme else 1.0)
func frapper(id: int, dmg: int, d: Vector2, garde := false) -> void:   ## garde = coup d'un garde de village : il ne fait pas de butin, sauf si un joueur a aidé
	for m in betes:
		if m.id != id or m.hp <= 0 or m.brume(): continue
		m.hp -= clampi(dmg, 0, 8); m.flash = .22; if not garde: m.chasse = true
		var fort := d.length() > 1.5   # une charge renverse et étourdit
		if not m.def().has("boss"): m.rec = d.limit_length(2) * 6.5; if m.s < 3 or (fort and m.s != 10): m.s = 4; m.c = 1.6 if fort else .35
		if d.length() > 2.5 and not m.def().has("boss"): m.s = 10; m.c = 3.0
		if m.hp <= 0 and not m.chasse: betes.erase(m); rendu.poussiere("poussiere", m.p, .5); son.jouer("pouf", 1, moi.p.distance_to(m.p)); return
		if m.hp <= 0: betes.erase(m); reseau.envoyer("butin", [m.k, m.p]); _butin(m.k, m.p)
		if m.hp <= 0 and m.def().has("suite"): var y := Betes.nouvelle(m.def().suite, m.p, (1 + .6 * (presents().size() - 1)) * w.defi("pv")); y.s = 4; y.c = 2.0; betes.append(y)
		return
func _butin(k: String, p: Vector2) -> void:
	var M: Dictionary = Donnees.MOBS[k]; var boss := M.has("boss"); var loin: float = moi.p.distance_to(p); son.jouer("pouf", .6 if boss else 1.0, loin); rendu.poussiere("etoiles" if boss else "poussiere", p, .5); ui.flotter(tr("Vaincu !") if boss else tr("Pouf !"), p, Color("ffe08a"))
	var fois: int = 1 if boss or M.has("fuit") or Monde.sous_terre(p) else Evenements.fiche(w).get("butin", 1)
	if not boss and not M.has("fuit") and randf() < w.defi("butin"): fois *= 2
	if loin < (60 if boss else 13): for i in M.drop.size(): gagner(M.drop[i][0], randi_range(M.drop[i][1], M.drop[i][2]) * fois, p, i)   # butin partagé
	if loin < 13: _noter_chasse(k); _noter_prophetie(k)
	if M.has("suite"): son.jouer("boss", 1.4); ui.dire(M.fin, 4)
	elif boss:
		if k == "twrch": w.boss1 = true
		else: w.vaincus[k] = true
		betes.assign(betes.filter(func(m): return m.k != "reflet")); rendu.tout_salir(); son.jouer("victoire"); ui.dire(M.fin, 6)
	if boss and loin < 60: _gagner_pouvoir(k)
## Hôte : fait venir un boss. c = coffre gardé par un mini-boss
func _appeler_boss(k := "twrch", c := Vector2i.ZERO) -> void:
	var garde: bool = GARDIENS.values().any(func(g): return g[0] == k)
	if betes.any(func(m): return m.def().has("boss")) or w.vaincus.has("yaga" if k == "hutte" else k) or (garde and (w.donjon_du_coffre(c) < 0 or GARDIENS.get(w.biome(Monde.centre(c)), [""])[0] != k)): return
	var p := Monde.centre({"twrch": w.autel, "roi": w.rune, "hutte": w.isba, "nidhogg": w.ygg}.get(k, c)); var q = Animaux.place(w, p, 2.2) if garde else null
	if k == "hutte": if w.brut(w.isba) == "isba": poser(w.isba, 0, "isba_vide")
	betes.append(Betes.nouvelle(k, q if q != null else p + Vector2(0, {"twrch": 4.2, "roi": 3.0, "hutte": 0.0, "nidhogg": 4.5}.get(k, 1.6)), (1 + .6 * (presents().size() - 1)) * w.defi("pv")))
## Mini-boss qui garde les coffres des donjons d'un biome : [monstre, son, phrase]
const GARDIENS := {
	1: ["krampus", "cloche", "Une cloche tinte dans le noir… Le Krampus garde ce coffre ! Sors du cercle avant qu’il ne retombe."],
	2: ["vodianoi", "coa", "Une grosse voix mouillée résonne… Le Vodianoï garde ce coffre ! Il enchaîne les bonds : reste en mouvement."],
	3: ["garm", "hurle", "Un hurlement fait trembler la glace… Garm garde ce coffre ! Il fonce plusieurs fois de suite : écarte-toi sur le côté."],
}
func _reveiller(k: String, c := Vector2i.ZERO) -> void:
	if reseau.hote(): _appeler_boss(k, c)
	else: reseau.envoyer("appel", [k, c], 1)
## Au lever du jour, les trolls restés dehors se changent en pierre
func _petrifier() -> void:
	if w.est_nuit(): return
	for m in betes.duplicate():
		if m.k != "troll" or Monde.sous_terre(m.p): continue
		var c := Monde.case_de(m.p); betes.erase(m); rendu.poussiere("poussiere", m.p, .8); son.jouer("pierre", .6, moi.p.distance_to(m.p))
		if w.brut(c) == "" and w.sol(c) == 0 and not w.couvert(m.p): poser(c, 0, "troll_pierre"); rendu.reagir(c, "rebond")
func _matin() -> void: if w.est_nuit(): w.t = ceilf(w.t / Donnees.JOUR) * Donnees.JOUR + 6; _petrifier(); betes.assign(betes.filter(func(m): return m.def().has("boss"))); rendu.tout_salir()

# ---------- événements et annonces (voir evenements.gd) ----------
const CHUTE := .8   ## durée de chute d'une étoile
var _pres := 0   ## coffres à portée
var visiteur := {}; var _ev := ""; var _veille := 0.0   ## visiteur = passant dessiné comme un joueur, vide s'il n'y a personne ; _ev = dernier événement annoncé
## Chacun suit les événements de son côté : ils ne dépendent que du monde et de son heure
func _veiller(dt: float) -> void:
	_veille -= dt; if _veille > 0: return
	_veille = .5; var pres := coffres_pres().size(); if pres != _pres: _pres = pres; ui.rafraichir()   # ce qu'on peut payer vient de changer
	_flairer(); _peupler(); _accueillir(); var k := Evenements.actuel(w); var E := Evenements.fiche(w)
	if k != _ev and (k == "" or not (ui.occupee() or moi.ko or ui.panneau.visible or betes.any(func(m): return m.def().has("boss")))): _ev = k; if k: son.jouer("quete", .8); ui.dire(tr(E.n) + ". " + tr(E.d), 4)
	var q = Evenements.halte(w) if E.has("visiteur") else null; if q == null: visiteur = {}; return
	var V: Dictionary = Donnees.VISITEURS[E.visiteur]; var v: Vector2 = moi.p - q; var a: float = atan2(v.x, v.y) if v.length() < 5 else .8
	visiteur = {"id": E.visiteur, "nom": V.n, "p": q, "a": a, "c": V.c, "epee": Donnees.LAMES.find("baton"), "equip": V.habit << 6 | V.bonnet << 15, "marche": false, "coup": 0.0, "touche": false, "ko": false, "forme": "", "roule": 0.0, "fonce": 0.0}
## À qui l'on parle en visant ce point : "troc", "passant", ou "" s'il n'y a personne
func _interlocuteur(p: Vector2, l: float) -> String:
	if not visiteur.is_empty() and visiteur.p.distance_to(p) < l and visiteur.p.distance_to(moi.p) < 2.6: return "troc"
	for g in gens: if g.p.distance_to(p) < l and g.p.distance_to(moi.p) < 2.6: _face = g; return "gens"
	return "passant" if passant.has("p") and passant.ou.any(func(q): return q.distance_to(p) < l and q.distance_to(moi.p) < 2.6) else ""
func _parler(qui: String) -> void:
	_lacher(); _recharge = .3
	if qui == "troc": son.jouer("babil"); ui.ouvrir_troc()
	elif qui == "gens": _bavarder(_face)
	else: crier_passant(); ui.ouvrir_passant()
# ---------- villages (voir villages.gd) ----------
var gens := []; var _hameaux := {}; var _hameaux_de: Monde; var _ici := -1; var _face := {}   ## gens = villageois dessinés ; _hameaux = village -> ses gens, près d'un joueur ; _ici = village déjà annoncé
## Les gens d'un village n'existent que quand quelqu'un est près. Chacun les fabrique chez soi, rien ne s'envoie
func _peupler() -> void:
	if _hameaux_de != w: _hameaux_de = w; _hameaux = {}; _ici = -1
	var J := [moi.p]; if reseau.hote(): J.append_array(joueurs())
	for i in w.villages.size():
		var V := w.villages[i]; if J.all(func(p): return Monde.au_sol(p).distance_to(Monde.centre(V.c)) > Rendu.LOIN): _hameaux.erase(i); continue
		if _hameaux.has(i): continue
		_hameaux[i] = []
		for n in V.gens.size():
			var r: String = V.gens[n][0]; var D: Dictionary = Donnees.ETALS.get(r, Donnees.PAROLES.get(r)); var t: Array = D.gens if r in Donnees.ETALS else D.gens[(n + i) % D.gens.size()]; var garde := r == "garde"
			_hameaux[i].append({"id": -1000 - i * 100 - n, "nom": D.n, "role": r, "v": i, "n": n, "poste": V.gens[n][1], "a0": V.gens[n][2], "z": 0.0, "coince": 0.0, "p": V.gens[n][1], "a": V.gens[n][2], "c": t[0], "epee": 1 if garde else Donnees.LAMES.find("baton"), "equip": (2 | 1 << 2 if garde else 0) | t[1] << 6 | t[2] << 15, "marche": false, "coup": 0.0, "touche": false, "ko": false, "forme": "", "roule": 0.0, "fonce": 0.0}); if D.has("nain"): _hameaux[i][-1].nain = true
			if r == "citadin": _hameaux[i][-1].merge({"foulees": true, "boucle": Villages.tour(V, V.gens[n][3]), "tour": V.gens[n][3], "s": -1.0, "dt": 1.0, "dehors": true})
			elif not garde: _hameaux[i][-1].fixe = true
	var la := w.village(moi.p); if la >= 0 and la != _ici and not (ui.occupee() or moi.ko or ui.panneau.visible): _ici = la; son.jouer("quete", .8); ui.dire(tr("Bienvenue à %s ! Le marché et l’auberge sont sur la place." if w.villages[la].ville() else "Bienvenue à %s. Ici, les gardes veillent.") % w.villages[la].nom, 3)
	elif w.village(moi.p, 12) < 0: _ici = -1
## Les gardes courent après les monstres qui approchent de l'entrée ou survolent le village. Seul l'hôte compte les coups
func _garder(dt: float) -> void:
	gens = []; var ici := Monde.au_sol(moi.p)
	for i in _hameaux:
		for g in _hameaux[i]:
			if g.role == "citadin": _promener(g, ici, dt); continue
			if g.p.distance_to(ici) < 30: gens.append(g)
			if g.role != "garde": var v: Vector2 = ici - g.p; g.a = atan2(v.x, v.y) if v.length() < 5 else g.a0; continue
			g.coup = maxf(0, g.coup - dt * 3.4); g.z -= dt; var m: Betes.Bete = null; var d := 1e9
			for b in betes: var q: float = b.p.distance_to(g.p); if q < d and b.hp > 0 and not b.def().has("fuit") and not b.brume() and not Monde.sous_terre(b.p) and (b.p.distance_to(g.poste) < 7 or w.village(b.p) == i): m = b; d = q
			var but: Vector2 = m.p if m else g.poste; var u: Vector2 = but - g.p; var l := u.length(); g.marche = l > (.95 + m.def().r if m else .1)
			if g.marche:
				var p0: Vector2 = g.p; g.a = atan2(u.x, u.y); g.p = w.bouger(g.p, u / l * minf(3.6 * dt, l), .25)[0]; g.coince = g.coince + dt if p0.distance_to(g.p) < dt else 0.0
				if g.coince > 2: g.coince = 0.0; g.p = g.poste; rendu.poussiere("poussiere", g.p, .3)   # coincé derrière une maison : il reprend sa place
			elif m:
				g.a = atan2(u.x, u.y); if g.z > 0: continue
				g.z = 1.1; g.coup = 1.0; m.flash = .22; son.jouer("coup", .9, moi.p.distance_to(g.p)); if reseau.hote(): frapper(m.id, Donnees.COUP_GARDE, u / maxf(l, .01), true)
			else: g.a = g.a0
const COUCHE_TARD := 3   ## passants encore dehors la nuit
## Un passant suit sa boucle. Il s'arrête pour qui vient à lui, puis presse le pas ; la nuit, il rentre dès que personne ne le regarde
func _promener(g: Dictionary, ici: Vector2, dt: float) -> void:
	var l: float = g.p.distance_to(ici); g.dt += dt
	if l > 12 and g.dt < .05:   # de loin, vingt fois par seconde suffisent
		if g.dehors and l < 30: gens.append(g)
		return
	dt = g.dt; g.dt = 0.0; var but: float = w.t / w.vitesse() + g.tour * 17.0; if g.s < 0 or absf(but - g.s) > 40: g.s = but; g.dehors = g.tour < COUCHE_TARD or not w.est_nuit()
	if l > 14: g.dehors = g.tour < COUCHE_TARD or not w.est_nuit()
	var q := Villages.promener(g.boucle, g.s); g.marche = false
	if l < 1.5 and g.dehors: var v: Vector2 = ici - q[0]; g.a = atan2(v.x, v.y)
	else: g.s = but if absf(but - g.s) < dt * 1.5 else g.s + signf(but - g.s) * dt * 1.6 if but > g.s else g.s; q = Villages.promener(g.boucle, g.s); g.a = q[1]; g.marche = q[2]
	g.p = q[0]; if g.dehors and l < 30: gens.append(g)
func _bavarder(g: Dictionary) -> void:
	son.jouer("babil", .9 if g.role == "garde" else 1.1)
	if g.role in Donnees.ETALS:
		var E: Dictionary = Donnees.ETALS[g.role]; var vu: bool = g.has("lu"); g.lu = 1
		if E.has("dit") and not vu: ui.ouvrir_dialogue(g.nom, E.dit, ui.ouvrir_troc.bind(g.role, g.v))
		else: ui.ouvrir_troc(g.role, g.v)
		return
	var L: Array = Donnees.PAROLES[g.role].dit; g.lu = g.get("lu", g.n + g.v) + 1; var q = L[g.lu % L.size()]
	if q is Array: ui.ouvrir_dialogue(g.nom, q)
	else: ui.dire(q, 3)
# ---------- passants (PASSANTS dans donnees.gd) ----------
const DISPUTE := 12.0   ## secondes entre deux questions aux trois trolls
var passant := {}; var _pa := ""   ## passant = {cle, k, o : là où on l'attend, p : endroit exact, ou : position de chacun, gens, betes, ronde, decor} ; _pa = dernier passant annoncé
## Ce que le joueur a fait avec ce passant : e = 0 rien, 1 accepté, 2 fini ; n = monstres ou questions ; lu = dialogue déjà entendu. Tout repart à la visite suivante, sauf la prophétie en cours
func carnet_passant(k: String) -> Dictionary:
	var L = P.n.get("passants"); if not L is Dictionary: L = {}; P.n["passants"] = L
	var C = L.get(k); var n := Evenements.tranche(w.t)
	if not C is Dictionary or C.g != w.graine or (C.t != n and not (C.e == 1 and Donnees.PASSANTS[k].has("bat"))): C = {"g": w.graine, "t": n, "e": 0, "n": 0, "lu": false}; L[k] = C
	return C
func _accueillir() -> void:
	_aube(); var k := Evenements.passant(w); var cle := "%d:%d:%s" % [w.graine, Evenements.tranche(w.t), k]; if passant.get("cle") != cle: passant = {"cle": cle, "k": k, "w": w}
	if k == "": return
	var D: Dictionary = Donnees.PASSANTS[k]; passant.o = Evenements.origine(w, D.get("lieu", "")); var ici := Monde.au_sol(moi.p); var C := carnet_passant(k)
	if _pa != cle and not (ui.occupee() or moi.ko or ui.panneau.visible or betes.any(func(m): return m.def().has("boss"))): _pa = cle; if C.e == 0: son.jouer("babil", .9); ui.dire(tr(D.n) + ". " + tr(D.d), 4)
	if ici.distance_to(passant.o) > 48: return   # loin, on ne cherche pas encore sa place
	if not passant.has("vu"): passant.vu = true; _installer(D)
	if not passant.has("p"): return
	for g in passant.gens + passant.betes: var v: Vector2 = passant.p - g.p if D.has("centre") else ici - g.p; g.a = atan2(v.x, v.y) if D.has("centre") or v.length() < 6 else .8
	if k == "draugar" and C.e == 2 and not passant.decor: passant.decor.append(["tambour", passant.p + Vector2(0, .75).rotated(-.8), 0.0])
	if k == "draugar" and C.e == 2 and ici.distance_to(passant.p) < 10:   # ils ont leur tambour
		for i in 2: get_tree().create_timer(i * .25).timeout.connect(func(): if passant.get("k") == "draugar": son.jouer("pose", .5 if i == 0 else .7, moi.p.distance_to(passant.p)))
func _installer(D: Dictionary) -> void:
	var g: Array = D.get("gens", []); var b: Array = D.get("betes", []); var R: Array = D.get("ronde", []); var r: float = R[2] if R else 1.2 if b.size() > 1 else .6 if D.has("decor") and not D.has("lieu") else 0.0
	var q = Evenements.coin(w, D.get("lieu", ""), r); if q == null: return
	var rot := 0.0 if D.has("lieu") else -.8; var id := Donnees.PASSANTS.keys().find(passant.k) * 10   # étals et groupes sont tournés vers la vue de départ
	passant.p = q[0]; passant.ou = []; passant.gens = []; passant.betes = []; passant.ronde = []; passant.decor = []
	for i in g.size(): passant.gens.append({"id": "passant%d" % (id + i), "p": q[0] + Vector2(g[i][0], g[i][1]).rotated(rot), "a": .8, "c": g[i][2], "epee": Donnees.LAMES.find("baton"), "equip": g[i][3] << 6 | g[i][4] << 15, "marche": false, "coup": 0.0, "touche": false, "ko": false, "forme": "", "roule": 0.0, "fonce": 0.0})
	for i in b.size(): var m := Betes.Bete.new(); m.id = -1 - id - i; m.k = b[i][0]; m.mod = b[i][1]; m.p = q[0] + Vector2(b[i][2], b[i][3]).rotated(rot); m.s = 4; passant.betes.append(m)
	if R: for i in R[1]: var m := Animaux.Animal.new(); var u := Vector2.from_angle(i * TAU / R[1]); m.id = -1 - i; m.k = R[0]; m.p = q[0] + u * R[2]; m.a = atan2(-u.x, -u.y); passant.ronde.append(m)
	for x in D.get("decor", []): passant.decor.append([x[0], q[0] + Vector2(x[1], x[2]).rotated(rot), q[1]])
	for L in [passant.gens, passant.betes, passant.ronde]: for m in L: passant.ou.append(m.p)
	for x in passant.decor: passant.ou.append(x[1])
func crier_passant() -> void:
	if passant.k == "moutons": son.crier("mouton", 1.0, 3)
	elif passant.has("betes") and passant.betes: son.jouer("babil", .55 if passant.k != "guichet" else 1.3)
	else: son.jouer("babil", .5 if passant.k == "pecheur" else 1.0)
func lanternes() -> int: return w.lampes.keys().filter(func(c): return Monde.centre(c).distance_to(Monde.centre(w.entrees[0])) < 9).size()
## Vrai si le bouton du passant peut servir
func passant_pret(k: String) -> bool:
	var D: Dictionary = Donnees.PASSANTS[k]; var C := carnet_passant(k); if D.has("vend"): return peut(D.cost)
	if C.e == 2 or (C.e == 1 and D.has("bat")): return false
	if D.has("dispute"): return C.n < D.dispute.size() and w.t >= C.get("z", 0.0)
	return lanternes() >= D.lampes if D.has("lampes") else peut(D.get("apporte", {}))
func aider_passant(k: String) -> void:
	if moi.ko or passant.get("k") != k or not passant.has("p") or not passant_pret(k): return
	var D: Dictionary = Donnees.PASSANTS[k]; var C := carnet_passant(k); if not _tient({D.vend: 1} if D.has("vend") else {} if D.has("bat") or D.has("dispute") else D.gain, D.get("cost", D.get("apporte", {}))): return
	if D.has("vend"): payer(D.cost); gagner(D.vend, 1, passant.p); compter("troc"); son.jouer("pose")
	elif D.has("bat"): C.e = 1; son.jouer("quete", .8)
	elif D.has("dispute"):
		C.e = 1; C.n += 1; C.z = w.t + DISPUTE * w.vitesse(); C.ou = passant.betes.map(func(m): return m.p); son.jouer("charge", .7); for m in passant.betes: m.flash = .25
	else:
		if D.has("apporte"): payer(D.apporte)
		_remercier_passant(k); if k == "troll_pont": _ponter()
	ui._sur_place(ui.ouvrir_passant); ui.rafraichir(); sauver()
func _remercier_passant(k: String) -> void:
	carnet_passant(k).e = 2; compter("passant"); var i := 0; var G: Dictionary = Donnees.PASSANTS[k].gain; for g in G: gagner(g, G[g], moi.p, i); i += 1
	son.jouer("quete"); rendu.poussiere("etoiles", moi.p, 1.2)
## Pose le petit pont du troll à côté de lui ; il disparaît au bout de quelques jours
func _ponter() -> void:
	for i in 24: var c := Monde.case_de(passant.p + Vector2.from_angle(i * 2.4 + .8) * (1.6 + i * .08)); if w.sol(c) in [0, 3] and w.brut(c) in Donnees.RASES: poser(c, w.sol(c), "pont", w.t); rendu.reagir(c, "rebond"); return
func payer_peage() -> void: if not moi.ko and peut({"pierre": 1}): payer({"pierre": 1}); son.jouer("pierre", 1.3); ui.rafraichir(); ui.panneau.visible = false; ui.dire("Le troll compte la pierre, puis la recompte. Tu peux traverser.", 2.5)
## Le héros enrhumé est remplacé par toi : n'importe quel monstre compte
func _noter_prophetie(k: String) -> void:
	var L = P.n.get("passants"); if not L is Dictionary or not L.has("voyante") or Donnees.MOBS[k].has("fuit"): return
	var C := carnet_passant("voyante"); var D: Dictionary = Donnees.PASSANTS.voyante; if C.e != 1: return
	C.n += 1; if C.n < D.bat: ui.flotter(tr("Prophétie : %d/%d") % [C.n, D.bat], moi.p, ui.OR); return
	_remercier_passant("voyante"); ui.dire(D.merci, 3); sauver()
## Au lever du soleil, les trois trolls qui se disputaient encore sont changés en pierre
func _aube() -> void:
	var L = P.n.get("passants"); var C = L.get("trolls") if L is Dictionary else null; if not C is Dictionary or C.e != 1 or C.g != w.graine or Evenements.tranche(w.t) <= C.t: return
	var D: Dictionary = Donnees.PASSANTS.trolls; var n: int = C.n; var ou: Array = C.get("ou", []); L.erase("trolls"); if n < D.dispute.size(): return
	for q in ou: var c := Monde.case_de(q); if w.sol(c) in [0, 3] and w.brut(c) in Donnees.RASES: poser(c, w.sol(c), "troll_pierre"); rendu.reagir(c, "rebond"); rendu.poussiere("poussiere", q, .8)
	son.jouer("pierre", .6); _remercier_passant("trolls"); ui.dire(D.merci, 4); sauver()
## Hôte, à chaque tic d'apparition (duree secondes) : étoiles, cèpes ou branches autour de chaque joueur
func _semer(duree: float) -> void:
	var E := Evenements.fiche(w); if not E.has("seme"): return
	for j in joueurs():
		if randf() > duree / E.tous: continue
		var c = Evenements.place(w, j); if c == null: continue
		if not E.has("tombe"): poser(c, 0, E.seme, w.t); rendu.reagir(c, "rebond"); continue
		_filer(c); reseau.envoyer("filante", c); var m := w
		get_tree().create_timer(CHUTE).timeout.connect(func(): if actif and w == m and reseau.hote() and w.sol(c) == 0 and w.brut(c) == "": poser(c, 0, E.seme, w.t))
func _filer(c: Vector2i) -> void:
	rendu.filante(c, CHUTE); get_tree().create_timer(CHUTE).timeout.connect(func(): if actif: son.jouer("tinte", .8, moi.p.distance_to(Monde.centre(c))); rendu.poussiere("etoiles", Monde.centre(c), .3))
## Ce que le joueur a fait pour les annonces affichées en ce moment dans ce monde : n = monstres battus, faites = annonces rendues
func carnet_annonces() -> Dictionary:
	var cle := "%d:%d" % [w.graine, int(w.t / Evenements.PERIODE)]; var C = P.n.get("annonces"); if not (C is Dictionary and C.get("cle") == cle): C = {"cle": cle, "n": {}, "faites": []}; P.n["annonces"] = C
	return C
func annonce_prete(a: Dictionary) -> bool: var C := carnet_annonces(); return not a.id in C.faites and (peut(a.apporte) if a.has("apporte") else C.n.get(a.id, 0) >= a.bat[1])
func rendre_annonce(a: Dictionary) -> void:
	if moi.ko or not annonce_prete(a) or not a in Evenements.annonces(w): return
	if not _tient(a.gain, a.get("apporte", {})): return
	if a.has("apporte"): payer(a.apporte)
	carnet_annonces().faites.append(a.id); compter("annonce"); var i := 0; for k in a.gain: gagner(k, a.gain[k], moi.p, i); i += 1
	son.jouer("quete"); rendu.poussiere("etoiles", moi.p, 1.2); ui._sur_place(ui.ouvrir_annonces); sauver()
func _noter_chasse(k: String) -> void:
	for a in Evenements.annonces(w):
		var C := carnet_annonces(); if not a.has("bat") or a.bat[0] != k or a.id in C.faites or C.n.get(a.id, 0) >= a.bat[1]: continue
		C.n[a.id] = C.n.get(a.id, 0) + 1; if P.n.has("lu"): ui.flotter(tr("Annonce : %d/%d") % [C.n[a.id], a.bat[1]], moi.p, ui.OR)
## Ce qu'une boutique propose aujourd'hui à ce joueur : trocs, équipement tout fait (r = recette) ou vêtements (habit, dans la garde-robe « genre »). promo = à moitié prix
func offres(genre: String, village: int) -> Array:
	var E: Dictionary = Donnees.ETALS[genre]; var L := Evenements.etal(w, village, genre).map(func(o): return {"donne": o.donne, "cost": {Donnees.MONNAIE: maxi(1, ceili(valeur_de(o.donne[0]) * Donnees.VENTE * o.donne[1]))}}); var q := int(w.t / Donnees.JOUR) + village; var F: Array = E.get("f", [])
	for i in F.size():
		for n in [possede(F[i]) + 1, 1, 2, 3]:
			var r := Donnees.recette(F[i], n); if r.is_empty() or not a_faire(r): continue
			L.insert(i, _promo({"r": r, "cost": _tarif(r.cost)}, F.size() > 1 and q % F.size() == i)); break
	if E.has("habits"):
		var T := []; for g in GARDE_ROBE: for k in GARDE_ROBE[g]: if GARDE_ROBE[g][k].has("cost"): T.append([Monde.h(q, 800 + T.size(), w.graine), g, k])
		T.sort(); for i in T.size(): if L.size() < 6 and not a_vetement(T[i][1], T[i][2]): L.append(_promo({"habit": T[i][2], "genre": T[i][1], "cost": _tarif(GARDE_ROBE[T[i][1]][T[i][2]].cost)}, L.is_empty()))
	return L
# ---------- argent ----------
## Ce que vaut un objet en glands, 0 s'il ne se vend pas
func valeur_de(k: String) -> float:
	if Donnees.VALEURS.has(k): return Donnees.VALEURS[k]
	for r in Donnees.RECETTES: if r.get("donne", [""])[0] == k: return valeur_des(cout(r.cost)) * Donnees.FACON / r.donne[1]
	return 0.0
func valeur_des(c: Dictionary) -> float: return c.keys().reduce(func(s, k): return s + c[k] * (valeur_de(k) if valeur_de(k) else 20.0), 0.0)
func _tarif(c: Dictionary) -> Dictionary: return {Donnees.MONNAIE: ceili(valeur_des(cout(c)) * Donnees.VENTE)}
static func en_glands(n: int) -> String: return Engine.get_main_loop().root.tr("%d gland" if n == 1 else "%d glands") % n
func glands() -> int: return P.inv.get(Donnees.MONNAIE, 0)
## Ce qu'un marchand donne pour un objet
func prix_vente(k: String) -> int: return maxi(1, floori(valeur_de(k)))
func prix_piece(r: Dictionary) -> int: return maxi(1, floori(valeur_des(cout(r.cost)) * Donnees.REPRISE * (1 - .8 * usure(r.f, r.niv))))
## Ce que ce marchand veut bien reprendre : seulement ce qui touche à sa boutique
func a_vendre(genre: String) -> Array: return Donnees.ETALS[genre].get("achete", []).filter(func(k): return P.inv.get(k, 0) > 0)
## Pièces qu'il reprend aussi, sauf celle qu'on a en main ou sur soi
func pieces_a_vendre(genre: String) -> Array: return Donnees.RECETTES.filter(func(r): return r.has("f") and r.f in Donnees.ETALS[genre].get("f", []) and a_piece(r.f, r.niv) and possede(r.f) != r.niv)
func vendre(k: String, n: int, genre: String) -> void:
	n = mini(n, P.inv.get(k, 0)); if moi.ko or n <= 0 or not k in a_vendre(genre): return
	P.inv[k] -= n; _encaisser(n * prix_vente(k))
func vendre_piece(r: Dictionary, genre: String) -> void:
	if moi.ko or not r in pieces_a_vendre(genre): return
	var s := prix_piece(r); P.usure.erase(r.f + str(r.niv)); if r.niv == 0: P.bois.erase(r.f)
	_encaisser(s)
func _encaisser(s: int) -> void: P.inv[Donnees.MONNAIE] = glands() + s; compter("village"); son.jouer("ploc", 1.3); son.jouer("pose"); ui.flotter("+" + en_glands(s), moi.p, ui.OR); ui.rafraichir(); sauver()
func _promo(o: Dictionary, oui: bool) -> Dictionary:
	if oui: o.promo = 1; o.cost = o.cost.duplicate(); for k in o.cost: o.cost[k] = ceili(o.cost[k] / 2.0)
	return o
## Achat dans une boutique de ville, sauf les simples trocs
func acheter(o: Dictionary, genre: String, village: int) -> void:
	if moi.ko or not peut(o.cost) or not o in offres(genre, village): return
	payer(o.cost); compter("village")
	if o.has("r"):
		_recevoir(o.r); son.jouer("enclume" if genre == "armes" else "sort" if genre == "mage" else "pose"); ui.dire(tr("%s : c’est à toi !") % tr(o.r.n), 2)
	elif o.has("habit"): P.vetements[o.habit] = 0; P[o.genre] = o.habit; _tisser(); ui.dire(tr("%s : c’est à toi !") % tr(GARDE_ROBE[o.genre][o.habit].n), 2)
	else: ui.panneau.visible = false; compter("auberge"); ui.rafraichir(); _deguster(o.donne[0]); sauver(); return
	son.jouer("quete"); rendu.poussiere("etoiles", moi.p, 1); ui._sur_place(ui.ouvrir_troc.bind(genre, village)); ui.rafraichir(); sauver()
func troquer(o: Dictionary, genre := "", village := -1) -> void:
	if genre and (not o.has("donne") or Donnees.ETALS[genre].has("mange")): acheter(o, genre, village); return
	if moi.ko or not peut(o.cost) or (not o in offres(genre, village) if genre else visiteur.is_empty() or not o in Evenements.trocs(w)) or not _tient({o.donne[0]: o.donne[1]}, o.cost): return
	payer(o.cost); gagner(o.donne[0], o.donne[1], moi.p if genre else visiteur.p); compter("village" if genre else "troc"); son.jouer("pose"); ui._sur_place(ui.ouvrir_troc.bind(genre, village)); sauver()

# ---------- actions ----------
func devant(d := .8) -> Vector2: return moi.p + Vector2(sin(moi.a), cos(moi.a)) * d
func agir() -> void:
	if not actif or moi.ko or _recharge > 0 or moi.roule > 0 or moi.fonce > 0: return
	if moi.forme: _charger(); return
	var id: String = Donnees.TOOLS[outil].id
	if id == "baton" and casse("baton"): _recharge = .5; if not _repete: son.jouer("vent"); ui.dire("Ton bâton est cassé : répare-le à une table de magie.", 2.5)
	if id == "baton" and casse("baton"): return
	if id == "baton": if _sort > 0 or not _souffler(Donnees.SORT.cout): return
	_recharge = .36; moi.coup = 1.0; moi.nb += 1
	if id == "baton": _ensorceler()
	elif id in TRANCHANTS or (id == "houe" and betes.any(_a_portee)): _trancher(id)
	elif id != "houe" or not _aborder(): batir_en(devant())
const TRANCHANTS := ["gourdin", "epee", "hache", "pioche"]   ## frappent droit devant ; les autres outils visent une case
func _a_portee(m: Betes.Bete) -> bool: return m.p.distance_to(devant(.7)) < m.def().r + .85 and not w.separe(moi.p, m.p)
## Valeur de l'outil en main (voir MAINS). Cassé, il vaut celui de bois, et frappe au rythme du gourdin
func valeur(f: String, cle: String): var L: Array = Donnees.MAINS[f][cle]; return L[0 if cle != "img" and casse(f) else clampi(possede(f), 0, L.size() - 1)]
## Un nouvel appui, sans monstre tout près : parler à quelqu'un, ou s'occuper d'un animal plus proche que le décor
func _aborder() -> bool:
	if _repete or betes.any(func(m): return m.p.distance_to(moi.p) < 2.2): return false
	var g := devant(.7); var qui := _interlocuteur(g, 1.1); if qui: _parler(qui); return true
	var an := animal_vise(g, .95); var dc = _viser(g); if an and (dc == null or Monde.centre(dc).distance_to(g) > an.p.distance_to(g)): soigner(an); return true
	return false
func _trancher(id: String) -> void:
	if _aborder(): return
	var f := devant(.7); var force := int(bonus("force")); var dmg: int = valeur(id, "dmg") + force; var touche := false; var fort := dmg * (2 if chance("epeiste", .05) else 1)
	for m in betes.duplicate():
		if not _a_portee(m): continue
		touche = true; _toucher_bete(m, fort, (m.p - moi.p).normalized(), fort > dmg)
	if touche: son.jouer("coup", .8 if fort > dmg else 1.0); if id != "epee" or casse(id): _recharge = Donnees.LENTEUR_GOURDIN if id == "gourdin" or casse(id) else Donnees.LENTEUR
	if touche: user(id)
	if touche: return
	var c = _viser(f); if c == null: son.jouer("vent"); return
	if _utiliser(c): return
	var besoin := Donnees.outil_pour(w.objet(c))
	if besoin == "": _coup_decor(c, dmg)
	elif id == "gourdin" or besoin == id:
		if id == "gourdin" or casse(id): _recharge = Donnees.LENTEUR_GOURDIN
		_coup_decor(c, valeur(id, "force") + force, valeur(id, "plus")); user(id)
	else: _mauvais_outil(c, besoin)
## L'arbre ou le rocher tremble sans rien céder, et le bon outil se montre dans la barre
func _mauvais_outil(c: Vector2i, besoin: String) -> void:
	_effet_coup(c, w.objet(c), 1.0 if Monde.centre(c).x > moi.p.x else -1.0); var i: int = P.barre.find(besoin); if i >= 0: ui.outils[i].e = .6
	if not _repete and possede(besoin) < 0: ui.dire("Prends ton gourdin, ou fabrique le bon outil dans ton sac.", 2.5)
	elif not _repete: ui.dire(tr("Il faut ta %s : touche-la, en bas." if i >= 0 else "Il faut ta %s : appuie longtemps sur un outil, en bas, pour la choisir.") % tr(Donnees.outil(besoin).n).to_lower(), 2)
func _toucher_bete(m: Betes.Bete, dmg: int, d: Vector2, fort := false) -> void:
	if m.brume(): return
	m.flash = .22; ui.flotter("-%d" % dmg + (" !" if fort else ""), m.p, Color("ff9a4c") if fort else Color("ffe08a")); pratiquer("epeiste", 1.5)
	if reseau.hote(): frapper(m.id, dmg, d)
	else: reseau.envoyer("frappe", [m.id, dmg, d], 1)
# ---------- animaux ----------
## Animal le plus proche d'un point, ou null
func animal_vise(f: Vector2, l: float) -> Animaux.Animal:
	var r: Animaux.Animal = null
	for m in w.animaux: var d: float = m.p.distance_to(f) - m.def().r; if d < l and not w.separe(moi.p, m.p): l = d; r = m
	return r
## Un seul geste : ramasser ce qu'il donne, sinon le nourrir, sinon ouvrir sa fiche
func soigner(m: Animaux.Animal) -> void:
	_agir = -1; _recharge = .3; moi.coup = 1.0; moi.nb += 1; moi.a = atan2(m.p.x - moi.p.x, m.p.y - moi.p.y); var M := m.def()
	if m.pret(w.t): demander(m.id, "prendre")
	elif m.faim(w.t) and peut({M.aime: 1}): offrir(m)
	elif m.ami(): ui.ouvrir_animal(m)
	elif m.s == 3: ui.dire("Il mange… Encore un peu de patience.", 1.5)
	else: ui.dire(tr("%s sauvage. Sa nourriture préférée : %s.") % [tr(M.n), tr(Donnees.ITEMS[M.aime]).to_lower()], 2.5)
func offrir(m: Animaux.Animal) -> void:
	var k: String = m.def().aime; if not m.faim(w.t) or not peut({k: 1}): return
	payer({k: 1}); ui.rafraichir(); pratiquer("fermier", 1); demander(m.id, "nourrir")
## Passe par l'hôte, qui décide. quoi : nourrir, prendre, caresser, suivre, rester, nommer, liberer
func demander(id: int, quoi: String, arg := "") -> void:
	if reseau.hote(): _soigner(id, quoi, arg, moi.id)
	else: reseau.envoyer("soin", [id, quoi, arg], 1)
func _soigner(id: int, quoi: String, arg: String, de: int) -> void:
	var m := Animaux.trouver(w, id); if not m: return
	match quoi:
		"nourrir":
			var r := Animaux.nourrir(w, m); if r == "": _animal_dit(m, "non"); _merci(de, ["rendu", m.def().aime]); return
			_animal_dit(m, "miam"); if r in ["ami", "petit", "confiance"]: _merci(de, [r, m.k])
			if r == "petit": var b: Animaux.Animal = w.animaux[-1]; _fiche(b); _animal_dit(b, "coeur")
		"prendre":
			if not m.pret(w.t): return
			var D: Array = m.def().donne; var n := randi_range(D[1], D[2]) * (2 if w.enclos(m.p) else 1); m.repas = -1.0; m.saut = .5; _animal_dit(m, "coeur"); _merci(de, ["produit", m.k, n, m.p])
		"caresser": _animal_dit(m, "coeur")
		"suivre", "rester": if m.ami(): m.suit = de if quoi == "suivre" else 0; m.base = m.p; _animal_dit(m, "coeur")
		"nommer": if m.ami() and arg.strip_edges(): m.nom = arg.strip_edges().left(14)
		"liberer": if m.ami(): m.prive = 0; m.nom = ""; m.suit = 0; m.repas = -1.0
	_fiche(m)
func _fiche(m: Animaux.Animal) -> void: if autres: reseau.envoyer("animal", m.fiche())
## Petit signe de l'animal, vu et entendu par tous : miam, coeur, non, saute
func _animal_dit(m: Animaux.Animal, quoi: String) -> void:
	if autres: reseau.envoyer("signe", [m.id, quoi])
	_signe(m, quoi)
func _signe(m: Animaux.Animal, quoi: String) -> void:
	var loin: float = moi.p.distance_to(m.p); if loin > 16: return
	match quoi:
		"miam": son.jouer("croque", 1, loin); get_tree().create_timer(.18).timeout.connect(son.jouer.bind("croque", 1.1, loin)); rendu.poussiere("coeurs", m.p, .9); m.saut = .5
		"coeur": crier(m); rendu.poussiere("coeurs", m.p, .9); m.saut = .5
		"saute": rendu.poussiere("poussiere", m.p, .2)
		"non": crier(m)
func crier(m: Animaux.Animal) -> void: son.crier(m.k, 1.55 - .55 * m.age(w.t), moi.p.distance_to(m.p))
## Réponse de l'hôte à celui qui s'est occupé de l'animal
func _merci(de: int, d: Array) -> void:
	if de == moi.id: _remercier(d)
	else: reseau.envoyer("merci", d, de)
func _remercier(d: Array) -> void:
	match d[0]:
		"rendu": P.inv[d[1]] = P.inv.get(d[1], 0) + 1; ui.rafraichir()
		"confiance": ui.dire("Il te fait un peu plus confiance. Donne-lui encore à manger.", 2)
		"ami": compter("ami"); pratiquer("fermier", 5); son.jouer("quete"); ui.dire("Il est à toi ! Touche-le pour lui donner un nom ou lui demander de te suivre.", 4)
		"petit": compter("petit"); pratiquer("fermier", 5); son.jouer("victoire"); ui.dire("Un petit est né !", 3)
		"produit": gagner(Donnees.ANIMAUX[d[1]].donne[0], d[2], d[3]); pratiquer("fermier", 2); compter("produit")
## Hôte : fait vivre les animaux et applique ce qu'ils font
func _paitre(dt: float) -> void:
	var J := presents()
	for f in Animaux.simuler(w, J, betes, dt):
		match f[0]:
			"broute": poser(f[2], w.sol(f[2]), "tonte", w.t); f[1].repas = w.t; _fiche(f[1])
			"saute": _animal_dit(f[1], "saute")
			"mord": f[1].saut = .5; son.jouer("jappe", 1.2, moi.p.distance_to(f[1].p)); frapper(f[2].id, f[1].def().croc, (f[2].p - f[1].p).normalized() * .4)
	_troupeau -= dt
	if autres and _troupeau < 0:
		_troupeau = .2; var T := PackedFloat32Array(); for m in w.animaux: T.append_array([m.id, m.p.x, m.p.y, m.a, m.s])
		reseau.envoyer("troupeau", T)
## Case du décor la plus proche du point visé, parmi celles qui réagissent, ou null
func _viser(f: Vector2):
	var best = null; var bd := 1.06; var c0 := Monde.case_de(f)
	for y in range(-1, 2):
		for x in range(-1, 2):
			var c := c0 + Vector2i(x, y); var k := w.objet(c); if k == "": continue
			var o: Dictionary = Donnees.OBJ[k]; if not (o.has("hp") or o.has("crop") or k in ["lit", "autel", "rune", "isba", "isba_bord", "ygg", "ygg_bord", "drakkar", "drakkar_bord", "entree", "sortie", "coffre", "passage", "tableau", "etal", "etal2", "etal_armes", "etal_armures", "etal_habits", "etal_epices", "comptoir", "malle", "malle_ouverte", "bahut", "pose"] or Donnees.ETABLIS.has(k) or Donnees.ECRINS.has(k)): continue
			var d := Monde.centre(c).distance_to(f); if d < bd: bd = d; best = c
	return best
func _coup_decor(c: Vector2i, dmg: int, plus := 0) -> void:
	var k := w.objet(c); var o: Dictionary = Donnees.OBJ[k]; var n: int = _coups.get(c, 0) + dmg; var p := Monde.centre(c); var sens := 1.0 if p.x > moi.p.x else -1.0
	_effet_coup(c, k, sens); reseau.envoyer("secoue", [c, k, sens]); var tendre := k in ["herbe", "champi", "fleur", "myrtillier", "canneberge", "roseau", "plaquebiere", "etoile", "cepe", "branche", "jarre"] or Donnees.CHAMPIS.has(k) or k in Donnees.FLEURS; if not tendre: pratiquer("bucheron", 1)
	if n >= o.hp:
		_coups.erase(c); poser(c, w.sol(c), o.next, w.t); if k != "herbe": son.jouer("cueille" if tendre else "craque"); rendu.poussiere("poussiere", p, .2); rendu.reagir(c, "rebond")
		for i in o.drop.size(): var q := randi_range(o.drop[i][1], o.drop[i][2]) + int(not tendre and chance("bucheron", .1)) + plus; gagner(o.drop[i][0], q, p, i); if o.drop[i][0] in ["bois", "aulne", "roseau", "givre"]: compter(o.drop[i][0], q)
	else: _coups[c] = n
## Bâton : un trait file vers le monstre le plus proche devant soi, sinon tout droit
func _ensorceler() -> void:
	_sort = Donnees.SORT.recharge; var f: Vector2 = devant(1) - moi.p; var cible: Betes.Bete = null; var bd: float = valeur("baton", "portee"); var pas: int = ceili(bd * 1.7)
	for m in betes: var v: Vector2 = m.p - moi.p; if v.length() < bd and (v.length() < 1 or absf(f.angle_to(v)) < .8) and _degage(moi.p, m.p): bd = v.length(); cible = m
	var vers: Vector2 = moi.p
	if cible: vers = cible.p; moi.a = atan2(vers.x - moi.p.x, vers.y - moi.p.y)
	else: for i in pas: if _degage(moi.p, vers + f * .5): vers += f * .5
	user("baton"); son.jouer("sort"); rendu.trait_magique(moi.p, vers); reseau.envoyer("sort", [moi.p, vers])
	if cible: get_tree().create_timer(bd / Donnees.SORT.v).timeout.connect(_sort_arrive.bind(cible.id, (vers - moi.p).normalized()))
func _sort_arrive(id: int, d: Vector2) -> void:
	for m in betes.duplicate():
		if not actif or m.id != id or m.brume(): continue
		var dmg: int = Donnees.MAINS.baton.dmg[clampi(possede("baton"), 1, 3)]; m.flash = .22; ui.flotter("-%d" % dmg, m.p, Color("d9c2ff")); son.jouer("coup", 1.3, moi.p.distance_to(m.p))
		if reseau.hote(): frapper(id, dmg, d)
		else: reseau.envoyer("frappe", [id, dmg, d], 1)
## Rien de solide entre a et b ; l'eau n'arrête pas un sort
func _degage(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / .3)
	for i in range(1, n): var q := a.lerp(b, i / float(n)); if w.sol(Monde.case_de(q)) != 1 and w.solide(q): return false
	if w.separe(a, b): return false
	return true
## L'arbre tremble et perd des feuilles, la pierre fait des éclats
func _effet_coup(c: Vector2i, k: String, sens: float) -> void:
	var p := Monde.centre(c); var loin: float = moi.p.distance_to(p); rendu.reagir(c, "coup", sens)
	match k:
		"arbre", "sapin", "aulne", "saule", "epicea", "bouleau": son.jouer("bois", 1, loin); son.jouer("feuilles", 1, loin); rendu.poussiere("feuilles", p, 1.5); rendu.poussiere("copeaux", p, .5)
		"rocher", "troll_pierre", "fissure": son.jouer("pierre", 1, loin); rendu.poussiere("eclats", p, .5)
		"cristal": son.jouer("tinte", 1, loin); rendu.poussiere("givre", p, .5)
		"champi", "girolle", "bolet", "luisant", "cepe": son.jouer("ploc", .8, loin)
		"etoile": son.jouer("tinte", 1, loin); rendu.poussiere("etoiles", p, .3)
		"jarre": son.jouer("pierre", 1.7, loin); rendu.poussiere("eclats", p, .3)
		"branche": son.jouer("bois", 1.3, loin); rendu.poussiere("feuilles", p, .2)
		"fleur", "myrtillier", "canneberge", "roseau", "plaquebiere": son.jouer("feuilles", 1.7, loin)
		_ when k in Donnees.FLEURS: son.jouer("feuilles", 1.7, loin)
		"herbe": son.jouer("feuilles", 1.4, loin); rendu.poussiere("feuilles", p, .4)
func _utiliser(c: Vector2i) -> bool:
	match w.objet(c):
		"navet":
			if w.stade(c) < 3: rendu.reagir(c, "frole"); ui.dire("Ça pousse encore…", 1.5); return true
			var p := Monde.centre(c); poser(c, 2, ""); gagner("navet", randi_range(1, 2) + int(chance("fermier", .1)), p); pratiquer("fermier", 3); gagner("graine", randi_range(1, 2), p, 1); compter("navet"); son.jouer("cueille"); rendu.poussiere("copeaux", p, .2)
		"lit":
			P.lit = moi.p; compter("dodo"); if invite: sauver()
			son.jouer("pose"); rendu.reagir(c, "rebond")
			if w.est_nuit():
				moi.pv = pv_max(); ui.dire("Bien dormi ! Un nouveau jour se lève.")
				if reseau.hote(): _matin()
				else: reseau.envoyer("dodo", 0, 1)
			else: ui.dire("Tu te réveilleras ici si tu tombes au combat. La nuit, le lit mène au matin.", 3.5)
		"autel":
			if w.boss1: ui.dire("L’autel est silencieux.", 2)
			elif betes.any(func(m): return m.def().has("boss")): pass
			elif not peut({"navet": 3}): ui.dire("L’autel réclame 3 navets en offrande.")
			else:
				payer({"navet": 3}); compter("autel"); ui.rafraichir(); son.jouer("boss"); ui.dire("La terre tremble… Twrch Trwyth arrive ! Esquive sa charge sur le côté.", 4)
				_reveiller("twrch")
		"entree":
			var i := w.entrees.find(c); if i < 0: return false
			compter("donjon"); _voyager(w.plan(i).depart); ui.dire(tr("%s. Trouve le coffre, puis reviens par la porte claire.") % tr(w.lieu(moi.p)), 3.5)
		"sortie": _voyager(Monde.centre(w.entrees[Monde.num_donjon(moi.p)]) + Vector2(0, 1.4))
		"coffre":
			var G: Array = GARDIENS.get(w.biome(moi.p), []); if G and not w.vaincus.has(G[0]) and not betes.any(func(m): return m.def().has("boss")): son.jouer(G[1], .6 if G[1] == "coa" else 1.0); ui.dire(G[2], 4); _reveiller(G[0], c)
			elif betes.any(func(m): return m.p.distance_to(Monde.centre(c)) < 7): ui.dire("Des monstres gardent le coffre : chasse-les d’abord.", 2.5)
			else: reseau.envoyer("coffre", c); _coffre(c); poser(c, 5, "coffre_ouvert", w.t)
		"coffret", "coffre_mousse", "coffre_terre":
			if Monde.sous_terre(moi.p) and betes.any(func(m): return m.p.distance_to(Monde.centre(c)) < 5): ui.dire("Des monstres gardent le coffre : chasse-les d’abord.", 2.5)
			else: reseau.envoyer("coffre", c); _coffre(c); poser(c, w.sol(c), Donnees.ECRINS[w.objet(c)], w.t)
		"forge", "armurerie", "magie", "cuisine", "metier", "feu": rendu.reagir(c, "rebond"); son.jouer("pose"); _lacher(); ui.ouvrir_etabli(w.objet(c))
		"etal", "etal2", "etal_armes", "etal_armures", "etal_habits", "etal_epices", "comptoir": for g in gens: if g.role in Donnees.ETALS and g.p.distance_to(Monde.centre(c)) < 1.6: _lacher(); _bavarder(g); return true
		"malle": _fouiller(c)
		"pose": _ramasser(c)
		"bahut": rendu.reagir(c, "rebond"); son.jouer("pose"); _lacher(); ui.ouvrir_coffre(c, "k_" if w.reserves.has(c) else "s_")
		"malle_ouverte": ui.dire("Il est vide. Les gens d’ici le rempliront dans quelques jours.", 2)
		"passage": _traverser(c)
		"tableau": rendu.reagir(c, "rebond"); son.jouer("pose"); _lacher(); P.n["lu"] = 1; ui.ouvrir_annonces()
		"rune":
			compter("rune"); if betes.any(func(m): return m.def().has("boss")): return true
			son.jouer("quete")
			if w.vaincus.has("roi"): ui.dire("La pierre murmure : « Au nord de la forêt, les ronces se sont ouvertes sur le marais. Une maison y dort, sur ses pattes de poule. »", 5)
			elif not w.vaincus.has("krampus"): ui.dire("La pierre murmure : « Le Roi des Aulnes dort. Seule la cloche du Krampus le réveille, au fond d’une mine de kobolds. »", 5)
			elif not peut(OFFRANDE): ui.dire("La pierre murmure : « Apporte 3 bois d’aulne et 3 myrtilles, et le roi viendra. »", 4)
			else: payer(OFFRANDE); ui.rafraichir(); son.jouer("boss"); rendu.poussiere("brume", Monde.centre(c), 1); ui.dire("La brume se lève… Le Roi des Aulnes arrive ! Il disparaît, puis frappe en cercle : écarte-toi.", 4); _reveiller("roi")
		"isba", "isba_bord":
			rendu.reagir(w.isba, "rebond"); if betes.any(func(m): return m.def().has("boss")): return true
			if w.vaincus.has("yaga"): son.jouer("pose"); _lacher(); ui.ouvrir_etabli("magie"); return true
			son.jouer("craque", .7)
			if not w.vaincus.has("vodianoi"): ui.dire("La maison ronfle sur ses pattes de poule. Seule la tasse du Vodianoï la réveille, au fond d’un kourgane du marais.", 5)
			elif not peut(OFFRANDE2): ui.dire("La maison entrouvre un volet : « Trois roseaux et trois canneberges, et la porte s’ouvrira. »", 4)
			else: payer(OFFRANDE2); ui.rafraichir(); son.jouer("boss"); ui.dire("La maison se lève sur ses pattes de poule ! Écarte-toi des cercles quand elle bondit.", 4); _reveiller("hutte")
		"drakkar", "drakkar_bord":
			if not w.monts_ouverts(): son.jouer("craque", .7); ui.dire("Le drakkar dort, amarré au rivage. Sa figure de proue murmure : « Nul ne part vers le nord avant que Baba Yaga soit apaisée. »", 5); return true
			var nord: bool = moi.p.y > 0; var q: Vector2i = w.quais[1 if nord else 0]; compter("drakkar"); _voyager(Monde.centre(q) + Vector2(0, -1.6 if nord else 1.6)); moi.a = PI if nord else 0.0; son.jouer("vague"); get_tree().create_timer(.5).timeout.connect(son.jouer.bind("vague", .8))
			ui.dire("Le drakkar fend les vagues… Te voilà dans les Monts gelés. Attention, la glace glisse !" if nord else "Le drakkar te ramène au bord du marais.", 4)
		"ygg", "ygg_bord":
			rendu.reagir(w.ygg, "rebond"); if betes.any(func(m): return m.def().has("boss")): return true
			if w.vaincus.has("nidhogg"):
				son.jouer("sort", .7); rendu.poussiere("magie", moi.p, .6)
				if moi.pv < pv_max(): soigner_moi(pv_max()); ui.dire("Yggdrasil t’a soigné.", 1.5)
			elif not w.vaincus.has("garm"): son.jouer("craque", .7); ui.dire("Sous l’arbre-monde, quelque chose ronge les racines… Seul le collier de Garm le fera sortir. Cherche un tertre des monts.", 5)
			elif not peut(OFFRANDE3): son.jouer("craque", .7); ui.dire("Une racine frémit : « Trois cristaux de givre et trois plaquebières, et le rongeur montrera ses crocs. »", 4)
			else: payer(OFFRANDE3); ui.rafraichir(); son.jouer("boss"); rendu.poussiere("givre", moi.p, 1); ui.dire("La neige se soulève… Nidhogg arrive ! Quand il inspire, sors de devant lui.", 4); _reveiller("nidhogg")
		_: return false
	return true
const OFFRANDE := {"aulne": 3, "myrtille": 3}
const OFFRANDE2 := {"roseau": 3, "canneberge": 3}
const OFFRANDE3 := {"givre": 3, "plaquebiere": 3}
## Coffre d'une maison de village : pour celui qui l'ouvre
func _fouiller(c: Vector2i) -> void:
	var p := Monde.centre(c); var L: Array = Donnees.MALLES[w.biome(p)].duplicate(); L.shuffle(); L = L.slice(0, 2); if randf() < .12: L.append(["etoile", 1, 1])
	poser(c, w.sol(c), "malle_ouverte", floorf(w.t / 64) * 64 + 16 * Monde.quart(w.date(c)));   # la date garde aussi le quart de tour
	rendu.reagir(c, "rebond"); son.jouer("cueille"); rendu.poussiere("etoiles", p, .6); compter("malle")
	for i in L.size(): gagner(L[i][0], randi_range(L[i][1], L[i][2]), p, i)
## Le contenu du coffre va à tous les copains proches
func _coffre(c: Vector2i) -> void:
	var p := Monde.centre(c); var k := w.objet(c); if moi.p.distance_to(p) > 13: return
	compter("coffre" if k == "coffre" else "coffret" if k == "coffret" else "cachette"); son.jouer("victoire"); rendu.poussiere("etoiles", p, .8); var L := _contenu(c, k)
	match k:
		"coffre": ui.dire("Un trésor ! Le coffre se remplira de nouveau dans quelques jours.", 3)
		"coffret": ui.dire("La salle secrète ! Son coffret se remplira de nouveau dans quelques jours." if w.est_secret(c) else "Un coffret ! Il se remplira de nouveau dans quelques jours.", 2.5)
		"coffre_mousse": ui.dire(tr("Un coffre moussu ! Cachettes trouvées dans ce monde : %d sur %d.") % [w.cachettes.filter(func(x): return x == c or w.objet(x) != "coffre_mousse").size(), w.cachettes.size()], 3.5)
		"coffre_terre": ui.dire(tr("Le trésor de la carte ! %s : pose-le chez toi, menu Bâtir, Décoration.") % tr(Donnees.ITEMS[Donnees.RELIQUES[w.biome(p)]]), 4)
	for i in L.size(): gagner(L[i][0], randi_range(L[i][1], L[i][2]), p, i)
	if L.any(func(l): return l[0] == "carte"): croix(); get_tree().create_timer(3.8).timeout.connect(func(): if actif and croix() != Vector2i.ZERO: ui.dire("Une carte au trésor ! Suis la croix rouge de la carte, puis creuse avec ta houe.", 4))
## Lignes [objet, min, max] d'un coffre : la réserve du biome, puis ce qui fait son prix
func _contenu(c: Vector2i, k: String) -> Array:
	var b := w.biome(Monde.centre(c)); var secret := w.est_secret(c)
	if k == "coffre": return Donnees.COFFRES[b] + ([["carte", 1, 1]] if randf() < .5 else [])
	var L: Array = Donnees.TRESORS[b].duplicate(); L.shuffle(); L = L.slice(0, 3 if secret or k == "coffre_terre" else 2)
	match k:
		"coffret": if secret: L.append_array([["etoile", 2, 3], ["carte", 1, 1]])
		"coffre_mousse": L.append(["etoile", 1, 2]); var r := randf(); if r < .25: L.append([Donnees.RELIQUES[b], 1, 1])
		"coffre_terre": L.append_array([["etoile", 2, 3], [Donnees.RELIQUES[b], 1, 1]])
	if k == "coffre_mousse" and L[-1][0] == "etoile" and randf() < .4: L.append(["carte", 1, 1])
	return L
## Carte au trésor : la case à creuser, ZERO sans carte. Choisie la première fois, près de l'endroit où l'on se trouve, et gardée dans le carnet de ce monde
func croix() -> Vector2i:
	if P.inv.get("carte", 0) < 1: return Vector2i.ZERO
	var c = P.n.get("croix"); if c is Vector2i and not w.modifs.has(c): return c
	if _t < _cherche: return Vector2i.ZERO   # aucune place ici tout à l'heure : ne pas chercher à chaque image
	var ici: Vector2 = Monde.centre(w.entrees[Monde.num_donjon(moi.p)]) if Monde.sous_terre(moi.p) else Monde.au_sol(moi.p); var n: int = 2000000 + P.n.get("cachette", 0) * 2000 + int(w.t) % 997 * 7
	for l in [170.0, 0.0]:
		for i in 4: c = w.recoin(n + i * 2000, w.biome(ici), ici, l); if c != Vector2i.ZERO and not range(-1, 2).any(func(y): return range(-1, 2).any(func(x): return w.modifs.has(c + Vector2i(x, y)))): P.n["croix"] = c; return c
	_cherche = _t + 20; return Vector2i.ZERO
var _cherche := 0.0
## La houe, sur la croix : le coffre sort de terre, et s'ouvre comme les autres
func _deterrer(c: Vector2i) -> void:
	payer({"carte": 1}); P.n.erase("croix"); poser(c, w.sol(c), "coffre_terre"); son.jouer("terre"); son.jouer("quete"); rendu.poussiere("copeaux", Monde.centre(c), .3); rendu.reagir(c, "rebond"); _agir = -1; ui.rafraichir(); ui.dire("Il y a quelque chose là-dessous ! Ouvre-le.", 2.5); sauver()
## Deux fois par seconde : ce qui est caché tout près se trahit un peu
var _lueur := 0
func _flairer() -> void:
	_lueur += 1; if _lueur % 4 or moi.ko: return
	if Monde.sous_terre(moi.p):
		var f: Vector2i = w.plan(Monde.num_donjon(moi.p)).fissure; if f == Vector2i.ZERO or w.objet(f) != "fissure" or Monde.centre(f).distance_to(moi.p) > 4: return
		rendu.poussiere("poussiere", Monde.centre(f), .5); son.jouer("vent", .6, 6); _remarquer("fissure", "Un courant d’air passe par ce mur fissuré. Casse-le avec ta pioche ou ton gourdin !"); return
	for c in w.cachettes:
		if Monde.centre(c).distance_to(moi.p) > 9 or w.objet(c) != "coffre_mousse": continue
		rendu.poussiere("etoiles", Monde.centre(c), .7); son.jouer("tinte", 1, 6); _remarquer("lueur", "Quelque chose brille entre les arbres…"); return
func _remarquer(cle: String, phrase: String) -> void: if not P.n.has(cle) and not ui.occupee(): P.n[cle] = 1; ui.dire(phrase, 3.5)
func _traverser(c: Vector2i) -> void:
	var b = w.autre_passage(c); rendu.reagir(c, "rebond"); _agir = -1
	if b == null: ui.dire("Il est seul. Pose un autre portail de la même couleur ailleurs, et ils seront reliés.", 3); return
	var q = Animaux.place(w, Monde.centre(b), 1.1); if q == null: ui.dire("La sortie de l’autre portail est bouchée.", 2); return
	rendu.poussiere("magie", Monde.centre(c), .8); _voyager(q); son.jouer("passage"); rendu.poussiere("magie", Monde.centre(b), .8); compter("passage")   # les animaux qui suivent réapparaissent à côté du joueur (Animaux._suivre)
func _voyager(p: Vector2) -> void: moi.p = p; moi.a = 0.0; moi.rec = Vector2.ZERO; _frole = Monde.case_de(p); son.jouer("pouf", .7); ui.fondu()
func construire(c: Vector2i) -> void:
	if w.objet(c) == "pose" and Monde.centre(c).distance_to(moi.p) < 3.5: _ramasser(c); return
	if Monde.sous_terre(moi.p): ui.dire("On ne construit pas sous terre.", 1.5); return
	if _chez_eux(Monde.centre(c)): return
	var O: Dictionary = Donnees.TOOLS[outil]; var k := w.objet(c); var s := w.sol(c); var p := Monde.centre(c)
	if p.distance_to(moi.p) > 3.5 + .2 * niveau("batisseur"): ui.dire("Trop loin.", 1.2); return
	if O.has("put") and O.put in Donnees.BORDS: murer(Monde.arete(c, Vector2i.UP)); return
	if O.id == "marteau": _demonter(c); return
	if Donnees.ETABLIS.has(k) or k == "bahut": _utiliser(c); return
	if O.id == "houe": _labourer(c); return
	if s == 1: ui.dire("Pas dans l’eau !", 1.4); return
	if s == 7: ui.dire("Pas sur la glace !", 1.4); return
	var libre := k in LIBRES; var bati := Monde.plancher(s)
	if O.id == "graine" and k == "navet": _utiliser(c); return
	if O.id == "graine": if s != 2 or k != "": ui.dire("Laboure d’abord la terre avec la houe.", 2); return
	if O.has("dessus"): _couvrir(c, O); return
	var te := teinte_de(O.id); var cout := Donnees.prix(O.id, te); var d := 0.0
	if O.id == "tapis":
		if not bati: ui.dire("Il faut un plancher dessous.", 1.5); return
		if Monde.tapis(s) == te + 1: return
		if not _payer_ou_dire(cout if not Monde.tapis(s) else {}): return
		poser(c, Monde.sol_bati(Monde.matiere(s), te + 1), w.brut(c), w.date(c)); _bruit_pose(O, p, .5); return
	if O.has("ground"):
		if s == 2: ui.dire("C’est un champ.", 1.2); return
		if bati and Monde.matiere(s) == te: return
		if bati:   # changer la matière, sans toucher à ce qui est posé dessus
			if not _payer_ou_dire(cout): return
			poser(c, Monde.sol_bati(te, Monde.tapis(s)), w.brut(c), w.date(c)); _bruit_pose(O, p, 0); return
		if s == 6 and not [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT].any(func(v): return Monde.plancher(w.sol(c + v))): ui.dire("Continue depuis un plancher voisin.", 1.5); return
	if k != "" and k == O.get("put") and O.has("teintes") and Monde.teinte(w.date(c)) != te:   # autre couleur du même meuble
		var rendu_ := Donnees.prix(k, Monde.teinte(w.date(c))); if not _peut_ou_dire(cout) or not _repris(rendu_, cout): return
		payer(cout); _rendre(Donnees.prix(k, Monde.teinte(w.date(c))), p); poser(c, s, k, te + 16 * Monde.quart(w.date(c))); _bruit_pose(O, p, 0); return
	if O.id != "graine":
		if not libre: ui.dire("La place est prise.", 1.2); return
		if s == 2: ui.dire("C’est un champ.", 1.2); return
	if s == 6 and not O.has("ground"): ui.dire("Il faut un plancher dessous.", 1.5); return
	if O.has("dehors") and not w.dehors(c): ui.dire("À poser dehors, pas dans la maison.", 2); return
	if O.has("dedans") and not w.dedans(c): ui.dire("À poser dans une maison finie : des murs fermés, une porte et un toit.", 2.5); return
	if O.has("put"):
		if Donnees.OBJ[O.put].has("tourne"): var v: Vector2 = moi.p - p; d = 16.0 * ((0 if v.y > 0 else 2) if absf(v.y) >= absf(v.x) else 1 if v.x > 0 else 3)
		d += te
	if O.id == "escalier" and not _place_escalier(c, int(d) >> 4): return
	if not _peut_ou_dire(cout): return
	if O.has("put") and (Donnees.OBJ[O.put].has("solid") or O.id == "escalier") and absf(p.x - moi.p.x) < .78 and absf(p.y - moi.p.y) < .7:   # on pousse doucement le joueur hors de la case
		var u: Vector2 = (moi.p - p).normalized() if moi.p != p else Vector2.DOWN; var r := w.bouger(moi.p, u * .85, .25); if not r[1]: ui.dire("Recule un peu.", 1.2); return
		moi.p = r[0]
	payer(cout)
	if O.has("ground"): poser(c, Monde.sol_bati(te), "")   # à côté d'une maison, la terrasse se met à son niveau
	if O.has("ground") and not Monde.niveau_c(c): for v in Monde.COTES: if w.socles.has(c + v): poser(c + Monde.SOCLE, 5, "socle", w.socles[c + v]); break
	if O.has("ground"): pass
	else: poser(c, s, O.put, w.t if O.put in ["navet", "myrtillier_nu", "canneberge_nu", "plaquebiere_nu"] else w.t - Donnees.OBJ[O.put].regrow[1] + Donnees.GERME if O.put in Donnees.TIGES else d)
	if O.id == "escalier": _ouvrir_tremie(c, d)
	compter(O.id); pratiquer("fermier" if O.id == "graine" else "batisseur", 1 if O.id in ["graine", "sol"] else 2); _bruit_pose(O, p, 0)
	if Donnees.ETABLIS.has(O.id): _agir = -1; ui.dire("Touche-le pour griller navets, champignons et gibier. À côté, tu guéris plus vite." if O.id == "feu" else "Touche l’établi pour fabriquer.", 3.5 if O.id == "feu" else 2.5)   # doigt resté appuyé : ne pas l'ouvrir aussitôt
const LIBRES := ["", "tonte", "gravats", "souche", "souche2", "herbe", "fleur", "champi", "mousse", "tige", "souche3", "myrtillier", "myrtillier_nu", "souche4", "roseau", "roseau_nu", "canneberge", "canneberge_nu", "souche5", "souche6", "eclats_givre", "plaquebiere", "plaquebiere_nu", "etoile", "cepe", "branche", "pont", "girolle", "mousse2", "bolet", "mousse3", "luisant", "mousse4", "coffre_mousse_ouvert", "coffre_terre_ouvert"] + Donnees.FLEURS + Donnees.TIGES   ## décor qu'on peut recouvrir
## Cases travaillées par la houe : 1, puis 3 de front, sur une, deux ou trois rangées devant le joueur
func _zone(c: Vector2i) -> Array[Vector2i]:
	var n: int = valeur("houe", "large"); var u: Vector2 = devant(1) - moi.p; var v := Vector2i(int(signf(u.x)), 0) if absf(u.x) > absf(u.y) else Vector2i(0, int(signf(u.y))); var L: Array[Vector2i] = []
	for i in ceili(n / 3.0): for j in [0, -1, 1] if n > 1 else [0]: L.append(c + v * i + Vector2i(v.y, v.x) * j)
	return L
## Houe : la case visée décide. Mûre, on récolte ; labourée, on sème ; sinon on laboure. Toute la zone suit
func _labourer(c: Vector2i) -> void:
	var p := Monde.centre(c); var x0 := croix(); if x0 != Vector2i.ZERO and Monde.centre(x0).distance_to(p) < 1.8: _deterrer(x0); return
	var vu := func(x: Vector2i, k: String) -> bool: return w.sol(x) == 2 and w.objet(x) == k and w.village(Monde.centre(x)) < 0
	var Z := _zone(c)
	if w.objet(c) == "navet":
		if w.stade(c) < 3 and not _repete: _utiliser(c)
		if w.stade(c) >= 3: user("houe")
		if w.stade(c) >= 3: for x in Z: if vu.call(x, "navet") and w.stade(x) >= 3: _utiliser(x)
		return
	if vu.call(c, ""):
		if not peut({"graine": 1}): if not _repete: ui.dire("Il te faut des graines : coupe des herbes.", 2)
		if not peut({"graine": 1}): return
		user("houe"); for x in Z: if vu.call(x, "") and peut({"graine": 1}): payer({"graine": 1}); poser(x, 2, "navet", w.t); compter("graine"); pratiquer("fermier", 1)
		son.jouer("terre"); rendu.poussiere("poussiere", p, .1); ui.rafraichir(); return
	var fait := false
	for x in Z: if w.objet(x) in LIBRES and not Monde.plancher(w.sol(x)) and not w.sol(x) in [1, 2, 6, 7] and w.village(Monde.centre(x)) < 0: fait = true; poser(x, 2, ""); compter("houe"); pratiquer("fermier", 1)
	if fait: user("houe"); son.jouer("terre"); rendu.poussiere("copeaux", p, .2)
	elif not _repete: ui.dire("Impossible de labourer ici.", 1.4)
func teinte_de(id: String) -> int: var O := Donnees.outil(id); return clampi(int(P.teintes.get(id, 0)), 0, Donnees.TEINTES[O.teintes].size() - 1) if O.has("teintes") else 0
func _peut_ou_dire(c: Dictionary) -> bool:
	if peut(c): return true
	ui.dire(tr("Il manque : ") + ", ".join(c.keys().filter(func(a): return avoir(a) < c[a]).map(func(a): return "%d %s" % [c[a] - avoir(a), tr(Donnees.ITEMS[a]).to_lower()])) + ("" if tient_au_sac(c) else ". " + tr("C’est plus que ton sac ne peut porter : construis près d’un coffre, il compte aussi.")), 2); return false
func tient_au_sac(c: Dictionary) -> bool: return c.keys().all(func(k): return c[k] <= limite(k))
func _payer_ou_dire(c: Dictionary) -> bool:
	if not _peut_ou_dire(c): return false
	payer(c); return true
func _rendre(c: Dictionary, p: Vector2) -> void: var i := 0; for a in c: gagner(a, c[a], p, i); i += 1
func _bruit_pose(O: Dictionary, p: Vector2, xp: float) -> void:
	if xp: pratiquer("batisseur", xp)
	son.jouer("terre" if O.id == "graine" else "pose"); rendu.poussiere("poussiere", p, .1); ui.rafraichir()
## L'escalier débouche à l'étage au-dessus, sur un palier devant lui
func _place_escalier(c: Vector2i, q: int) -> bool:
	if Monde.niveau_c(c) >= Donnees.ETAGES: ui.dire("La maison est déjà assez haute.", 1.5); return false
	var h := c + Monde.DESSUS; var v := -Monde.vers_quart(q); var palier := h + v
	if not Monde.plancher(w.sol(h)) or not Monde.plancher(w.sol(palier)): ui.dire("Il faut un étage au-dessus et devant : ajoute-le avec l’outil Étage.", 2.5); return false
	if w.brut(h) != "" or w.brut(palier) != "" or w.bord(h, v) or w.bord(c, -v): ui.dire("Il faut de la place au pied, et à l’étage au-dessus et devant.", 2); return false
	return true
func _ouvrir_tremie(c: Vector2i, d: float) -> void: poser(c + Monde.DESSUS, 6, "tremie", d)

# ---------- maisons : murs entre les cases, finition automatique, étages, toit ----------
## Agit sur un point : un bord de case pour les murs, sinon la case
func batir_en(p: Vector2, doigt := false) -> void:
	var O: Dictionary = Donnees.TOOLS[outil]
	if w.objet(Monde.case_de(p)) == "pose" and not O.get("put", "") in Donnees.BORDS: construire(Monde.case_de(p)); return
	if Monde.sous_terre(moi.p): ui.dire("On ne construit pas sous terre.", 1.5); return
	if O.get("put", "") in Donnees.BORDS: murer(Monde.arete_visee(p) if doigt else bord_devant()); return
	if O.id == "houe": var c := Monde.case_de(p); var k := w.objet(c); if k != "" and k != "navet" and p.distance_to(moi.p) < 2.2 and _utiliser(c): return   # coffre, lit, annonces… : pas besoin de changer d'outil
	if _chez_eux(p): return
	if O.id == "marteau":
		var e := Monde.arete_visee(p) if doigt else bord_devant()
		if w.brut(e) in Donnees.BORDS and (not doigt or absf((p - Monde.milieu(e)).x if Monde.debout(e) else (p - Monde.milieu(e)).y) < .3): _demonter_mur(e); return
	construire(Monde.case_de(p))
## Les villages gardent leurs maisons
func _chez_eux(p: Vector2) -> bool:
	if w.village(p) < 0: return false
	ui.dire("Ce village est déjà bâti. Construis plutôt dehors.", 1.8); return true
## Le bord de sa case que le joueur regarde
func bord_devant() -> Vector2i: var v: Vector2 = devant(1) - moi.p; return Monde.arete(Monde.case_de(moi.p), Vector2i(int(signf(v.x)), 0) if absf(v.x) > absf(v.y) else Vector2i(0, int(signf(v.y))))
## Pose, remplace ou repeint un mur, une fenêtre, une porte, une clôture ou un portillon sur un bord de case
func murer(e: Vector2i) -> void:
	if Monde.deux_cotes(e).any(func(c): return w.village(Monde.centre(c)) >= 0): _chez_eux(Monde.centre(w.villages[0].c)); return
	var O: Dictionary = Donnees.TOOLS[outil]; var p := Monde.milieu(e); var te := teinte_de(O.id); var cout := Donnees.prix(O.id, te); var C := Monde.deux_cotes(e); var k := w.brut(e); var n := Monde.niveau_c(e)
	if p.distance_to(moi.p) > 3.5 + .2 * niveau("batisseur"): ui.dire("Trop loin.", 1.2); return
	if k == O.put and Monde.teinte(w.date(e)) == te: return
	if n and not C.any(func(c): return Monde.plancher(w.sol(c))): ui.dire("Il faut un plancher dessous.", 1.5); return
	if C.any(func(c): return w.sol(c) in [1, 7]) or (not n and C.any(func(c): return w.brut(c) in ["ronce", "portail", "portail2", "entree", "autel", "rune", "isba", "isba_bord", "isba_vide", "pieu", "ygg", "ygg_bord", "pic"])): ui.dire("Impossible de construire ici.", 1.5); return
	var avant := w.piece(C[0]); var finie: bool = not avant.is_empty() and (n > 0 or w.a_porte(avant)) if not k in Donnees.PAROIS else [w.piece(C[0]), w.piece(C[1])].all(func(L): return L.is_empty() or n > 0 or w.a_porte(L))
	if not _peut_ou_dire(cout) or (k != "" and not _repris(Donnees.prix(k, Monde.teinte(w.date(e))), cout)): return
	if O.put in Monde.ARRETE:   # pousse le joueur s'il est sur le bord
		var v := Vector2(1, 0) if Monde.debout(e) else Vector2(0, 1); var loin: float = (moi.p - p).dot(v); var marge := (.25 if Monde.debout(e) else .15) + Monde.EPAIS + .02
		if absf(loin) < marge and absf((moi.p - p).dot(Vector2(v.y, v.x))) < .9:
			var q: Vector2 = moi.p + v * ((marge if loin >= 0 else -marge) - loin); if not w.libre(q, .25): ui.dire("Recule un peu.", 1.2); return
			moi.p = q
	payer(cout); if k != "": _rendre(Donnees.prix(k, Monde.teinte(w.date(e))), p)
	poser(e, 6, O.put, te); compter(O.id); _bruit_pose(O, p, 2 if k == "" else 0); if finie or O.put in Donnees.CLOTURES: return
	var close := false
	for c in C:
		var L := w.piece(c); if L.is_empty(): continue
		if n == 0 and not w.a_porte(L): close = true; continue
		if L.all(func(x): return w.brut(x + Monde.DESSUS) == "" and w.sol(x + Monde.DESSUS) == 6): _finir(L); close = false; break
	if close: ui.dire("Les murs sont fermés ! Remplace un mur par une porte pour finir la maison.", 3)
## La maison se finit toute seule : sol aplani, plancher et toit offerts
func _finir(L: Array[Vector2i], discret := false) -> void:
	var haut := Monde.niveau_c(L[0]) > 0
	if not haut:
		var h := NAN; for c in L: for v in Monde.COTES: if is_nan(h) and w.socles.has(c + v): h = w.socles[c + v]   # une pièce ajoutée suit le niveau de la maison
		if is_nan(h): h = rendu.moyenne(L)
		for c in L:
			var k := w.objet(c); var s := w.sol(c); if s in [1, 7]: continue
			if k != "" and Donnees.OBJ[k].has("drop"): for i in Donnees.OBJ[k].drop.size(): gagner(Donnees.OBJ[k].drop[i][0], Donnees.OBJ[k].drop[i][1], Monde.centre(c), i)   # arbres et rochers : récoltés au passage
			if w.socles.get(c) != h: poser(c + Monde.SOCLE, 5, "socle", h)
			if not Monde.plancher(s) and k != "navet": poser(c, Monde.sol_bati(teinte_de("sol")), k if k == "pose" or k != "" and Donnees.OBJ[k].has("built") else "", w.date(c))
	for c in L: poser(c + Monde.DESSUS, 6, "toit", _toit_choisi())
	compter("toit"); if discret: return
	var m := Vector2.ZERO; for c in L: m += Monde.centre(c) / L.size()
	son.jouer("victoire"); rendu.poussiere("etoiles", m, 1.4); ui.dire("Maison finie ! Sol à niveau, plancher et toit offerts. L’outil Toit change sa forme et sa matière.", 3.5); ui.rafraichir(); sauver()
func _toit_choisi() -> int: return teinte_de("toit") + 16 * (forme_toit() % 4)
func forme_toit() -> int: return clampi(int(P.teintes.get("forme", 0)), 0, Donnees.FORMES_TOIT.size() - 1)
func _maison_visee(c: Vector2i) -> Array[Vector2i]: var L := w.maison(c); return L if L else w.maison(Monde.case_de(moi.p))
func _couvrir(c: Vector2i, O: Dictionary) -> void:
	if O.id == "etage": _monter_etage(_maison_visee(c)); return
	var L := _maison_visee(c); var sans := forme_toit() == Donnees.FORMES_TOIT.size() - 1
	if L.is_empty():   # toit enlevé auparavant : on le remet sur la pièce visée, tout en haut
		for x in [c, Monde.case_de(moi.p)]:
			while Monde.niveau_c(x) < Donnees.ETAGES and Monde.plancher(w.sol(x + Monde.DESSUS)): x += Monde.DESSUS
			if L.is_empty() and Monde.plancher(w.sol(x)): L = w.piece(x)
		if L.is_empty(): ui.dire("Il faut une maison finie : des murs fermés et une porte.", 2.5); return
	var d := _toit_choisi(); var n := 0
	for x in L: if not sans and (w.brut(x + Monde.DESSUS) != "toit" or Monde.teinte(w.date(x + Monde.DESSUS)) != teinte_de("toit")): n += 1
	var cout := Donnees.prix("toit", teinte_de("toit")).duplicate(); for a in cout: cout[a] *= n
	if n and not _peut_ou_dire(cout): return
	if L.all(func(x): return w.brut(x + Monde.DESSUS) == "" if sans else w.brut(x + Monde.DESSUS) == "toit" and int(w.date(x + Monde.DESSUS)) == d): return
	if n: payer(cout)
	for x in L: if w.brut(x + Monde.DESSUS) in ["", "toit"]: poser(x + Monde.DESSUS, 6, "" if sans else "toit", 0.0 if sans else float(d))
	compter("toit"); _bruit_pose(O, Monde.centre(c), 0)
## Un étage entier : plancher, mêmes murs qu'en dessous, et le toit remonte
func _monter_etage(L: Array[Vector2i]) -> void:
	if L.is_empty(): ui.dire("Il faut une maison finie : des murs fermés et une porte.", 2.5); return
	if Monde.niveau_c(L[0]) >= Donnees.ETAGES: ui.dire("La maison est déjà assez haute.", 1.5); return
	var dans := {}; for c in L: dans[c] = true
	var murs := []; var cout := {}; var te := 0
	for c in L: for v in Monde.COTES: if not dans.has(c + v): var e := Monde.arete(c, v); var k := w.brut(e); if k in ["mur", "fenetre"]: te = Monde.teinte(w.date(e))
	for c in L:
		for v in Monde.COTES:
			if dans.has(c + v): continue
			var e := Monde.arete(c, v); var k := w.brut(e); var m := [e + Monde.DESSUS, k if k in ["mur", "fenetre"] else "fenetre", Monde.teinte(w.date(e)) if k in ["mur", "fenetre"] else te]; murs.append(m)
			var prix := Donnees.prix(m[1], m[2]); for a in prix: cout[a] = cout.get(a, 0) + prix[a]
	if not _payer_ou_dire(cout): return
	for c in L: var h: Vector2i = c + Monde.DESSUS; var d := w.date(h); poser(h, Monde.sol_bati(teinte_de("etage")), ""); poser(h + Monde.DESSUS, 6, "toit", d)
	for m in murs: poser(m[0], 6, m[1], m[2])
	_agir = -1; compter("etage"); pratiquer("batisseur", 5); son.jouer("victoire"); rendu.poussiere("etoiles", Monde.centre(L[0]), 1.4); ui.dire("Un étage de plus ! Pose un escalier à l’intérieur pour y monter.", 3); ui.rafraichir(); sauver()
func _demonter_mur(e: Vector2i) -> void:
	if not _repris(Donnees.prix(w.brut(e), Monde.teinte(w.date(e)))): return
	var p := Monde.milieu(e); _rendre(Donnees.prix(w.brut(e), Monde.teinte(w.date(e))), p); poser(e, 6, ""); pratiquer("batisseur", -2); son.jouer("craque"); rendu.poussiere("copeaux", p); ui.rafraichir()
func _demonter(c: Vector2i) -> void:
	var k := w.objet(c); var s := w.sol(c); var p := Monde.centre(c); var q = Donnees.OBJ[k].get("built") if k != "" else null
	if k == "tremie": c -= Monde.DESSUS; k = w.objet(c); s = w.sol(c); q = k if k == "escalier" else null   # démonté depuis l'étage
	if q == "bahut" and w.reserves.has(c): ui.dire("Vide d’abord ce coffre.", 2); return
	if q:
		if not _repris(Donnees.prix(q, Monde.teinte(w.date(c)))): return
		_rendre(Donnees.prix(q, Monde.teinte(w.date(c))), p); poser(c, s, ""); pratiquer("batisseur", -2)   # poser et reprendre en boucle n'apprend rien
		if q == "escalier" and w.brut(c + Monde.DESSUS) == "tremie": poser(c + Monde.DESSUS, 4, "")   # le trou se referme
	elif Donnees.CHAMPIS.has(k):
		if not _tient({Donnees.CHAMPIS[k][0]: 1}): return
		poser(c, s, ""); gagner(Donnees.CHAMPIS[k][0], 1, p)
	elif Donnees.CHAMPIS.values().any(func(x): return x[1] == k): poser(c, s, "")   # cueillis : ils ne repousseront plus
	elif k in Donnees.FLEURS:
		if not _tient({"petale": 1}): return
		poser(c, s, ""); gagner("petale", 1, p)
	elif k in Donnees.TIGES: poser(c, s, "")
	elif Monde.plancher(s) and k == "": _reprendre_sol(c, s, p)
	else: return
	son.jouer("craque"); rendu.poussiere("copeaux", p); ui.rafraichir()
## Vieilles maisons aux murs épais d'une case : le mur passe au bord, sa case devient du plancher
func _moderniser() -> void:
	w.ancien = false; var murs := {}; for c in w.modifs: if c.x < Monde.BORD_H.x and w.modifs[c][1] in ["mur", "porte"]: murs[c] = w.modifs[c][1]
	while murs:
		var bloc: Array[Vector2i] = [murs.keys()[0]]; var vu := {bloc[0]: true}; var i := 0; var r := Rect2i(bloc[0], Vector2i.ONE)
		while i < bloc.size():
			for v in Monde.COTES: var x: Vector2i = bloc[i] + v; if murs.has(x) and not vu.has(x): vu[x] = true; bloc.append(x); r = r.expand(x).expand(x + Vector2i.ONE)
			i += 1
		var dehors := {r.position - Vector2i.ONE: true}; var pile := dehors.keys(); var cadre := r.grow(1)
		while pile: var c: Vector2i = pile.pop_back(); for v in Monde.COTES: var x: Vector2i = c + v; if cadre.has_point(x) and not vu.has(x) and not dehors.has(x): dehors[x] = true; pile.append(x)
		var dedans: Array[Vector2i] = []
		for y in range(r.position.y, r.end.y): for x in range(r.position.x, r.end.x): if not dehors.has(Vector2i(x, y)): dedans.append(Vector2i(x, y))
		if dedans.size() > bloc.size():   # les murs entourent bien quelque chose
			for c in bloc:
				for v in Monde.COTES: if dehors.has(c + v): w.poser(Monde.arete(c, v), 6, murs[c], 0)
				w.poser(c, 4, "")
			var L := w.piece(dedans[0]); if L: _finir(L, true)
		for c in bloc: murs.erase(c)
## Le tapis d'abord, puis le plancher. Ce dernier n'est pas rendu : il est offert avec la maison
func _reprendre_sol(c: Vector2i, s: int, p: Vector2) -> void:
	if Monde.tapis(s) and not _repris(Donnees.prix("tapis")): return
	if Monde.tapis(s): _rendre(Donnees.prix("tapis"), p); poser(c, Monde.sol_bati(Monde.matiere(s)), ""); pratiquer("batisseur", -.5); return
	poser(c, 6 if Monde.niveau_c(c) else 0, ""); if w.socles.has(c): poser(c + Monde.SOCLE, 6, ""); pratiquer("batisseur", -1)
func _blesser(n: int, de: Vector2) -> void:
	if moi.inv > 0 or moi.ko or moi.roule > 0 or moi.fonce > 0: return
	if moi.forme: n = maxi(mini(n, 10), n - Donnees.FORMES[moi.forme].peau)
	var pare := bonus("pare"); n = maxi(1, roundi(n * (1 - pare))); moi.inv = 1.0; _calme = 0.0   # l'armure évite une part des dégâts
	moi.pv = maxi(0, moi.pv - n); son.jouer("aie"); if pare >= .25: son.jouer("enclume", .8)
	for f in Donnees.ARMURES: user(f)
	ui.flotter("-%d" % n, moi.p, ui.ROSE); moi.rec = (moi.p - de).normalized() * 8
	if moi.pv and moi.pv < pv_max() / 2 and en_cas() == "": _remarquer("guerir", "Tu guéris tout seul quand rien ne t’attaque, et plus vite près d’un feu. Touche un feu pour y griller un repas.")
	if moi.pv == 0: moi.ko = 3.2; moi.forme = ""; ui.rafraichir(); ui.dire("Aïe ! Tu te réveilles bientôt au village. Tu ne perds rien.", 2.5)
func _pas(id, p: Vector2) -> void:
	var s := w.sol(Monde.case_de(p)); var j: Dictionary = moi if id == moi.id else autres.get(id, moi); var neige: bool = s < 4 and w.biome(p) == 3
	son.jouer("pas_bois" if s == 4 or s == 6 or s >= 16 and Monde.matiere(s) != 1 and not Monde.tapis(s) else "pas_neige" if neige else "pas", 1, moi.p.distance_to(p))
	if id < 0: return   # un garde de village
	if neige: rendu.trace(p, j.a)
	if j.forme == "brume": rendu.poussiere("brume", p, .3)
	elif id == moi.id and s < 4: rendu.poussiere("givre" if neige else "poussiere", p, .05)

# ---------- commandes ----------
func _input(e: InputEvent) -> void:
	if not actif or ui.panneau.visible: return
	if e is InputEventScreenTouch:
		if e.pressed:
			if ui.b_tourne.visible and ui.b_tourne.get_global_rect().has_point(e.position): return   # bouton ordinaire, qui marche aussi dans les menus
			for b in ui.touches:
				if not b.is_visible_in_tree() or not b.get_global_rect().has_point(e.position): continue
				if b in ui.outils: _barre = e.index; _barre_dx = Vector2.ZERO; _barre_h = Time.get_ticks_msec(); _barre_t = b; b.appui = true; return
				_tenus[e.index] = b; b.appui = true
				if b == ui.b_agir: _agir = e.index
				else: son.jouer("clic")
				b.action.call(); return
			if _stick < 0 and e.position.x < ui.marge.position.x + ui.marge.size.x * .6: _stick = e.index; _bouge = false; ui.stick_p = e.position; ui.stick_v = Vector2.ZERO
			else: _toucher(e.position)
		else:
			if _tenus.has(e.index): _tenus[e.index].appui = false; _tenus.erase(e.index)
			if e.index == _agir: _agir = -1
			if e.index == _barre: _barre = -1; _barre_t.appui = false; if _barre_dx.length() < 24: _barre_t.action.call()
			if e.index == _stick: _stick = -1; ui.stick.visible = false; ui.stick_v = Vector2.ZERO; if not _bouge: _toucher(e.position)
	elif e is InputEventScreenDrag:
		if e.index == _barre:
			_barre_dx += e.relative   # le doigt s'en va : ni appui, ni appui long
		elif e.index == _stick: var v: Vector2 = e.position - ui.stick_p; if v.length() > 9 or _bouge: _bouge = true; ui.stick.visible = true; ui.stick_v = v.limit_length(50) / 50
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_Q: rendu.quart -= 1
			KEY_E: rendu.quart += 1
			KEY_H: rendu.horizon = not rendu.horizon
			KEY_F: manger()
			KEY_SPACE: esquiver()
			KEY_R: transformer()
		if e.keycode >= KEY_1 and e.keycode <= KEY_9: if e.keycode - KEY_1 < ui.outils.size(): toucher_case(e.keycode - KEY_1)
## Un menu s'ouvre sous les doigts : on oublie les appuis en cours
func _lacher() -> void:
	for b in _tenus.values(): b.appui = false
	if _barre >= 0: _barre = -1; _barre_t.appui = false
	_tenus.clear(); _agir = -1; _stick = -1; ui.stick.visible = false; ui.stick_v = Vector2.ZERO
## Toucher le décor : on se tourne vers le point, puis on construit ou on agit
func _toucher(e: Vector2) -> void:
	var p = rendu.sous_doigt(e); if p == null or moi.ko: return
	if moi.roule > 0 or moi.fonce > 0: return
	var d: Vector2 = p - moi.p; moi.a = atan2(d.x, d.y)
	var qui := _interlocuteur(p, .9); if qui and not moi.forme: _parler(qui); return
	var an := animal_vise(p, .8); if an and not moi.forme and an.p.distance_to(moi.p) < 2.6: soigner(an); return
	if moi.forme and not Donnees.FORMES[moi.forme].has("charge"): if _recharge <= 0: _servir()
	if moi.forme and not Donnees.FORMES[moi.forme].has("charge"): return
	if Donnees.TOOLS[outil].id in TRANCHANTS + ["baton"] or moi.forme: agir()
	elif _recharge <= 0: _recharge = .2; moi.coup = 1.0; moi.nb += 1; batir_en(p, true)

# ---------- accueil et coopération ----------
func entrer(nom: String) -> void:
	P.nom = _nommer(nom); actif = true; ui.accueil.visible = false; ui.hud.visible = true; ui.etat(""); moi.id = reseau.id(); if P.q == 0: outil = Donnees.TOOLS.find(Donnees.outil("hache"))
	if possede(Donnees.TOOLS[outil].id) < 0: outil = Donnees.TOOLS.find(Donnees.outil("gourdin"))
	ui.rafraichir(); sauver()
	if P.q == 0 and not P.n.has("bois"): ui.dire("Glisse le pouce à gauche pour marcher. Le gros bouton coupe, frappe et construit.", 5)
	elif not P.barre_vue: P.barre_vue = true; ui.dire("Nouveau : tes outils sont en bas. Appuie longtemps sur l’un d’eux pour en mettre un autre.", 5)
func jouer() -> void: _renoncer(); entrer(P.nom)
func heberger(nom: String, v: String) -> void:
	if Reseau.simplifier(v).length() < 3: ui.etat("Choisis un nom de village d’au moins 3 lettres."); return
	_renoncer(); if not reseau.heberger(v): ui.etat("Impossible d’ouvrir le village sur ce téléphone."); return
	nom_village = v; entrer(nom); ui.dire("Village ouvert ! Tes copains, sur le même Wi-Fi, touchent Rejoindre avec ce nom.", 5)
func rejoindre(nom: String, v: String) -> void:
	if v.strip_edges().length() < 3: ui.etat("Écris le nom du village à rejoindre."); return
	_renoncer(); P.nom = nom; _mien = _carnet(); _attend = reseau.rejoindre(v); nom_village = v; ui.etat("Recherche du village…" if _attend else "Recherche impossible sur ce réseau.")
## Serveurs permanents du téléphone. mot = mot de passe ; i = taille de la liste pour en ajouter un
func garder_serveur(i: int, nom: String, adresse: String, mot: String) -> bool:
	adresse = adresse.strip_edges().left(120); if not Reseau.est_adresse(adresse): return false
	var S := {"nom": nom.strip_edges().left(24) if nom.strip_edges() else adresse, "adresse": adresse, "mot": mot.strip_edges().left(64)}
	if i < P.serveurs.size(): P.serveurs[i] = S
	else: P.serveurs.append(S)
	_mien = _carnet(); return _ecrire()
func oublier_serveur(i: int) -> void: P.serveurs.remove_at(i); _mien = _carnet(); _ecrire()
func rejoindre_serveur(i: int) -> void: var S: Dictionary = P.serveurs[i]; _renoncer(); _essais = 0; _aller_chez(S)
func _aller_chez(S: Dictionary) -> void:
	_chez = S; _mien = _carnet(); nom_village = S.nom; _attend = reseau.rejoindre(S.adresse, S.mot); ui.etat("Connexion au serveur…" if _attend else "Adresse introuvable. Vérifie-la, et ta connexion Internet.")
const COPIES := "user://copies/"   ## dernier état vu de chaque serveur, au cas où il disparaîtrait
func _copier() -> void: if permanent and _chez: var m := w.exporter(); m.carnets = {P.id: {"q": P.q, "n": P.n, "lit": P.lit, "p": moi.p}}; _ranger(COPIES, hash(_chez.adresse), m)
func a_copie(i: int) -> bool: return FileAccess.file_exists(COPIES + str(hash(P.serveurs[i].adresse)))
## Range la copie d'un serveur parmi les mondes du joueur, et l'ouvre
func ouvrir_copie(i: int) -> bool:
	var d = _relire(COPIES + str(hash(P.serveurs[i].adresse))); if not Monde.importer(d) or d.graine in mondes(): return false
	return _ranger(MONDES, d.graine, d) and changer_monde(d.graine)
func _jeton() -> String:
	if P.jeton.length() != 24: P.jeton = Crypto.new().generate_random_bytes(12).hex_encode()
	return P.jeton
func _parti(i: int) -> void:
	_noter_visite(i); _jetons.erase(i); if autres.has(i): ui.dire(tr("%s est rentré à la maison.") % autres[i].nom, 2); autres.erase(i)
## Hôte : retient où est un invité
func _noter_visite(i: int) -> void: if autres.has(i) and _visiteurs.has(_jetons.get(i)): _visiteurs[_jetons[i]].p = autres[i].get("but", autres[i].p)
func _coupe(raison: String) -> void:
	var S := _chez; var encore: bool = not S.is_empty() and (permanent or _essais > 0) and not raison in Reseau.REFUS.values(); if permanent: _essais = 0   # on y était : on y retourne
	if actif: sortir("monde")
	_attend = false; ui.etat(raison); if encore and _essais < 20: _essais += 1; _chez = S; _reprise = 3.0; ui.etat("Connexion perdue. On y retourne…")
## Revient à l'accueil : au choix du personnage, ou à celui du monde
func sortir(vue := "persos") -> void:
	var visite := invite; sauver(); _copier(); permanent = false; _chez = {}; _reprise = 0; _jetons.clear(); moi.p = _au_sec()
	reseau.quitter(); autres.clear(); betes.clear(); visiteur = {}; passant = {}; gens = []; _hameaux = {}; _ev = ""; _pa = ""; actif = false; ui.panneau.visible = false; ui.hud.visible = false; ui.accueil.visible = true; _stick = -1; _agir = -1; moi.id = 1; moi.ko = 0.0; moi.forme = ""
	invite = false; if visite: w = Monde.importer(_mien); _rive = Vector2.ZERO; _ouvrir(); _ouvrir_carnet(_lire_carnets(_mien).get(P.id, {}))
	ui.aller(vue)
func _recu(sujet: String, d: Variant, de: int) -> void:
	match sujet:   # tout ce qui vient du réseau est vérifié avant usage
		"bonjour":
			if not reseau.hote(): return
			if not d is String or d.length() != 24 or _jetons.has(de) or _jetons.values().has(d): d = ""   # le même personnage deux fois : le second n'est pas reconnu
			_jetons[de] = d; if d and not _visiteurs.has(d) and _visiteurs.size() < 200: _visiteurs[d] = {}
			reseau.envoyer("monde", [var_to_bytes(w.exporter()).compress(FileAccess.COMPRESSION_DEFLATE), _visiteurs.get(d, {}), serveur != null], de)
			for m in w.animaux: if not m.ami(): reseau.envoyer("animal", m.fiche(), de)
		"carnet":
			if not reseau.hote() or not _visiteurs.has(_jetons.get(de)) or not (d is Dictionary and d.get("q") is int and d.get("n") is Dictionary and (d.get("lit") == null or (d.lit is Vector2 and d.lit.is_finite()))) or var_to_bytes(d.n).size() > 20000: return
			_visiteurs[_jetons[de]].merge({"q": d.q, "n": d.n, "lit": d.lit}, true); _noter_visite(de)
		"monde":
			if de != 1 or not _attend or not (d is Array and d.size() == 3 and d[0] is PackedByteArray and d[1] is Dictionary and d[2] is bool): return
			var b: PackedByteArray = d[0].decompress_dynamic(20_000_000, FileAccess.COMPRESSION_DEFLATE); var m := Monde.importer(bytes_to_var(b)) if b.size() > 4 else null; if not m: _coupe("Le monde reçu est abîmé. Réessaie."); return
			w = m; invite = true; permanent = d[2]; _essais = 0; _rive = Vector2.ZERO; betes.clear(); rendu.charger(w); _ouvrir_carnet(d[1]); _attend = false; entrer(P.nom); _copier(); ui.dire(tr("Bienvenue au village « %s » !") % nom_village)
		"case":
			if not (d is Array and d.size() == 4 and d[0] is Vector2i and Monde.modif_valide(d.slice(1))): return
			w.poser(d[0], d[1], d[2], float(d[3])); if d[0].x < Monde.SOCLE.x: if actif and _t - _son_pose > .05: _son_pose = _t; son.jouer("pose" if d[2] != "" else "terre", 1, moi.p.distance_to(Monde.milieu(d[0])))
			if d[2] != "toit": rendu.reagir(d[0], "rebond")
		"depot": if reseau.hote() and d is Array and d.size() == 3 and d[0] is Vector2i and d[1] is String and Donnees.est_objet(d[1]) and d[2] is int and d[2] and absi(d[2]) <= 10000: _depot(d[0], d[1], d[2], de)
		"reserve": if de == 1 and d is Array and d.size() == 3 and d[0] is Vector2i and d[1] is String and Donnees.est_objet(d[1]) and d[2] is int: w.fixer(d[0], d[1], d[2]); _revoir_coffre(); if w.brut(d[0]) == "pose": w.change.emit(d[0])
		"trop": if de == 1 and d is Array and d.size() == 2 and d[0] is String and Donnees.est_objet(d[0]) and d[1] is int and absi(d[1]) <= 10000: _ajouter(d[0], d[1]); ui.rafraichir()
		"coffre": if d is Vector2i and (w.objet(d) == "coffre" or Donnees.ECRINS.has(w.objet(d))): _coffre(d)
		"secoue": if d is Array and d.size() == 3 and d[0] is Vector2i and d[1] is String and d[2] is float: _effet_coup(d[0], d[1], d[2])
		"sort": if d is Array and d.size() == 2 and d[0] is Vector2 and d[1] is Vector2 and d[0].is_finite() and d[1].is_finite() and d[0].distance_to(d[1]) < 12: rendu.trait_magique(d[0], d[1]); son.jouer("sort", 1, moi.p.distance_to(d[0]))
		"frappe": if reseau.hote() and d is Array and d.size() == 3 and d[0] is int and d[1] is int and d[2] is Vector2: frapper(d[0], d[1], d[2])
		"butin": if de == 1 and d is Array and d.size() == 2 and Donnees.MOBS.has(d[0]) and d[1] is Vector2: _butin(d[0], d[1])
		"soin": if reseau.hote() and d is Array and d.size() == 3 and d[0] is int and d[1] is String and d[2] is String: _soigner(d[0], d[1], d[2], de)
		"animal":
			if de != 1: return
			var m := Animaux.lire(d); var v := Animaux.trouver(w, m.id) if m else null
			if v: for x in ["k", "nom", "prive", "ne", "repas", "petit", "suit", "base"]: v.set(x, m.get(x))
			elif m: w.animaux.append(m)
		"signe": if de == 1 and d is Array and d.size() == 2 and d[0] is int and d[1] is String: var m := Animaux.trouver(w, d[0]); if m: _signe(m, d[1])
		"merci": if de == 1 and d is Array and ((d.size() == 2 and d[0] in ["rendu", "confiance", "ami", "petit"] and d[1] is String and (d[0] != "rendu" or Donnees.ITEMS.has(d[1]))) or (d.size() == 4 and d[0] == "produit" and Donnees.ANIMAUX.has(d[1]) and d[2] is int and d[2] > 0 and d[2] < 20 and d[3] is Vector2)): _remercier(d)
		"troupeau":
			if de != 1 or not d is PackedFloat32Array or d.size() % 5: return
			var vus := {}
			for i in range(0, d.size(), 5): vus[int(d[i])] = i
			for i in range(w.animaux.size() - 1, -1, -1):
				var m := w.animaux[i]; if not vus.has(m.id): w.animaux.remove_at(i); continue
				var n: int = vus[m.id]; var q := Vector2(d[n + 1], d[n + 2]); if q.is_finite() and is_finite(d[n + 3]): m.but = q; m.a = d[n + 3]; m.s = clampi(int(d[n + 4]), 0, 4)
		"appel": if reseau.hote() and d is Array and d.size() == 2 and d[0] in ["twrch", "krampus", "roi", "vodianoi", "hutte", "garm", "nidhogg"] and d[1] is Vector2i: _appeler_boss(d[0], d[1])
		"dodo": if reseau.hote(): _matin()
		"difficulte":
			if not (serveur or de == 1) or not (d is String and Donnees.DIFFICULTES.has(d)): return
			w.difficulte = d
			if serveur: reseau.envoyer("difficulte", d)
			else: ui.dire(tr("Difficulté : %s") % tr(Donnees.DIFFICULTES[d].n)); ui.rafraichir()
		"rythme":
			if not (serveur or de == 1) or not (d is int and d >= 0 and d < Donnees.RYTHMES.size()): return
			w.rythme = d
			if serveur: reseau.envoyer("rythme", d)
			else: ui.dire(Donnees.RYTHMES[d][0]); ui.rafraichir()
		"fiole": if d is Array and d.size() == 2 and d[0] is Vector2 and d[1] is Vector2 and d[0].is_finite() and d[1].is_finite() and d[0].distance_to(d[1]) < 6: var C: Dictionary = Donnees.FORMES.sorciere.charge; rendu.fiole(d[0], d[1], C.t); get_tree().create_timer(C.t).timeout.connect(_eclater.bind(d[1], C.onde))
		"souffle": if d is Array and d.size() == 2 and d[0] is Vector2 and d[0].is_finite() and d[1] is float and is_finite(d[1]): _souffle(d[0], d[1], Donnees.FORMES.dragon.charge.souffle)
		"filante": if de == 1 and d is Vector2i and absi(d.x) < 1e4 and absi(d.y) < 1e4: _filer(d)
		"vapeur": if d is Vector2 and d.is_finite(): _vapeur(d)
		"etat": if d is Array and d.size() >= 12 and d[0] is String and d[1] is int and d[2] is Vector2 and d[9] is String and (d[9] == "" or Donnees.FORMES.has(d[9])) and d[10] is int: _etat(d, de)
func _etat(d: Array, de: int) -> void:
	if not actif: return
	if d[0] == "": _etat_du_monde(d[8], de); return   # un serveur n'a pas de personnage
	if not autres.has(de): autres[de] = {"id": de, "p": d[2], "a": 0.0, "coup": 0.0, "nb": d[4], "touche": false, "ko": false, "marche": false, "forme": "", "roule": 0.0, "fonce": 0.0, "geste": 0}; ui.dire(tr("%s arrive au village !") % d[0].left(14), 2); son.jouer("quete")
	var j: Dictionary = autres[de]; j.nom = d[0].left(14); j.c = clampi(d[1], 0, 5); j.but = d[2]; j.ba = float(d[3]); j.epee = int(d[5]); j.equip = d[11] if d[11] is int else 0; j.ko = bool(d[6]); j.touche = bool(d[7]); if d[4] != j.nb: j.nb = d[4]; j.coup = 1.0
	if d[9] != j.forme: j.forme = d[9]; _effet_forme(j.p)
	if d[10] == 1 and j.geste != 1: j.roule = Donnees.ESQUIVE.t; son.jouer("esquive", 1, moi.p.distance_to(j.p))
	if d[10] == 2 and j.geste != 2: son.jouer("charge", 1, moi.p.distance_to(j.p))
	j.geste = d[10]; j.fonce = float(d[10] == 2)
	_etat_du_monde(d[8], de)
## Heure, boss vaincus et monstres, envoyés par l'hôte
func _etat_du_monde(e, de: int) -> void:
	if de != 1 or not (e is Array and e.size() == 4 and e[0] is float and e[2] is PackedByteArray): return
	if absf(w.t - e[0]) > 1.5: w.t = e[0]
	if e[1] and not w.boss1: w.boss1 = true; rendu.tout_salir()
	if w.noter_vaincus(e[3]): rendu.tout_salir()
	var anc := {}; for m in betes: anc[m.id] = m
	betes.clear()
	for a in Betes.desserrer(e[2]):
		var m: Betes.Bete = anc.get(a[0]); if not m: m = Betes.nouvelle(a[1], a[2]); m.id = a[0]
		if a[3] < m.hp: m.flash = .22
		m.but = a[2]; m.hp = a[3]; m.maxi = maxi(1, a[4]); m.s = a[5]; m.a = a[6]; betes.append(m)
func _synchro(dt: float) -> void:
	for j in autres.values(): if j.has("but"): var d: float = j.p.distance_to(j.but); j.marche = d > .06; j.p = j.but if d > 6 else j.p.lerp(j.but, minf(1, dt * 11)); j.a = j.ba; j.coup = maxf(0, j.coup - dt * 3.4); j.roule = maxf(0, j.roule - dt)
	if not reseau.hote(): for m in w.animaux: m.p = m.but if m.p.distance_to(m.but) > 6 else m.p.lerp(m.but, minf(1, dt * 7))
	if not reseau.hote(): for m in betes: m.p = m.but if m.p.distance_to(m.but) > 6 else m.p.lerp(m.but, minf(1, dt * 11))
	_envoi -= dt; if _envoi > 0: return
	_envoi = .07; var e := ["" if serveur else P.nom, P.c, moi.p, moi.a, moi.nb, moi.epee, moi.ko > 0, moi.touche, null, moi.forme, 1 if moi.roule > 0 else 2 if moi.fonce > 0 else 0, moi.equip]; if reseau.hote(): e[8] = [w.t, w.boss1, Betes.serrer(betes), w.vaincus.keys()]
	reseau.etat(e)

func objectif_atteint(q: int) -> bool:
	var n: Dictionary = P.n
	match q:
		0: return n.get("bois", 0) >= 8
		1: return n.has("houe")
		2: return n.get("graine", 0) >= 3
		3: return n.get("mur", 0) >= 4
		4: return n.has("feu")
		5: return n.has("dodo")
		6: return P.epee >= 1
		7: return n.get("navet", 0) >= 3
		8: return n.has("autel") or w.boss1
		9: return w.boss1
		10: return n.has("forme") or P.pouvoirs.is_empty()   # arrivé après la victoire des copains : rien à transformer
		11: return n.has("rune")
		12: return n.has("coffre")
		13: return n.has("armurerie") and n.has("magie")
		14: return n.has("toit") and n.has("escalier")
		15: return n.has("ami")
		16: return n.has("plat")
		17: return n.has("passage")
		18: return n.has("couture")
		19: return n.get("aulne", 0) >= 5
		20: return w.vaincus.has("krampus")
		21: return w.vaincus.has("roi")
		22: return n.get("roseau", 0) >= 5
		23: return w.vaincus.has("vodianoi")
		24: return w.vaincus.has("yaga")
		25: return n.has("drakkar")
		26: return n.get("givre", 0) >= 5
		27: return w.vaincus.has("garm")
		28: return w.vaincus.has("nidhogg")
		29: return n.has("annonce")
		30: return n.has("village")
		31: return n.has("cachette")
		32: return n.has("auberge")
		33: return n.has("bahut") and n.has("range")
	return false

# ---------- boucle ----------
## Hôte ou serveur : fait vivre les monstres et les animaux
func _animer(dt: float) -> void:
	_spawn -= dt; if _spawn < 0: _spawn = 1.6; Betes.apparaitre(w, betes, joueurs()); for m in Animaux.apparaitre(w, joueurs()): _fiche(m)
	if _spawn == 1.6: _petrifier(); _semer(1.6)
	betes.append_array(Betes.simuler(w, betes, joueurs(), dt, _discrets())); _paitre(dt)
	if _spawn == 1.6 and w.isba_levee() and not betes.any(func(m): return m.k in ["hutte", "yaga"]): poser(w.isba, 0, "isba"); rendu.reagir(w.isba, "rebond")   # le combat est fini, la maison se rassoit
func _process(dt: float) -> void:
	if serveur: serveur.vivre(dt); return
	if _reprise > 0: _reprise -= dt; if _reprise <= 0: _aller_chez(_chez)
	if actif: _surveiller(dt)
	dt = minf(dt, .06); _t += dt; w.t += dt * w.vitesse(); _recharge -= dt; moi.coup = maxf(0, moi.coup - dt * 3.4); moi.inv -= dt; moi.touche = moi.inv > 0; moi.c = P.c; moi.equip = tenue(); _sort -= dt
	if _barre >= 0 and _barre_dx.length() < 24 and Time.get_ticks_msec() - _barre_h > 420: changer_case(ui.outils.find(_barre_t))
	var tenu: String = Donnees.TOOLS[outil].id; if tenu == "graine": tenu = "houe"
	moi.epee = Donnees.LAMES.find(valeur(tenu, "img") if Donnees.MAINS.has(tenu) else "marteau")
	_repos -= dt; if _repos < 0: moi.souffle = minf(souffle_max(), moi.souffle + 24 * dt)
	for m in betes: m.flash -= dt
	if actif: _digerer(dt); _se_reposer(dt); _veiller(dt); _garder(dt)
	if moi.ko > 0:
		moi.ko -= dt; moi.marche = false; if moi.ko <= 0: moi.ko = 0.0; moi.pv = pv_max(); moi.inv = 2.0; moi.p = chez_moi()
	elif actif: _marcher(dt)
	if reseau.en_ligne() and actif: _synchro(dt)
	if reseau.hote() and actif: _animer(dt)
	for m in w.animaux: m.saut = maxf(0, m.saut - dt)
	_cri -= dt
	if actif and _cri < 0:   # de temps en temps, un animal proche donne de la voix
		_cri = randf_range(5, 12); var L := w.animaux.filter(func(m): return m.s != 4 and m.p.distance_to(moi.p) < 10); if L: crier(L.pick_random())
	for m in betes: if m.vs != m.s: m.vs = m.s; if m.def().has("onde"): _geste_boss(m)
	for m in betes: if m.blesse(moi.p) and not w.separe(m.p, moi.p): _blesser(roundi(m.def().dmg * w.defi("dmg")), m.p)
	while actif and objectif_atteint(P.q):
		P.q += 1; son.jouer("quete"); rendu.poussiere("etoiles", moi.p, 1.2)
		if P.q == 1 and possede("hache") < 0: ui.dire("Objectif atteint ! Ouvre ton sac : tu peux y fabriquer une hachette.", 5)
		elif ui.occupee(): ui.flotter(tr("Objectif atteint !"), moi.p, ui.OR)   # ne coupe pas un message en cours
		else: ui.dire("Objectif atteint !", 1.5)
	_sauve += dt; if _sauve > 10: _sauve = 0; sauver()
	var O: Dictionary = Donnees.TOOLS[outil]; var vise = _cible() if actif and not O.id in TRANCHANTS + ["baton"] and not moi.ko and not moi.forme else null; var Z := Rect2i(vise, Vector2i.ONE) if vise != null else Rect2i()
	if vise != null and O.id == "houe": for c in _zone(vise): Z = Z.merge(Rect2i(c, Vector2i.ONE))
	rendu.viser(vise, peut(Donnees.prix(O.id, teinte_de(O.id))), Z)
	var monde := autres.values() + gens + ([visiteur] if visiteur else []); var B := betes; rendu.ronde = []; rendu.decor = []
	if passant.has("p") and Monde.au_sol(moi.p).distance_to(passant.p) < Rendu.LOIN: monde += passant.gens; B = betes.duplicate(); B.append_array(passant.betes); rendu.ronde = passant.ronde; rendu.decor = passant.decor; for m in passant.betes: m.flash -= dt
	rendu.lueur = lerpf(rendu.lueur, bonus("lueur"), minf(1, dt * 2)); var x := croix(); if x != Vector2i.ZERO and Monde.centre(x).distance_to(moi.p) < Rendu.LOIN: rendu.decor = rendu.decor + [["croix", Monde.centre(x), .0]]
	var c := rendu.dessiner(moi, monde, B, dt); son.ambiance(c, dt); if c.eclair: get_tree().create_timer(.5).timeout.connect(son.jouer.bind("tonnerre"))
	if actif: ui.maj(dt)
func _cible() -> Vector2i:
	var O: Dictionary = Donnees.TOOLS[outil]; var e := bord_devant(); return e if O.get("put", "") in Donnees.BORDS or (O.id == "marteau" and w.brut(e) in Donnees.BORDS) else Monde.case_de(devant())
func _direction() -> Vector2:
	var v := ui.stick_v if not ui.panneau.visible else Vector2.ZERO
	if not OS.has_feature("mobile") and not ui.panneau.visible: v += Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)), float(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	return v.limit_length(1)
## Herbes frôlées, passages remarqués
func _fouler(sens: float) -> void:
	var c := Monde.case_de(moi.p); if c == _frole: return
	_frole = c; if w.objet(c) in ["herbe", "navet", "myrtillier", "roseau", "canneberge", "plaquebiere"] + Donnees.FLEURS: rendu.reagir(c, "frole", signf(sens + .01)); son.jouer("feuilles", 1.6, 4)
	if not P.n.has("donjon") and w.entrees.any(func(e): return maxi(absi(e.x - c.x), absi(e.y - c.y)) < 4): ui.dire("Un passage sous la colline ! Frappe l’entrée pour descendre.", 2)
func _marcher(dt: float) -> void:
	w.nage = moi.forme != "" and Donnees.FORMES[moi.forme].has("nage"); w.ombre = moi.forme != "" and Donnees.FORMES[moi.forme].has("ombre"); _avancer(dt); w.nage = false; w.ombre = false
	if w.sol(Monde.case_de(moi.p)) != 1 and w.libre(moi.p, .25): _rive = moi.p
	if _agir >= 0: _repete = true; agir(); _repete = false
var _rive := Vector2.ZERO   ## dernier endroit au sec, pour la sauvegarde
var _glisse := Vector2.ZERO   ## vitesse gardée sur la glace
func _accroche() -> bool: return (possede("sabots") > 2 and not casse("sabots")) or (moi.forme != "" and Donnees.FORMES[moi.forme].has("griffe"))
func _avancer(dt: float) -> void:
	var v := _direction(); moi.marche = v.length() > .12
	if moi.roule > 0 or moi.fonce > 0: _elan(dt); _glisse = Vector2.ZERO
	else:
		var but := Vector2.ZERO; if moi.marche: v = v.rotated(-rendu.lacet); moi.a = atan2(v.x, v.y); but = v * 3.7 * (1 + bonus("vite")) * (1 + .015 * niveau("coureur")) * (Donnees.FORMES[moi.forme].v if moi.forme else 1.0)
		_glisse = _glisse.lerp(but, 1 - exp(-2.2 * dt)) if w.sol(Monde.case_de(moi.p)) == 7 and not _accroche() else but
		if _glisse.length() > .05:
			var p0: Vector2 = moi.p; var r := w.bouger(p0, _glisse * dt, .25); moi.p = r[0]; if not r[1] and not moi.marche: _glisse = Vector2.ZERO
			if moi.marche: pratiquer("coureur", minf(.1, p0.distance_to(moi.p) * .1)); _fouler(v.x)
	moi.p = w.suivre_niveau(moi.p)
	if moi.rec != Vector2.ZERO: moi.p = w.bouger(moi.p, moi.rec * dt, .25)[0]; moi.rec *= pow(.0001, dt); if moi.rec.length() < .3: moi.rec = Vector2.ZERO
