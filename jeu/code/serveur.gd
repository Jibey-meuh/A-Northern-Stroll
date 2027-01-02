class_name Serveur extends RefCounted
## SERVEUR PERMANENT : le jeu sans écran ni joueur, toujours ouvert. Installé par outils/serveur.sh.
## Lancer : godot --headless --path jeu -- serveur   Réglages : user://serveur.cfg. Personne n'est là : le temps s'arrête.

const REGLAGES := "user://serveur.cfg"
const COPIES := "user://sauvegardes/"   ## une copie du monde par jour de jeu
const GARDEES := 7
const JOUEURS := 10
const AILLEURS := Vector2(-400, 500)   ## en pleine mer : l'hôte n'a pas de personnage, rien ne se passe « près de lui »
var j: Jeu; var maj := false   ## maj = s'arrêter quand il faut se mettre à jour ; le système le relance
var _perime := false; var _plein := false; var _tic := 0.0; var _sauve := 0.0; var _jour := ""; var _nb := -1

func ouvrir(jeu: Jeu) -> void:
	j = jeu; var C := ConfigFile.new(); var mot := ""; var port := Reseau.PORT; j.nom_village = "Northern"
	if C.load(REGLAGES) == OK: mot = str(C.get_value("serveur", "mot", "")).strip_edges(); port = int(C.get_value("serveur", "port", port)); maj = bool(C.get_value("serveur", "maj", false))
	if mot.length() < 6: printerr("Serveur : il faut un mot de passe d'au moins 6 lettres dans ", ProjectSettings.globalize_path(REGLAGES)); j.get_tree().quit(1); return
	if not FileAccess.file_exists(Jeu.FICHIER):   # première fois : l'île demandée, sinon une au hasard
		var c := Codes.lire(str(C.get_value("serveur", "monde", ""))); if c.has("g"): j.w = Monde.new(c.g); j.rendu.charger(j.w)
	elif j.w == null or not j.relu: printerr("Serveur : la sauvegarde est illisible. Rien n'a été effacé, voir ", ProjectSettings.globalize_path(COPIES)); j.get_tree().quit(1); return
	if not j.reseau.heberger("", mot, port, JOUEURS, false): printerr("Serveur : le port ", port, " est déjà pris."); j.get_tree().quit(1); return
	j.P.muet = true; j.son.muet = true; j.moi.p = AILLEURS; j.actif = true; j.ui.accueil.visible = false; Engine.max_fps = 10
	j.reseau.perime.connect(func(): _perime = true); print("Serveur ouvert, port ", port, ", île « ", Codes.ecrire(j.w.graine), " », version ", ProjectSettings.get_setting("application/config/version"))

func vivre(dt: float) -> void:
	if not j.actif: return
	if j.autres.size() != _nb: _nb = j.autres.size(); print("Joueurs : ", _nb)
	if j.autres.is_empty():
		if _plein: _plein = false; j.betes.clear(); sauver(); Engine.max_fps = 10
		if maj and ((_perime and Time.get_ticks_msec() > 120_000) or Time.get_ticks_msec() > 86_400_000): j.actif = false; j.reseau.quitter(); print("Redémarrage pour mise à jour"); j.get_tree().quit()
		return
	if not _plein: _plein = true; Engine.max_fps = 30
	dt = minf(dt, .06); j._t += dt; j.w.t += dt * j.w.vitesse()
	for m in j.betes: m.flash -= dt
	_tic -= dt; if _tic < 0: _tic = .5; j._peupler(); j.rendu.oublier(); j.ui.textes.clear()
	j._garder(dt); j._synchro(dt); j._animer(dt)
	_sauve += dt; if _sauve > 10: _sauve = 0; sauver()

func sauver() -> void:
	for i in j.autres: j._noter_visite(i)
	if not j.sauver(): printerr("Serveur : la sauvegarde a échoué (disque plein ?)"); return
	var d := Time.get_date_string_from_system(); if d == _jour: return
	_jour = d; DirAccess.make_dir_recursive_absolute(COPIES); DirAccess.copy_absolute(Jeu.FICHIER, COPIES + d)
	var L := DirAccess.get_files_at(COPIES); for i in L.size() - GARDEES: DirAccess.remove_absolute(COPIES + L[i])
