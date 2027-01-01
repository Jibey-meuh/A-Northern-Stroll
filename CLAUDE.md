# A Northern Stroll (Godot 4.7.2, GDScript)
Jeu coopératif 3D isométrique mignon pour Android. Lire ce fichier, puis n'ouvrir que le fichier utile.
## Où modifier quoi (`jeu/code/`)
- `donnees.gd` : monstres, objets, cultures, outils, objectifs, compétences, transformations (`FORMES`), établis et recettes (`ETABLIS`, `RECETTES`), plats et leurs bonus (`PLATS`, lus par `Jeu.bonus()`), matières et couleurs (`TEINTES` : ajouter à la fin, le numéro est sauvé). Ajouter du contenu = ajouter une ligne ici.
- `langue.gd` : anglais (par défaut) ; le texte français du code est la clé. Tout nouveau texte y a sa ligne.
- `modeles.gd` : modèles 3D faits de formes simples. `son.gd` : bruitages fabriqués par le code.
- `monde.gd` : cases, génération par blocs de 16 (île de 1024 x 1024, donjons rangés au-delà de x = 1280), collisions, sauvegarde. `codes.gd` : codes des mondes, trois mots. `betes.gd` : comportement des monstres et du gibier (`fuit`). `animaux.gd` : animaux à apprivoiser (`ANIMAUX` dans `donnees.gd`), sauvés dans `Monde.animaux` ; affichage en lots dans `rendu.gd` (`_troupeau`, `ALLURES`).
- Vêtements : `HABITS`, `BONNETS`, `TEINTURES` dans `donnees.gd` (ajouter à la fin), modèles `h_…`, `b_…`, `j_…` ; `Jeu.tenue()` met tout dans un seul nombre, `Rendu.mailles_habit()` soude vêtements et armure au corps (aucun appel de dessin en plus) ; menu `ouvrir_vestiaire`.
- Maisons (`monde.gd`, puis « maisons » dans `jeu.gd`) : tout est une case ordinaire, rangée avec un décalage. Étage = c + `DESSUS` ; mur entre deux cases = c + `BORD_H` ou `BORD_V` (`Monde.arete`) ; sol aplani = c + `SOCLE`. Pour comparer des positions de niveaux différents : `Monde.au_sol()`. Date d'un objet construit = teinte + 16 x quart de tour (ou forme du toit).
- Boss : une ligne dans `MOBS` (`boss`, `onde`, `appelle`, `fin`), gestes dans `betes.gd` (`_boss_en_cercle`), arrivée dans `Jeu._appeler_boss`, victoires dans `Monde.vaincus`. Transformation : `FORMES`, modèle du même nom, icône `i_…` et attaches dans `Rendu.CORPS`. Brumes : `ciel.gd` (`foret`, `marais`). Bonds : `saute` ; boss en deux temps : `suite` (la maison `hutte`, puis `yaga`) ; gardiens de coffres : `Jeu.GARDIENS` ; fioles : `fiole` dans `FORMES`, états 8 et 9 des boss.
- Biomes du sud au nord : prairie, `front()`, Forêt-Noire, `front2()`, Marais (`_case_marais`, `_tracer_marais`). Un passage s'ouvre par `Monde.objet()` (`portail`, `portail2`). Anciens mondes : `secs` (blocs sans étang autour des constructions) et `habite` (passage déjà ouvert). Nager : `Monde.nage`, vrai seulement pendant le pas du joueur.
- Murs, planchers et tapis sont soudés en un maillage par bloc et par étage (`_souder` dans `rendu.gd`, `maison.gdshader`) : un nouveau modèle de mur ne coûte pas d'appel de dessin. Boîtes sans faces cachées : `FACES` dans `modeles.gd`.
- `rendu.gd` : terrain, décor groupé, animations, caméra. `ciel.gd` : soleil, météo. `*.gdshader` : vent, secousses, eau.
- `carte.gd` : carte de la zone et du monde, doigts, zoom. `interface.gd` : boutons, menus. `reseau.gd` : jeu à plusieurs. `jeu.gd` : joueur, actions, commandes, règles.
- Sens de l'écran (`P.ecran`, `Jeu._tourner`) : tout menu doit tenir debout (360 de large) et couché (360 de haut). Grilles avec `_grille()`, jamais de nombre de colonnes fixe ; `placer()` et `_adapter()` replacent tout quand le téléphone tourne. Essais : `tourner` (dans `solo`), `photos_couche`, `photos_couche 720 1600`.
## Règles
- Priorité aux téléphones anciens : rendu `gl_compatibility`, MultiMesh, peu de polygones, pas d'effet plein écran. Quatre qualités d'image, baisse automatique.
- L'hôte décide (monstres, temps) ; tout message réseau reçu est vérifié. Changer un message = changer `Reseau.VERSION`.
- GDScript : ne jamais écrire `if a: x; if b: y` (ni `if a: if b: y`, ni `if a: for … : if b: y`) suivi d'une ligne `elif`/`else` (elle se rattache au mauvais `if`).
- Couleurs : en gl_compatibility, ne pas convertir les couleurs des sommets ; l'énergie du soleil à ombres est compensée dans `ciel.gd`.
- Un monde se refabrique à partir de sa graine : ni `sin()`, ni `cos()`, ni `randf()` dans la génération. La changer déplace le décor des mondes déjà commencés : le dire dans le journal.
## Versions
- Numéro `0.x.y` dans `jeu/project.godot` (seul endroit à changer) : x + 1 pour une nouveauté (y revient à 0), y + 1 pour une correction ou un petit ajout. 1.0.0 = sortie.
- À chaque version : une entrée dans `CHANGELOG.md` (anglais puis français), `bash outils/fabriquer.sh`, puis `bash outils/publier.sh` (page de téléchargement `outils/page/` et APK, sur la branche `apk`, servie par GitHub Pages).
- Humour (jeux de mots, allitérations, clins d'œil de linguiste) : à proposer à Jibey, jamais ajouté sans son accord, et drôle en anglais comme en français.
## Commandes
- Installer : `bash outils/installer.sh`. Fabriquer l'application : `bash outils/fabriquer.sh` -> `export/northern-stroll.apk`.
- Essais, depuis `jeu/` : `godot --headless --script res://test/essai.gd -- solo` ; `mondes 0` (20 graines en lançant 0, 5, 10, 15 ensemble) ; `vitesse` ; `heros`, `batir`, `animaux`, `cuisine`, `etablis`, `habits`, `foret` et `marais` (dans `solo`) ; `photos_heros`, `photos_animaux`, `photos_cuisine`, `photos_batir`, `photos_etablis`, `photos_habits`, `photos_foret` et `photos_marais` ; `hote` et `invite` ensemble (avec `XDG_DATA_HOME` différent) ; `photos` sous `xvfb-run` avec `--rendering-driver opengl3`.
- `outils/test.keystore` signe les versions d'essai. Jamais dans le dépôt ; la garder, sinon il faut désinstaller pour mettre à jour.
