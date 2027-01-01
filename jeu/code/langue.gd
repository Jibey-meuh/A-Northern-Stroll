class_name Langue
## LANGUES. Anglais par défaut, français au choix. Le texte français du code sert de clé : tout nouveau texte doit avoir sa ligne ici.

static var _pret := false
static func choisir(fr: bool) -> void:
	if not _pret:
		_pret = true; var t := Translation.new(); t.locale = "en"
		for k in EN: t.add_message(k, EN[k])
		TranslationServer.add_translation(t)
	TranslationServer.set_locale("fr" if fr else "en")

const EN := {
	# objets
	"Bois": "Wood", "Pierre": "Stone", "Graines de navet": "Turnip seeds", "Navet": "Turnip", "Poudre de fée": "Fairy dust", "Bougie de kobold": "Kobold candle", "Défense de Twrch Trwyth": "Tusk of Twrch Trwyth",
	"Épée": "Sword", "Houe": "Hoe", "Semer": "Sow", "Mur": "Wall", "Plancher": "Floor", "Porte": "Door", "Lit": "Bed", "Feu": "Fire", "Clôture": "Fence", "Démonter": "Remove",
	"Épée de bois": "Wooden sword", "Épée de pierre": "Stone sword", "Épée féérique": "Fairy sword",
	# créatures, lieux, temps
	"Korrigan": "Korrigan", "Feu follet": "Will-o’-the-wisp", "Kobold": "Kobold", "Nachtkrapp": "Nachtkrapp", "Twrch Trwyth, le sanglier maudit": "Twrch Trwyth, the cursed boar",
	"La Clairière celte": "The Celtic Glade", "La Forêt-Noire": "The Black Forest", "Beau temps": "Clear", "Nuageux": "Cloudy", "Pluie": "Rain", "Orage": "Storm",
	# objectifs
	"Coupe des arbres : 8 bois": "Chop trees: 8 wood", "Laboure la terre avec la houe": "Till the soil with the hoe", "Sème 3 graines de navet": "Sow 3 turnip seeds", "Construis 4 murs pour ta maison": "Build 4 walls for your home", "Pose un feu : les monstres le craignent": "Place a fire: monsters fear it", "Pose un lit, puis touche-le pour dormir": "Place a bed, then tap it to sleep", "Forge l’épée de pierre (menu Sac)": "Forge the stone sword (Bag menu)", "Récolte 3 navets mûrs": "Harvest 3 ripe turnips", "Offre 3 navets à l’autel des menhirs, à l’est": "Offer 3 turnips at the standing stones, to the east", "Bats Twrch Trwyth, le sanglier maudit": "Defeat Twrch Trwyth, the cursed boar", "Les ronces du nord sont ouvertes : explore !": "The northern brambles are open: explore!", "Prototype terminé. Ton village t’attend !": "Prototype complete. Your village awaits!",
	"Objectif atteint !": "Goal reached!",
	# messages
	"%s : forgée !": "%s forged!", "Tu n’as pas faim.": "You’re not hungry.", "+2 cœurs": "+2 hearts", "Vaincu !": "Defeated!", "Pouf !": "Poof!",
	"Twrch Trwyth est apaisé. Au nord, les ronces s’ouvrent sur la Forêt-Noire.": "Twrch Trwyth is at peace. To the north, the brambles open onto the Black Forest.",
	"Ça pousse encore…": "Still growing…", "Bien dormi ! Un nouveau jour se lève.": "Well rested! A new day dawns.", "Tu te réveilleras ici si tu tombes au combat. La nuit, le lit mène au matin.": "You’ll wake up here if you fall in battle. At night, the bed takes you to morning.",
	"L’autel est silencieux.": "The altar is silent.", "L’autel réclame 3 navets en offrande.": "The altar asks for an offering of 3 turnips.", "La terre tremble… Twrch Trwyth arrive ! Esquive sa charge sur le côté.": "The ground shakes… Twrch Trwyth is coming! Sidestep its charge.",
	"La pierre murmure : « Le Roi des Aulnes t’attend dans une prochaine version. »": "The stone whispers: “The Erlking awaits you in a future version.”",
	"Trop loin.": "Too far.", "Pas dans l’eau !": "Not in the water!", "Impossible de labourer ici.": "You can’t till here.", "Laboure d’abord la terre avec la houe.": "Till the soil with the hoe first.", "La place est prise.": "Something’s already there.", "C’est un champ.": "That’s a field.", "Il manque : ": "Missing: ", "Recule un peu.": "Step back a little.",
	"Aïe ! Tu te réveilles bientôt au village. Tu ne perds rien.": "Ouch! You’ll wake up in the village soon. You lose nothing.",
	"Glisse le pouce à gauche pour marcher. Le gros bouton coupe, frappe et construit.": "Slide your thumb on the left to walk. The big button chops, strikes and builds.",
	# menus
	"Le jour, cultive et bâtis ton village. La nuit, le folklore se réveille.": "By day, farm and build your village. By night, folklore awakens.", "Ton prénom": "Your name", "Jouer seul": "Play solo", "Avec des copains, sur le même Wi-Fi": "With friends, on the same Wi-Fi", "Nom du village (ou adresse)": "Village name (or address)", "Héberger": "Host", "Rejoindre": "Join",
	"Mon sac": "My bag", "Vide pour l’instant.": "Empty for now.", "Forge": "Forge", "Ta lame est au sommet de son art.": "Your blade is at its finest.", "Partie": "Game", "Village « %s »%s": "Village “%s”%s", "\nAdresse pour tes copains : ": "\nAddress for your friends: ",
	"Économie de batterie : oui, 30 images/s": "Battery saver: on, 30 fps", "Économie de batterie : non, 60 images/s": "Battery saver: off, 60 fps", "Qualité d’image : %d/4": "Image quality: %d/4", "Sons : coupés": "Sound: off", "Sons : activés": "Sound: on", "Ambiance : %d %%": "Ambience: %d%%", "Bruitages : %d %%": "Sound effects: %d%%", "Retour à l’accueil": "Back to title", "Fermer": "Close",
	# à plusieurs
	" · %d joueurs": " · %d players", "Promeneur": "Stroller", "%s est rentré à la maison.": "%s went home.", "%s arrive au village !": "%s arrives in the village!", "Bienvenue au village « %s » !": "Welcome to the village “%s”!",
	"Impossible de joindre ce village.": "Couldn’t reach that village.", "L’hébergeur a fermé le village.": "The host closed the village.", "Village introuvable sur ce Wi-Fi. Vérifie le nom, ou écris l’adresse affichée chez l’hébergeur.": "Village not found on this Wi-Fi. Check the name, or type the address shown on the host’s phone.",
	"Village trouvé, on arrive…": "Village found, on our way…", "Choisis un nom de village d’au moins 3 lettres.": "Choose a village name with at least 3 letters.", "Impossible d’ouvrir le village sur ce téléphone.": "Couldn’t open the village on this phone.", "Village ouvert ! Tes copains, sur le même Wi-Fi, touchent Rejoindre avec ce nom.": "Village open! Friends on the same Wi-Fi tap Join with this name.",
	"Écris le nom du village à rejoindre.": "Type the name of the village to join.", "Recherche du village…": "Looking for the village…", "Recherche impossible sur ce réseau.": "Can’t search on this network.", "Vos versions du jeu sont différentes. Mettez le jeu à jour.": "Your game versions differ. Please update the game.", "Le monde reçu est abîmé. Réessaie.": "The received world is damaged. Try again.",
}
