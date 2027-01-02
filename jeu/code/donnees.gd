class_name Donnees
## TOUT LE CONTENU DU JEU. Ajouter un monstre, un objet ou une culture = ajouter une ligne ici. Distances en cases, temps en secondes.

const JOUR := 300.0   ## durée d'un cycle ; la nuit commence à NUIT
## Rapidité du jour et de la nuit, réglée par l'hôte et sauvée avec le monde (le numéro : ajouter à la fin) : [nom, secondes du monde par seconde]. Cultures, animaux, météo et événements suivent l'heure du monde
## Niveaux de zoom : nom, recul de la caméra
const ZOOMS := [["Zoom : très près", .7], ["Zoom : près", .85], ["Zoom : normal", 1.0], ["Zoom : loin", 1.2], ["Zoom : très loin", 1.4]]
const RYTHMES := [["Jour et nuit : normal, 5 min", 1.0], ["Jour et nuit : lent, 10 min", .5], ["Jour et nuit : très lent, 20 min", .25], ["Jour et nuit : rapide, 2 min 30", 2.0]]
const NUIT := 200.0
## Difficulté d'un monde, choisie par l'hôte ; c'est la clé qui est sauvée, l'ordre ici est celui du menu. Parts de la normale : pv, dmg, nombre, vif (rapidité entre deux attaques) des ennemis, cout (ce qu'il faut pour fabriquer), repos (guérison toute seule). butin = chance qu'un monstre donne le double
const DIFFICULTES := {
	"tres_facile": {"n": "Très facile", "pv": .6, "dmg": .5, "nombre": .6, "vif": .8, "cout": .5, "repos": 2.0, "butin": 0.0},
	"facile": {"n": "Facile", "pv": .8, "dmg": .75, "nombre": .8, "vif": .9, "cout": .75, "repos": 1.5, "butin": 0.0},
	"normal": {"n": "Normale", "pv": 1.0, "dmg": 1.0, "nombre": 1.0, "vif": 1.0, "cout": 1.0, "repos": 1.0, "butin": 0.0},
	"difficile": {"n": "Difficile", "pv": 1.3, "dmg": 1.35, "nombre": 1.2, "vif": 1.1, "cout": 1.25, "repos": .6, "butin": .25},
	"tres_difficile": {"n": "Très difficile", "pv": 1.6, "dmg": 1.75, "nombre": 1.4, "vif": 1.25, "cout": 1.5, "repos": .3, "butin": .5},
}
const POUSSE := 25.0   ## secondes par stade de culture (3 stades)

const ITEMS := {
	"bois": "Bois",
	"pierre": "Pierre",
	"graine": "Graines de navet",
	"navet": "Navet",
	"poudre": "Poudre de fée",
	"corne": "Bougie de kobold",
	"defense": "Défense de Twrch Trwyth",
	"potion": "Potion de soin",
	"retour": "Pierre de retour",
	"oeuf": "Œuf",
	"lait": "Lait",
	"laine": "Laine",
	"gibier": "Gibier",
	"champignon": "Champignon",
	"girolle": "Girolle",
	"cepe": "Cèpe",
	"luisant": "Luisant",
	"oreille": "Oreille de korrigan",
	"petale": "Pétales",
	"flamme": "Flamme de follet",
	"queue": "Queue de kobold",
	"aile": "Aile de nachtkrapp",
	"aulne": "Bois d’aulne",
	"myrtille": "Myrtilles",
	"cloche": "Cloche du Krampus",
	"couronne": "Couronne du Roi des Aulnes",
	"roseau": "Roseau",
	"canneberge": "Canneberges",
	"plume": "Plume de grue",
	"tasse": "Tasse du Vodianoï",
	"pilon": "Pilon de Baba Yaga",
	"givre": "Cristal de givre",
	"plaquebiere": "Plaquebières",
	"ramure": "Bois de renne",
	"collier": "Collier de Garm",
	"ecaille": "Écaille de Nidhogg",
	"etoile": "Éclat d’étoile",
	"navet_grille": "Navet grillé",
	"champignon_grille": "Champignons grillés",
	"gibier_grille": "Gibier grillé",
	"tourte": "Tourte au gibier rapide",
	"soupe": "Soupe de navet",
	"ragout": "Ragoût de gibier",
	"omelette": "Omelette aux champignons",
	"crepes": "Crêpes",
	"oreilles": "Oreilles croustillantes",
	"queue_rotie": "Queue rôtie",
	"aile_flambee": "Aile flambée",
	"tarte": "Tarte aux myrtilles",
	"kissel": "Kissel aux canneberges",
	"philtre": "Philtre de légèreté",
	"creme": "Crème aux plaquebières",
	"poelee": "Poêlée forestière",
	"veloute": "Velouté de cèpes",
	"brochette": "Brochette aux girolles",
	"luisante": "Soupe luisante",
	"carte": "Carte au trésor",
	"torque": "Torque d’or",
	"coucou": "Coucou sculpté",
	"matriochka": "Matriochka",
	"corne_boire": "Corne à boire",
	"gland": "Glands",
}
## Ce qu'on peut porter sur soi de chaque objet ; le reste va dans un coffre. Une ancienne partie garde ce qu'elle avait en plus
const SAC := {"bois": 50, "pierre": 50, "gland": 1000000}
const SAC_RESTE := 10
const PORTEE_COFFRE := 10.0   ## à moins de ces cases, ce que contient un coffre compte comme dans le sac
## Argent : des glands. C'est un objet comme un autre (P.inv.gland), sans limite, qui ne se range pas au coffre.
## Ce que vaut un objet, en glands ; ce qui se fabrique vaut le prix de ses ingrédients (Jeu.valeur_de). Ce qui n'est pas ici ne se vend pas
const MONNAIE := "gland"
const VALEURS := {"bois": 1, "pierre": 1, "graine": 1, "petale": 2, "navet": 3, "champignon": 3, "roseau": 2, "myrtille": 2, "canneberge": 2, "plaquebiere": 3, "oreille": 3, "oeuf": 4, "girolle": 4, "aulne": 4, "poudre": 4, "lait": 5, "laine": 5, "gibier": 5, "cepe": 5, "luisant": 5, "queue": 5, "corne": 6, "flamme": 6, "aile": 6, "givre": 6, "plume": 8, "ramure": 10, "etoile": 10, "carte": 15}
const VENTE := 2         ## un marchand vend deux fois plus cher qu'il n'achète
const FACON := 1.25      ## ce que le travail ajoute au prix d'un plat ou d'une potion
const REPRISE := .35     ## part du prix rendue pour une pièce d'équipement neuve ; moins si elle est usée
## Modèle d'un objet quand il ne s'appelle pas « i_… »
const IMAGES := {"pierre": "gravats", "navet": "navet3", "champignon": "champi", "girolle": "girolle", "cepe": "cepe", "luisant": "luisant", "torque": "torque", "coucou": "coucou", "matriochka": "matriochka", "corne_boire": "corne_boire"}
## Champignons qui poussent : [objet cueilli, ce qui reste après la cueillette]. Ils se posent aussi devant chez soi (TOOLS) ; le marteau les enlève pour de bon
## Fleurs à planter (TOOLS) : cueillies, il reste une pousse (TIGES) qui refleurit. Les trois du milieu forment aussi les champs de la prairie, belle est un buisson qui s'ouvre la nuit (decor.gdshader)
const FLEURS := ["jonquille", "tulipe", "renoncule", "pivoine", "amaryllis", "lys", "orchidee", "iris", "marguerite", "coquelicot", "bleuet", "belle"]
const TIGES := ["tige_jonquille", "tige_tulipe", "tige_renoncule", "tige_pivoine", "tige_amaryllis", "tige_lys", "tige_orchidee", "tige_iris", "tige_marguerite", "tige_coquelicot", "tige_bleuet", "tige_belle"]
const PRES := ["marguerite", "coquelicot", "bleuet"]
const RASES := ["", "herbe", "fleur", "tonte"] + PRES   ## décor si bas qu'un événement peut se poser dessus
const GERME := 90.0   ## secondes avant la première fleur
const CHAMPIS := {"champi": ["champignon", "mousse"], "girolle": ["girolle", "mousse2"], "bolet": ["cepe", "mousse3"], "luisant": ["luisant", "mousse4"]}
## Objets à utiliser depuis le sac : l'effet est dans Jeu.utiliser_objet()
const USAGES := ["potion", "retour", "navet_grille", "champignon_grille", "gibier_grille", "soupe", "ragout", "omelette", "crepes", "oreilles", "queue_rotie", "aile_flambee", "tarte", "kissel", "philtre", "creme", "tourte", "poelee", "veloute", "brochette", "luisante", "carte"]   ## les ingrédients crus ne se mangent pas
## Plats : un seul effet à la fois, pendant t secondes (sans t : il nourrit, sans rien changer d'autre). pv = points de vie rendus tout de suite, max = points de vie en plus tant que l'effet dure, vite, pare, force, souffle = bonus, vie = secondes entre deux fois SOIN points de vie, lueur = le joueur éclaire plus loin la nuit et sous terre
const SOIN := 10
const PLATS := {
	"navet_grille": {"pv": 40}, "champignon_grille": {"pv": 30}, "gibier_grille": {"pv": 60},
	"soupe": {"pv": 60, "max": 20, "t": 300.0, "souffle": 40}, "ragout": {"pv": 80, "max": 30, "t": 300.0, "force": 1}, "omelette": {"pv": 60, "max": 20, "t": 300.0, "vite": .15}, "crepes": {"pv": 40, "max": 20, "t": 300.0, "vie": 12.0},
	"oreilles": {"pv": 40, "max": 20, "t": 300.0, "pare": .2}, "queue_rotie": {"pv": 80, "max": 30, "t": 300.0, "force": 1, "pare": .1}, "aile_flambee": {"pv": 60, "max": 30, "t": 300.0, "vite": .15, "souffle": 30},
	"tarte": {"pv": 80, "max": 30, "t": 300.0, "pare": .15, "vie": 20.0},
	"kissel": {"pv": 60, "max": 30, "t": 300.0, "force": 1, "souffle": 30}, "philtre": {"pv": 0, "t": 300.0, "vite": .25, "souffle": 40},
	"creme": {"pv": 80, "max": 40, "t": 300.0, "vie": 12.0, "souffle": 30},
	"poelee": {"pv": 60, "max": 20, "t": 300.0, "vite": .1, "pare": .1}, "veloute": {"pv": 80, "max": 30, "t": 300.0, "pare": .1, "vie": 15.0}, "brochette": {"pv": 80, "max": 30, "t": 300.0, "force": 1, "vite": .1}, "luisante": {"pv": 40, "max": 20, "t": 300.0, "souffle": 30, "lueur": 1},
	# la tourte du marchand : un de ces effets, au hasard ; d = ce qu'on en pense
	"tourte_vite": {"pv": 40, "t": 180.0, "vite": .3, "d": "Le gibier était vraiment rapide. Toi aussi, maintenant."},
	"tourte_force": {"pv": 60, "t": 180.0, "force": 1, "d": "Elle est très bonne. C’est presque inquiétant."},
	"tourte_vie": {"pv": 20, "t": 180.0, "vie": 12.0, "d": "Elle n’a aucun goût. C’est ce qui pouvait arriver de mieux."},
	"tourte_lourde": {"pv": 40, "t": 90.0, "vite": -.25, "d": "Elle pèse sur l’estomac, et aussi sur les jambes."},
	"tourte_sabot": {"pv": -20, "t": 90.0, "souffle": -30, "d": "Il y avait un sabot. Au moins un."},
}
## Points de vie du joueur : base, puis gout pour chaque plat différent déjà goûté et niveau pour chaque niveau de compétence, pour toujours. Un plat en ajoute encore tant que son effet dure (Jeu.pv_max)
const VIE := {"base": 100, "gout": 3, "niveau": 1}
## Guérison toute seule : après « calme » secondes sans être blessé, points de vie par seconde, et près d'un feu (à moins de « pres » cases)
const REPOS := {"calme": 8.0, "seul": .5, "feu": 3.0, "pres": 3.3}
## Plats qui comptent comme découvertes : ceux qui se préparent au feu ou à la cuisine
static func a_gouter() -> Array: return RECETTES.filter(func(r): return r.chez in ["feu", "cuisine"]).map(func(r): return r.donne[0])

## Objets posés sur la carte. hp = coups, drop = [objet, min, max], next = ce qui reste, regrow = [redevient, secondes]
## solid = bloque, mobSolid = bloque les monstres, built = construit par les joueurs, crop = culture, plein = occupe toute la case, tourne = regarde le joueur qui le pose
## Pour un objet construit, la date vaut teinte + 16 x quart de tour (voir Monde.teinte et Monde.quart)
const OBJ := {
	"arbre": {"solid": 1, "hp": 3, "drop": [["bois", 2, 3]], "next": "souche"},
	"sapin": {"solid": 1, "hp": 4, "drop": [["bois", 3, 5]], "next": "souche2"},
	"aulne": {"solid": 1, "hp": 4, "drop": [["aulne", 1, 2], ["bois", 1, 2]], "next": "souche3"},
	"souche": {"regrow": ["arbre", 240]},
	"souche2": {"regrow": ["sapin", 240]},
	"souche3": {"regrow": ["aulne", 300]},
	"rocher": {"solid": 1, "hp": 4, "drop": [["pierre", 2, 3]], "next": "gravats"},
	"gravats": {"regrow": ["rocher", 300]},
	"herbe": {"hp": 1, "drop": [["graine", 0, 1]], "next": "tonte"},
	"tonte": {"regrow": ["herbe", 150]},
	"menhir": {"solid": 1},
	"ronce": {"solid": 1},
	"portail": {"solid": 1},
	"rune": {"solid": 1},
	"portail2": {"solid": 1},
	"isba": {"solid": 1, "plein": 1},
	"isba_bord": {"solid": 1, "plein": 1},
	"isba_vide": {},
	"pieu": {"solid": 1},
	"nenuphar": {},
	"saule": {"solid": 1, "hp": 4, "drop": [["bois", 3, 4]], "next": "souche4"},
	"souche4": {"regrow": ["saule", 260]},
	"roseau": {"hp": 1, "drop": [["roseau", 1, 2]], "next": "roseau_nu"},
	"roseau_nu": {"regrow": ["roseau", 200]},
	"canneberge": {"hp": 1, "drop": [["canneberge", 1, 3]], "next": "canneberge_nu"},
	"canneberge_nu": {"regrow": ["canneberge", 240]},
	"epicea": {"solid": 1, "hp": 4, "drop": [["bois", 3, 5]], "next": "souche5"},
	"souche5": {"regrow": ["epicea", 260]},
	"bouleau": {"solid": 1, "hp": 3, "drop": [["bois", 2, 4]], "next": "souche6"},
	"souche6": {"regrow": ["bouleau", 240]},
	"cristal": {"solid": 1, "hp": 4, "drop": [["givre", 1, 2]], "next": "eclats_givre"},
	"eclats_givre": {"regrow": ["cristal", 320]},
	"plaquebiere": {"hp": 1, "drop": [["plaquebiere", 1, 3]], "next": "plaquebiere_nu"},
	"plaquebiere_nu": {"regrow": ["plaquebiere", 240]},
	"pic": {"solid": 1, "plein": 1},
	"cairn": {"solid": 1},
	"bonhomme": {"solid": 1},
	"troll_pierre": {"solid": 1, "hp": 5, "drop": [["pierre", 4, 6]], "next": ""},
	"ygg": {"solid": 1, "plein": 1},
	"ygg_bord": {"solid": 1, "plein": 1},
	"drakkar": {"solid": 1, "plein": 1},
	"drakkar_bord": {"solid": 1, "plein": 1},
	"autel": {"solid": 1},
	"entree": {"solid": 1},
	"sortie": {"solid": 1},
	"paroi": {"solid": 1},
	"coffre": {"solid": 1},
	"malle": {"solid": 1, "tourne": 1},
	"malle_ouverte": {"solid": 1, "tourne": 1, "regrow": ["malle", 900]},
	"coffre_ouvert": {"solid": 1, "regrow": ["coffre", 900]},
	"coffret": {"solid": 1},
	"coffret_ouvert": {"solid": 1, "regrow": ["coffret", 900]},
	"coffre_mousse": {"solid": 1},
	"coffre_mousse_ouvert": {"solid": 1, "regrow": ["", 150]},
	"coffre_terre": {"solid": 1},
	"coffre_terre_ouvert": {"solid": 1, "regrow": ["", 150]},
	"jarre": {"solid": 1, "hp": 1, "drop": [["poudre", 0, 1], ["pierre", 0, 2], ["graine", 0, 2]], "next": "tessons"},
	"tessons": {"regrow": ["jarre", 900]},
	"fissure": {"solid": 1, "hp": 6, "drop": [["pierre", 2, 4]], "next": ""},
	"torque": {"solid": 1, "built": "torque"},
	"coucou": {"solid": 1, "built": "coucou", "tourne": 1},
	"matriochka": {"solid": 1, "built": "matriochka", "tourne": 1},
	"corne_boire": {"solid": 1, "built": "corne_boire", "tourne": 1},
	"fleur": {"hp": 1, "drop": [["petale", 1, 2]], "next": "tige"},
	"tige": {"regrow": ["fleur", 240]},
	"jonquille": {"hp": 1, "drop": [["petale", 1, 1]], "next": "tige_jonquille"},
	"tige_jonquille": {"regrow": ["jonquille", 240]},
	"tulipe": {"hp": 1, "drop": [["petale", 1, 1]], "next": "tige_tulipe"},
	"tige_tulipe": {"regrow": ["tulipe", 240]},
	"renoncule": {"hp": 1, "drop": [["petale", 1, 1]], "next": "tige_renoncule"},
	"tige_renoncule": {"regrow": ["renoncule", 240]},
	"pivoine": {"hp": 1, "drop": [["petale", 1, 1]], "next": "tige_pivoine"},
	"tige_pivoine": {"regrow": ["pivoine", 240]},
	"amaryllis": {"hp": 1, "drop": [["petale", 1, 1]], "next": "tige_amaryllis"},
	"tige_amaryllis": {"regrow": ["amaryllis", 240]},
	"lys": {"hp": 1, "drop": [["petale", 1, 1]], "next": "tige_lys"},
	"tige_lys": {"regrow": ["lys", 240]},
	"orchidee": {"hp": 1, "drop": [["petale", 1, 1]], "next": "tige_orchidee"},
	"tige_orchidee": {"regrow": ["orchidee", 240]},
	"iris": {"hp": 1, "drop": [["petale", 1, 1]], "next": "tige_iris"},
	"tige_iris": {"regrow": ["iris", 240]},
	"marguerite": {"hp": 1, "drop": [["petale", 0, 1]], "next": "tige_marguerite"},
	"tige_marguerite": {"regrow": ["marguerite", 240]},
	"coquelicot": {"hp": 1, "drop": [["petale", 0, 1]], "next": "tige_coquelicot"},
	"tige_coquelicot": {"regrow": ["coquelicot", 240]},
	"bleuet": {"hp": 1, "drop": [["petale", 0, 1]], "next": "tige_bleuet"},
	"tige_bleuet": {"regrow": ["bleuet", 240]},
	"belle": {"hp": 1, "drop": [["petale", 1, 1]], "next": "tige_belle"},
	"tige_belle": {"regrow": ["belle", 240]},
	"champi": {"hp": 1, "drop": [["champignon", 1, 1]], "next": "mousse"},
	"mousse": {"regrow": ["champi", 300]},
	"girolle": {"hp": 1, "drop": [["girolle", 1, 1]], "next": "mousse2"},
	"mousse2": {"regrow": ["girolle", 300]},
	"bolet": {"hp": 1, "drop": [["cepe", 1, 1]], "next": "mousse3"},
	"mousse3": {"regrow": ["bolet", 360]},
	"luisant": {"hp": 1, "drop": [["luisant", 1, 1]], "next": "mousse4"},
	"mousse4": {"regrow": ["luisant", 300]},
	"myrtillier": {"hp": 1, "drop": [["myrtille", 1, 3]], "next": "myrtillier_nu"},
	"myrtillier_nu": {"regrow": ["myrtillier", 240]},
	"navet": {"crop": 1},
	"etoile": {"hp": 1, "drop": [["etoile", 1, 1]], "next": "", "regrow": ["", 150]},
	"cepe": {"hp": 1, "drop": [["cepe", 1, 2]], "next": "", "regrow": ["", 220]},
	"branche": {"hp": 1, "drop": [["bois", 1, 3]], "next": "", "regrow": ["", 220]},
	"palissade": {"solid": 1, "plein": 1, "tourne": 1},
	"porche": {"mobSolid": 1, "tourne": 1},
	"seuil": {"mobSolid": 1},
	"etal": {"solid": 1, "plein": 1, "tourne": 1},
	"etal2": {"solid": 1, "plein": 1, "tourne": 1},
	"etal_armes": {"solid": 1, "plein": 1, "tourne": 1},
	"etal_armures": {"solid": 1, "plein": 1, "tourne": 1},
	"etal_habits": {"solid": 1, "plein": 1, "tourne": 1},
	"etal_epices": {"solid": 1, "plein": 1, "tourne": 1},
	"comptoir": {"solid": 1, "plein": 1, "tourne": 1},
	"rempart": {"solid": 1, "plein": 1, "tourne": 1},
	"fontaine": {"solid": 1, "plein": 1},
	"tableau": {"solid": 1, "built": "tableau", "tourne": 1},
	"pont": {"regrow": ["", 900]},
	"astre": {"solid": 1, "built": "astre"},
	"mur": {"solid": 1, "built": "mur", "plein": 1},
	"fenetre": {"solid": 1, "built": "fenetre"},
	"porte": {"built": "porte", "mobSolid": 1},
	"escalier": {"built": "escalier", "mobSolid": 1, "tourne": 1},
	"tremie": {},
	"socle": {},
	"toit": {"built": "toit"},
	"table": {"solid": 1, "built": "table"},
	"chaise": {"solid": 1, "built": "chaise", "tourne": 1},
	"etagere": {"solid": 1, "built": "etagere", "tourne": 1},
	"cheminee": {"solid": 1, "built": "cheminee", "light": 120, "tourne": 1},
	"bahut": {"solid": 1, "built": "bahut", "tourne": 1},
	"pose": {},   # objets posés par terre : leur contenu est dans Monde.reserves, comme celui d'un coffre
	"plante": {"solid": 1, "built": "plante"},
	"lanterne": {"solid": 1, "built": "lanterne"},
	"lampion": {"solid": 1, "built": "lampion"},
	"tabouret": {"solid": 1, "built": "tabouret"},
	"banniere": {"solid": 1, "built": "banniere", "tourne": 1},
	"trophee": {"solid": 1, "built": "trophee", "tourne": 1},
	"lit": {"solid": 1, "built": "lit", "tourne": 1},
	"feu": {"solid": 1, "built": "feu", "light": 120},
	"cloture": {"solid": 1, "built": "cloture"},
	"portillon": {"built": "portillon", "mobSolid": 1},
	"coussin": {"built": "coussin"},
	"forge": {"solid": 1, "built": "forge"},
	"armurerie": {"solid": 1, "built": "armurerie"},
	"magie": {"solid": 1, "built": "magie"},
	"cuisine": {"solid": 1, "built": "cuisine"},
	"metier": {"solid": 1, "built": "metier"},
	"passage": {"solid": 1, "built": "passage", "tourne": 1},
}

## Choix de matière ou de couleur. n = nom, c = couleurs des pièces $a, $b, $c du modèle, cost = prix si différent. 16 choix au plus, et toujours ajouter à la fin : c'est le numéro qui est sauvé.
const TEINTES := {
	"murs": [{"n": "Bois", "c": ["#b97a4e", "#a96d44", "#e6b680"]}, {"n": "Pierre", "c": ["#9b9db3", "#a9abc0", "#c9cbdb"], "cost": {"pierre": 2}}, {"n": "Colombage", "c": ["#8a5a42", "#f3e6cf", "#8a5a42"], "cost": {"bois": 1, "pierre": 1}},
		{"n": "Rouge", "c": ["#a8453f", "#b9514a", "#f3e6cf"]}, {"n": "Bleu", "c": ["#4f7fa8", "#5c8db6", "#f3e6cf"]}, {"n": "Vert", "c": ["#5f8f6a", "#6c9d77", "#f3e6cf"]}, {"n": "Jaune", "c": ["#dba544", "#e6b352", "#f3e6cf"]}],
	"portes": [{"n": "Turquoise", "c": ["#4fa3a5"]}, {"n": "Rouge", "c": ["#c9504c"]}, {"n": "Bleu", "c": ["#4a74b0"]}, {"n": "Vert", "c": ["#5c9a5f"]}, {"n": "Jaune", "c": ["#e8b548"]}, {"n": "Violet", "c": ["#8a63c9"]}],
	"sols": [{"n": "Bois", "c": ["#d9a873", "#b98454"]}, {"n": "Pierre", "c": ["#a9abc0", "#8c8ea6"], "cost": {"pierre": 1}}, {"n": "Bois sombre", "c": ["#8f6146", "#6f4936"]}, {"n": "Bois clair", "c": ["#efdcbc", "#d3ba92"]}],
	"toits": [{"n": "Chaume", "c": ["#e0bd6a"]}, {"n": "Gazon", "c": ["#7fb45a"]}, {"n": "Tuile", "c": ["#cf6a4c"], "cost": {"pierre": 1}}, {"n": "Ardoise", "c": ["#66749a"], "cost": {"pierre": 1}}],
	"tissus": [{"n": "Rouge", "c": ["#d9576a", "#ffd9b8"]}, {"n": "Bleu", "c": ["#4b8fc0", "#e3f1ff"]}, {"n": "Vert", "c": ["#5a9f72", "#eaf5d2"]}, {"n": "Jaune", "c": ["#eab04a", "#fff3cf"]}, {"n": "Violet", "c": ["#8b6cc7", "#eadfff"]}, {"n": "Crème", "c": ["#f2e4cb", "#c98f6a"]}],
	"passages": [{"n": "Violet", "c": ["#b18cff", "#e3d4ff"]}, {"n": "Bleu", "c": ["#5fb4f0", "#d3ecff"]}, {"n": "Vert", "c": ["#6fd08a", "#d8f7df"]}, {"n": "Jaune", "c": ["#ffc94d", "#fff0c4"]}, {"n": "Rouge", "c": ["#ff7a86", "#ffdbde"]}, {"n": "Turquoise", "c": ["#4fd0c4", "#d2f7f3"]}],
	"trophees": [{"n": "Korrigan", "c": ["#b5484f"], "cost": {"bois": 2, "poudre": 4}}, {"n": "Kobold", "c": ["#8fa8c9"], "cost": {"bois": 2, "corne": 1}}, {"n": "Sanglier", "c": ["#9a6a74"], "cost": {"bois": 2, "defense": 1}}, {"n": "Krampus", "c": ["#6d5057"], "cost": {"aulne": 2, "cloche": 1}}, {"n": "Roi des Aulnes", "c": ["#ffd166"], "cost": {"aulne": 2, "couronne": 1}}, {"n": "Vodianoï", "c": ["#5f9a6a"], "cost": {"roseau": 3, "tasse": 1}}, {"n": "Baba Yaga", "c": ["#8a5a42"], "cost": {"roseau": 3, "pilon": 1}}, {"n": "Garm", "c": ["#4f5878"], "cost": {"bois": 2, "collier": 1}}, {"n": "Nidhogg", "c": ["#7fc8e0"], "cost": {"bois": 2, "ecaille": 1}}],
}
## Pièces posées sur un bord de case (voir Monde.arete) : elles se remplacent l'une l'autre sans rien démonter
const PAROIS := ["mur", "fenetre", "porte"]
## Posées sur les bords elles aussi, mais elles ne ferment pas une maison : on voit et on frappe par-dessus
const CLOTURES := ["cloture", "portillon"]
const BORDS := PAROIS + CLOTURES
## Onglets du menu Bâtir (« cat » des pièces), et l'icône de chacun
const RAYONS := {"maison": "Maison", "meuble": "Meubles", "deco": "Déco", "jardin": "Jardin", "atelier": "Ateliers"}
const ICONES_RAYONS := {"maison": "batir", "meuble": "lit", "deco": "banniere", "jardin": "myrtillier", "atelier": "forge"}
const ETAGES := 2   ## étages au-dessus du rez-de-chaussée ; un toit peut encore se poser au-dessus
const PIECE_MAX := 200   ## cases d'une pièce fermée ; au-delà, ce n'est plus une maison
## Formes de toit, dans l'ordre du numéro sauvé ; la dernière l'enlève
const FORMES_TOIT := ["Quatre pans", "Deux pans", "Deux pans, tourné", "Toit plat", "Sans toit"]

## Outils, dans l'ordre. cost = prix de pose, si = équipement qu'il faut posséder pour la voir, put = objet posé, ground = sol posé
## dedans = se pose seulement dans une maison finie (Monde.dedans), dehors = seulement hors des maisons. cat = rangé dans le menu Bâtir (la barre ne montre que les derniers choisis), teintes = choix de matière, d = aide
const TOOLS := [
	{"id": "epee", "n": "Épée", "d": "La meilleure contre les monstres"},
	{"id": "gourdin", "n": "Gourdin", "d": "Arbres, rochers, monstres : il fait tout, mais lentement"},
	{"id": "hache", "n": "Hache", "d": "Coupe les arbres, et se défend bien"},
	{"id": "pioche", "n": "Pioche", "d": "Casse les rochers et les cristaux"},
	{"id": "houe", "n": "Houe", "d": "Laboure, puis sème, puis récolte"},
	{"id": "baton", "n": "Bâton", "si": "baton", "d": "Lance des sorts de loin"},
	{"id": "graine", "n": "Semer", "cost": {"graine": 1}, "put": "navet", "d": "Sème une graine dans la terre labourée"},
	{"id": "batir", "n": "Bâtir", "d": "Murs, meubles et ateliers"},
	{"id": "marteau", "n": "Démonter", "d": "Reprend ce que tu as construit"},
	{"id": "mur", "n": "Mur", "cat": "maison", "cost": {"bois": 2}, "put": "mur", "teintes": "murs", "d": "Il se pose entre deux cases. Ferme les murs avec une porte : la maison se finit toute seule."},
	{"id": "fenetre", "n": "Fenêtre", "cat": "maison", "cost": {"bois": 2}, "put": "fenetre", "teintes": "murs", "d": "Elle se pose entre deux cases, ou à la place d’un mur."},
	{"id": "porte", "n": "Porte", "cat": "maison", "cost": {"bois": 3}, "put": "porte", "teintes": "portes", "d": "Elle se pose entre deux cases, ou à la place d’un mur."},
	{"id": "sol", "n": "Plancher", "cat": "maison", "cost": {"bois": 1}, "ground": 1, "teintes": "sols"},
	{"id": "escalier", "n": "Escalier", "cat": "maison", "cost": {"bois": 6}, "put": "escalier", "d": "Il monte droit devant toi, vers l’étage."},
	{"id": "etage", "n": "Étage", "cat": "maison", "dessus": 1, "teintes": "sols", "d": "Vise une maison finie : elle gagne un étage entier, et le toit monte."},
	{"id": "toit", "n": "Toit", "cat": "maison", "cost": {"bois": 1}, "dessus": 1, "teintes": "toits", "d": "Vise une maison finie pour changer tout son toit."},
	{"id": "tapis", "n": "Tapis", "cat": "meuble", "cost": {"graine": 2}, "teintes": "tissus", "d": "Se pose sur un plancher, même sous un meuble."},
	{"id": "lit", "n": "Lit", "cat": "meuble", "cost": {"bois": 6}, "put": "lit", "teintes": "tissus"},
	{"id": "table", "n": "Table", "cat": "meuble", "cost": {"bois": 4}, "put": "table"},
	{"id": "chaise", "n": "Chaise", "cat": "meuble", "cost": {"bois": 2}, "put": "chaise", "teintes": "tissus"},
	{"id": "coussin", "n": "Coussin", "cat": "meuble", "cost": {"laine": 1}, "put": "coussin", "teintes": "tissus"},
	{"id": "etagere", "n": "Étagère", "cat": "meuble", "cost": {"bois": 5}, "put": "etagere"},
	{"id": "cheminee", "n": "Cheminée", "cat": "meuble", "cost": {"pierre": 12, "bois": 4}, "put": "cheminee", "dedans": 1, "d": "À poser dans une maison finie. Elle éclaire, et à côté tu guéris plus vite. On cuisine toujours dehors."},
	{"id": "bahut", "n": "Coffre", "cat": "meuble", "cost": {"bois": 8}, "put": "bahut", "dedans": 1, "d": "À poser dans une maison finie. Il garde tout, sans limite, et tes ateliers se servent dedans."},
	{"id": "plante", "n": "Plante", "cat": "deco", "cost": {"graine": 1, "pierre": 1}, "put": "plante"},
	{"id": "lanterne", "n": "Lanterne", "cat": "deco", "cost": {"bois": 1, "pierre": 1, "poudre": 1}, "put": "lanterne"},
	{"id": "astre", "n": "Lampe étoile", "cat": "deco", "cost": {"bois": 1, "etoile": 2}, "put": "astre", "d": "Elle brille toute la nuit. Les étoiles tombent certaines nuits."},
	{"id": "tabouret", "n": "Tabouret champignon", "cat": "meuble", "cost": {"bois": 1, "champignon": 2}, "put": "tabouret", "teintes": "tissus"},
	{"id": "lampion", "n": "Lampe champignon", "cat": "deco", "cost": {"bois": 1, "luisant": 3}, "put": "lampion", "d": "Elle brille toute la nuit, d’une lumière douce. Les luisants poussent dans le marais et sous terre."},
	{"id": "champi", "n": "Champignons", "cat": "jardin", "cost": {"champignon": 2}, "put": "champi", "d": "À poser devant chez toi. Cueillis, ils repoussent ; le marteau les enlève."},
	{"id": "girolle", "n": "Girolles", "cat": "jardin", "cost": {"girolle": 2}, "put": "girolle", "d": "À poser devant chez toi. On en trouve dans la Forêt-Noire."},
	{"id": "bolet", "n": "Cèpes", "cat": "jardin", "cost": {"cepe": 2}, "put": "bolet", "d": "À poser devant chez toi. On en trouve dans la Forêt-Noire, et partout le jour des cèpes."},
	{"id": "luisant", "n": "Luisants", "cat": "jardin", "cost": {"luisant": 2}, "put": "luisant", "d": "Ils brillent la nuit. On en trouve dans le marais et sous terre."},
	{"id": "banniere", "n": "Bannière", "cat": "deco", "cost": {"bois": 2, "graine": 2}, "put": "banniere", "teintes": "tissus"},
	{"id": "trophee", "n": "Trophée", "cat": "deco", "cost": {"bois": 2}, "put": "trophee", "teintes": "trophees"},
	{"id": "torque", "n": "Torque d’or", "cat": "deco", "cost": {"torque": 1}, "put": "torque", "d": "Un trésor de la Clairière celte. Une carte au trésor y mène ; on en trouve dans les donjons."},
	{"id": "coucou", "n": "Coucou sculpté", "cat": "deco", "cost": {"coucou": 1}, "put": "coucou", "d": "Un trésor de la Forêt-Noire. Une carte au trésor y mène ; on en trouve dans les donjons."},
	{"id": "matriochka", "n": "Matriochka", "cat": "deco", "cost": {"matriochka": 1}, "put": "matriochka", "d": "Un trésor du Marais slave. Une carte au trésor y mène ; on en trouve dans les donjons."},
	{"id": "corne_boire", "n": "Corne à boire", "cat": "deco", "cost": {"corne_boire": 1}, "put": "corne_boire", "d": "Un trésor des Monts gelés. Une carte au trésor y mène ; on en trouve dans les donjons."},
	{"id": "tableau", "n": "Annonces", "cat": "atelier", "cost": {"bois": 6}, "put": "tableau", "d": "Touche-le pour lire ce dont les gens du pays ont besoin. Les colporteurs s’arrêtent à côté."},
	{"id": "feu", "n": "Feu", "cat": "atelier", "cost": {"bois": 3, "pierre": 3}, "put": "feu", "dehors": 1, "d": "À poser dehors. Touche-le pour griller navets, champignons et gibier. À côté, tu guéris plus vite."},
	{"id": "cloture", "n": "Clôture", "cat": "jardin", "cost": {"bois": 1}, "put": "cloture", "d": "Elle se pose entre deux cases, comme les murs."},
	{"id": "portillon", "n": "Portillon", "cat": "jardin", "cost": {"bois": 2}, "put": "portillon", "d": "Tu passes, les animaux non. Dans un enclos fermé, ils donnent deux fois plus."},
	{"id": "myrtillier", "n": "Myrtillier", "cat": "jardin", "cost": {"myrtille": 3}, "put": "myrtillier_nu", "d": "Il donne des myrtilles, encore et encore. On en trouve dans la Forêt-Noire."},
	{"id": "canneberge", "n": "Canneberge", "cat": "jardin", "cost": {"canneberge": 3}, "put": "canneberge_nu", "d": "Elle donne des canneberges, encore et encore. On en trouve dans le marais."},
	{"id": "plaquebiere", "n": "Plaquebière", "cat": "jardin", "cost": {"plaquebiere": 3}, "put": "plaquebiere_nu", "d": "Elle donne des plaquebières, encore et encore. On en trouve dans les Monts gelés."},
	{"id": "jonquille", "n": "Jonquilles", "cat": "jardin", "cost": {"petale": 2}, "put": "tige_jonquille", "d": "Plante-les dehors : elles fleurissent vite, et repoussent une fois cueillies."},
	{"id": "tulipe", "n": "Tulipes", "cat": "jardin", "cost": {"petale": 2}, "put": "tige_tulipe", "d": "Plante-les dehors : elles fleurissent vite, et repoussent une fois cueillies."},
	{"id": "renoncule", "n": "Renoncules", "cat": "jardin", "cost": {"petale": 2}, "put": "tige_renoncule", "d": "Plante-les dehors : elles fleurissent vite, et repoussent une fois cueillies."},
	{"id": "pivoine", "n": "Pivoines", "cat": "jardin", "cost": {"petale": 2}, "put": "tige_pivoine", "d": "Plante-les dehors : elles fleurissent vite, et repoussent une fois cueillies."},
	{"id": "amaryllis", "n": "Amaryllis", "cat": "jardin", "cost": {"petale": 2}, "put": "tige_amaryllis", "d": "Plante-les dehors : elles fleurissent vite, et repoussent une fois cueillies."},
	{"id": "lys", "n": "Lys", "cat": "jardin", "cost": {"petale": 2}, "put": "tige_lys", "d": "Plante-les dehors : elles fleurissent vite, et repoussent une fois cueillies."},
	{"id": "orchidee", "n": "Orchidées", "cat": "jardin", "cost": {"petale": 2}, "put": "tige_orchidee", "d": "Plante-les dehors : elles fleurissent vite, et repoussent une fois cueillies."},
	{"id": "iris", "n": "Iris", "cat": "jardin", "cost": {"petale": 2}, "put": "tige_iris", "d": "Plante-les dehors : elles fleurissent vite, et repoussent une fois cueillies."},
	{"id": "marguerite", "n": "Marguerites", "cat": "jardin", "cost": {"petale": 2}, "put": "tige_marguerite", "d": "Plante-les dehors : elles fleurissent vite, et repoussent une fois cueillies."},
	{"id": "coquelicot", "n": "Coquelicots", "cat": "jardin", "cost": {"petale": 2}, "put": "tige_coquelicot", "d": "Plante-les dehors : elles fleurissent vite, et repoussent une fois cueillies."},
	{"id": "bleuet", "n": "Bleuets", "cat": "jardin", "cost": {"petale": 2}, "put": "tige_bleuet", "d": "Plante-les dehors : elles fleurissent vite, et repoussent une fois cueillies."},
	{"id": "belle", "n": "Belles de nuit", "cat": "jardin", "cost": {"petale": 2}, "put": "tige_belle", "d": "Ses fleurs se ferment le jour et s’ouvrent à la nuit tombée."},
	{"id": "forge", "n": "Forge", "cat": "atelier", "cost": {"bois": 6, "pierre": 10}, "put": "forge", "dedans": 1, "d": "À poser dans une maison finie. On y forge armes et outils."},
	{"id": "armurerie", "n": "Armurerie", "cat": "atelier", "cost": {"bois": 10, "pierre": 4}, "put": "armurerie", "dedans": 1, "d": "À poser dans une maison finie. On y fait armures et équipements."},
	{"id": "magie", "n": "Magie", "cat": "atelier", "cost": {"bois": 6, "pierre": 4, "poudre": 5}, "put": "magie", "dedans": 1, "d": "À poser dans une maison finie. Sorts, potions et pierres de retour."},
	{"id": "cuisine", "n": "Cuisine", "cat": "atelier", "cost": {"bois": 6, "pierre": 6}, "put": "cuisine", "dehors": 1, "d": "À poser dehors. De bons plats, aux effets qui durent."},
	{"id": "metier", "n": "Métier à tisser", "cat": "atelier", "cost": {"bois": 8, "graine": 2}, "put": "metier", "dedans": 1, "d": "À poser dans une maison finie. Pour coudre des vêtements et les teindre. La laine vient des moutons."},
	{"id": "passage", "n": "Portail", "cat": "atelier", "cost": {"pierre": 8, "poudre": 6}, "put": "passage", "teintes": "passages", "d": "Deux portails de la même couleur sont reliés. Les animaux qui te suivent passent avec toi."},
]

static func outil(id: String) -> Dictionary:
	for o in TOOLS: if o.id == id: return o
	return {}
static func prix(id: String, teinte := 0) -> Dictionary:
	var o := outil(id); var T: Array = TEINTES.get(o.get("teintes", ""), []); return T[teinte].get("cost", o.get("cost", {})) if teinte < T.size() else o.get("cost", {})
## Modèle d'un objet posé : « mur:2 » pour un mur de la teinte 2
static func modele(o: String, teinte: int) -> String:
	if o.begins_with("coffre_terre"): return o.replace("terre", "mousse") + ">butte"
	if o == "bolet": return "cepe"   # le cèpe du jour des cèpes, mais qui repousse
	var k: String = MODELES_TEINTS.get(o, ""); return "%s:%d" % [o, mini(teinte, TEINTES[k].size() - 1)] if k else o
const MODELES_TEINTS := {"pan_mur": "murs", "pan_fenetre": "murs", "pan_porte": "portes", "poteau": "murs", "sol": "sols", "tapis": "tissus", "lit": "tissus", "chaise": "tissus", "coussin": "tissus", "tabouret": "tissus", "banniere": "tissus", "trophee": "trophees", "passage": "passages"}

## Outils et armes tenus en main. Une valeur par niveau. Le gourdin et la houe de bois sont offerts ; le reste est dans RECETTES (même f, niv 0 à 3).
## n et d = nom et effet du premier niveau, img = modèles, dmg = dégâts aux monstres, coupe = décors qu'il abat, force = coups donnés au décor, plus = butin en plus, large = cases travaillées, portee = distance des sorts
const MAINS := {
	"gourdin": {"n": "Gourdin de bois", "d": "Deux fois plus lent que les vrais outils", "img": ["gourdin"], "dmg": [1], "force": [1], "plus": [0]},
	"epee": {"n": "Épée de bois", "d": "1 dégât par coup", "img": ["epee0", "epee1", "epee2", "epee3"], "dmg": [1, 2, 3, 4]},
	"hache": {"n": "Hachette de bois", "d": "Coupe un arbre en 3 ou 4 coups", "img": ["hache0", "hache", "hache2", "hache3"], "dmg": [1, 2, 3, 4], "coupe": ["arbre", "sapin", "aulne", "saule", "epicea", "bouleau"], "force": [1, 2, 3, 4], "plus": [0, 1, 2, 3]},
	"pioche": {"n": "Pioche de bois", "d": "Casse un rocher en 4 coups", "img": ["pioche0", "pioche", "pioche2", "pioche3"], "dmg": [1, 1, 2, 3], "coupe": ["rocher", "cristal", "troll_pierre", "fissure"], "force": [1, 2, 3, 4], "plus": [0, 1, 2, 3]},
	"houe": {"n": "Houe de bois", "d": "Travaille une case à la fois", "img": ["houe0", "houe1", "houe2", "houe3"], "dmg": [1, 1, 1, 1], "large": [1, 3, 6, 9]},
	"baton": {"n": "", "d": "", "img": ["", "baton", "baton2", "baton3"], "dmg": [0, 3, 4, 5], "portee": [0.0, 7.0, 8.0, 9.0]},
}
## Ce qu'on peut mettre dans la barre du bas, et la barre du début
const CASES := ["gourdin", "hache", "epee", "pioche", "houe", "baton", "graine", "batir", "marteau"]
const BARRE := ["gourdin", "houe", "graine", "marteau", "batir"]
const BARRE_OUTILLEE := ["hache", "epee", "pioche", "houe", "batir"]   ## la même, pour qui a déjà ces outils
const A_MAIN := ["hache", "pioche", "epee"]   ## outils à fabriquer d'abord à la main, en bois (niv 0), depuis le sac
const CEDENT := ["marteau", "graine", "gourdin"]   ## cases qu'un premier outil fabriqué peut prendre tout seul, dans cet ordre
## Combien de fois une pièce sert avant de casser, par niveau : coups donnés (outils, armes), sorts (bâton), coups reçus (armure). 0 = jamais. Cassée, une arme ou un outil ne vaut plus qu'un gourdin
const SOLIDITE := {"gourdin": [0], "epee": [60, 150, 250, 400], "hache": [60, 150, 250, 400], "pioche": [60, 150, 250, 400], "houe": [0, 150, 250, 400], "baton": [0, 120, 200, 320], "plastron": [0, 40, 60, 80], "casque": [0, 40, 60, 80], "sabots": [0, 40, 60, 80]}
const REPARER := .25            ## réparer une pièce cassée coûte cette part de son prix, moins si elle est moins usée
const SANS_REPARER := ["defense"]   ## trophées qu'on ne redemande jamais pour réparer
## Pièce d'équipement rangée dans un coffre ou posée par terre : « hache1:37 » = genre, niveau, coups déjà donnés. Renvoie sa recette et son usure, ou {} si ce n'en est pas une
static func piece(k: String) -> Dictionary:
	var i := k.find(":"); if i < 2: return {}
	var f := k.left(i - 1); var niv := k.substr(i - 1, 1); var u := k.substr(i + 1); if not SOLIDITE.has(f) or not niv in ["0", "1", "2", "3"] or not u.is_valid_int() or str(int(u)) != u or int(u) < 0: return {}
	var r := recette(f, int(niv)); return {"r": r, "u": int(u)} if r and int(u) <= SOLIDITE[f][int(niv)] else {}
static func est_objet(k: String) -> bool: return ITEMS.has(k) or not piece(k).is_empty()
static func nom_objet(k: String) -> String: return ITEMS[k] if ITEMS.has(k) else piece(k).r.n
## Modèle 3D d'un objet du sac
static func image_objet(k: String) -> String: return "rocher" if k == "pierre" else IMAGES.get(k, "i_" + k)
const TAS := 12   ## tas posés par terre dans un même bloc de 16 cases sur 16, au plus : le dessin reste léger
## Pièces d'équipement de ce genre, de la plus simple à la meilleure : {niv, n, d, img, cost, chez}. Chacune est un objet à part
static func pieces(f: String) -> Array:
	var L := []; if MAINS.has(f) and MAINS[f].n: var r := recette(f, 0); L.append(r if r else {"f": f, "niv": 0, "n": MAINS[f].n, "d": MAINS[f].d, "img": MAINS[f].img[0]})
	for n in [1, 2, 3]: var r := recette(f, n); if r: L.append(r)
	return L
const ARMURES := {"plastron": "Plastron", "casque": "Casque", "sabots": "Bottes"}
static func recette(f: String, niv: int) -> Dictionary:
	for r in RECETTES: if r.get("f", "") == f and r.niv == niv: return r
	return {}
## Outil qu'il faut pour abattre ce décor, "" si tout convient
static func outil_pour(decor: String) -> String:
	for f in MAINS: if decor in MAINS[f].get("coupe", []): return f
	return ""
const LENTEUR_GOURDIN := .75   ## secondes entre deux coups de gourdin, sur un monstre, un arbre ou un rocher
const LENTEUR := .54   ## secondes entre deux coups donnés aux monstres avec autre chose que l'épée (.36)
const SORT := {"recharge": 1.1, "cout": 15.0, "v": 14.0}   ## bâton : secondes entre deux sorts, endurance, vitesse du trait

## Établis : titre et phrase d'accueil
const ETABLIS := {
	"feu": {"n": "Feu", "d": "Des grillades toutes simples, pour reprendre des forces"},
	"forge": {"n": "Forge", "d": "Armes et outils"},
	"armurerie": {"n": "Armurerie", "d": "Armures et équipements"},
	"magie": {"n": "Table de magie", "d": "Sorts, potions et pierres"},
	"metier": {"n": "Métier à tisser", "d": "Vêtements et teintures"},
	"cuisine": {"n": "Cuisine", "d": "De bons plats, aux effets qui durent 5 minutes"},
}
## Recettes (un plat n'a pas de « d » : son effet est lu dans PLATS). chez = établi (ou « main » : dans le sac, sans établi), img = modèle de l'icône. Soit f + niv = pièce d'équipement, un objet à part qui s'use (SOLIDITE) et se répare à ce même établi, soit donne = [objet, nombre].
## Effet de l'équipement : pare = part des dégâts évités, vite = vitesse en plus. Pour les outils et les armes, les chiffres sont dans MAINS
const RECETTES := [
	{"chez": "main", "f": "hache", "niv": 0, "n": "Hachette de bois", "d": "Coupe un arbre en 3 ou 4 coups", "img": "hache0", "cost": {"bois": 4}},
	{"chez": "main", "f": "pioche", "niv": 0, "n": "Pioche de bois", "d": "Casse un rocher en 4 coups", "img": "pioche0", "cost": {"bois": 4}},
	{"chez": "main", "f": "epee", "niv": 0, "n": "Épée de bois", "d": "1 dégât par coup", "img": "epee0", "cost": {"bois": 5}},
	{"chez": "forge", "f": "epee", "niv": 1, "n": "Épée de pierre", "d": "2 dégâts par coup", "img": "epee1", "cost": {"bois": 5, "pierre": 8}},
	{"chez": "forge", "f": "epee", "niv": 2, "n": "Épée féérique", "d": "3 dégâts par coup", "img": "epee2", "cost": {"pierre": 10, "poudre": 6}},
	{"chez": "forge", "f": "epee", "niv": 3, "n": "Lame de givre", "d": "4 dégâts par coup", "img": "epee3", "cost": {"givre": 8, "pierre": 10, "poudre": 6}},
	{"chez": "forge", "f": "hache", "niv": 1, "n": "Hache de pierre", "d": "Coupe un arbre en 2 coups, 1 bois de plus", "img": "hache", "cost": {"bois": 4, "pierre": 6}},
	{"chez": "forge", "f": "hache", "niv": 2, "n": "Hache féérique", "d": "Coupe les petits arbres d’un coup, 2 bois de plus", "img": "hache2", "cost": {"aulne": 4, "pierre": 8, "poudre": 4}},
	{"chez": "forge", "f": "hache", "niv": 3, "n": "Hache de givre", "d": "Coupe tous les arbres d’un coup, 3 bois de plus", "img": "hache3", "cost": {"givre": 6, "aulne": 4, "poudre": 6}},
	{"chez": "forge", "f": "pioche", "niv": 1, "n": "Pioche de pierre", "d": "Casse un rocher en 2 coups, 1 pierre de plus", "img": "pioche", "cost": {"bois": 4, "pierre": 8}},
	{"chez": "forge", "f": "pioche", "niv": 2, "n": "Pioche féérique", "d": "Plus forte, 2 pierres de plus", "img": "pioche2", "cost": {"aulne": 4, "pierre": 10, "poudre": 4}},
	{"chez": "forge", "f": "pioche", "niv": 3, "n": "Pioche de givre", "d": "Casse un rocher d’un coup, 3 pierres de plus", "img": "pioche3", "cost": {"givre": 8, "aulne": 4, "poudre": 6}},
	{"chez": "forge", "f": "houe", "niv": 1, "n": "Houe de pierre", "d": "Travaille 3 cases à la fois", "img": "houe1", "cost": {"bois": 4, "pierre": 5}},
	{"chez": "forge", "f": "houe", "niv": 2, "n": "Houe féérique", "d": "Travaille 6 cases à la fois", "img": "houe2", "cost": {"bois": 8, "pierre": 6, "poudre": 5}},
	{"chez": "forge", "f": "houe", "niv": 3, "n": "Houe de givre", "d": "Travaille 9 cases à la fois", "img": "houe3", "cost": {"givre": 5, "bois": 8, "poudre": 6}},
	{"chez": "armurerie", "f": "plastron", "niv": 1, "n": "Plastron de bois", "d": "Évite un quart des dégâts", "img": "plastron1", "cost": {"bois": 15}, "pare": .25},
	{"chez": "armurerie", "f": "plastron", "niv": 2, "n": "Plastron de pierre", "d": "Évite 40 % des dégâts", "img": "plastron2", "cost": {"bois": 8, "pierre": 20}, "pare": .4},
	{"chez": "armurerie", "f": "plastron", "niv": 3, "n": "Plastron d’aulne", "d": "Évite la moitié des dégâts", "img": "plastron3", "cost": {"aulne": 12, "pierre": 6, "poudre": 4}, "pare": .5},
	{"chez": "armurerie", "f": "casque", "niv": 1, "n": "Casque de bois", "d": "Évite 10 % des dégâts", "img": "casque1", "cost": {"bois": 8, "pierre": 2}, "pare": .1},
	{"chez": "armurerie", "f": "casque", "niv": 2, "n": "Casque du sanglier", "d": "Évite 20 % des dégâts", "img": "casque2", "cost": {"pierre": 12, "defense": 1}, "pare": .2},
	{"chez": "armurerie", "f": "casque", "niv": 3, "n": "Casque de renne", "d": "Évite 25 % des dégâts", "img": "casque3", "cost": {"ramure": 2, "laine": 2, "givre": 4}, "pare": .25},
	{"chez": "armurerie", "f": "sabots", "niv": 1, "n": "Sabots de marche", "d": "Marche 12 % plus vite", "img": "sabots", "cost": {"bois": 10, "graine": 4}, "vite": .12},
	{"chez": "armurerie", "f": "sabots", "niv": 2, "n": "Bottes de roseau", "d": "Marche 20 % plus vite", "img": "bottes", "cost": {"roseau": 12, "laine": 2, "poudre": 3}, "vite": .2},
	{"chez": "armurerie", "f": "sabots", "niv": 3, "n": "Bottes à crampons", "d": "Marche 25 % plus vite, sans glisser sur la glace", "img": "bottes3", "cost": {"givre": 6, "laine": 3, "bois": 6}, "vite": .25},
	{"chez": "magie", "f": "baton", "niv": 1, "n": "Bâton de fée", "d": "Lance un trait magique de loin, 3 dégâts", "img": "baton", "cost": {"bois": 6, "poudre": 8}},
	{"chez": "magie", "f": "baton", "niv": 2, "n": "Bâton d’aulne", "d": "4 dégâts, et touche de plus loin", "img": "baton2", "cost": {"aulne": 8, "poudre": 10}},
	{"chez": "magie", "f": "baton", "niv": 3, "n": "Bâton de givre", "d": "5 dégâts, et touche d’encore plus loin", "img": "baton3", "cost": {"givre": 8, "plume": 2, "poudre": 12}},
	{"chez": "magie", "donne": ["potion", 1], "n": "Potion de soin", "d": "Rend tous les points de vie", "img": "i_potion", "cost": {"navet": 2, "poudre": 1}},
	{"chez": "magie", "donne": ["retour", 1], "n": "Pierre de retour", "d": "Ramène à la maison, même depuis un donjon", "img": "i_retour", "cost": {"pierre": 5, "poudre": 2}},
	{"chez": "magie", "donne": ["philtre", 1], "n": "Philtre de légèreté", "d": "25 % plus rapide et plus d’endurance, 5 minutes", "img": "i_philtre", "cost": {"plume": 1, "roseau": 2, "poudre": 1}},
	{"chez": "feu", "donne": ["navet_grille", 1], "n": "Navet grillé", "img": "i_navet_grille", "cost": {"navet": 1}},
	{"chez": "feu", "donne": ["champignon_grille", 1], "n": "Champignons grillés", "img": "i_champignon_grille", "cost": {"champignon": 2}},
	{"chez": "feu", "donne": ["gibier_grille", 1], "n": "Gibier grillé", "img": "i_gibier_grille", "cost": {"gibier": 1}},
	{"chez": "cuisine", "donne": ["soupe", 1], "n": "Soupe de navet", "img": "i_soupe", "cost": {"navet": 2, "lait": 1}},
	{"chez": "cuisine", "donne": ["ragout", 1], "n": "Ragoût de gibier", "img": "i_ragout", "cost": {"gibier": 1, "navet": 2}},
	{"chez": "cuisine", "donne": ["omelette", 1], "n": "Omelette aux champignons", "img": "i_omelette", "cost": {"oeuf": 2, "champignon": 1}},
	{"chez": "cuisine", "donne": ["crepes", 1], "n": "Crêpes", "img": "i_crepes", "cost": {"oeuf": 1, "lait": 1, "graine": 2}},
	{"chez": "cuisine", "donne": ["oreilles", 1], "n": "Oreilles croustillantes", "img": "i_oreilles", "cost": {"oreille": 2, "oeuf": 1}},
	{"chez": "cuisine", "donne": ["queue_rotie", 1], "n": "Queue rôtie", "img": "i_queue_rotie", "cost": {"queue": 1, "champignon": 2}},
	{"chez": "cuisine", "donne": ["aile_flambee", 1], "n": "Aile flambée", "img": "i_aile_flambee", "cost": {"aile": 1, "flamme": 1}},
	{"chez": "cuisine", "donne": ["tarte", 1], "n": "Tarte aux myrtilles", "img": "i_tarte", "cost": {"myrtille": 4, "oeuf": 1, "lait": 1}},
	{"chez": "cuisine", "donne": ["kissel", 1], "n": "Kissel aux canneberges", "img": "i_kissel", "cost": {"canneberge": 4, "lait": 1}},
	{"chez": "cuisine", "donne": ["creme", 1], "n": "Crème aux plaquebières", "img": "i_creme", "cost": {"plaquebiere": 4, "lait": 1}},
	{"chez": "cuisine", "donne": ["poelee", 1], "n": "Poêlée forestière", "img": "i_poelee", "cost": {"champignon": 2, "girolle": 2}},
	{"chez": "cuisine", "donne": ["brochette", 1], "n": "Brochette aux girolles", "img": "i_brochette", "cost": {"gibier": 1, "girolle": 2}},
	{"chez": "cuisine", "donne": ["veloute", 1], "n": "Velouté de cèpes", "img": "i_veloute", "cost": {"cepe": 2, "lait": 1}},
	{"chez": "cuisine", "donne": ["luisante", 1], "n": "Soupe luisante", "img": "i_luisante", "cost": {"luisant": 2, "navet": 1}},
]
## Vêtements, purement décoratifs, cousus au métier à tisser. m = modèle, c = couleur d'origine ("" = couleur du joueur), jambe = modèle des jambes, cost = prix (sans prix : offert)
## 32 par liste au plus, et toujours ajouter à la fin : c'est le numéro qui est envoyé aux copains.
const HABITS := {
	"tunique": {"n": "Tunique", "m": "corps", "c": ""},
	"pyjama_raye": {"n": "Pyjama rayé", "m": "h_raye", "c": "#7fb2dd", "jambe": "j_pyjama", "cost": {"laine": 2}},
	"pyjama_pois": {"n": "Pyjama à pois", "m": "h_pois", "c": "#f08fb0", "jambe": "j_pyjama", "cost": {"laine": 2}},
	"pyjama_etoile": {"n": "Pyjama étoilé", "m": "h_etoile", "c": "#4a568f", "jambe": "j_pyjama", "cost": {"laine": 2, "poudre": 1}},
	"pull": {"n": "Pull en laine", "m": "h_pull", "c": "#b5484f", "cost": {"laine": 3}},
	"salopette": {"n": "Salopette", "m": "h_salopette", "c": "#5b7fae", "jambe": "j_salopette", "cost": {"laine": 2, "graine": 2}},
	"robe": {"n": "Robe à fleurs", "m": "h_robe", "c": "#f2c14e", "jambe": "j_collant", "cost": {"laine": 2, "petale": 3}},
	"manteau": {"n": "Manteau d’hiver", "m": "h_manteau", "c": "#4f7d6b", "cost": {"laine": 4, "bois": 2}},
	"poncho": {"n": "Poncho", "m": "h_poncho", "c": "#e0823d", "cost": {"laine": 3}},
	"cape": {"n": "Cape de voyage", "m": "h_cape", "c": "#8a63c9", "cost": {"laine": 3, "pierre": 1}},
}
const BONNETS := {
	"pointu": {"n": "Bonnet pointu", "m": "bonnet", "c": ""},
	"aucun": {"n": "Tête nue", "m": "b_aucun", "c": ""},
	"nuit": {"n": "Bonnet de nuit", "m": "b_nuit", "c": "#7fb2dd", "cost": {"laine": 1}},
	"sanglier": {"n": "Bonnet sanglier", "m": "b_sanglier", "c": "#9a6a74", "cost": {"laine": 2, "bois": 2}},
	"lapin": {"n": "Bonnet lapin", "m": "b_lapin", "c": "#f6efe6", "cost": {"laine": 2}},
	"ours": {"n": "Bonnet ours", "m": "b_ours", "c": "#a8714e", "cost": {"laine": 2}},
	"renard": {"n": "Bonnet renard", "m": "b_renard", "c": "#e8823d", "cost": {"laine": 2}},
	"mouton": {"n": "Bonnet mouton", "m": "b_mouton", "c": "#fbf3e4", "cost": {"laine": 3}},
	"vache": {"n": "Bonnet vache des Highlands", "m": "b_vache", "c": "#c9743f", "cost": {"laine": 2, "lait": 1}},
	"poule": {"n": "Bonnet poule", "m": "b_poule", "c": "#fff6e6", "cost": {"laine": 2, "oeuf": 1}},
	"cerf": {"n": "Bonnet cerf", "m": "b_cerf", "c": "#b98454", "cost": {"laine": 2, "bois": 3}},
	"chat": {"n": "Bonnet chat", "m": "b_chat", "c": "#5c5a75", "cost": {"laine": 2}},
	"grenouille": {"n": "Bonnet grenouille", "m": "b_grenouille", "c": "#7fc45a", "cost": {"laine": 2, "champignon": 1}},
	"hibou": {"n": "Bonnet hibou", "m": "b_hibou", "c": "#8f7a66", "cost": {"laine": 2, "poudre": 1}},
	"etoile": {"n": "Couronne d’étoiles", "m": "b_etoile", "c": "#ffd166", "cost": {"etoile": 5}},
}
## Teintures : 15 au plus, ajouter à la fin. Le numéro 0 veut dire « couleur d'origine » ; la première d'ici a donc le numéro 1.
const TEINTURES := ["#f4ede0", "#4a4456", "#9b9db3", "#8a5a42", "#d9504c", "#f0883c", "#f4c94a", "#8cc152", "#3f9d78", "#4fb3c9", "#4467b5", "#8a63c9", "#f28bb5", "#f7c9d4"]
const PRIX_TEINTURE := {"petale": 2}
## Couleur d'un vêtement : teinture, sinon couleur d'origine, sinon celle du joueur
static func couleur_habit(v: Dictionary, teinte: int, joueur: String) -> String: return TEINTURES[teinte - 1] if teinte > 0 and teinte <= TEINTURES.size() else v.c if v.c else joueur
## Modèle tenu en main, dans l'ordre envoyé aux copains (ajouter à la fin)
const LAMES := ["epee0", "epee1", "epee2", "hache", "pioche", "baton", "epee3", "hache0", "hache2", "hache3", "pioche0", "pioche2", "pioche3", "houe0", "houe1", "houe2", "houe3", "baton2", "baton3", "marteau", "gourdin"]

## bond = portée d'une attaque en sautant, onde = rayon du cercle où le boss frappe, appelle = renforts quand il faiblit, fin = phrase de victoire
## saute = le boss bondit 4 cases devant lui, suite = qui prend sa place une fois battu, cache = attend dans la boue, invisible de loin
## souffle = longueur de son souffle glacé, droit devant lui
## v = vitesse, r = rayon, fuit = gibier qui se sauve, vue = distance de détection, nuit = n'apparaît que la nuit, biome = index dans BIOMES
const MOBS := {
	"korrigan": {"n": "Korrigan", "hp": 4, "v": 1.44, "dmg": 10, "r": 0.31, "vue": 4.06, "biome": 0, "drop": [["poudre", 1, 1], ["graine", 0, 2], ["oreille", 0, 1]]},
	"follet": {"n": "Feu follet", "hp": 3, "v": 1.81, "dmg": 10, "r": 0.25, "vue": 5.31, "biome": 0, "nuit": 1, "vole": 1, "drop": [["poudre", 1, 2], ["flamme", 0, 1]]},
	"kobold": {"n": "Kobold", "hp": 8, "v": 1.69, "dmg": 20, "r": 0.34, "vue": 4.69, "biome": 1, "drop": [["corne", 0, 1], ["pierre", 1, 2], ["queue", 0, 1]]},
	"nachtkrapp": {"n": "Nachtkrapp", "hp": 7, "v": 2.44, "dmg": 20, "r": 0.34, "vue": 5.94, "biome": 1, "nuit": 1, "vole": 1, "drop": [["poudre", 1, 3], ["aile", 0, 1]]},
	"schrat": {"n": "Schrat", "hp": 10, "v": 1.5, "dmg": 20, "r": 0.34, "vue": 5.0, "bond": 3.0, "biome": 1, "drop": [["aulne", 0, 1], ["myrtille", 0, 2], ["champignon", 0, 1]]},
	"kikimora": {"n": "Kikimora", "hp": 11, "v": 2.1, "dmg": 20, "r": 0.3, "vue": 5.3, "biome": 2, "drop": [["laine", 0, 1], ["roseau", 0, 2], ["poudre", 0, 1]]},
	"bolotnik": {"n": "Bolotnik", "hp": 15, "v": 1.2, "dmg": 30, "r": 0.36, "vue": 3.6, "bond": 3.0, "cache": 1, "biome": 2, "drop": [["canneberge", 0, 2], ["champignon", 0, 2], ["pierre", 0, 1]]},
	"drekavac": {"n": "Drekavac", "hp": 10, "v": 2.2, "dmg": 20, "r": 0.3, "vue": 6.0, "nuit": 1, "onde": 1.7, "biome": 2, "drop": [["poudre", 1, 3], ["plume", 0, 1]]},
	"draugr": {"n": "Draugr", "hp": 17, "v": 1.45, "dmg": 30, "r": 0.34, "vue": 5.0, "bond": 2.6, "biome": 3, "drop": [["givre", 0, 1], ["pierre", 0, 2], ["poudre", 0, 2]]},
	"troll": {"n": "Troll", "hp": 28, "v": 1.15, "dmg": 30, "r": 0.5, "vue": 5.5, "nuit": 1, "onde": 1.9, "biome": 3, "drop": [["pierre", 2, 4], ["bois", 1, 3], ["champignon", 0, 2]]},
	"mara": {"n": "Mara", "hp": 12, "v": 2.4, "dmg": 20, "r": 0.34, "vue": 6.0, "nuit": 1, "vole": 1, "biome": 3, "drop": [["poudre", 1, 3], ["laine", 0, 1]]},
	"lievre_blanc": {"n": "Lièvre des neiges", "hp": 2, "v": 3.4, "dmg": 0, "r": 0.25, "vue": 4.0, "biome": 3, "fuit": 1, "drop": [["gibier", 1, 2]]},
	"lievre": {"n": "Lièvre", "hp": 2, "v": 3.3, "dmg": 0, "r": 0.25, "vue": 4.0, "biome": 0, "fuit": 1, "drop": [["gibier", 1, 1]]},
	"cerf": {"n": "Cerf", "hp": 6, "v": 3.1, "dmg": 0, "r": 0.4, "vue": 5.0, "biome": 1, "fuit": 1, "drop": [["gibier", 2, 3]]},
	"twrch": {"n": "Twrch Trwyth, le sanglier maudit", "hp": 50, "v": 1.5, "dmg": 20, "r": 0.75, "vue": 28.13, "boss": 1, "appelle": "korrigan", "fin": "Twrch Trwyth est apaisé. Au nord, les ronces s’ouvrent sur la Forêt-Noire.", "drop": [["defense", 1, 1], ["poudre", 4, 4]], "biome": -1},
	"krampus": {"n": "Le Krampus", "hp": 75, "v": 1.7, "dmg": 20, "r": 0.5, "vue": 30.0, "boss": 1, "saute": 1, "onde": 2.0, "appelle": "kobold", "fin": "Le Krampus est apaisé, et sa cloche est à toi. Porte 3 bois d’aulne et 3 myrtilles à la pierre runique.", "drop": [["cloche", 1, 1], ["poudre", 4, 4]], "biome": -1},
	"roi": {"n": "Le Roi des Aulnes", "hp": 110, "v": 1.6, "dmg": 30, "r": 0.5, "vue": 30.0, "boss": 1, "vole": 1, "onde": 2.8, "appelle": "reflet", "fin": "Le Roi des Aulnes est apaisé. Tout au nord, les ronces s’ouvrent sur le marais.", "drop": [["couronne", 1, 1], ["aulne", 4, 6], ["poudre", 6, 6]], "biome": -1},
	"vodianoi": {"n": "Le Vodianoï", "hp": 110, "v": 1.5, "dmg": 30, "r": 0.55, "vue": 30.0, "boss": 1, "saute": 1, "onde": 2.0, "appelle": "bolotnik", "fin": "Le Vodianoï est apaisé, et sa tasse est à toi. Porte 3 roseaux et 3 canneberges à la maison sur pattes.", "drop": [["tasse", 1, 1], ["poudre", 5, 5]], "biome": -1},
	"hutte": {"n": "La maison à pattes de poule", "hp": 70, "v": 1.9, "dmg": 30, "r": 0.8, "vue": 30.0, "boss": 1, "saute": 1, "onde": 2.3, "suite": "yaga", "fin": "La maison s’accroupit, et la porte claque : voilà Baba Yaga, dans son mortier ! Évite ses fioles.", "drop": [["bois", 3, 5]], "biome": -1},
	"yaga": {"n": "Baba Yaga", "hp": 95, "v": 2.0, "dmg": 30, "r": 0.45, "vue": 30.0, "boss": 1, "vole": 1, "onde": 1.9, "appelle": "kikimora", "fin": "Baba Yaga est apaisée. Sa maison se rassoit, et sa table de magie t’est ouverte.", "drop": [["pilon", 1, 1], ["plume", 2, 3], ["poudre", 8, 8]], "biome": -1},
	"garm": {"n": "Garm, le chien de garde", "hp": 125, "v": 2.1, "dmg": 30, "r": 0.55, "vue": 30.0, "boss": 1, "onde": 2.2, "appelle": "draugr", "fin": "Garm est apaisé, et son collier est à toi. Porte 3 cristaux de givre et 3 plaquebières au pied d’Yggdrasil.", "drop": [["collier", 1, 1], ["poudre", 6, 6]], "biome": -1},
	"nidhogg": {"n": "Nidhogg, le dragon rongeur", "hp": 165, "v": 1.8, "dmg": 30, "r": 0.8, "vue": 30.0, "boss": 1, "vole": 1, "onde": 2.4, "souffle": 6.0, "appelle": "draugr", "fin": "Nidhogg est apaisé, et l’arbre-monde respire. Touche Yggdrasil quand tu es blessé : il te soigne.", "drop": [["ecaille", 1, 1], ["givre", 5, 7], ["poudre", 10, 10]], "biome": -1},
	"reflet": {"n": "Reflet de brume", "hp": 3, "v": 1.7, "dmg": 10, "r": 0.35, "vue": 30.0, "vole": 1, "drop": [["poudre", 0, 1]], "biome": -1},
}

## Animaux à apprivoiser. aime = nourriture, amis = repas pour l'apprivoiser, donne = [objet, min, max] une fois nourri, après « attente » secondes, poids = fréquence, groupe = combien arrivent ensemble, croc = mord les monstres quand il suit un joueur
const ANIMAUX := {
	"poule": {"n": "Poule", "v": 1.3, "r": .18, "biomes": [0], "poids": 3, "groupe": 2, "aime": "graine", "amis": 2, "donne": ["oeuf", 1, 2], "attente": 90.0},
	"mouton": {"n": "Mouton", "v": 1.3, "r": .25, "biomes": [0], "poids": 3, "groupe": 2, "aime": "navet", "amis": 2, "donne": ["laine", 1, 2], "attente": 150.0},
	"vache": {"n": "Vache des Highlands", "v": 1.1, "r": .3, "biomes": [0], "poids": 2, "groupe": 2, "aime": "navet", "amis": 3, "donne": ["lait", 1, 2], "attente": 150.0},
	"renard": {"n": "Renard", "v": 1.9, "r": .22, "biomes": [0, 1], "poids": 1, "aime": "gibier", "amis": 2, "donne": ["poudre", 1, 1], "attente": 150.0, "croc": 1},
	"herisson": {"n": "Hérisson", "v": 1.0, "r": .18, "biomes": [1], "poids": 3, "aime": "myrtille", "amis": 2, "donne": ["champignon", 1, 2], "attente": 120.0},
	"grue": {"n": "Grue", "v": 1.4, "r": .2, "biomes": [2], "poids": 3, "groupe": 2, "aime": "canneberge", "amis": 2, "donne": ["plume", 1, 2], "attente": 120.0},
	"renne": {"n": "Renne", "v": 1.5, "r": .28, "biomes": [3], "poids": 3, "groupe": 2, "aime": "plaquebiere", "amis": 3, "donne": ["ramure", 1, 1], "attente": 150.0},
}
## Prénoms donnés au hasard ; le joueur peut les changer
const NOMS := ["Alma", "Bruna", "Clover", "Dagny", "Elda", "Fern", "Gerda", "Hazel", "Ivar", "Juno", "Kelda", "Linnea", "Maren", "Nils", "Olaf", "Pebble", "Rowan", "Saga", "Tilda", "Una", "Viggo", "Willow", "Ylva", "Anouk", "Birk", "Edda", "Freya", "Gus", "Heather", "Iris"]

## Transformations gagnées sur les boss, une seule à la fois. boss = qui la donne, preuve = objet qui prouve la victoire dans une ancienne partie, v = vitesse, peau = dégâts en moins
## discret = part de la vue normale des monstres, aide = phrase quand on la gagne
## ombre = passe à travers arbres et rochers (Monde.TRAVERSES) ; sans charge, le gros bouton rend sa forme au joueur. nage = traverse l'eau, griffe = ne glisse pas sur la glace ; charge : souffle = longueur d'un souffle qui gèle les monstres, fiole = lance une potion à cette distance, elle frappe en cercle et soigne si elle touche, onde = frappe tout autour en retombant ; v = vitesse, t = durée, dmg = dégâts (et coups donnés aux arbres et aux rochers), cout = endurance
const FORMES := {
	"sanglier": {"n": "Forme du sanglier", "boss": "twrch", "preuve": "defense", "v": 1.3, "peau": 10, "charge": {"v": 10.0, "t": .55, "dmg": 4, "cout": 30.0}, "aide": "Son pouvoir est à toi ! Touche la tête de sanglier pour te transformer, puis le gros bouton pour charger."},
	"bouc": {"n": "Forme du bouc", "boss": "krampus", "preuve": "cloche", "v": 1.2, "peau": 10, "charge": {"v": 8.5, "t": .5, "dmg": 5, "cout": 30.0, "onde": 2.0}, "aide": "Nouveau pouvoir, le bond du bouc : en retombant, tu frappes tout autour. Ton sac permet de changer de pouvoir."},
	"brume": {"n": "Forme d’ombre", "boss": "roi", "preuve": "couronne", "v": 1.5, "peau": 0, "discret": .35, "ombre": 1, "aide": "Nouveau pouvoir, l’ombre : tu cours vite, les monstres te voient à peine, et tu passes à travers les arbres et les rochers."},
	"grenouille": {"n": "Forme de la grenouille", "boss": "vodianoi", "preuve": "tasse", "v": 1.25, "peau": 10, "nage": 1, "charge": {"v": 10.0, "t": .5, "dmg": 4, "cout": 20.0, "onde": 1.5}, "aide": "Nouveau pouvoir, la grenouille : tu nages, tu traverses étangs et rivières, et tu sautes loin."},
	"sorciere": {"n": "Forme de la sorcière", "boss": "yaga", "preuve": "pilon", "v": 1.35, "peau": 10, "charge": {"v": 0.0, "t": .3, "dmg": 5, "cout": 30.0, "onde": 2.0, "fiole": 3.5}, "aide": "Nouveau pouvoir, la magie des potions : lance une fiole. Si elle touche un monstre, toi et tes copains proches regagnez 10 PV."},
	"loup": {"n": "Forme du loup", "boss": "garm", "preuve": "collier", "v": 1.6, "peau": 10, "griffe": 1, "charge": {"v": 12.0, "t": .45, "dmg": 5, "cout": 18.0}, "aide": "Nouveau pouvoir, le loup : tu cours très vite, sans glisser sur la glace, et ta charge fatigue peu."},
	"dragon": {"n": "Forme du dragon", "boss": "nidhogg", "preuve": "ecaille", "v": 1.4, "peau": 20, "griffe": 1, "charge": {"v": 0.0, "t": .35, "dmg": 4, "cout": 30.0, "souffle": 4.5}, "aide": "Nouveau pouvoir, le souffle de givre : il gèle sur place les monstres devant toi, pendant 3 secondes."},
}
## Compétences : elles montent quand on les pratique, jusqu'au niveau NIVEAU_MAX. Leurs effets sont dans Jeu (chercher « niveau( »).
const COMPETENCES := {
	"bucheron": {"n": "Bûcheron", "d": "Arbres et rochers donnent parfois plus"},
	"fermier": {"n": "Fermier", "d": "Les récoltes donnent parfois plus"},
	"epeiste": {"n": "Épéiste", "d": "Certains coups frappent deux fois plus fort"},
	"batisseur": {"n": "Bâtisseur", "d": "Construit de plus loin"},
	"coureur": {"n": "Coureur", "d": "Plus vite, avec plus d’endurance"},
}
const NIVEAU_MAX := 10
static func seuil(n: int) -> float: return 4.0 * n * (n + 1)   ## expérience totale pour atteindre le niveau n
const ENDURANCE := 100.0
const ESQUIVE := {"v": 9.0, "t": .3, "cout": 25.0}

const BIOMES := ["La Clairière celte", "La Forêt-Noire", "Le Marais slave", "Les Monts gelés"]
## Donjons : un genre par biome, et ce que contient leur coffre
const DONJONS := ["Tumulus des korrigans", "Mine des kobolds", "Kourgane englouti", "Tertre des draugar"]
const COFFRES := [[["poudre", 4, 6], ["graine", 4, 6], ["pierre", 5, 8]], [["poudre", 6, 9], ["corne", 2, 3], ["pierre", 8, 12]], [["poudre", 8, 12], ["plume", 2, 3], ["roseau", 5, 8], ["pierre", 8, 12]], [["poudre", 10, 14], ["givre", 4, 6], ["ramure", 1, 2], ["pierre", 10, 14]]]

## Trésors. ECRINS = coffres fermés -> ouverts : coffret (salles des donjons), coffre moussu (caché dans les bois, une seule fois), coffre enterré (au bout d'une carte au trésor)
const ECRINS := {"coffret": "coffret_ouvert", "coffre_mousse": "coffre_mousse_ouvert", "coffre_terre": "coffre_terre_ouvert"}
## Ce qu'on y trouve, par biome : deux lignes au hasard (trois dans une salle secrète ou sous terre), en plus de ce qu'ajoute Jeu._contenu()
const TRESORS := [[["poudre", 2, 4], ["pierre", 4, 7], ["graine", 4, 6], ["champignon", 2, 3], ["laine", 1, 2]], [["poudre", 3, 5], ["corne", 1, 2], ["pierre", 5, 8], ["girolle", 2, 4], ["aulne", 2, 3]], [["poudre", 4, 6], ["plume", 1, 2], ["roseau", 4, 6], ["luisant", 2, 4], ["canneberge", 3, 5]], [["poudre", 5, 7], ["givre", 2, 4], ["ramure", 1, 1], ["plaquebiere", 3, 5], ["pierre", 6, 9]]]
const RELIQUES := ["torque", "coucou", "matriochka", "corne_boire"]   ## une par biome, à poser chez soi
const CACHETTES := 6   ## coffres moussus par biome. En changer le nombre les déplace tous

## Coffres des maisons de village : deux lignes au hasard, et parfois un éclat d'étoile. Un genre par biome
const MALLES := [[["graine", 2, 5], ["navet", 1, 2], ["bois", 3, 6], ["petale", 1, 3], ["laine", 1, 1], ["oeuf", 1, 2]], [["myrtille", 2, 4], ["champignon", 1, 3], ["pierre", 3, 6], ["aulne", 1, 2], ["poudre", 1, 1]], [["canneberge", 2, 4], ["roseau", 2, 4], ["champignon", 1, 3], ["plume", 1, 1], ["poudre", 1, 2]], [["plaquebiere", 2, 4], ["givre", 1, 1], ["laine", 1, 2], ["pierre", 3, 6], ["poudre", 1, 2]]]

## Objectifs guidés : la condition de chacun est dans Jeu.objectif_atteint()
const QUETES := [
	"Tape des arbres avec ton gourdin : 8 bois",
	"Laboure la terre avec la houe",
	"Sème 3 graines de navet",
	"Construis 4 murs pour ta maison (fermée, avec une porte, elle se finit toute seule)",
	"Pose un feu dehors : il éloigne les monstres, et on y grille ses repas",
	"Pose un lit, puis touche-le pour dormir",
	"Pose une forge dans ta maison finie, touche-la et forge l’épée de pierre",
	"Récolte 3 navets mûrs",
	"Offre 3 navets à l’autel des menhirs (vois la carte)",
	"Bats Twrch Trwyth, le sanglier maudit",
	"Touche la tête de sanglier pour te transformer",
	"Les ronces du nord sont ouvertes : explore !",
	"Ouvre le coffre d’un donjon (vois la carte)",
	"Construis l’armurerie et la table de magie, dans une maison finie",
	"Bâtis une vraie maison : un toit et un escalier",
	"Apprivoise un animal : reste immobile près de lui, puis touche-le",
	"Construis une cuisine dehors et prépare un plat",
	"Relie deux portails de la même couleur et traverse-les",
	"Construis un métier à tisser dans ta maison et couds un vêtement",
	"Coupe des aulnes dans la Forêt-Noire : 5 bois d’aulne",
	"Ouvre un coffre dans une mine du nord… et bats son gardien",
	"Réveille le Roi des Aulnes à la pierre runique, et bats-le",
	"Cueille 5 roseaux dans le marais, tout au nord",
	"Ouvre un coffre dans un kourgane du marais… et bats son gardien",
	"Réveille la maison à pattes de poule, et bats Baba Yaga",
	"Un drakkar attend au nord de la maison sur pattes : traverse la mer",
	"Récolte 5 cristaux de givre dans les Monts gelés",
	"Ouvre un coffre dans un tertre des monts… et bats son gardien",
	"Réveille Nidhogg au pied d’Yggdrasil, et bats-le",
	"Pose un tableau d’annonces et réponds à une annonce",
	"Trouve un village au bord d’un chemin (vois la carte), et vends ou achète quelque chose",
	"Trouve un coffre moussu caché dans les bois, ou suis une carte au trésor",
	"Trouve une ville (vois la carte) et mange à l’auberge",
	"Pose un coffre dans ta maison, et ranges-y tes affaires",
	"Prototype terminé. Ton village t’attend !",
]

## Événements, tirés du code du monde (voir evenements.gd). n = nom, d = phrase d'arrivée, nuit = la nuit, sinon le jour ; ciel = météo imposée, vent = vent en plus
## seme = objet qui apparaît près des joueurs, toutes les « tous » secondes environ ; tombe = il tombe du ciel ; monstres et animaux = combien de fois plus ; butin = butin des monstres multiplié ; visiteur = quelqu'un passe
const EVENEMENTS := {
	"etoiles": {"n": "Pluie d’étoiles", "d": "Des étoiles tombent ! Ramasse leurs éclats avant le matin.", "nuit": 1, "ciel": 0, "seme": "etoile", "tous": 11.0, "tombe": 1},
	"lune": {"n": "Lune rousse", "d": "Les monstres sont plus nombreux cette nuit, et portent deux fois plus de butin.", "nuit": 1, "ciel": 0, "monstres": 1.6, "butin": 2},
	"cepes": {"n": "Jour des cèpes", "d": "Il a plu cette nuit : de gros cèpes poussent partout.", "ciel": 0, "seme": "cepe", "tous": 14.0},
	"vent": {"n": "Grand vent", "d": "Le vent fait tomber des branches : du bois facile à ramasser.", "ciel": 1, "vent": .2, "seme": "branche", "tous": 12.0},
	"troupeaux": {"n": "Troupeaux", "d": "Beaucoup d’animaux passent par ici. C’est le moment d’en apprivoiser.", "ciel": 0, "animaux": 2},
	"colporteur": {"n": "Colporteur", "d": "Un colporteur s’est arrêté près du tableau d’annonces, ou au centre du village.", "ciel": 0, "visiteur": "colporteur"},
}
## Visiteurs, dessinés comme un joueur. c = couleur, habit et bonnet = numéros dans HABITS et BONNETS
const VISITEURS := {"colporteur": {"n": "Colporteur", "c": 3, "habit": 8, "bonnet": 6}}
## Ce que le colporteur échange : il donne « donne » contre « cost ». b = biome qui doit être ouvert
const TROCS := [
	{"donne": ["poudre", 3], "cost": {"etoile": 1}}, {"donne": ["laine", 2], "cost": {"bois": 12}}, {"donne": ["graine", 8], "cost": {"pierre": 6}}, {"donne": ["potion", 1], "cost": {"champignon": 4}},
	{"donne": ["lait", 2], "cost": {"navet": 3}}, {"donne": ["oeuf", 3], "cost": {"petale": 3}}, {"donne": ["retour", 1], "cost": {"etoile": 1}},
	{"donne": ["aulne", 4], "cost": {"etoile": 2}, "b": 1}, {"donne": ["myrtille", 5], "cost": {"pierre": 8}, "b": 1}, {"donne": ["plume", 1], "cost": {"etoile": 2}, "b": 2}, {"donne": ["canneberge", 5], "cost": {"bois": 12}, "b": 2},
	{"donne": ["givre", 2], "cost": {"etoile": 2}, "b": 3}, {"donne": ["ramure", 1], "cost": {"etoile": 3}, "b": 3},
]
## Villages, un style par biome (voir villages.gd). noms = noms possibles, murs, toits et sol = numéros dans TEINTES, jardin et arbre = ce qui pousse sur les emplacements libres
const VILLAGES := [
	{"noms": ["Kerlann", "Penvern", "Trebrug", "Lannec"], "murs": [2, 6, 2, 4], "toits": [0], "sol": 0, "jardin": "fleur", "arbre": "arbre"},
	{"noms": ["Moosgrund", "Tannrode", "Eulenhain", "Wolfsbach"], "murs": [2, 3, 0], "toits": [2, 2, 3], "sol": 2, "jardin": "myrtillier", "arbre": "sapin"},
	{"noms": ["Olchovka", "Bereznica", "Zabolotje", "Lipovo"], "murs": [0, 5, 0], "toits": [1, 0], "sol": 3, "jardin": "canneberge", "arbre": "saule"},
	{"noms": ["Snevik", "Frostby", "Ravndal", "Isheim"], "murs": [1, 3, 0], "toits": [1, 3], "sol": 2, "jardin": "plaquebiere", "arbre": "epicea"},
]
## Villes : une par biome, dans le même style que ses villages (voir Villages.VILLE)
const VILLES := [["Kermarec", "Roc’h Veur"], ["Hohenwald", "Nebelburg"], ["Starograd", "Jezerograd"], ["Hrimgard", "Solvhavn"]]
## Étals des villages et boutiques des villes : quatre échanges par jour. etal = modèle, gens = couleur, habit et bonnet du vendeur, b = seulement dans les villages de ce biome
## Boutiques, payées en glands. achete = ce que le marchand reprend, rien d'autre (plus les pièces de son genre f) ; trocs = ce qu'il vend ; f = équipement vendu tout fait, (une pièce qu'on n'a pas encore ; un article par jour à moitié prix), habits = vêtements prêts à porter, mange = se mange sur place
const ETALS := {
	"vivres": {"achete": ["navet", "graine", "oeuf", "lait", "gibier", "champignon", "myrtille", "canneberge", "plaquebiere"], "n": "Vivres", "d": "Tout est frais d’aujourd’hui. Demain, il y aura autre chose.", "etal": "etal", "gens": [0, 5, 2], "trocs": [
		{"donne": ["graine", 8]}, {"donne": ["oeuf", 2]}, {"donne": ["lait", 2]}, {"donne": ["gibier", 1]}, {"donne": ["champignon", 3]}, {"donne": ["soupe", 1]},
		{"donne": ["crepes", 1]}, {"donne": ["omelette", 1]}, {"donne": ["navet", 3], "b": 0}, {"donne": ["myrtille", 5], "b": 1}, {"donne": ["canneberge", 5], "b": 2}, {"donne": ["plaquebiere", 5], "b": 3}]},
	"bazar": {"achete": ["bois", "pierre", "laine", "petale", "aulne", "roseau", "givre", "corne", "etoile"], "n": "Nain", "d": "Garanti incassable. Si ça casse, c’est que ce n’était pas le mien.", "nain": 1,
		"dit": [[0, "Tagazok !"], [1, "Ça veut dire bonjour ?"], [0, "Ça veut dire bonjour, bonne santé et beaucoup de bonheur. Le prix, c’est à part."]], "etal": "etal2", "gens": [0, 0, 0], "trocs": [
		{"donne": ["pierre", 8]}, {"donne": ["bois", 10]}, {"donne": ["laine", 2]}, {"donne": ["poudre", 2]}, {"donne": ["potion", 1]}, {"donne": ["retour", 1]},
		{"donne": ["petale", 5]}, {"donne": ["aulne", 4], "b": 1}, {"donne": ["roseau", 5], "b": 2}, {"donne": ["givre", 2], "b": 3}]},
	"armes": {"achete": ["pierre", "aulne", "givre"], "n": "Marchand d’armes", "d": "Armes et outils, prêts à servir.", "etal": "etal_armes", "gens": [3, 4, 1], "f": ["epee", "hache", "pioche", "houe"], "trocs": [],
		"dit": [[0, "Cette épée appartenait à un grand héros."], [1, "Il est mort ?"], [0, "Non, il a eu des enfants. Pour l’épée, c’est pareil."]]},
	"armures": {"achete": ["laine", "ramure", "givre"], "n": "Marchande d’armures", "d": "Plastrons, casques et bottes, à ta taille.", "etal": "etal_armures", "gens": [1, 5, 1], "f": ["plastron", "casque", "sabots"], "trocs": [],
		"dit": [[0, "Aucun client ne s’est jamais plaint de mes armures."], [1, "Ils sont contents ?"], [0, "Ils ne sont pas revenus. Je reste optimiste."]]},
	"tailleur": {"achete": ["laine", "petale", "plume"], "n": "Marchande de vêtements", "d": "Tout est déjà cousu. La vitrine change tous les jours.", "etal": "etal_habits", "gens": [5, 6, 14], "habits": 1, "trocs": [],
		"dit": [[1, "C’est à la mode ?"], [0, "Pas encore. Vous aurez l’air ridicule pendant trois ans, puis vous aurez été visionnaire."]]},
	"epicier": {"achete": ["navet", "oeuf", "lait", "gibier", "champignon", "girolle", "cepe", "luisant", "myrtille", "canneberge", "plaquebiere", "oreille", "queue", "aile"], "n": "Épicier", "d": "Tout pour la cuisine.", "etal": "etal_epices", "gens": [4, 5, 0],
		"dit": [[1, "C’est frais ?"], [0, "Ce matin encore, ça courait."], [1, "C’est un champignon."], [0, "On s’y est mis à trois."]], "trocs": [
		{"donne": ["oeuf", 3]}, {"donne": ["lait", 3]}, {"donne": ["gibier", 2]}, {"donne": ["champignon", 5]}, {"donne": ["girolle", 4]}, {"donne": ["cepe", 3]}, {"donne": ["luisant", 3]}, {"donne": ["navet", 5]},
		{"donne": ["myrtille", 6], "b": 1}, {"donne": ["canneberge", 6], "b": 2}, {"donne": ["plaquebiere", 6], "b": 3}]},
	"aubergiste": {"achete": ["soupe", "ragout", "omelette", "crepes", "oreilles", "queue_rotie", "aile_flambee", "tarte", "kissel", "creme", "poelee", "veloute", "brochette", "luisante", "navet_grille", "champignon_grille", "gibier_grille"], "n": "Aubergiste", "d": "On mange sur place. L’effet du plat dure 5 minutes.", "etal": "comptoir", "gens": [0, 5, 2], "mange": 1,
		"dit": [[1, "C’est quoi, le plat du jour ?"], [0, "Le même qu’hier."], [1, "Et il était bon ?"], [0, "Hier, oui."]], "trocs": [
		{"donne": ["soupe", 1]}, {"donne": ["ragout", 1]}, {"donne": ["omelette", 1]}, {"donne": ["crepes", 1]}, {"donne": ["poelee", 1]}, {"donne": ["brochette", 1]}, {"donne": ["veloute", 1]}, {"donne": ["luisante", 1]},
		{"donne": ["tarte", 1], "b": 1}, {"donne": ["kissel", 1], "b": 2}, {"donne": ["creme", 1], "b": 3}]},
	"mage": {"achete": ["poudre", "flamme", "oreille", "aile", "plume", "luisant", "corne", "etoile", "potion", "retour", "philtre"], "n": "Mage", "d": "Bâtons, potions et vieilles cartes.", "etal": "magie", "gens": [2, 9, 14], "f": ["baton"],
		"dit": [[1, "Vous êtes un vrai mage ?"], [0, "Trente ans d’études."], [1, "Et vous savez faire quoi ?"], [0, "Surtout, ne rien faire. C’est le plus dur."]], "trocs": [
		{"donne": ["potion", 2]}, {"donne": ["retour", 1]}, {"donne": ["poudre", 3]}, {"donne": ["carte", 1]}, {"donne": ["philtre", 1]}]},
}
## Gens des villages : couleur, habit, bonnet, et ce qu'ils disent à tour de rôle : une phrase, ou un dialogue [1 si c'est le joueur qui parle, texte]. Les gardes portent une armure
const PAROLES := {
	"garde": {"n": "Garde", "gens": [[1, 0, 1]], "dit": [
		[[0, "Halte ! Qui va là ?"], [1, "Un aventurier."], [0, "Encore ? Les sept d’hier ont fouillé tous les tonneaux. On n’a même pas de tonneaux."]],
		"Les monstres n’entrent pas ici. Repose-toi si tu veux.", "Si un monstre te poursuit, cours vers nous.", "Certains monstres volent au-dessus de la palissade. On les attend.",
		[[0, "J’ai gagné un niveau ce matin."], [1, "Et ça change quoi ?"], [0, "Rien. Mais je le sens dans les genoux."]],
		[[0, "Minuit, et tout va bien !"], [1, "Il est dix heures du matin."], [0, "Bon. Mais tout va bien."]]]},
	"habitant": {"n": "Habitant", "gens": [[2, 6, 1], [3, 4, 9], [5, 8, 5], [4, 5, 11]], "dit": [
		"Des aventuriers ont combattu notre porte pendant une heure. Elle était ouverte.", "Les maisons sont ouvertes. Tu peux dormir dans un lit, si la nuit tombe.", "Le tableau d’annonces dit ce qui nous manque.", "Les étals changent tous les jours.", "Le sentier mène au grand chemin."]},
	"citadin": {"n": "Passant", "gens": [[0, 4, 1], [1, 6, 6], [2, 7, 5], [3, 5, 11], [4, 8, 4], [5, 9, 9], [1, 1, 2], [3, 2, 2]], "dit": [
		[[0, "Le maire a interdit les émeutes le mardi."], [1, "Et alors ?"], [0, "On les a mises le mercredi. Il y a beaucoup moins de monde."]],
		"L’auberge est sur la place, sous le toit le plus large.", "La haute tour, c’est celle du mage. On peut y monter.", "Chez les artisans, tout le monde peut se servir de la forge.", "Au marché, un article par jour est à moitié prix."]},
	"aventurier": {"n": "Aventurier perdu", "gens": [[4, 9, 1]], "dit": [
		[[0, "On cherchait un donjon, on a trouvé une ville. Ça fait deux heures qu’on cherche le boss."], [1, "Et ?"], [0, "On soupçonne le boulanger."]]]},
}
const COUP_GARDE := 3   ## dégâts d'un garde
## Passants, un à la fois, une tranche sur deux environ. nuit = vient la nuit ; lieu = « eau » (l'étang du village) ou « donjon » (la première entrée), sinon près du tableau ou du village
## Corps : gens [x, y, couleur, habit, bonnet], betes [monstre, modèle, x, y], ronde [animal, nombre, rayon], decor [modèle, x, y] ; centre = ils se regardent
## dit = dialogue [1 si c'est le joueur qui parle, texte], puis demande. Ce qu'il faut faire : apporte, bat (monstres), lampes, dispute, ou rien ; vend = objet vendu contre « cost ». bouton, merci, gain
const PASSANTS := {
	"pecheur": {"n": "Pêcheur", "d": "Une grande silhouette en capuche pêche au bord de l’étang de la clairière.", "lieu": "eau", "decor": [["pecheur", 0, 0]],
		"dit": [[0, "JE SUIS EN CONGÉ."], [1, "Et ça mord ?"], [0, "NON. DÈS QUE J’ARRIVE, ILS FONT SEMBLANT D’ÊTRE DÉJÀ MORTS."]], "demande": "IL PARAÎT QU’EN VACANCES, ON PIQUE-NIQUE. JE N’AI RIEN PRÉVU.",
		"apporte": {"navet": 2, "champignon": 1}, "bouton": "Partager ton pique-nique", "merci": "MERCI. À UN DE CES JOURS.", "gain": {"etoile": 2}},
	"voyante": {"n": "Voyante", "d": "Une voyante est de passage près du village. Elle cherche un héros.", "gens": [[0, 0, 2, 9, 14]],
		"dit": [[0, "La prophétie annonce un héros au regard d’acier."], [1, "C’est moi ?"], [0, "Non, lui, il a un rhume. Vous êtes libre jeudi ?"]], "demande": "Il devait battre trois monstres. N’importe lesquels, la prophétie n’est pas regardante.",
		"bat": 3, "bouton": "Remplacer le héros", "merci": "La prophétie est accomplie. Le héros te remercie, entre deux éternuements.", "gain": {"etoile": 2, "potion": 1}},
	"tourtes": {"n": "Marchand de tourtes", "d": "Un marchand de tourtes s’est installé près du village.", "gens": [[1.05, .15, 0, 5, 1]], "decor": [["etal", 0, 0]],
		"dit": [[0, "Tourte au gibier !"], [1, "Quel gibier ?"], [0, "Un rapide."], [1, "Et il a été attrapé comment ?"], [0, "Ah, celui-là, non."]], "demande": "Une tourte ? C’est toujours une surprise.",
		"vend": "tourte", "cost": {"navet": 2}, "bouton": "Acheter une tourte"},
	"guichet": {"n": "Guichet", "d": "Un korrigan a ouvert un guichet près du village.", "betes": [["korrigan", "", 0, -.55]], "decor": [["guichet", 0, 0]],
		"dit": [[0, "Pour avoir la quête, il faut le formulaire."], [1, "Et pour le formulaire ?"], [0, "Il faut avoir fini la quête."]], "demande": "Il attend, le tampon en l’air. Il faut lui donner quelque chose à tamponner.",
		"apporte": {"champignon": 1}, "bouton": "Tendre un champignon", "merci": "Il tamponne le champignon avec le plus grand sérieux. Ton dossier est complet.", "gain": {"etoile": 2}},
	"inspecteur": {"n": "Inspecteur", "d": "Un inspecteur contrôle l’entrée du donjon numéro 1.", "lieu": "donjon", "gens": [[0, 0, 1, 7, 1]],
		"dit": [[0, "Le coffre bloque la sortie de secours."], [1, "C’est un donjon."], [0, "C’est un lieu qui reçoit du public."]], "demande": "Et il fait sombre. Il me faut trois lanternes autour de l’entrée, c’est la règle.",
		"lampes": 3, "bouton": "Montrer les lanternes", "merci": "Tout est en règle. Les monstres peuvent recevoir du public.", "gain": {"etoile": 3}},
	"moutons": {"n": "Assemblée", "d": "Des moutons se sont réunis en cercle près du village.", "nuit": 1, "gens": [[0, 2.7, 4, 8, 7]], "ronde": ["mouton", 7, 1.7],
		"dit": [[0, "Ne les dérangez pas, ils votent."], [1, "Pour quoi ?"], [0, "On ne sait pas. Mais l’an dernier, on a changé de roi."]], "demande": "Partez sur la pointe des pieds. Le vote est secret.",
		"bouton": "S’éloigner sans bruit", "merci": "Un mouton a laissé un peu de laine pour toi. C’est sans doute un remerciement.", "gain": {"laine": 2}},
	"draugar": {"n": "Trois draugar", "d": "Trois draugar aux cheveux longs répètent leurs chansons près du village.", "nuit": 1, "betes": [["draugr", "draugr>chevelure", -1.1, .2], ["draugr", "draugr>chevelure", 0, -.4], ["draugr", "draugr>chevelure", 1.1, .2]],
		"dit": [[0, "Nos chansons parlent de neige, de nuit et de solitude."], [1, "C’est triste."], [0, "Oh, merci !"]], "demande": "Les voisins se plaignent : le bruit réveille les vivants. Il nous faudrait un tambour, pour ne plus les entendre.",
		"apporte": {"bois": 6}, "bouton": "Fabriquer un tambour", "merci": "Enfin un tambour ! Écoute, celle-ci s’appelle « Neige ». La suivante aussi.", "gain": {"etoile": 2, "poudre": 2}},
	"troll_pont": {"n": "Troll sans pont", "d": "Un troll tourne en rond près du village. Il cherche quelque chose.", "nuit": 1, "betes": [["troll", "", 0, 0]],
		"dit": [[0, "J’ai perdu mon pont."], [1, "Comment perd-on un pont ?"], [0, "Il était derrière moi. Je me suis retourné."]], "demande": "Vous n’en auriez pas un autre ? Même petit.",
		"apporte": {"bois": 10, "pierre": 4}, "bouton": "Construire un petit pont", "merci": "Il est parfait ! Pour traverser, ce sera une pierre.", "gain": {"etoile": 3}},
	"trolls": {"n": "Trois trolls", "d": "Trois trolls préparent leur dîner près du village. Ils ne sont pas d’accord.", "nuit": 1, "centre": 1, "betes": [["troll", "", 0, -1.5], ["troll", "", -1.35, .8], ["troll", "", 1.35, .8]], "decor": [["marmite", 0, 0]],
		"dit": [[0, "Bouilli !"], [0, "Rôti !"], [1, "Et la sauce ?"], [0, "… Il a raison. Et la sauce ?"]], "demande": "Ils ont oublié l’heure. S’ils se disputent encore au lever du soleil…",
		"dispute": ["Et le sel ?", "Avec ou sans oignons ?", "Et qui fait la vaisselle ?"], "merci": "Le soleil s’est levé. Les trois trolls n’ont toujours pas choisi la sauce.", "gain": {"etoile": 3, "champignon": 3}},
}
## Annonces du tableau, trois à la fois. apporte = objets à donner, ou bat = [monstre, nombre] ; gain = récompense ; b = biome qui doit être ouvert. id : ne jamais le changer, il est sauvé
const ANNONCES := [
	{"id": "bois", "d": "La réserve de bois du village est vide.", "apporte": {"bois": 15}, "gain": {"gland": 8, "etoile": 1, "laine": 2}},
	{"id": "pierre", "d": "On répare le chemin, et il manque des pierres.", "apporte": {"pierre": 12}, "gain": {"gland": 8, "etoile": 1, "graine": 6}},
	{"id": "navet", "d": "Une famille nombreuse prépare une grande soupe.", "apporte": {"navet": 4}, "gain": {"gland": 8, "etoile": 1, "lait": 2}},
	{"id": "champignon", "d": "La guérisseuse n’a plus de champignons.", "apporte": {"champignon": 3}, "gain": {"gland": 8, "etoile": 1, "potion": 1}},
	{"id": "petale", "d": "On prépare une fête, et il faut des fleurs.", "apporte": {"petale": 4}, "gain": {"gland": 8, "etoile": 1, "laine": 1}},
	{"id": "oeuf", "d": "Le boulanger cherche des œufs frais.", "apporte": {"oeuf": 3}, "gain": {"gland": 16, "etoile": 2}},
	{"id": "korrigan", "d": "Des korrigans renversent les clôtures.", "bat": ["korrigan", 4], "gain": {"gland": 16, "etoile": 2}},
	{"id": "follet", "d": "La nuit, des feux follets égarent les voyageurs.", "bat": ["follet", 2], "gain": {"gland": 16, "etoile": 2, "poudre": 2}},
	{"id": "myrtille", "d": "Les enfants rêvent d’une tarte aux myrtilles.", "apporte": {"myrtille": 6}, "gain": {"gland": 16, "etoile": 2, "oeuf": 2}, "b": 1},
	{"id": "aulne", "d": "Un luthier a besoin de bois d’aulne.", "apporte": {"aulne": 5}, "gain": {"gland": 16, "etoile": 2, "poudre": 3}, "b": 1},
	{"id": "kobold", "d": "Des kobolds bloquent l’entrée d’une mine.", "bat": ["kobold", 3], "gain": {"gland": 24, "etoile": 3}, "b": 1},
	{"id": "schrat", "d": "Un schrat fait peur aux bûcherons.", "bat": ["schrat", 2], "gain": {"gland": 16, "etoile": 2, "aulne": 3}, "b": 1},
	{"id": "roseau", "d": "Il faut des roseaux pour refaire un toit.", "apporte": {"roseau": 8}, "gain": {"gland": 16, "etoile": 2, "laine": 2}, "b": 2},
	{"id": "kikimora", "d": "Des kikimoras emmêlent tous les filets de pêche.", "bat": ["kikimora", 3], "gain": {"gland": 24, "etoile": 3, "plume": 1}, "b": 2},
	{"id": "givre", "d": "Un verrier cherche des cristaux de givre.", "apporte": {"givre": 4}, "gain": {"gland": 24, "etoile": 3, "potion": 1}, "b": 3},
	{"id": "draugr", "d": "Des draugar rôdent trop près des chemins.", "bat": ["draugr", 3], "gain": {"gland": 32, "etoile": 4}, "b": 3},
]
