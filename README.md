# AETHER — Les Mondes suspendus

Jeu VR complet en 5 mondes, **Les Jardins célestes**, **La Cité silencieuse**, **Les Profondeurs de cristal**, **Le Désert inversé** et **Le Cœur de l'Aether**, pour Meta Quest 3 (.apk) et PC Windows (.exe).

Moteur : Godot 4.7.2 (gratuit, open source), rendu Compatibility, OpenXR + plugin OpenXR Vendors (Meta).
Toute la compilation se fait sur GitHub Actions : aucun PC nécessaire.

## Contenu du prototype

- Réveil dans le sanctuaire, voix mystérieuse.
- Télékinésie : attirer 3 cristaux d'Aether (deux sur des îlots flottants, un enfermé derrière une membrane).
- Lame énergétique : trancher la membrane, frapper les drones.
- Bouclier énergétique : bloquer et renvoyer les tirs des drones.
- Manipulation temporelle : ralentir le temps 4 s (recharge 6 s).
- Pont de lumière, 2 drones gardiens.
- Zone 2, le Jardin des cascades : 3 anneaux à traverser avec un cube, puis une sentinelle rose et 3 drones avant le portail.
- Confort VR : déplacement continu ou téléportation seule, rotation par crans ou fluide, vignettage, mode assis.
- Sans casque, l'.exe se joue au clavier et à la souris.

## Monde 2 — La Cité silencieuse

- Toits d'une métropole éteinte au crépuscule (gris froid, orange, bleu nuit).
- Portails liés : on les traverse à pied, et les objets tenus ou lancés les traversent aussi.
- Trancher le verrou du portail, passer sur la tour des sentinelles, rapporter 2 cœurs d'énergie,
  vaincre les drones orange.
- Zone 2 : navette vers le relais (drones pendant le trajet), noyau géant protégé par 3 conduits à trancher, portail sur le toit.
- Sur PC, F5 passe directement au monde suivant (pour tester).

## Monde 3 — Les Profondeurs de cristal

- Caverne violette, indigo et turquoise, gouffre sans fond, cristal d'origine.
- Gravité : une plaque violette fait basculer la gravité, on marche sur le mur pour franchir le gouffre.
  La bascule passe par un court fondu au noir, sans rotation imposée de la vue.
- Rideau de cristal à trancher, sentinelle sur un pilier, 2 cristaux de résonance, drones de cristal.
- Zone 2, le puits de résonance : 3 plaques de gravité (sol, mur, plafond), un moulinet sur le mur, 3 cristaux au plafond, portail suspendu.

## Monde 4 — Le Désert inversé

- Sable doré, obsidienne et ambre ; le ciel est une mer de dunes, un soleil d'ambre géant.
- Une rampe mène à une plaque qui retourne la gravité : la route passe au plafond, au-dessus du vide.
- Deux moulinets de sable trop rapides : ralentir le temps pour passer. Un voile de sable à trancher.
- Retour sur la mesa : 2 cœurs d'ambre (obélisque, cage), sentinelle, drones.
- Zone 2, le temple du sablier : une dalle ouvre la porte 2 s seulement (ralentir le temps pour passer), 2 sentinelles d'ambre, puis une plaque renvoie au plafond où attend le portail.

## Monde 5 — Le Cœur de l'Aether

- Station entre les dimensions : noir profond, blanc et bleu électrique, anneaux géants, Cœur d'énergie animé.
- Construction : attirer par télékinésie des fragments flottants et les emboîter dans les silhouettes bleues pour reconstruire le passage.
- Arène de trois gardiens (bouclier pour renvoyer les tirs, lame), puis la porte s'ouvre.
- Zone 2, l'Écho du Gardien : reconstruire le pont sous les tirs de drones, briser 3 pylônes gardés par des lames de lumière (ralentir le temps), vaincre l'Écho géant ; un pont de lumière mène au Cœur.
- La vérité sur le joueur et la Grande Fracture, puis trois fins au choix : Restaurer, Créer, Libérer.

## Menus et sauvegarde

- Menu titre dans le sanctuaire : Continuer, Nouvelle partie, Choisir un monde (mondes atteints), Options et confort, Commandes.
- Pause en jeu : bouton Menu (main gauche) en VR, Échap ou Tab sur PC. En VR on vise avec la main droite et on valide à la gâchette.
- La progression, les options de confort et les volumes (musique, bruitages) sont sauvegardés.

## Fluidité

- Rendu : Forward+ sur PC (Vulkan), Compatibilité sur Quest (léger).
- Options > Qualité graphique : basse, moyenne, haute, ultra (PC seulement), sauvegardée. Par défaut : ultra sur PC, moyenne sur Quest.
  - Ultra (PC) : occlusion ambiante, lumière indirecte (SSIL), reflets sur les sols polis (SSR), ombres douces 8192,
    ombres des grandes lampes ; sur écran, rendu suréchantillonné 2x2 + MSAA 2x (image nette, sans FXAA ni flou de profondeur),
    en VR MSAA 4x. Lueur resserrée autour des néons (v16 : corrige les zones floues).
    v17 : suréchantillonnage adapté à l'écran (1080p 2x2, 1440p 1,5x, 4K 1x), main gauche et reflet du soleil moins éblouissants.
  - Basse : résolution 3D réduite (75 % PC, 80 % Quest), sans anticrénelage, sans lueur ni ombres, 40 % des particules.
  - Moyenne : pleine résolution, MSAA 2x ; sur PC lueur et ombres courtes (30 m), 75 % des particules.
  - Haute : MSAA 4x ; sur PC lueur, ombres longues (60 m) et occlusion ambiante. Sur Quest, lueur et ombres restent coupées.
- Options > Compteur d'images/s (ou F3 sur PC) : images/s, cible (fréquence du casque ou 60), pire image en ms, qualité.
  Vert = fluide, jaune = un peu juste, rouge = trop lent.

## Profondeur (v15)

- scripts/depth.gd ajoute à chaque monde des couches lointaines qui s'estompent dans la brume :
  archipel d'îles flottantes (monde 1), métropole jusqu'à l'horizon (monde 2), colonnes et cristaux au fond du gouffre (monde 3),
  mesas sur la mer de dunes (monde 4), modules de station dans le noir (monde 5). Deux fois moins d'objets sur Quest.
- PC (haute, ultra) : perspective aérienne et brume basse.

## Installateur Windows

- La CI produit aussi `AETHER_Setup.exe` (artefact « AETHER-Windows-installateur ») : écran de démarrage avec le logo,
  musique du menu titre pendant l'installation, galerie des cinq mondes, raccourcis menu Démarrer et bureau, désinstallation.
- Script : `installer/aether.nsi` (NSIS). Images : `tools/make_installer_art.py`.

## Son

- Tous les sons sont créés par synthèse par `tools/gen_audio.py` (aucun fichier externe, aucune licence) : bruitages des pouvoirs, ennemis, portails, et une musique en boucle par monde.
- Les sons sont placés en 3D dans le casque ; ralentir le temps ralentit aussi le son.

## Commandes

**Quest 3 — main gauche** : stick = marcher, gâchette = télékinésie, poignée = bouclier,
X = assis/debout, Y = rotation crans/fluide, clic stick = téléportation seule, Menu = aide.

**Quest 3 — main droite** : lame, stick gauche/droite = tourner, stick vers l'avant puis relâcher = téléportation,
B = ralentir le temps, clic stick = vignettage.

**PC** : ZQSD (ou WASD), souris, clic gauche = lame, clic droit maintenu = télékinésie, E = bouclier,
A = ralentir le temps (Q en QWERTY), Espace = saut, H = aide, Échap = libérer la souris.

## Compilation

Chaque `git push` sur `main` lance `.github/workflows/build.yml`, qui produit deux artefacts :

- `AETHER-Quest3-apk` : `AETHER_Quest3.apk`
- `AETHER-Windows-exe` : `AETHER.exe` (un seul fichier)

## Signature de l'APK

Sans secret, chaque compilation signe l'APK avec une clé temporaire : il faut désinstaller l'ancienne
version du casque avant d'installer la nouvelle. Pour garder la même clé, ajouter au dépôt les secrets
`AETHER_KEYSTORE_BASE64` (keystore encodé en base64, alias `aether`) et `AETHER_KEYSTORE_PASSWORD`.

## Arborescence

- `project.godot`, `export_presets.cfg` : configuration Godot et exports.
- `scenes/main.tscn` : scène de départ.
- `scripts/` : tout le jeu (le décor est construit en code, pas de modèle 3D externe).
- `.github/` : compilation automatique.
