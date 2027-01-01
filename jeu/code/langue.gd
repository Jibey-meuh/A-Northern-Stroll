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
	# bâtir
	"Bâtir": "Build", "Fenêtre": "Window", "Escalier": "Stairs", "Étage": "Upper floor", "Toit": "Roof", "Tapis": "Rug", "Table": "Table", "Chaise": "Chair", "Étagère": "Shelf", "Plante": "Plant", "Lanterne": "Lantern", "Bannière": "Banner", "Trophée": "Trophy",
	"Maison": "House", "Décoration": "Decoration", "Ateliers et jardin": "Workshops and garden", "Toutes les pièces": "All pieces",
	"Colombage": "Timber frame", "Rouge": "Red", "Bleu": "Blue", "Vert": "Green", "Jaune": "Yellow", "Violet": "Purple", "Turquoise": "Turquoise", "Crème": "Cream", "Bois sombre": "Dark wood", "Bois clair": "Light wood", "Chaume": "Thatch", "Gazon": "Turf", "Tuile": "Tile", "Ardoise": "Slate", "Sanglier": "Boar",
	"Choisis une pièce : elle se range dans la barre du bas. Retouche-la pour changer sa couleur.": "Pick a piece: it goes to the bottom bar. Tap it again there to change its colour.",
	"Il monte droit devant toi, vers l’étage.": "They climb straight ahead of you, to the upper floor.", "Se pose sur un plancher, même sous un meuble.": "Goes on a floor, even under furniture.",
	"Il se pose entre deux cases. Ferme les murs avec une porte : la maison se finit toute seule.": "It goes between two squares. Close the walls with a door: the house finishes itself.", "Elle se pose entre deux cases, ou à la place d’un mur.": "It goes between two squares, or in place of a wall.",
	"Vise une maison finie : elle gagne un étage entier, et le toit monte.": "Aim at a finished house: it gains a whole storey, and the roof goes up.", "Vise une maison finie pour changer tout son toit.": "Aim at a finished house to change its whole roof.",
	"Les murs sont fermés ! Remplace un mur par une porte pour finir la maison.": "The walls are closed! Replace a wall with a door to finish the house.", "Maison finie ! Sol à niveau, plancher et toit offerts. L’outil Toit change sa forme et sa matière.": "House finished! Level ground, free floor and roof. The Roof tool changes its shape and material.",
	"Il faut une maison finie : des murs fermés et une porte.": "You need a finished house: closed walls and a door.", "Un étage de plus ! Pose un escalier à l’intérieur pour y monter.": "One more storey! Place stairs inside to go up.", "Il faut un étage au-dessus et devant : ajoute-le avec l’outil Étage.": "It needs a storey above and ahead: add one with the Upper floor tool.",
	"Il faut de la place au pied, et à l’étage au-dessus et devant.": "It needs room at its foot, and upstairs above and ahead.", "Impossible de construire ici.": "You can’t build here.",
	"Il faut un plancher dessous.": "It needs a floor underneath.", "Continue depuis un plancher voisin.": "Extend from a neighbouring floor.", "La maison est déjà assez haute.": "The house is tall enough already.",
	"prix de ses murs": "price of its walls", " par case": " per square",
	"Forme": "Shape", "Quatre pans": "Four slopes", "Deux pans": "Two slopes", "Deux pans, tourné": "Two slopes, turned", "Toit plat": "Flat roof", "Sans toit": "No roof",
	"Bâtis une vraie maison : un toit et un escalier": "Build a proper house: a roof and stairs",
	# établis et recettes
	"Forge": "Forge", "Armurerie": "Armoury", "Magie": "Magic", "Table de magie": "Magic table", "Armes et outils": "Weapons and tools", "Armures et équipements": "Armour and equipment", "Sorts, potions et pierres": "Spells, potions and stones",
	"Bâton": "Staff", "Hache": "Axe", "Pioche": "Pickaxe", "Plastron de bois": "Wooden breastplate", "Plastron de pierre": "Stone breastplate", "Casque de bois": "Wooden helmet", "Casque du sanglier": "Boar helmet", "Sabots de marche": "Walking clogs", "Bâton de fée": "Fairy staff", "Potion de soin": "Healing potion", "Pierre de retour": "Homeward stone",
	"2 dégâts par coup": "2 damage per hit", "3 dégâts par coup": "3 damage per hit", "Coupe plus vite, 1 bois de plus par arbre": "Chops faster, 1 extra wood per tree", "Casse plus vite, 1 pierre de plus par rocher": "Breaks faster, 1 extra stone per rock", "Évite un quart des dégâts": "Avoids a quarter of damage", "Évite 40 % des dégâts": "Avoids 40% of damage", "Évite 10 % des dégâts": "Avoids 10% of damage", "Évite 20 % des dégâts": "Avoids 20% of damage", "Marche 12 % plus vite": "Walk 12% faster", "Lance un trait magique de loin, 3 dégâts": "Casts a magic bolt from afar, 3 damage", "Rend tous les cœurs": "Restores all hearts", "Ramène à la maison, même depuis un donjon": "Takes you home, even from a dungeon",
	"%s : c’est fabriqué !": "%s crafted!", "Déjà à toi : ": "Already yours: ", "Touche l’établi pour fabriquer.": "Tap the workbench to craft.", "Équipement": "Equipment", "Utiliser": "Use", "Paré !": "Blocked!", "Tu es déjà en pleine forme.": "You’re already in top shape.", "Tous tes cœurs sont revenus.": "All your hearts are back.", "Te revoilà à la maison.": "Home again.",
	"Pour en fabriquer, construis une forge, une armurerie ou une table de magie (barre du bas), puis touche-la.": "To craft more, build a forge, an armoury or a magic table (bottom bar), then tap it.",
	# créatures, lieux, temps
	"Korrigan": "Korrigan", "Feu follet": "Will-o’-the-wisp", "Kobold": "Kobold", "Nachtkrapp": "Nachtkrapp", "Twrch Trwyth, le sanglier maudit": "Twrch Trwyth, the cursed boar",
	"La Clairière celte": "The Celtic Glade", "La Forêt-Noire": "The Black Forest", "Beau temps": "Clear", "Nuageux": "Cloudy", "Pluie": "Rain", "Orage": "Storm",
	# objectifs
	"Coupe des arbres : 8 bois": "Chop trees: 8 wood", "Laboure la terre avec la houe": "Till the soil with the hoe", "Sème 3 graines de navet": "Sow 3 turnip seeds", "Construis 4 murs pour ta maison": "Build 4 walls for your home", "Pose un feu : les monstres le craignent": "Place a fire: monsters fear it", "Pose un lit, puis touche-le pour dormir": "Place a bed, then tap it to sleep", "Pose une forge, touche-la et forge l’épée de pierre": "Place a forge, tap it and forge the stone sword", "Construis l’armurerie et la table de magie": "Build the armoury and the magic table", "Récolte 3 navets mûrs": "Harvest 3 ripe turnips", "Offre 3 navets à l’autel des menhirs (vois la carte)": "Offer 3 turnips at the standing stones (see the map)", "Ouvre le coffre d’un donjon (vois la carte)": "Open a dungeon chest (see the map)", "Bats Twrch Trwyth, le sanglier maudit": "Defeat Twrch Trwyth, the cursed boar", "Les ronces du nord sont ouvertes : explore !": "The northern brambles are open: explore!", "Prototype terminé. Ton village t’attend !": "Prototype complete. Your village awaits!",
	"Objectif atteint !": "Goal reached!",
	# messages
	"Tu n’as pas faim.": "You’re not hungry.", "+2 cœurs": "+2 hearts", "Vaincu !": "Defeated!", "Pouf !": "Poof!",
	"Twrch Trwyth est apaisé. Au nord, les ronces s’ouvrent sur la Forêt-Noire.": "Twrch Trwyth is at peace. To the north, the brambles open onto the Black Forest.",
	"Ça pousse encore…": "Still growing…", "Bien dormi ! Un nouveau jour se lève.": "Well rested! A new day dawns.", "Tu te réveilleras ici si tu tombes au combat. La nuit, le lit mène au matin.": "You’ll wake up here if you fall in battle. At night, the bed takes you to morning.",
	"L’autel est silencieux.": "The altar is silent.", "L’autel réclame 3 navets en offrande.": "The altar asks for an offering of 3 turnips.", "La terre tremble… Twrch Trwyth arrive ! Esquive sa charge sur le côté.": "The ground shakes… Twrch Trwyth is coming! Sidestep its charge.",
	"La pierre murmure : « Le Roi des Aulnes t’attend dans une prochaine version. »": "The stone whispers: “The Erlking awaits you in a future version.”",
	"Trop loin.": "Too far.", "Pas dans l’eau !": "Not in the water!", "Impossible de labourer ici.": "You can’t till here.", "Laboure d’abord la terre avec la houe.": "Till the soil with the hoe first.", "La place est prise.": "Something’s already there.", "C’est un champ.": "That’s a field.", "Il manque : ": "Missing: ", "Recule un peu.": "Step back a little.",
	"Aïe ! Tu te réveilles bientôt au village. Tu ne perds rien.": "Ouch! You’ll wake up in the village soon. You lose nothing.",
	"Glisse le pouce à gauche pour marcher. Le gros bouton coupe, frappe et construit.": "Slide your thumb on the left to walk. The big button chops, strikes and builds.",
	"Tumulus des korrigans": "Korrigan Barrow", "Mine des kobolds": "Kobold Mine", "%s. Trouve le coffre, puis reviens par la porte claire.": "%s. Find the chest, then come back through the bright door.", "Un passage sous la colline ! Frappe l’entrée pour descendre.": "A passage under the hill! Strike the entrance to go down.",
	"Des monstres gardent le coffre : chasse-les d’abord.": "Monsters guard the chest: chase them off first.", "Un trésor ! Le coffre se remplira de nouveau dans quelques jours.": "Treasure! The chest will fill up again in a few days.", "On ne construit pas sous terre.": "You can’t build underground.",
	# mondes et carte
	"Monde : %s": "World: %s", "Code de ce monde : %s": "This world’s code: %s", "Copier le code": "Copy the code", "Code copié. Un copain qui l’écrit aura la même île.": "Code copied. A friend who types it gets the same island.", "Tes mondes": "Your worlds", "Trois mots suffisent pour recréer la même île, avec ses donjons. Tes autres mondes sont gardés.": "Three words recreate the same island, dungeons included. Your other worlds are kept.",
	"Code : trois mots": "Code: three words", "Aller dans ce monde": "Go to this world", "Nouveau monde au hasard": "New random world", "Retour": "Back", "Ce monde n’a pas pu être ouvert. Rien n’est perdu.": "That world couldn’t be opened. Nothing is lost.", "Un code de monde s’écrit en trois mots.": "A world code is three words.", "Mot inconnu : « %s ». Peut-être « %s » ?": "Unknown word: “%s”. Did you mean “%s”?",
	"Ma zone": "My area", "Le monde": "The world", "Un doigt déplace la carte, deux doigts zooment.": "One finger moves the map, two fingers zoom.", "Jaune : village. Rose : autel. Violet : donjons. Cercle blanc : toi et tes copains.": "Yellow: village. Pink: altar. Purple: dungeons. White ring: you and your friends.",
	# compétences et pouvoirs
	"Forme du sanglier": "Boar form", "Pouvoir": "Power", "Une seule transformation à la fois.": "One transformation at a time.", "Compétences": "Skills", "Elles montent quand tu les pratiques.": "They grow as you practise them.", "%s : niveau %d": "%s: level %d", "À bout de souffle": "Out of breath",
	"Bûcheron": "Woodcutter", "Fermier": "Farmer", "Épéiste": "Swordfighter", "Bâtisseur": "Builder", "Coureur": "Runner",
	"Arbres et rochers donnent parfois plus": "Trees and rocks sometimes give more", "Les récoltes donnent parfois plus": "Harvests sometimes give more", "Certains coups frappent deux fois plus fort": "Some strikes hit twice as hard", "Construit de plus loin": "Builds from farther away", "Plus vite, avec plus d’endurance": "Faster, with more stamina",
	"Touche la tête de sanglier pour te transformer": "Tap the boar’s head to transform", "Son pouvoir est à toi ! Touche la tête de sanglier pour te transformer, puis le gros bouton pour charger.": "Its power is yours! Tap the boar’s head to transform, then the big button to charge.",
	# menus
	"Le jour, cultive et bâtis ton village. La nuit, le folklore se réveille.": "By day, farm and build your village. By night, folklore awakens.", "Ton prénom": "Your name", "Jouer seul": "Play solo", "Avec des copains, sur le même Wi-Fi": "With friends, on the same Wi-Fi", "Nom du village (ou adresse)": "Village name (or address)", "Héberger": "Host", "Rejoindre": "Join",
	"Mon sac": "My bag", "Vide pour l’instant.": "Empty for now.", "Partie": "Game", "Village « %s »%s": "Village “%s”%s", "\nAdresse pour tes copains : ": "\nAddress for your friends: ",
	"Économie de batterie : oui, 30 images/s": "Battery saver: on, 30 fps", "Économie de batterie : non, 60 images/s": "Battery saver: off, 60 fps", "Qualité d’image : %d/4": "Image quality: %d/4", "Sons : coupés": "Sound: off", "Sons : activés": "Sound: on", "Ambiance : %d %%": "Ambience: %d%%", "Bruitages : %d %%": "Sound effects: %d%%", "Retour à l’accueil": "Back to title", "Fermer": "Close",
	"Menu": "Menu", "Reprendre": "Resume", "Sauvegarder": "Save", "Sauvegarder et quitter": "Save and quit", "Ou appuie encore sur retour pour quitter.": "Or press back again to quit.", "Appuie encore sur retour pour quitter.": "Press back again to quit.", "Partie sauvegardée.": "Game saved.", "La sauvegarde a échoué. Vérifie la place libre du téléphone.": "Saving failed. Check your phone’s free space.",
	# à plusieurs
	" · %d joueurs": " · %d players", "Promeneur": "Stroller", "%s est rentré à la maison.": "%s went home.", "%s arrive au village !": "%s arrives in the village!", "Bienvenue au village « %s » !": "Welcome to the village “%s”!",
	"Impossible de joindre ce village.": "Couldn’t reach that village.", "L’hébergeur a fermé le village.": "The host closed the village.", "Village introuvable sur ce Wi-Fi. Vérifie le nom, ou écris l’adresse affichée chez l’hébergeur.": "Village not found on this Wi-Fi. Check the name, or type the address shown on the host’s phone.",
	"Village trouvé, on arrive…": "Village found, on our way…", "Choisis un nom de village d’au moins 3 lettres.": "Choose a village name with at least 3 letters.", "Impossible d’ouvrir le village sur ce téléphone.": "Couldn’t open the village on this phone.", "Village ouvert ! Tes copains, sur le même Wi-Fi, touchent Rejoindre avec ce nom.": "Village open! Friends on the same Wi-Fi tap Join with this name.",
	"Écris le nom du village à rejoindre.": "Type the name of the village to join.", "Recherche du village…": "Looking for the village…", "Recherche impossible sur ce réseau.": "Can’t search on this network.", "Vos versions du jeu sont différentes. Mettez le jeu à jour.": "Your game versions differ. Please update the game.", "Le monde reçu est abîmé. Réessaie.": "The received world is damaged. Try again.",
}
