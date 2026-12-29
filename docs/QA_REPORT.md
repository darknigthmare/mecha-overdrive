# Rapport QA — MECHA OVERDRIVE 2.31.0

## Corps étrangers · 29 décembre 2026

[Registre et captures](guide-circuit-zero.html#pilotes231) · [Au sol](SOL_231.md) · [En suspension](PELAGIQUES_231.md) · [Commandes en cabine](CABINES_231.md) · [Manifeste](../godot3d/build.json)

Le [workflow](../.github/workflows/quality.yml) compte 130 scénarios Godot. Les quatre nouveaux scénarios sont passés sous Godot 4.7.2 en mode sans affichage. Les essais de lecture et d’écriture du profil emploient des dossiers isolés.

| Scénario | Contrôles effectués |
|---|---|
| [Licences et dossiers](../godot/tests/xeno_roster_test.gd) | Dix-huit licences distinctes et conservées après conversion JSON, douze essais sans écriture, navigation clavier et manette simulée, changement de modèle à distance, affectation, vingt archives et portraits des rivaux. |
| [Pilotes terrestres](../godot/tests/xeno_ground_test.gd) | Six modèles articulés et leurs doublures compactes, limites de géométrie, analyse des appuis sur sol plan à trois allures. |
| [Pilotes en suspension](../godot/tests/xeno_pelagic_test.gd) | Corps et doublures, échantillonnage de 96 poses par pilote, limites de déformation, nombre de surfaces et de triangles. |
| [Cabines](../godot/tests/xeno_cockpit_test.gd) | Douze paires de commandes, sept cabines, trois machines télécommandées et 108 poses. Contrôle du dossier, de la traverse et du volume de verrière. Maximum relevé de 2 480 triangles pour l’intérieur échantillonné. |

Le [test de licence](../godot/tests/licence_test.gd) vérifie séparément l’abandon d’un essai, le refus d’un indice hors limites et le rétablissement du profil lors d’une écriture échouée. Le contrôle statique conserve la liste des huit dossiers historiques et vérifie les douze textes d’espèces ainsi que l’identité des deux planches entre le guide et le moteur.

### Vérifications Web

- `npm run qa` et `npm run progress` ont abouti. La grille de progression historique ne mesure pas ce lot.
- `npm run test:portal` couvre neuf formats de bureau et dix tactiles simulés. `npm run test:browser` vérifie la course légère, l’arrivée, le chrono et le Grand Prix.
- Chromium WebGL 2 sous SwiftShader. Captures des douze pilotes au stand, choix d’un pilote, essai des pinces, vue des capteurs et test de cohésion. Les captures ont précédé l’intégration des dossiers au Codex. L’export final a fait l’objet d’un second passage.
- Guide autonome à 390 et 1 280 pixels. Sélection des douze fiches, navigation au clavier, comparaison des anciennes images et des vues de stand, vérification des images et des ancres. `node tools/portable-guide.mjs` produit le même fichier que la copie contrôlée.

Les commandes tactiles sont émulées. Le rendu logiciel ne permet pas de déduire une fréquence sur un vrai téléphone ou une console. Les maillages restent procéduraux. Le quartz et la cloche ont un aspect brillant opaque. Les modèles compacts des passants et des cabines simplifient l’articulation. Les appuis au sol supposent une surface plane. Les espèces en suspension restent soumises aux limites des trajets à pied.

Paquet de 60 139 860 octets en 21 fragments. Empreinte des sources `ff97724e6b38a969b0e8a4c2a6107ede5dfb10d26eb7e31739e99fba8b387401`. Fichier autonome du jeu de 95 435 118 octets.

# Historique · MECHA OVERDRIVE 2.30.0

## Sous la verrière · 29 décembre 2026

[Visite du stand](VERRIERE_230.md) · [Préparation et résultats](PREPARATION_230.md) · [Guide comparatif](guide-circuit-zero.html#compare230) · [Manifeste](../godot3d/build.json)

Le [workflow](../.github/workflows/quality.yml) compte 126 scénarios Godot, dont les cinq ajouts suivants. Les cinq ont passé les vérifications locales dans Godot 4.7.2 en mode sans affichage.

| Test | Ce que couvre le contrôle |
|---|---|
| [Licence](../godot/tests/licence_test.gd) | Six images distinctes, sélection temporaire, validation gratuite limitée au pilote, simulation d’échec puis seconde tentative. |
| [Banc de contrôle](../godot/tests/preflight_test.gd) | Trois essais, six indicatifs, commandes T et X, retour au repos, profil inchangé, son coupé, vue fixe et sortie. |
| [Gestes](../godot/tests/grasp_test.gd) | Opposition du pouce, flexion des doigts, pointage et contact avec les poignées, appuis sur sol plan. |
| [Visages](../godot/tests/facial_performance_test.gd) | Géométrie de proximité, articulation, regard, continuité du matériau et retour à un maillage léger. |
| [Écrans du stand](../godot/tests/pit_display_test.gd) | Instruments, pièces, podium et chronométrage, grands caractères, contraste, emprise des commandes et fermeture des scènes. |

Le diagnostic de fréquence isole l’inspection animée. Le test [Fluidité](../godot/tests/quality_report_test.gd) vérifie six séries, les quantiles et le nombre d’images au-dessus de 33,34 ms après rotation du tampon. Le test [Grand Tour](../godot/tests/weekend_test.gd) laisse le serveur audio libérer la dernière grille. Une limite externe de 210 s empêche une fermeture bloquée de consommer tout le temps du workflow.

### Vérifications Web

- Les commandes `npm run qa` et `npm run progress` ont abouti. Le tableau de couverture historique de la bible s’arrête à la 2.24. Il ne chiffre pas le photoréalisme.
- `npm run test:portal` a validé 9 configurations de bureau et 10 tactiles. Le pointeur immobile ne reprend plus la sélection au clavier lors du retour au portail.
- `npm run test:browser` a exercé la course légère, un objet, la pause, la reprise, l’arrivée, le chrono et le Grand Prix.
- Chromium WebGL 2 sous SwiftShader, scène de jeu à 960 × 540. Ouverture des six portraits, rotation des vues, commandes des gants, de la radio et du moteur, retour au menu et ouverture hors ligne. Contrôle du fichier autonome à 844 × 475 avec interaction tactile simulée, licence de Taal, cabine, radio et retour. Aucun message d’erreur dans ces parcours.
- Guide à 390 et 1 280 px de large. Vérification des images, du changement de vue au clavier, des comparaisons avant/après, des liens internes et de la largeur du document.

Le rendu logiciel et les tailles simulées ne mesurent pas la cadence sur téléphone ou console. La disponibilité des voix françaises, la latence des périphériques physiques et les performances sur GPU mobile restent à contrôler sur matériel.

Paquet de 56 905 928 octets en 19 fragments. Empreinte des sources `7ad58c104080c8ff5f19749db8157b95aed4a1da75b18d7b48d03d4663c9bd8c`. Fichier autonome de 91 125 123 octets.

# Historique · MECHA OVERDRIVE 2.29.0

## Avant la grille · 29 décembre 2026

[Visite du stand](AVANT_GRILLE_229.md) · [Guide illustré](guide-circuit-zero.html#stand229) · [Manifeste](../godot3d/build.json)

Les quatre nouveaux scénarios rejoignent les 117 suites du [workflow](../.github/workflows/quality.yml). Ils sont exécutables séparément dans Godot 4.7.2. Les données de chaque suite sont isolées localement. Un premier passage du parcours de championnat a révélé que le libellé de reprise était uniquement dessiné. La commande porte désormais son texte natif et la reprise jusqu’au retour du podium passe le contrôle.

| Contrôle | Points à vérifier |
|---|---|
| [Stand](../godot/tests/stand_test.gd) | Noms accessibles, profil, focus, reprise, enregistrement, quatre tracés, dix châssis, portrait, rotation, pincement, zone morte du stick, retour et destruction de la cabine sans écriture sur le profil. |
| [Anatomie](../godot/tests/anatomy_test.gd) | Proportions, nœuds, gants, bottes, pièces proches et lointaines, implantation et mouvement des personnages. |
| [Portraits](../godot/tests/faces_test.gd) | Six identités, maillages de proximité et de cockpit, animation, réglages de confort. |
| [Visière](../godot/tests/visor_test.gd) | Commandes, contraste, directions à suivre, arrivée et retrait du guidage, données de course. |
| [Portail](../tests/portal_browser.py) | Neuf configurations bureau et dix tactiles. Emprise des cibles, manette simulée, navigation au clavier et rechargement hors connexion. |
| [Édition légère](../tests/browser_smoke.py) | Huit concurrents, accélération après le compte à rebours, objet, pause, résultat, chrono et Grand Prix. Attente du départ simulé au lieu d’un délai mural fixe. |

Les commandes `npm run qa`, `npm run progress`, `npm run test:portal` et `npm run test:browser` ont été contrôlées. Les deux dernières requièrent Playwright et Chromium. Le guide autonome a été ouvert à 390 et 1 280 pixels avec ses huit vues du stand, ses quatre vues des quais et ses quatre profils. Les images du guide proviennent de scènes WebGL de contrôle et d’une exécution du jeu pendant le développement de la 2.29.

Les 121 suites ont un résultat local positif, en cumulant le passage général et les relances ciblées. Après réimport du modèle optimisé, les contrôles du week-end, du hangar et des navires ont été relancés. Le [contrôle de géométrie des navires](../godot/tests/dock_ship_test.gd) conserve la limite de 18 000 triangles et vérifie aussi la présence du corps et les proportions de la tête. Les quatre navires, techniciens compris, affichent de 12 620 à 14 372 triangles et huit maillages chacun.

Le lancement du fichier autonome ouvre le stand, les quais et la carte. La copie Web a été installée puis rechargée avec le réseau désactivé. Les empreintes du moteur et du paquet embarqués dans le fichier autonome correspondent au manifeste Web.

Paquet Godot de 53 877 676 octets en 18 fragments. Empreinte des sources `9cd0505ca9e6657a744eae85833e22a10f8042dfd80a28ed9ea5953114e9b3d6`. Fichier autonome de 87 102 321 octets. Vérifications graphiques avec Chromium, WebGL 2 et SwiftShader. Les contrôles clavier, tactiles et manette sont simulés. Les mesures de cadence, de chauffe sur mobile et de latence d’une manette physique restent à effectuer.

# Historique · MECHA OVERDRIVE 2.28.0

## Au ras de la piste · 29 décembre 2026

[Visite et commandes](PISTE_228.md) · [Quais](QUAIS_228.md) · [Marchands](VITRINES_228.md) · [Volets](REFROIDISSEMENT_228.md)

Le [workflow](../.github/workflows/quality.yml) compte 117 suites Godot 4.7.2. Les cinq nouvelles suites complètent les 112 de la 2.27. Les scénarios locaux isolent les sauvegardes de chaque suite.

| Contrôle | Vérifications |
|---|---|
| [Vue à pied](../godot/tests/walk_camera_test.gd) | Trois vues sur les quais et en ville, quatre côtés d’un mur, rayon parallèle, clic, glissement et relâchement à douze pixels. |
| [Viaduc et postes TV](../godot/tests/viaduct_test.gd) | 48 tronçons, 1 344 dalles, bords et balises, fermeture du tour, orientation, coordonnées de texture et 576 cadrages sur trois voies. |
| [Film de rue](../godot/tests/street_replay_test.gd) | Clavier, boutons, disposition en grand texte, changement de pilote, retour après une coupe, cadrage et focale, restauration de la vue et mouvements réduits. |
| [Commerces](../godot/tests/shopfront_test.gd) et [lumière](../godot/tests/radiance_test.gd) | 64 devantures, deux surfaces par adresse, horloges, enseignes, emprises et lumière sur les huit adresses de Néréide. |
| [Ponts roulants](../godot/tests/dock_industry_test.gd) | 32 installations, position du crochet, supports, passage sous la charge, pause et reprise. |
| [Radiateurs](../godot/tests/cooling_vanes_test.gd) | Dix familles, deux niveaux de détail, températures par côté, freinage, boost, pause, cockpit et réglages de confort. |

Le [manifeste](../godot3d/build.json) décrit 53 653 640 octets répartis en 18 fragments. L’empreinte des sources vaut `1589d9a7c950f6ad158d419cedaca1c29b47ac0ea66e4c6e8763f3cb95a790a4`. Le jeu HTML autonome compte 88 303 573 octets.

Le guide est contrôlé à 390 et 1 280 pixels avec ses quatre profils, ses deux sections dépliables de visite et ses liens internes. Les essais graphiques emploient Chromium et WebGL 2 avec SwiftShader. Ils ne mesurent ni la fréquence d’affichage sur téléphone ni le rendu Vulkan sur carte graphique dédiée.

Une capture isolée de la 2.27 présentait des bandes colorées sur la vue haute pendant la pose des barrières. Les vues figées de contrôle n’ont pas permis d’en déterminer la cause. Les nouveaux raccords du viaduc et l’initialisation des instances inactives sont vérifiables séparément. Le départ en mouvement reste un point de surveillance sur appareil réel.

# Historique · MECHA OVERDRIVE 2.27.0

## Après la pluie · 29 décembre 2026

[Visite et profils](APRES_LA_PLUIE_227.md) · [Relecture](REPLAY_URBAIN_227.md) · [Films](FILMS_227.md) · [Atelier](ATELIER_227.md)

Le [workflow](../.github/workflows/quality.yml) compte 112 suites Godot 4.7.2. Les cinq nouvelles suites complètent les 107 de la 2.26. Les scénarios locaux isolent les sauvegardes de chaque suite.

| Contrôle | Vérifications |
|---|---|
| [Films de rue](../godot/tests/street_replay_test.gd) | Huit quartiers, 32 positions de pilotes, 32 glissières, lecture à la souris ou au doigt, pauses, grand texte, mouvements réduits et sauvegarde inchangée. Limite de 150 s. |
| [Archives](../godot/tests/film_residue_test.gd) | Huit coques, sauts temporels, ancienne archive, canaux manquants, archive mal formée et durée limite de 30 minutes. |
| [Entretien](../godot/tests/service_bay_test.gd) | Dix châssis, gestes des techniciens, jets et torches, pause, reprise, lavage du quai et retour de course. |
| [Quartiers](../godot/tests/street_weather_test.gd) | Huit installations, masques des magasins, quatre livrées, direction, éclairage, état au retour à pied, niveaux de détail et recul dans le temps. |
| [Fluidité](../godot/tests/quality_report_test.gd) | Chronologie circulaire de 240 mesures, médiane, P95, fréquence moyenne, réglage Auto, réinitialisation et texte agrandi. Intervalles synthétiques limités au test. |

Le [manifeste](../godot3d/build.json) décrit 53 612 972 octets répartis en 18 fragments. L’empreinte des sources vaut `9871baad281163fbcf8ebfde5f2d215e0411f6361cb0b8e51f9c7816063e7bbb`. Le jeu HTML autonome compte 88 257 126 octets.

Le guide autonome est contrôlé à 390 et 1 280 pixels. Les quatre réglages mettent à jour le conseil et les liens internes rejoignent leur section. Le rendu WebGL 2 est vérifié sous Chromium avec SwiftShader. Les contrôles visuels utilisent une scène isolée pour atteindre un instant donné du film et du lavage. La validation de la distribution emploie le HTML autonome et le paquet servi localement.

La fluidité sur téléphone et le rendu Forward+ sous Vulkan restent à évaluer sur matériel réel.

# Historique · MECHA OVERDRIVE 2.26.0

## Éclat des circuits · 29 décembre 2026

[Visite guidée](ECLAT_226.md) · [Armures](ARMURES_226.md) · [Pilotes](PILOTES_226.md) · [Glissières et appuis](APPUIS_226.md)

Le [workflow](../.github/workflows/quality.yml) compte 107 suites Godot 4.7.2, dont cinq nouvelles. Les commandes de test utilisent un dossier de données isolé par suite. Les cas de sauvegarde défaillante provoquent volontairement des avertissements d’écriture. L’import sans cache a permis de corriger le chargement du modèle des équipages. Godot résout le GLB à la première utilisation après l’import des ressources.

| Contrôle | Ce qui a été vérifié |
|---|---|
| [Matériaux](../godot/tests/armor_finish_test.gd) | Dix familles sur deux niveaux de détail, six finitions, tangentes, données des cartes, lavage et lecture immédiate. |
| [Appuis et glissières](../godot/tests/footing_test.gd) | Genoux, semelles, voies superposées, sauts, patins, fragments et reconstitution déterministe des impacts. Comparaison des temps, classements et contacts avec et sans mobilier. |
| [Équipages](../godot/tests/paddock_population_test.gd) | Prise des outils, marche, tenues, figurants et transitions de distance. 126 spectateurs sur la tribune nord et 64 au sud. |
| [Éclairage](../godot/tests/radiance_test.gd) | Rideau et galerie, jet, exposition jour et nuit, plafonds de qualité, pause et mesures par activité. Temps d’image injectés pour vérifier les seuils. |
| [Terres](../godot/tests/frontier_stream_test.gd) | Six territoires, 1 020 secteurs de détail construits pour le scénario, maximum 24 en cache. Files retardées, les deux branches, demi-tour, éviction et retour. Calcul du miroir et exclusion des vues sous-marines ou hautes. |
| [Huit villes](../godot/tests/town_circuit_test.gd) | 24 tours simulés, 45 recharges et cinq victoires pour les commandes du test. Pas de modification des records du joueur. |
| WebGL 2 | Chromium et SwiftShader. Démarrage du HTML autonome, navigation du hangar au circuit urbain. Essais de développement distincts du box avec le rideau levé et le boost, puis de la caméra côtière à Nacre. Le contrôle de Nacre a déclenché deux captures et préparé 19 secteurs en douze pas. |
| Guide | Ouverture autonome à 390 et 1 280 pixels. Dix rubriques de visite, quatre sélecteurs de qualité, huit parcours urbains et dix familles. Images et ancres internes résolues. |

Le [manifeste](../godot3d/build.json) décrit 53 556 536 octets en 18 fragments. L’empreinte des sources vaut `6ee1c3a8a0646b70b274daf1dfbd6f1cbe42f952eb2bd339ea980e1b06f2b39e`. La copie autonome compte 88 189 170 octets. L’import d’une extraction Git vierge produit la même empreinte. Les commandes `npm run qa` et `npm run progress` vérifient les contrats et le suivi historique.

**À mesurer sur matériel réel.** Les tests logiciels vérifient le fonctionnement. Ils ne mesurent pas la fluidité d’un téléphone ou du rendu Forward+ sous Vulkan. Pour comparer les machines, effectuer trois tours identiques à Néréide, un tour du garage et un demi-tour sur Nacre. Relever les temps d’image médian et au 95e centile par activité, ainsi que l’état du miroir. Comparer à 16,7 ms et 33,3 ms pour des objectifs respectifs de 60 et 30 images/s.

## Ligue vivante · 29 décembre 2026

[Visite et radio](LIGUE_225.md) · [Courses urbaines](RUES_225.md) · [Appuis](MORPHOLOGIES_225.md) · [Séances en piste](SEANCES_225.md)

Les 102 suites Godot 4.7.2 du [workflow](../.github/workflows/quality.yml) ont été exécutées en local avec des profils isolés. Après une correction du briefing de tribune, neuf suites ont été rejouées, dont le passage complet par les écrans du Grand Tour. Les échecs de sauvegarde sont injectés volontairement dans les tests de restauration et de paiement.

| Essai | Résultat et méthode |
|---|---|
| [Rues](../godot/tests/town_circuit_test.gd) | 32 haltes à pied et 24 tours contre les trois adversaires, avec simulation des commandes tactiles. Une dernière vérification confirme la reprise sans boost depuis les deux bords de la rue après ajout de l’indication de direction à basse vitesse. Un essai complémentaire a croisé les dix châssis de série et les huit villes avec la même stratégie de pilotage automatisée. Les 80 départs ont donné 80 arrivées en trois tours. |
| [Appuis](../godot/tests/ground_response_test.gd) | Vérification des familles, des montages et des appuis. La campagne de terrain a couvert 360 trajets, 360 sauts et 180 livraisons. La correction du pivot à faible vitesse évite deux collisions lors du demi-tour sur Gill. |
| [Séances](../godot/tests/track_session_test.gd) | Qualification en peloton, jaune et rouge. La vérification complémentaire à 120 Hz sur les huit manches a produit 56 tours rivaux. |
| [Engagements](../godot/tests/league_life_test.gd) | Sept boxes, changements d’équipe, dégradation, retour en Ligue et utilisation de la réserve. Messages de chauffe, position, incident et service. Les dix machines rejoignent la grille avec pilotage manuel puis guidé. Le test simule deux doigts sur la direction et les gaz, puis vérifie la priorité du frein. |
| [Championnat](../godot/tests/weekend_test.gd) | Le test navigue dans les écrans et injecte le classement et les temps avant la validation. Le retour des vestiaires laisse le profil identique. Le classement du Grand Tour résiste à une erreur d’écriture dans le [test croisé](../godot/tests/grand_tour_frontier_test.gd). |
| Interface | Les intitulés de radio et de voix ont été raccourcis après un dépassement en grand texte. Le test de lisibilité et le contrôle des sous-titres Nexus TV passent. |
| Navigateur | Chromium avec WebGL 2 logiciel. Le contrôle a parcouru le hangar, le plan, les deux premiers garages concurrents, le sponsor, les essais et la tribune. Le fichier autonome a permis de rejoindre le portique, de consulter la carte des Forges et de prendre le départ à Meridian. Le guide a été vérifié en largeurs de 390 et 1 280 pixels, y compris ses liens internes. La copie locale installée sur le serveur de test redémarre avec le réseau désactivé. |

Le [paquet](../godot3d/build.json) contient 18 fragments pour 53 376 344 octets. L’empreinte des sources est `17dc809a2b0464a23071857a11bd8b2663e03a653a230b7609f32d4efb7c9135`. La validation web et le tableau de progression se reproduisent avec `npm run qa` et `npm run progress`.

Les séquences de ville et de formation ont leurs propres règles. Le circuit homologué se charge séparément. La synthèse vocale dépend des voix disponibles sur l’appareil. Les performances sur téléphone, les commandes sur manette physique et le rendu audio sur matériel restent à vérifier.

## Archives 2.24.0

## Rivages · 27 décembre 2026

[Revue en 18 points et captures](audits/2.24.0.md) · [Grille de la bible](PROGRESSION.md) · [Manifeste](../godot3d/build.json) · [Fiche de diffusion](RIVAGES_SORTIE.md)

Les contrôles ont été menés sur Windows avec Godot 4.7.2, Chrome et une Radeon RX 6800 XT. Les essais sans écran utilisent des profils isolés. Le détail, les 11 relevés CSV et les images figurent dans la revue.

| Contrôle | Résultat local |
|---|---|
| Moteur | 98 suites sur 98. Six territoires, trente-six épreuves, les 32 variantes de circuit, le week-end, les écuries, le vaisseau et le hangar à pied figurent dans la même version. |
| Conduite | 7 168 arrivées en 896 grilles de huit sur les circuits, les terrains libres et les spéciales. 480 scénarios Delta, 25 600 dépassements et 960 chronos. |
| Persistance | Interruption puis reprise du raid *De part et d’autre* sur Web après rechargement. Tests Godot de migration des profils, d’écriture refusée, des records, des cartes et du carnet. |
| Portail et atlas | 17 formats du portail. 480 invitations et 14 refus, quatre formats de saisie, essais de l’atlas, du guide et du tableau sans réseau. Les neuf commandes tactiles du jeu léger sont testées avec plusieurs doigts simulés. |
| Distribution | 18 parties du PCK et 27 fichiers d’export vérifiés. Serveurs Python et Node testés depuis l’archive. Exécutable Windows lancé après extraction. HTML autonome ouvert sans accès réseau jusque dans le menu d’Orée. |
| Installation | Nouvelle tentative après un incident de fragment. Échecs simulés de fragment et d’empreinte totale. La copie valide reste disponible. La désinstallation laisse intacts les caches étrangers au jeu. |

La révision locale utilise l’empreinte source `a03944452056a556717740cf93551332e0e37ecd50f7c48b08d95b08a7f93e0a`. Le [manifeste public](https://mecha-overdrive.vercel.app/godot3d/build.json) et le [service worker actif](https://mecha-overdrive.vercel.app/service-worker.js) permettent de distinguer déploiement et développement. Les essais physiques sur Android et iOS, les mesures sur trois manches et les retours des cinq premiers pilotes restent ouverts.

## Historique 2.23.0

## Grand Tour et Terres libres · 27 décembre 2026

[Guide jouable](guide-circuit-zero.html) · [Manifeste](../godot3d/build.json) · [Suivi](PROGRESSION.md) · [Suites](../.github/workflows/quality.yml)

Cette version réunit le Grand Tour de la 2.22 et les quatre territoires publiés en parallèle sous le numéro 2.18. Les deux historiques sont conservés ci-dessous. Le profil de sauvegarde commun porte le numéro 6.

### Contrôles de la version intégrée

| Domaine | Contrôles locaux |
|---|---|
| Jeu | 85 suites exécutées sous Godot 4.7.2 en mode sans écran, avec un répertoire propre à chaque suite. Les codes de retour et les messages d’erreur sont vérifiés. |
| [Carrière partagée](../godot/tests/grand_tour_frontier_test.gd) | Passage de profils des deux branches au format commun, conservation des améliorations, des vols, du courrier et des voies hautes. Une coupe, un raid et un week-end restent distincts. Un échec d’écriture simulé suivi d’une nouvelle tentative ne paie le résultat qu’une fois. |
| [Défis privés](../godot/tests/paddock_rivals_test.gd) | Le contrôle initial avait détecté que le premier enregistrement ajoutait des listes de relais et de voies et des tables de sauts vides. Un profil neuf initialise ces trois champs pour les quatre territoires. Le test compare toujours le profil intégral en dehors des défis. |
| Course | Les variantes, arrêts, débris, rivaux et films des circuits fermés coexistent avec les 16 sprints et les 4 Ruées. Les épreuves de terrain libre gardent leurs propres règles. |
| Version web | `npm run qa` et `npm run progress`. L’export contient 13 fragments de données, soit 38 120 276 octets au total. L’empreinte des sources est `48e28bc6415f61efa2548db9f6078a2d4c16aeecab977d245774d1773d99cd99`. |
| HTML autonome | Ouverture depuis le disque dans Chromium avec WebGL 2 logiciel, puis accueil, hangar à pied, plan et première manche du Grand Tour. |
| Hors ligne | Sur serveur local, installation de la copie 2.23.0, coupure du réseau dans Chromium, nouvelle navigation et retour à l’accueil avec indication de la copie locale. |
| Guide | À 390 et 1 280 pixels de large, aucune image ni ancre manquante, aucun débordement horizontal. |

Les tests de carrière injectent des résultats d’arrivée pour parcourir les huit manches et vérifier leur comptabilité. Pendant les qualifications, les sept chronos adverses sont calculés. En course, les sept autres méchas se déplacent en temps réel. Les villes et le vaisseau se visitent par zones reliées. Les huit séries de collection emploient des châssis existants.

Le film de démonstration montre la 2.22 avant la réunion des branches. Aucun essai sur téléphone physique ni sur manette, aucune nouvelle compilation Windows et aucune mesure de performances en production pour cette livraison.

## Archives 2.18.0 · Terres libres

## Terres libres · 27 décembre 2026

[Revue en 18 points et captures](audits/2.18.0.md) · [Manifestes de l’export](../godot3d/build.json) · [Progression](progression.html)

La campagne complète comporte 61 scripts Godot dans le [workflow](../.github/workflows/quality.yml). L’exécution locale isole les profils de test et vérifie aussi la sortie d’erreur. Le passage à 50 s de référence sur la Fonderie a révélé une ancienne attente de prime à 49 s dans le test de carrière. Le résultat attendu est désormais 1 029 CR au niveau As. Les victoires et les podiums sont contrôlés séparément. Après un blocage à la fermeture du banc de rendu sans écran, le générateur audio de ce banc est explicitement arrêté. Trois relances consécutives du banc ont terminé avec le code 0.

| Périmètre | Contrôle reproduit |
|---|---|
| Terrain | [208 grilles](audits/2.18.0-grilles.csv), 1 664 arrivées et zéro recentrage. En solo, 200 parcours et les quatre fois 24 permutations de signaux. |
| Circuits | [80 grilles de trois tours](audits/2.18.0-circuits.csv), 640 arrivées, 54 réparations. [3 200 paires de passages](audits/2.18.0-depassements.csv) avec les deux caméras. |
| Carrière | [240 simulations de chrono](audits/2.18.0-chronos.csv), 50 titres de raid possibles, 1 500 configurations, [120 livraisons](audits/2.18.0-courrier.csv), 320 traversées et 240 vols. |
| Reprise | Une Coupe et un raid indépendants. Sauvegardes invalides, écritures refusées et nouvelles tentatives contrôlées. Sous Chrome local, départ en Pod, changement de vue, suspension depuis la pause, rechargement, reprise sur la grille puis accélération dans la vue choisie. |
| Copie Web | Installation d’environ 81 Mo avec empreintes, réseau désactivé dans Chrome et navigation jusqu’à Nacre, conduite, pause. Avec URL propre et manifeste défectueux simulé, conservation de la copie, nouvelle ouverture sans connexion, retour en ligne puis retrait sans toucher aux autres caches. |
| Exports | Web monothread et Windows x64, Godot 4.7.2. Démarrage du binaire Windows sur la RX 6800 XT dans un profil de test. Lancement de l’export Web dans Chrome avec commandes tactiles simulées. |
| Limites | Publication distincte des mesures locales. Téléphones réels, budgets mémoire après trois manches, essais avec cinq novices, validation de la boutique et du mix sur haut-parleurs restent ouverts. |

Empreinte des sources de l’export Web `52cde9ccf8eafebec97de58eb20b1909080d7e1c3f68e402e59519332c0bb281`. Un contrôle public doit comparer le manifeste, les données, le lanceur et le gestionnaire hors ligne du site servi. Une réussite locale ou sur GitHub Actions ne suffit pas à prouver la diffusion.

## Archives 2.22.0 · Grand Tour

## Le Grand Tour · 27 décembre 2026

Les 67 scripts Godot de [Quality](../.github/workflows/quality.yml) ont été lancés en mode sans affichage avec Godot 4.7.2 et des profils isolés. Le contrôle du week-end vérifie également les intitulés distincts des essais et de la qualification.

| Domaine | Contrôles |
|---|---|
| [Évolution des circuits](../godot/tests/race_changes_test.gd) | 32 sites, chronologie, avertissements, trajectoires IA, débris, archivage et lecture arrière. Les essais de bifurcations vérifient les deux voies après le monte-charge et les bobines. |
| [Villes](../godot/tests/dock_town_test.gd) | Huit quartiers, 880 trajets, activités, horaires, économie, rencontres et arrivée des sprints à trois pilotes. |
| [Casse](../godot/tests/salvage_test.gd) | 40 emplacements, huit restaurations et ventes, seize départs comparés, profils incomplets et annulation de dépense sur erreur d’écriture. |
| [Stands](../godot/tests/pit_lane_test.gd) | Implantation sur 32 tracés, trois services joueur et adversaires, file d’attente, durée, spécialistes, commandes, journal et relecture. |
| [Vaisseau](../godot/tests/ship_walk_test.gd) | 168 trajets, huit pièces, trois coques, extensions, voyages, présentation du mécha et sauvegarde. |
| [Grand Tour](../godot/tests/weekend_test.gd) | Première restauration depuis le plan, navigation complète jusqu’au podium, classement de huit manches, refus des doubles primes, changement de montage, abandon et renouvellement. Le test injecte des arrivées simulées. Les adversaires en qualification ont des chronos de référence. |

La visite dans Chromium utilise le fichier autonome avec WebGL 2 logiciel. Le contrôle interactif porte sur le plan, la restauration de la Raptor 09, la coursive, la vue orbitale, le portique des Forges, le choix du sponsor, les essais, le contrôle et l’accès à la qualification. Le guide est aussi vérifié à 390 et 1 280 pixels de largeur.

Le film est un montage muet de captures de développement de la 2.22.0 avec des pauses sur les menus. Il ne couvre pas huit courses complètes. La fluidité sur GPU dédié, le tactile sur téléphone physique et les manettes matérielles restent à mesurer.

Le [manifeste](../godot3d/build.json) décrit huit fragments totalisant 21 910 168 octets. L’empreinte des sources est `8dae6e65c3c69704b0d241728fd5963210606011cc194f5c653d2a398790391a`.

## Archives 2.21.0

## Du quai à la piste · 27 décembre 2026

Les 61 suites définies dans [Quality](../.github/workflows/quality.yml) ont été exécutées avec Godot 4.7.2 en mode sans affichage et un profil isolé par test. Les vérifications Node comprennent 115 contrôles, 12 essais moteur, 21 essais d’intégration, la structure Godot et le tableau de progression. Les scénarios d’écriture en échec utilisent des fichiers temporaires pour contrôler la restauration du profil.

| Parcours | Contrôle exercé |
|---|---|
| [Quartiers](../godot/tests/dock_district_test.gd) | 192 trajets entre navettes, commerces et belvédères, 32 postes, huit comptoirs Est et 24 méchas de démonstration. La suite [à pied](../godot/tests/dock_walk_test.gd) couvre les 182 liaisons orientées entre 14 destinations. |
| [Tracés](../godot/tests/track_variants_test.gd) | 32 géométries, portions communes, longueur, dégagement des décors, 112 dangers et 96 secteurs. Relecture d’une course sur le tracé Endurance. |
| [Écurie](../godot/tests/dock_team_test.gd) | Six contrats, deux postes, primes, vitrines, échec de sauvegarde et interface en grands caractères. |
| [Rivaux](../godot/tests/paddock_rivals_test.gd) | Conditions des huit types de session, défis réussis ou manqués, doublons, persistance de la confiance, prêts et grilles réelles. |
| [Essais et débrief](../godot/tests/paddock_activity_test.gd) | Deux passages simulés à l’accélérateur, comparaison et retour au même article. Départ sur une variante, contact avec une glissière par les commandes, puis injection d’un contact nommé et d’une fin de course pour vérifier la sauvegarde, le ralenti, le changement de plan et la reprise. Accès sans film vérifié. |

La visite dans Chromium utilise le fichier autonome avec WebGL 2 logiciel. Le contrôle a porté sur la cabine 01, le recrutement, les questions à Noor, la vitrine, les Lacets des creusets et la passerelle d’Elysia. Une incohérence du briefing a été corrigée après la première capture. Le test d’intégration vérifie désormais le nom, les 614 m de la Cour des presses et la mention de séance privée.

Le passage A de la Cour des presses a été lancé dans Chromium. La visite a également couvert les invitations de Rook, le retour chez le vendeur et le sélecteur d’essai. Un débordement des libellés a conduit à ajouter des contrôles de taille pour les panneaux d’activité. Le guide autonome a été ouvert aux largeurs de 393 et 1 270 pixels. Les liens internes et les trois entrées du guide de quai ont été testés.

La vidéo est une visite accélérée avec des pauses sur les menus. Les essais automatisés ne constituent pas une mesure de fluidité sur téléphone ou console. Aucun test physique de manette ou de téléphone dans cette passe.

Le [manifeste](../godot3d/build.json) décrit huit fragments totalisant 21 728 220 octets. L’empreinte des sources est `acf238ceedf529284764416b546b73f108e46151e85eb8f418c4c8d8abdfa61c`.

## Archives 2.20.0

## Les huit escales · 27 décembre 2026

Les 56 suites Godot 4.7.2 ont réussi localement. Les 55 suites du premier passage ont été relancées après correction du comparateur de prix. La dernière vérifie la transition complète avec une arrivée simulée. La [procédure de qualification](../.github/workflows/quality.yml) contient les mêmes 56 commandes.

| Essai | Résultat et portée |
|---|---|
| [Ports](../godot/tests/dock_ports_test.gd) | 8 escales, 10 châssis par escale, 24 secteurs ordonnés et bornés par la longueur du tour. Une remise locale affecte la caisse. Un échec de sauvegarde annule le voyage. |
| [Retour](../godot/tests/dock_return_test.gd) | Depuis la cabine, départ sur Canopée d’Azura, injection d’un état final avec 78 % d’usure à gauche et 32 % de blindage perdu, résultat, retour devant le mécha et clôture de l’intervention. |
| [Réparations](../godot/tests/dock_repair_test.gd) | Dix châssis, coque, flanc gauche, flanc droit, double intervention, interruption et crédits inchangés. |
| [Équipes](../godot/tests/dock_life_test.gd) | Références et ordre des colis, fin de déchargement, routines et classement des trois pilotes. |
| [Grilles](../godot/tests/shortcut_test.gd) | Huit virages, vitesse d’ouverture, rebond, accès partagé, franchissement et archives. Les gains sont des mètres de trajectoire. Les chronos en conditions de compétition restent à mesurer. |

La visite dans Chromium utilise le HTML autonome en WebGL 2 logiciel. Le contrôle a couvert le plan, Meridian, Elysia, la navigation à bord, les trois secteurs de la Canopée, la casse et Khepri. À Elysia, le Rail Gyrovectoriel est affiché à 1 085 CR face à 1 395 CR chez Jade. Le vendeur compare le prix de l’occasion au neuf de son escale, même en cas de remise sur le neuf.

Le test de retour et les essais des huit grilles sont exécutés sans écran. La validation visuelle des réparations et des collisions en course sur appareil physique, les mesures de performance, la manette et le téléphone restent à faire.

Le [manifeste](../godot3d/build.json) décrit huit fragments totalisant 21 639 656 octets. L’empreinte des sources est `b7e937ea6bd02dfdd9f212367362b7a829ec6124cc0d9c9fe45c5226089b94d3`.

## Archives 2.19.0

## Du quai à la grille · 27 décembre 2026

[Plan et commandes](HANGAR_08.md) · [Principes de conduite et mesures](TRACES_219.md) · [Empreintes](../godot3d/build.json)

Les 51 suites Godot ont réussi localement avec le moteur officiel 4.7.2. La visite du navigateur utilise Chromium avec rendu WebGL 2 logiciel. Le contrôle automatisé couvre les cas ci-dessous.

| Zone | Contrôle |
|---|---|
| [Déplacement](../godot/tests/dock_walk_test.gd) | Les 12 points sont accessibles dans les deux sens, soit 132 trajets dirigés. La marche manuelle interrompt le guidage. La position reste dans les limites du quai. Les dix châssis sont assemblés sur la plate-forme. |
| [Vaisseaux](../godot/tests/dock_ship_test.gd) | Les quatre axes de circulation relient la rampe à la cabine. Les mécanismes de chargement, l’équipage et la réduction des animations sont contrôlés. |
| [Commerce](../godot/tests/dock_shop_test.gd) | Compatibilité, remise, inspection, solde, achat unique, échec d’écriture et reprise. |
| [Circuits](../godot/tests/track_lines_test.gd) | Huit lignes de vitesse, effets de service, compatibilité des modes et comparaison de deux passages du Pod à commandes équivalentes. |
| Navigateur | Accueil, plan, entrée dans le vaisseau, briefing, comptoir et casse. La première visite a révélé un débordement des textes. Le guide de navigation et le briefing ont été corrigés puis revus. |

La distribution Web reconstitue un paquet de 21 587 944 octets. L’empreinte des sources est `16af0b17b0cd317922b75ea9e8089b891aa536c03a2470601996ecaacf0a8ef6`. Le fichier autonome réunit toutes les données et le moteur dans le HTML. Les tests de laboratoire ne qualifient ni les téléphones physiques, ni la manette réelle, ni les performances en production.

## Archives 2.18.0

## Les Convois libres · 27 décembre 2026

[Règles et pilotage](CONVOIS_LIBRES.md) · [Étude de conception](INSPIRATIONS_COURSE.md) · [Empreintes de l’export](../godot3d/build.json)

L’édition Godot 4.7.2 utilise WebGL 2 en mode monothread. Le paquet de données contient 21 521 072 octets. L’empreinte des sources de jeu est `8bfaf7024d2c4082aaff8b6f0a0ed843d51890dfe0af1f8d02e6766a7c612481`.

| Vérification | Résultat et limites |
|---|---|
| 47 suites Godot | 47 réussites. Les trois nouvelles suites couvrent le menu, les règles de tournée et la conduite. Un défaut d’écriture est simulé pour vérifier la reprise. |
| 16 courses avec commandes simulées | Le Pod a réussi trois parcours de quatre étapes. Le parcours avec Echo utilise un profil ayant déjà livré une caisse. Le Bipède réussit trois étapes puis échoue en finissant cinquième sur Circuit Zero. |
| Ordinateur, Chromium avec WebGL 2 logiciel | Ouverture via serveur local puis essai du fichier autonome directement sur disque. Le menu, les choix de mission et de châssis, le chargement de la grille et le départ du Pod avec F et J ont été vérifiés. |
| Vérifications complémentaires | Les contrôles Node, la structure Godot et le rapprochement du manifeste avec les fichiers de l’export passent. |

L’essai du navigateur s’arrête en course. Il ne valide ni le rendu sonore sur haut-parleurs ni la persistance entre navigateurs. La manette physique, le tactile sur appareil réel, les performances sur GPU mobile et l’équilibrage avec des joueurs restent à vérifier. Le fichier autonome et le site public utilisent des stockages distincts. Aucune mise en production n’a été effectuée pendant cet essai.

---

## Écuries en piste · 27 décembre 2026

[Revue en 18 points](audits/2.17.0.md) · [Manifeste](../godot3d/build.json) · [Progression](progression.html)

Godot 4.7.2 Compatibility. Empreinte de la source 46d8722a79c6ea2e803fbd20a2b32d2ca940a2bf2de178ae83a16a58549c41b4. Export Web monothread de 21 499 520 octets de données et 39 514 754 octets de moteur. Les preuves ci-dessous proviennent de l’édition locale.

- **Simulation** — 44 suites Godot sur 44 réussies après correction des commentaires TV bloqués par une alerte vide. [80 grilles d’un tour](audits/2.17.0-grilles.csv) à difficulté Pilote avec objets et avaries, 640 arrivées, aucun abandon ou blocage, 1 541 contacts. Sur les sept nouveaux secteurs, les dix variantes les plus larges ont parcouru chaque voie. Les deux itinéraires sont utilisés par les rivaux.
- **Endurance ciblée** — Land Speeder sur Arc Polaire, trois tours, graine 3617 et décalage 73. Avec objets, 8 arrivées, 112 contacts et 50,693 s de moyenne. Sans objets, 8 arrivées, 134 contacts et 51,005 s. Pour reproduire ces deux cas, appeler la méthode _race du test category_pack_test.gd avec les arguments ("centurion", "glacier", 1, false, 3, true) puis le dernier argument à false. Un seul tirage ne suffit pas à quantifier un effet des objets.
- **Atelier** — six emplacements, conservation du brouillon A, comparaison avec B, montant des pièces manquantes, achat unique et annulation de l’écriture de fichier en cas d’erreur. Les deux avertissements de fichier temporaire inaccessible sont déclenchés volontairement par garage_plans_test. Les identifiants de style absents du profil v6 ou de l’archive précédente reprennent les valeurs de série.
- **Rendu** — 48 captures natives ou Web. Sur Radeon RX 6800 XT, OpenGL 3.3, portraits, cockpit, mains et retour de la vue Équipe. Deux avertissements de fermeture du test combiné ont disparu après attente de la fin de rendu, vérification GPU rejouée avec le garage. Les deux flancs des dix coques Spectre ont été inspectés, avec reprise des supports du Hover et de l’Octopode. Sur 1 080 montages du test works_test.gd -- --all-mounts, maxima de 140 maillages visibles et 47 924 triangles par machine.
- **Chrome local** — en 1 280 × 720 tactile, [numéro 00](audits/assets/2.17.0-after/web-on.jpg), plan Raptor 00, [rappel après rechargement](audits/assets/2.17.0-after/web-scroll.jpg) et solde intact. [Couronne Tempête](audits/assets/2.17.0-after/web-play8.jpg) sur trois tours, [arrivée en 1 min 11,758 s](audits/assets/2.17.0-after/web-board.jpg), [photo PNG](audits/assets/2.17.0-after/web-photo.png), recharge de page et [intégrale relue](audits/assets/2.17.0-after/web-reread.jpg).
- **Commandes tactiles** — en 844 × 390 émulé, [deux appuis](audits/assets/2.17.0-after/mobile-duo.jpg), [sortie du cockpit](audits/assets/2.17.0-after/mobile-cockpit.jpg) et [pause](audits/assets/2.17.0-after/mobile-pause.jpg). Aucun incident de page, de console ou de requête dans ces parcours. Téléphones physiques, chauffe et mémoire à contrôler.
- **Diffusion** — pour vérifier la version en ligne, comparer sourceSha256 du [manifeste public](https://mecha-overdrive.vercel.app/godot3d/build.json) à celui de cette édition. La 2.16 avait atteint la limite de publication Vercel.

## Archives 2.16.0

## Signatures de piste · 27 décembre 2026

[Revue en 18 points](audits/2.16.0.md) · [Manifeste](../godot3d/build.json) · [Progression](progression.html)

Godot 4.7.2 Compatibility. Empreinte de la source 9240b82e31e3efe14354ac39170c1d4393e94174a394ac5491fcace8b499a361. Export Web monothread de 21 389 808 octets de données et 39 514 754 octets de moteur. Les vérifications locales ci-dessous concernent cette édition.

- **Tests du jeu** — 40 suites Godot réussies localement, sur 40 déclarées dans Quality. La première passe avait relevé une fuite de bouton dans smoke_test. Création déplacée dans la construction de l’atelier, puis passe complète sans erreur. 1 080 montages dans la vérification étendue. Six sons moteur distincts mesurés dans le synthétiseur, dont un contrôle de silence. Aucune écoute physique certifiée.
- **Circuits** — [Dix grilles](audits/2.16.0-grilles.csv), chacune sur un tour, difficulté Pilote, graine 3423, objets et avaries actifs. 80 arrivées, aucun abandon ni blocage. Plus grands montages des dix cadres sur les deux branches. Chronos isolés dans la catégorie +junction1. K-17 inchangé.
- **Images** — 35 captures natives ou Web. Rendu natif OpenGL 3.3 sur Radeon RX 6800 XT. Le [test de réalisation](../godot/tests/director_test.gd) a enregistré 178 instants de huit concurrents et une archive de 96 681 octets, puis vérifié sa relecture. Le test de durée maximale est synthétique en solo.
- **Profil Web** — Chrome local, sélection tactile [Orris · Ina avant validation](audits/assets/2.16.0-after/web-brouillon.jpg), puis [après enregistrement et rechargement](audits/assets/2.16.0-after/web-reprise.jpg). Solde maintenu à 1 800 CR.
- **Course Web** — trois tours en Pod sur Couronne Tempête, [classement](audits/assets/2.16.0-after/podium.jpg), ouverture du [studio](audits/assets/2.16.0-after/web-studio.jpg) par P puis récupération d’un [PNG de 1 068 999 octets](audits/assets/2.16.0-after/web-photo.png). L’intégrale de la course reste [lisible depuis l’accueil après rechargement](audits/assets/2.16.0-after/web-archive.jpg). Ces parcours n’ont produit aucune erreur de console.
- **Tactile simulé** — 844 × 390, [gaz et direction simultanés en cockpit](audits/assets/2.16.0-after/tactile.jpg), [changement de caméra](audits/assets/2.16.0-after/tps.jpg) puis [pause](audits/assets/2.16.0-after/pause.jpg). Le téléphone physique, le confort de lecture, la température et les performances après trois courses restent à évaluer.
- **Structure** — npm run qa, 39 fichiers JavaScript contrôlés, 115 validations, 12 tests moteur, 21 contrôles d’intégration et vérification statique Godot. Le tableau recense 41 critères acquis, 10 partiels et 3 ouverts. Les 38 PNG OpenAI existants sont vérifiés.
- **Diffusion** — pour distinguer l’export local de la production, comparer le champ sourceSha256 du [manifeste public](https://mecha-overdrive.vercel.app/godot3d/build.json) à celui de cette édition. La 2.15 a été refusée par le quota Vercel. Un envoi GitHub réussi ne prouve pas une mise en ligne.

## Archives 2.15.0

## Qualification du 27 décembre 2026

[Revue de Nexus TV](audits/2.15.0.md) · [Manifeste de version](../godot3d/build.json) · [Tableau](progression.html)

Godot 4.7.2 Compatibility. Empreinte de la source b2864e0e72d42ce1cf0cdabadd969be96c22465e9f0ea4bb39f4a47f21f9156a. Paquet WebGL 2 de 21 322 532 octets, en hausse de 63 340 octets. Moteur WASM identique à la 2.14.

| Contrôle | Résultat et limites |
|---|---|
| Régression | Les 36 scripts de la [validation continue](../.github/workflows/quality.yml) ont réussi sous Windows dans des profils de test séparés. Le premier passage signalait un dépassement du budget géométrique des abysses, corrigé en réduisant les couronnes lointaines. Le scénario de grille de cette série utilise l’option rapide. Les 100 courses du précédent rapport restent des résultats de la 2.14. Les essais de refus d’écriture déclenchent des avertissements attendus. |
| Web | npm run qa et npm run progress. Vérification du manifeste des 38 images. Le [tableau](progression.html) affiche 54 objectifs et 14 critères revus. Chrome à 320, 390, 844 et 1 280 px, aucun débordement horizontal. |
| Lumière | [Test solaire](../godot/tests/solar_light_test.gd) et captures en 1 280 × 720 sur RX 6800 XT. Vérification des quatre choix d’horaire sur huit mondes, bouclage, ombres de contact ou dynamiques, reflets, arrêt des projections, mode Éco, mouvements réduits et vitesse de rediffusion. |
| Décors | [Populations et événements](../godot/tests/living_world_test.gd). Trois niveaux de qualité, retours en arrière, enveloppes de sécurité et géométrie des fonds. L’Arc Polaire et la Faille montrent les rayons en orientant la caméra vers le soleil. Les captures comparatives pilotent le temps et la position. |
| Mécanique | [Test hydraulique](../godot/tests/hydraulic_pack_test.gd) sur dix châssis et deux niveaux. Le contrôle exhaustif des 500 montages aux deux niveaux tient les budgets. Le test vérifie l’usure par côté, les limites de projection et le service. |
| Nexus TV | [Course à huit](../godot/tests/broadcast_test.gd) avec commandes injectées. 121 échantillons, 9,93 s de lecture, quatre angles, trois vitesses, deux retours, chronomètre, prime et sauvegarde inchangés. Le pilote audio natif de cette session n’a pas pu être ouvert. Les captures utilisent une sortie muette. Trois voix françaises détectées. Aucune écoute de la voix sur appareil physique. |
| Chrome | Sur un premier export 2.15 avant finition des massifs, profil tactile isolé, nuit et Ultra conservés après actualisation. Accélération et direction simultanées, changement de caméra et pause en 844 × 390. Course de trois tours sous Couronne Tempête, accélération maintenue, 8e en 1 min 13,108 s, +160 CR. [Podium](audits/assets/2.15.0-after/webfinish215-board.jpg), [lecture](audits/assets/2.15.0-after/webfinish215-tv.jpg), [drone à ¼](audits/assets/2.15.0-after/webfinish215-side.jpg), [curseur](audits/assets/2.15.0-after/webfinish215-slider.jpg), [retour](audits/assets/2.15.0-after/webfinish215-back.jpg). Aucune erreur de script ni requête échouée relevée. |
| Préparation de grille | Mesure ponctuelle instrumentée sur Faille Écarlate, Chrome avec SwiftShader, après les essais Godot. Export 2.15 final en 15,133 s à froid et 2,673 s au redémarrage contre 10,168 s et 1,821 s sur l’archive 2.14 rejouée le même jour. Le chargement initial est plus long. Le relevé instrumenté de la 2.15 fait apparaître un coût élevé de compilation et de liaison des shaders. Aucun chronométrage sur téléphone physique. |
| Film local | 641 images du moteur à 1 280 × 720, 30 images/s. La vidéo muette dure 21,37 s et présente départ, podium et rediffusion à quatre angles. Décodage VP9 complet vérifié. |

## Archive 2.14.0

## Qualification locale du 26 décembre 2026

[Revue de Fronts stellaires](audits/2.14.0.md) · [Grilles](audits/2.14.0-grilles.md) · [Tableau](progression.html) · [Manifeste](../godot3d/build.json)

**Version vérifiée**. Branche Godot 4.7.2, export de production WebGL 2 monothread, empreinte source `8068c8e849f06fa1da2fb773029e6e561e81598e7343ed1f2187d9333bae0797`. PCK de 21 259 192 octets, moteur WASM de 39 514 754 octets. Le PCK précédent pesait 19 402 636 octets.

| Contrôle | Constat |
|---|---|
| 32 suites Godot | Réussies sous Windows avec sauvegarde isolée. Aucun message d’erreur de script ou du moteur. Les tests de sauvegarde de la carrière, de K-17 et de la progression narrative déclenchent volontairement des avertissements d’écriture. |
| Web et catalogue | `npm run qa` réussi, 115 contrôles, 12 tests moteur et 21 contrôles d’intégration de l’édition Canvas historique, validation statique Godot. `npm run progress` vérifie 38 originaux, 35 découpes et huit panoramas. Chrome affiche 54 critères, 14 nouveautés et le passage de B06 à acquis. Vérification du tableau à 320, 390, 844 et 1 280 px. |
| [Météo](../godot/tests/weather_front_test.gd) | Huit mondes, retour au calme, adhérence, synchronisation des huit concurrents par une horloge commune, pause, mixage, écran des capteurs et verrière, niveaux de détail et conservation des règles solo. Captures natives sur Radeon RX 6800 XT, OpenGL Compatibility. Les comparaisons à cadrage constant pilotent l’horloge de la séquence. |
| [Carrière](../godot/tests/career_season_test.gd) | Trois sponsors et écuries, classement, rivalités, reprise, abandon, refus d’écriture et rejeu. Une manche pilotée via les entrées tactiles simulées, 1er sur 8 en 52,492 s. Les autres classements de la campagne sont injectés pour vérifier les versements. 5 250 CR avec Forges IX et première maîtrise, puis 2 700 CR pour les neuf autres maîtrises. |
| [Pièces détachables](../godot/tests/breakaway_panel_test.gd) | Dix châssis, deux niveaux de détail, étincelles, lancement, trajectoire, rebond, expiration, réparation, banc, course et protections en cockpit et Éco. |
| [Qualité de rendu](../godot/tests/render_quality_test.gd) | Quatre modes persistants. Transitions automatiques vérifiées avec des séries de durées simulées. Les images du HUD isolé sont identiques octet pour octet aux trois paliers sous Godot en 844 × 390 et 1 280 × 720. |
| IA | 100 grilles dédiées, 800/800 arrivées. 72 tours solo témoins sans front dynamique, moyennes Recrue 19,652 s, Pilote 17,220 s, As 15,632 s. Zéro sortie sur ces tours. L’Octopode en orbite et les impacts en endurance avec objets restent à surveiller. |
| Paysage 844 × 390 | Chrome avec commandes tactiles simulées. [Gaz et direction](audits/assets/2.14.0-after/touch214b-duo.jpg), [cockpit](audits/assets/2.14.0-after/touch214b-cockpit.jpg), [pause](audits/assets/2.14.0-after/touch214b-pause.jpg). |
| Parcours Chrome | Profil tactile isolé, 1 280 × 720. [Ultra après rechargement](audits/assets/2.14.0-after/final214-saved.jpg), Pod sur Couronne Tempête, orage, cockpit, pause, Umbra Lab et Forges IX, rechargement, dix maîtrises affichées, cinématique passable, reprise en piste. Aucun échec de requête ou de script relevé. |
| Chargement Chrome | Même script instrumenté que la 2.13.0 sur la Faille Écarlate, huit Pods, Chrome avec SwiftShader. Sur l’export final, 3 448 ms de circuit, 1 987 ms de grille et 262 ms d’instruments, soit 5 697 ms à froid puis 763 ms en relance. La plus longue coupure de préparation atteint 1 789 ms contre 1 556 sur la version précédente. Une mesure par export hors téléchargement. |
| Film local | 1 103 images VP9 à 1 280 × 720, 30 images/s et 36,77 s sans audio. Quatre passages en course enregistrés avec entrées simulées, quatre écrans de carrière et démonstration de rupture. Décodage complet vérifié. Chrome a sauté des images à la lecture sous charge. |

Les tests locaux ne qualifient ni un téléphone physique, ni les pilotes graphiques Safari iOS, ni la sortie sonore sur haut-parleurs. Le suivi porte sur la couverture de 54 critères. L’atteinte du niveau visuel d’un titre AAA reste à apprécier en mouvement sur les appareils visés.

## 2.13.0 · Qualification locale du 26 décembre 2026

[Revue illustrée](audits/2.13.0.md) · [Résultats des grilles](audits/2.13.0-grilles.md) · [Progression](progression.html) · [Export](../godot3d/build.json)

- Godot 4.7.2, WebGL 2 monothread. PCK de 19 402 636 octets, WASM de 39 514 754 octets. L’empreinte des sources commence par `bbde984b`. Pour distinguer un déploiement antérieur, comparer le manifeste local et les neuf fichiers de l’export avec ceux servis.
- `npm run qa` réussi. 115 vérifications Web, 12 tests moteur et 21 contrôles d’intégration de l’édition Canvas, validation statique du projet Godot. `npm run progress` réussi. Tableau vérifié dans Chrome à 320, 390, 844 et 1 280 px, avec 54 critères, neuf nouveautés, deux changements de statut et une image des contrats accessible.
- [Chargement par étapes](../godot/tests/staged_start_test.gd) réussi en grille complète et en solo. Contrôle du compteur, des entrées, des ombres, des ateliers et du fantôme. Les deux départs du [relevé WebGL](audits/2.13.0.md#départ-web-et-mobile) prennent 6,051 et 0,909 s. Un second essai du [script de mesure](../tools/measure-grid.py) donne 5,579 et 0,717 s. La plus longue coupure de préparation à froid du second essai dure 1,579 s.
- Chrome Windows en tactile simulé à 1 280 × 720 et 844 × 390. Avaries activées et désactivées, course rapide, rail et contre-braquage, passage TPS/FPS, pause, rechargement, banc du hangar, Coupe Pod, rechargement, reprise sur la Faille Écarlate. Sur un autre profil, changement des ombres, première mission de K-17 en 1 min 05,908 s, 600 CR au bilan puis deuxième mission disponible après rechargement. Aucune erreur de script, de page ou de requête durant ces parcours.
- [Contrats de K-17](../godot/tests/k17_contract_test.gd) sous Godot. Trois courses complètes par commandes simulées, reprises, échec d’écriture provoqué, réessai, prime unique et Givre disponible. Les deux dernières missions n’ont pas été pilotées jusqu’au bilan sur navigateur.
- [Grilles dédiées](../godot/tests/category_pack_test.gd). 80 courses de huit machines sur un tour avec objets et avaries, 640 arrivées. Sur trois tours, 80 arrivées avec objets et 80 sans objets. La CI utilise la variante courte sur les dix catégories. Le relevé complet reste reproductible séparément.
- [Carrosserie](../godot/tests/impact_rig_test.gd). Chocs asymétriques, température, intervention, nouvel impact pendant la réparation, retour au matériau original et mouvements réduits. Inspection des 500 montages aux deux niveaux de détail. Plafond observé de 138 maillages et 43 132 triangles pour le joueur, 118 et 25 472 pour un rival. Aucun maillage ajouté par la déformation. Le film de démonstration local est muet, 830 images VP9 à 30 images/s. Décodage complet réussi. Chrome a sauté des images à la lecture sous charge.

Un contrôle des ateliers a révélé une consultation du profil depuis un contrôleur de test hors de l’arbre Godot. Le contrôleur isolé utilise désormais les paramètres par défaut. Le test des huit circuits a été rejoué sans erreur puis le paquet Web régénéré. Les deux relevés de performance ci-dessus précèdent cette dernière correction hors course. Sur l’export final, la même grille a demandé 5,710 s à froid et 0,952 s à la relance, avec une interruption maximale de 1,556 s à froid. Les 28 suites Godot du workflow sont passées localement après réexécution des tests concernés.

Les mesures locales ne certifient ni Android, ni iOS, ni la sortie stéréo physique. Le tableau reste à 39 critères acquis, 11 partiels et 4 ouverts. La validation des paquets locaux et la disponibilité du site sont suivies séparément.

## 2.12.0 · Qualification locale du 26 décembre 2026

[Revue illustrée](audits/2.12.0.md) · [Progression](progression.html) · [Export](../godot3d/build.json)

- Godot 4.7.2, 24 suites réussies dont trois nouvelles sur les avaries, les effets et la conduite des rivaux. Quatre refus d’écriture sont provoqués par la suite narrative pour vérifier le retour à l’état antérieur. Le test des modules crée uniquement la piste et les machines nécessaires. Le lecteur audio différé ne reste plus actif à la sortie du test.
- Toutes les options de locomotion contrôlées en vue détaillée et en course, 500 montages par niveau. Maxima visibles de 138 maillages et 43 132 triangles pour le joueur et de 118 et 25 472 pour un rival. Ce comptage géométrique ne mesure pas la cadence sur téléphone.
- 72 tours au pas de 1/120 s et neuf réactions aux avaries. Même ordre des niveaux et mêmes moyennes au millième avant et après la réutilisation des zones de danger. Le test des ateliers vérifie aussi que chaque mesure peut être modifiée sans altérer la suivante.
- Export WebGL 2, paquet de 19 369 484 octets. `npm run qa` réussi, avec 12 tests moteur et 21 contrôles d’intégration de l’édition Canvas historique, ainsi que la validation du projet 3D. `npm run progress` réussi. Vérification du tableau à 320, 390, 844 et 1 280 px, de l’image du banc, des huit critères concernés et du changement de statut A05.
- Chrome local à 1 280 × 720 et 844 × 390 en mode tactile simulé. Activation et désactivation des avaries, départ, pilotage extérieur et interne, pause, rechargement, simulation d’une panne à gauche, refroidissement, réparation puis Coupe du Pod avec reprise après rechargement. Aucune erreur de page, de script ou requête en échec relevée. Un intervalle de 10,13 s entre trames a été observé au premier départ sur le navigateur de test avec WebGL logiciel autorisé.
- Séquence dirigée du Pod sur Faille Écarlate. Perte de capacité maximale à gauche de 67,1 %, passage sur la première bande, récupération des deux moteurs à pleine capacité. Le montage vidéo local réunit 430 images de jeu à 25 images par seconde. La vidéo est muette. La sortie audio physique et les téléphones restent à vérifier.
- Équilibrage après comparaison de trois grilles sur la Faille Écarlate. Le [contrôle complémentaire](../godot/tests/pod_pack_test.gd) couvre un et trois tours, huit Pods par grille, trois variantes de trajectoire et des objets actifs. Les 24 arrivées sur 24 en un tour et les 23 sur 24 en trois tours sont détaillées dans la revue. Ce contrôle long se lance séparément avec `godot --headless --path godot --script res://tests/pod_pack_test.gd`.
- Ces résultats portent sur le paquet local. Le manifeste public doit être comparé à celui de la version cible avant d’annoncer un déploiement.

## 2.11.0 · Qualification locale du 26 décembre 2026

[Revue et 13 captures](audits/2.11.0.md) · [Tableau par version](progression.html) · [Manifeste Web](../godot3d/build.json)

- Godot 4.7.2, 21 suites réussies. Les quatre refus d’écriture attendus du test de progression narrative vérifient le retour à l’état antérieur. Les deux nouvelles suites vérifient les [modules](../godot/tests/module_dynamics_test.gd) et les [nacelles](../godot/tests/pod_dynamics_test.gd). Le test de course laisse passer la première image avant de libérer la scène afin que la lecture audio différée soit correctement arrêtée.
- Les 18 pièces ont été testées sur les deux niveaux de détail. Vérification des animations, de la séparation des matériaux, de la charge unilatérale, du déploiement au banc, de l’arrêt en pause et de la vue interne. Les 500 montages locomoteurs ont été contrôlés pour le joueur et les 500 pour les rivaux avec l’option `--all-mounts`.
- Export Godot WebGL 2, paquet de 19 346 512 octets. `npm run qa` réussi, dont 12 tests moteur et 21 contrôles d’intégration de l’édition Canvas historique, ainsi que la validation du projet 3D. `npm run progress` réussi. Les 54 critères et le filtre des cinq objectifs concernés ont été contrôlés dans Chrome. Aucun débordement horizontal constaté aux largeurs 320, 390, 844 et 1 280 px.
- Chrome local à 1 280 × 720 et 844 × 390 en mode tactile simulé. Course rapide sur Faille Écarlate, cockpit sous boost, pause, rechargement, banc sur Raptor R2, gros plan du Noyau Synchrone. La Coupe du Pod vectoriel a été retrouvée après rechargement, puis la première manche relancée sur la grille. Aucune erreur de script ni de page relevée.
- Limites observées dans cet environnement de test avec rendu logiciel autorisé. Un intervalle de 10,54 s entre trames au premier départ. Aucun appareil mobile physique testé. Ces résultats portent sur l’export local et ne confirment pas la mise en ligne.

## Vérification publique de la 2.11.0

Le 26 décembre 2026, le [contrôle GitHub du jeu](https://github.com/darknigthmare/mecha-overdrive/actions/runs/51923037511) a réussi pour la révision `068bfae`. Sur [Vercel](https://mecha-overdrive.vercel.app/godot3d/mecha-overdrive), les neuf fichiers servis correspondaient aux tailles et aux empreintes du manifeste local.

Dans un profil Chrome vierge, le jeu public a démarré sur Faille Écarlate. Course, cockpit, pause, rechargement, sélection tactile du noyau, lancement de la Coupe du Pod et reprise après un second chargement ont fonctionné. Aucun échec de requête ou de script détecté sur ce parcours. L’intervalle le plus long relevé entre deux trames au premier départ était de 8,325 s.

Le contrôle séparé du tableau de progression a détecté deux images indisponibles dans le dossier des audits. Le tableau utilise désormais deux captures placées dans le dossier public des médias. Le contrôle `npm run progress` vérifie leur chemin et leur présence.

## 2.10.0 · Qualification locale du 26 décembre 2026

[Revue et 32 captures](audits/2.10.0.md) · [Progression par version](progression.html) · [Manifeste Web](../godot3d/build.json)

- Godot 4.7.2, 19 suites réussies dont quatre nouvelles. Les contrôles portent sur les trajectoires, la météo, le fantôme et le podium. La suite narrative provoque quatre refus d’écriture pour contrôler le retour à l’état antérieur.
- 500 montages côté joueur et 500 côté rival. Les maxima visibles sont de 137 maillages et 43 240 triangles pour le joueur, 117 et 25 580 pour un rival. Rendu natif GL Compatibility sur Radeon RX 6800 XT.
- Contrôles de simulation à pas fixe de 1/120 s. Le test du fantôme regroupe les pas à 30, 60 et 120 Hz. Le test de virage compare des cadences simulées de 30 et 144 Hz sur les dix catégories et le temps du Pod sur huit pistes.
- Chrome local, profil vierge, 1280 × 720 et 844 × 390, écran tactile simulé. Course rapide, pause, tiroir du hangar, rechargement et reprise de Coupe. Sur un autre profil, trois tours en 56,633 s, bilan des secteurs, rechargement, option du fantôme et deuxième essai avec un retard de 0,442 s. Aucune erreur de page ou de script relevée.
- Premier départ dans Chrome sans fenêtre, interruption de la boucle d’affichage de 10,0 s en grille complète et de 9,7 s en solo. La revue précédente avait relevé 44,2 s sur le parcours local en grille complète. La compilation WebGL reste perceptible et dépend du navigateur, des pilotes et du cache. Ces relevés ponctuels ne mesurent ni la fréquence d’images ni le temps de téléchargement.
- L’export utilise un éclairage par sommet et huit lumières au maximum sur le Web. Les réglages natifs restent distincts. La qualification des téléphones physiques et des sessions longues reste ouverte.

## Historique de la version 2.9.0

## Qualification locale du 26 décembre 2026

[Revue et captures](audits/2.9.0.md) · [Grille de la bible](PROGRESSION.md) · [Empreintes des neuf fichiers Web](../godot3d/build.json)

- Godot 4.7.2, GL Compatibility sur Radeon RX 6800 XT. Quinze suites automatisées, dont le contrôle des surfaces, des glissières et de l’aspiration. Les cas de sauvegarde défaillante de la suite narrative émettent volontairement des avertissements.
- Les contrôles de détail ont examiné les 500 montages côté joueur et côté rival. Les plafonds observés atteignent respectivement 140 et 118 maillages visibles. Les huit rendus de piste utilisent une grille complète.
- `npm run qa` contrôle également le jeu Canvas et la structure Godot. `npm run progress` vérifie les 36 images sources, les références des 54 objectifs et le catalogue.
- Essai Chrome sur le serveur local, dans un profil de test. Sélection du Pod, course rapide dans la Faille Écarlate, pause, rechargement, tiroir de locomotion en 844 × 390 et reprise de la Coupe Pod après rechargement. Le jeu retrouve la grille et la manche.
- **Réserve sur le premier départ Web.** Dans un profil Chrome vierge sans fenêtre, une attente de 44,2 secondes a été observée à la première préparation 3D. Le profilage situe l’essentiel du délai dans la compilation des shaders WebGL. Les marquages et glissières utilisent désormais un rendu sans calcul de lumière et une fiche du circuit est présentée lors de la préparation. Les temps dépendent du pilote graphique et du cache.
- Les essais sur téléphones physiques, les mesures soutenues et les retours de joueurs extérieurs restent à effectuer avant une qualification commerciale. La validation locale est indépendante de la mise en ligne.

---

## Historique — MECHA OVERDRIVE 2.8.0

## Qualification du 26 décembre 2026

[Revue de l’interface et captures](audits/2.8.0.md) · [Grille de la bible](PROGRESSION.md) · [Empreintes des neuf fichiers Web](../godot3d/build.json)

- Godot 4.7.2, GL Compatibility sur Radeon RX 6800 XT. Les quatorze suites du [workflow](../.github/workflows/quality.yml) couvrent le parcours du menu, la carrière, la progression narrative, les huit environnements, les contacts, les dix catégories, l’atelier, le déroulé de course et les vues internes. Le test de détail a aussi tourné avec `-- --all-mounts`.
- Les quatre avertissements d’écriture de la suite narrative correspondent à des pannes de sauvegarde provoquées pour vérifier le retour à l’état précédent. Les essais ont utilisé des données de test isolées.
- `npm run qa` contrôle les scripts, les 115 vérifications Web et d’export, les 12 tests moteur, les 21 vérifications d’intégration de l’édition Canvas et la structure Godot. `npm run progress` vérifie les totaux de la grille, les fichiers de preuve, les PNG et les découpes.
- Source exportée `bff5942dac4c40389f16c36f5b801f57c2498a6edc3974d24074604682a6e590`. Le PCK est passé de 44 120 612 octets en 2.7 à 16 812 528 octets. Le runtime WebAssembly de 39 514 754 octets s’y ajoute. Les valeurs sont des tailles de fichiers avant compression HTTP.
- Les passages sous Chrome utilisent un profil vierge, le clavier et des événements tactiles simulés. Le contrôle 844 × 390 vérifie l’ouverture du tiroir de locomotion en paysage. La reprise du championnat recharge la manche avec sa grille. Le point exact d’une course interrompue ne fait pas partie des données restaurées.
- La qualification commerciale reste ouverte. Les appareils physiques, la performance sur trois manches et les essais avec des joueurs extérieurs restent à documenter.

---

## Historique — MECHA OVERDRIVE 2.7.0

Date de validation locale : 30 août 2026

Édition principale : sources Godot 4.7.2, renderer GL Compatibility

Décision de release 2.7.0 : **GO local — 12/12 suites Godot, `npm run qa` et export/stamp 9/9 sont PASS. Publication distante à qualifier après déploiement.**

## Candidat catégories 2.7.0

- dix catégories homologuées : Pod vectoriel, Cycle, Rouleur, Bipède lourd, Tripode, Quadrupède, Hexapode, Octopode, Hover et Land Speeder ;
- dix signatures de conduite distinctes sur l’accélération, la direction, le braquage à haute vitesse, l’adhérence en dérive et le freinage ;
- 50 configurations modulaires par catégorie, soit 500 combinaisons ;
- dix championnats à grille strictement mono-catégorie et un Grand Open explicitement mixte ;
- IA variée à l’intérieur de la catégorie autorisée et validation runtime des engagés ;
- sauvegarde v6 avec migration canonique des championnats et conservation des finales de Circuit Zero ;
- nouvelle suite `race_category_test.gd` intégrée à la CI ;
- silhouettes Pod Aether et Land Speeder Skimmer reconstruites sans les anciennes géométries de char/myriapode ;
- migration v1-v5 des Coupes de division vers la catégorie exacte, avec locomotions IA persistées et homologuées ;
- empreinte source exportée : `c16d47513d47d5ae8c2a825cced5bcf179331ccd7475ccbde9866c90595358d9`.

## Baseline physique 2.6.0

- volumes OBB 3D dimensionnés pour les 500 configurations ;
- route et barrières en corps statiques sur les huit circuits ;
- trois zones dangereuses physiques, visibles et lane-aware par tracé ;
- anticipation IA et alerte HUD de dégagement latéral ;
- caméra TPS protégée par raycast, cockpit/sensorium FPS inchangés ;
- suite `physics_hazard_test.gd` PASS et intégrée à la CI ;
- empreinte source exportée : `5d69b4c31a7b889c2a809933b4774ebd9a869be3446e443e6d42be08a5005e3c`.

## Périmètre livré dans les sources

- 10 architectures de mécha et 500 configurations locomotrices, soit 50 par châssis ;
- 18 modules sur 3 emplacements, achats/équipement atomiques et rendu immédiat ;
- 10 catégories, 8 circuits, 10 championnats fermés et un Grand Open ;
- Nexus Grand League, Saison 03 « La Couronne Libre » : Grand Tour de huit mondes dans trois galaxies ;
- introduction en trois chapitres, 8 archives Codex et 10 pilotes canoniques (joueur + 9 IA) ;
- garage 3D plein écran derrière le HUD avec rotation, zoom, peinture, modules et statistiques en direct ;
- quatre acteurs de stand animés — deux mécanos humanoïdes et deux robots — avec profil Web/mobile léger et mouvement réduit ;
- dix silhouettes enrichies, locomotions mécaniques animées et huit décors multi-LOD avec budgets Web/mobile contrôlés ;
- présentation FPS homologuée : sept cockpits pilotés profilés, trois sensoriums autonomes, géométries exclusives et HUD mobile compact ;
- 21 assets bitmap OpenAI originaux, manifestés avec provenance et SHA-256 ;
- largeur de piste minimale de 35 m, trois colonnes de dépassement, gabarits physiques en mètres et grille 2 × 4 ;
- commandes clavier, manette et mobile multi-touch, HUD tactile compact et zones paysage/portrait non superposées ;
- briefing, 3-2-1-GO bloquant, faux départ, arrivée cinématique, podium, classement et épilogues de championnat ;
- sauvegarde v6 avec migrations de catégories et clé d’introduction versionnée `season_intro_arc_2_seen`.

## Contrôles locaux exécutés

### Candidat catégories 2.7.0

| Gate | Résultat sur le candidat 2.7.0 |
|---|---|
| Empreinte source exportée | `c16d47513d47d5ae8c2a825cced5bcf179331ccd7475ccbde9866c90595358d9` |
| Douze suites Godot | PASS — 12/12, code 0, ordre CI strictement séquentiel |
| `godot/tests/race_category_test.gd` | PASS — 10 comportements, 10 coupes fermées, un Grand Open et 500 configurations |
| `npm run qa` | PASS — 22 JS, validation Web 115/115, moteur 12/12, intégration 21/21 et structure Godot |
| Export Web mono-thread | PASS — version 2.7.0, source synchronisée et 9/9 artefacts attestés |

`narrative_progression_test.gd` émet quatre warnings intentionnels « Impossible d’ouvrir le fichier temporaire » pour exercer le rollback, puis termine PASS/code 0.

### Candidat post-P1 2.5.1 — historique

| Gate | Résultat sur le candidat 2.5.1 |
|---|---|
| Empreinte source post-revue | `e22798767175472d920ac522f766a667d793a4a84bcc338cacd8b8780871786c` |
| Dix suites Godot | PASS — 10/10, code 0, ordre CI strictement séquentiel |
| `godot/tests/fps_presentation_test.gd` | PASS runtime post-revue — ancre FPS rigide à 60 Hz et caméra extérieure pendant briefing/countdown/pause pré-GO |
| `npm run qa` | PASS — 68 JS, 115/115, moteur 12/12, intégration 21/21 et structure Godot |
| Export Web mono-thread | PASS — version 2.5.1, source synchronisée et 9/9 artefacts attestés |
| QA navigateur FPS finale | PASS — cockpit Raptor à 105 km/h, sensorium Mantis bureau/mobile et console e227 propre |

La passe finale est sans échec. `narrative_progression_test.gd` émet quatre warnings intentionnels « Impossible d’ouvrir le fichier temporaire » pour exercer le rollback, puis termine PASS/code 0. Les preuves distantes sont consignées dans la qualification de release ci-dessous.

### Baseline publiée 2.5.0 — historique conservé

Les résultats ci-dessous documentent la release 2.5.0 et ne qualifient pas l’empreinte 2.5.1.

| Gate | Résultat observé le 25 août 2026 |
|---|---|
| `npm run check` | PASS — 68 fichiers JavaScript |
| `npm run validate` | PASS — 115/115 |
| `npm run qa` | PASS — validation Web 115/115, moteur compagnon 12/12, intégration 21/21 et structure Godot |
| `npm run test:engine` | PASS — 12/12 |
| `npm run test:integration` | PASS — 21/21 |
| `npm run test:godot-structure` | PASS — 10 châssis, 500 locomotions, 8 pistes homologuées, 18 modules, 6 coupes, 21 assets OpenAI, détails de production, garage plein écran, mobile, Grand Tour, save v5 |
| Import/parse Godot 4.7.2 officiel | PASS |
| `godot/tests/smoke_test.gd` | PASS |
| `godot/tests/locomotion_catalog_test.gd` | PASS — 10 familles, 50 configurations/famille, 500 au total |
| `godot/tests/runtime_flow_test.gd` | PASS |
| `godot/tests/narrative_progression_test.gd` | PASS — verrou/reprise du Grand Open, tie-break déterministe, validation des titres et épilogues joueur/Vex/rival |
| `godot/tests/gameplay_safety_test.gd` | PASS — homologation, grille, contacts, classement/DNF et géométrie mobile |
| `godot/tests/garage_preview_test.gd` | PASS — plein écran, viewport réactif, live modules et 4 acteurs de stand animés |
| `godot/tests/mecha_detail_test.gd` | PASS — densité, textures et budgets meshes/triangles des 10 architectures et 18 modules |
| `godot/tests/mecha_animation_test.gd` | PASS — articulations, inertie, locomotions, mouvement réduit et budget polygonal |
| `godot/tests/track_scenery_production_test.gd` | PASS — 8 signatures, déterminisme, clearance, infrastructure texturée et plafond de nœuds |
| Tests d’intégrité de sauvegarde | PASS — rollback complet, aucun faux titre/couronne, retry avec feedback UI, aucune double récompense et cartes de podium homologué masquées pendant `save_failed` |

Le parse moteur couvre notamment les scènes d’introduction, Codex, garage, menu et résultats. Le parcours runtime instancie la vraie application et vérifie garage, briefing, compte à rebours, faux départ, mouvement, TPS/FPS, arrivée, podium, résultats et coupes dédiée/Open. Le test sécurité force le HUD mobile en paysage puis en portrait et contrôle l’absence de chevauchement des zones tactiles.

Les trois suites de production instancient réellement les dix architectures et les huit circuits : elles contrôlent densité polygonale, usage des nouvelles surfaces, animation par famille, réduction des mouvements, déterminisme, marge hors chaussée et budgets Web/mobile.

## Sécurité des pistes

`scripts/world/track_safety.gd` impose une largeur minimale calculée de 35 m, trois colonnes de dépassement, 1,50 m d’écart entre gabarits et une grille à deux concurrents sur quatre rangées. Les huit spécifications sont homologuées. `TrackFactory`, `RaceController` et `RacerState` partagent cette source de vérité pour la largeur, les limites de voie et les empreintes de véhicules.

La baseline 2.6.0 ajoute les volumes OBB 3D, les corps statiques de route/barrières, les hazards visibles sensibles à la voie, leur anticipation IA et la protection TPS par raycast.

## Garage, narration et assets

La preview occupe la scène derrière les panneaux HUD au lieu d’un petit cadre. Un seul `SubViewport` réactif montre le mécha réel et préserve angle/zoom lors des changements de peinture ou de module. L’équipe mécano est limitée à quatre acteurs et à un budget géométrique léger ; le mode mouvement réduit fige l’animation et masque les étincelles.

Le canon relie la Nexus Grand League, Hangar 08, Mara Vex, le Grand Open des Huit Mondes et la finale Circuit Zero. Les mêmes termes sont employés dans l’introduction, le Codex, les pilotes, le menu, les broadcasts et les résultats.

Le manifeste de schéma 2 contient 21 bitmaps originaux OpenAI. Les deux ajouts 2.5.0 sont `mecha_detail_panels.png` et `track_infrastructure_detail.png` (1254 × 1254 chacun), branchés respectivement sur les panneaux secondaires/modules et sur les infrastructures de circuit.

## Export navigateur

Le fichier `godot3d/build.json` atteste le candidat post-revue exporté et stampé :

| Propriété | Valeur |
|---|---|
| Version jeu | `2.7.0` |
| Moteur | `4.7.2` |
| Preset | `Web` |
| Threads | `false` |
| Empreinte source | `c16d47513d47d5ae8c2a825cced5bcf179331ccd7475ccbde9866c90595358d9` |
| Artefacts attestés | 9/9 |

| Artefact | Octets | SHA-256 |
|---|---:|---|
| `mecha-overdrive.html` | 5 650 | `47fe5447be8522e30a03f4cedf0c04ff5be36b3cb8f6d179fc643f580a6da856` |
| `mecha-overdrive.js` | 279 815 | `33c94cb3175f3333b82e2a3be5e8e86f77986f0aa2042b1631f6367a4e5bb6ba` |
| `mecha-overdrive.wasm` | 39 514 754 | `fc74679e3b97f76878947fcd4fbe1268cbfa6188182a2e33bbc3f5dc9bfa57d0` |
| `mecha-overdrive.pck` | 44 120 612 | `593fa08bdebdab6761a1157725021111cc55f81c32c348127fb64d663c2c8b99` |
| `mecha-overdrive.audio.worklet.js` | 7 298 | `5b476a9c9ce642c0ee4256436d1bc31d9c38f868aca0f9a8e2a57c18d2dec2a3` |
| `mecha-overdrive.audio.position.worklet.js` | 2 973 | `be33985bc7160d6bf9646f259cd86b259cd67b02ccb297ee5c44f8ac84327bc8` |
| `mecha-overdrive.png` | 21 443 | `3cb4495c0b98dfbe4b663cbf2b6836473572339beb66d902367893162a70be0e` |
| `mecha-overdrive.icon.png` | 5 700 | `ad3c35ad0facf487c618204bd98db543034fc95224eadc7f08c7a9ff38d5b3b5` |
| `mecha-overdrive.apple-touch-icon.png` | 11 944 | `01d4f63e525941e06ce74f5187dad030d20a8d52a07ce365ae4e94af97a3b1f5` |

`tools/stamp-godot-web.mjs` a attesté l’alignement de version, l’empreinte source et les neuf SHA-256.

La QA navigateur publique 2.7.0 est à qualifier après déploiement. Les preuves FPS 2.5.1 ci-dessous restent un historique distinct et ne sont pas réattribuées au nouveau candidat.

**QA navigateur FPS finale 2.5.1 : PASS** sur l’empreinte e227 historique.

- [`desktop-biped-cockpit-final.png`](audits/assets/2.5.1-after/desktop-biped-cockpit-final.png) : cockpit Raptor physique visible et stable à 105 km/h ;
- [`desktop-mantis-sensorium-final.png`](audits/assets/2.5.1-after/desktop-mantis-sensorium-final.png) : sensorium Mantis bureau ;
- [`mobile-mantis-sensorium-final.png`](audits/assets/2.5.1-after/mobile-mantis-sensorium-final.png) : sensorium Mantis mobile compact ;
- [`console-final.json`](audits/assets/2.5.1-after/console-final.json) : URL `?build=e2279876`, six logs Godot/WebGL/Emscripten normaux, zéro warning, erreur ou échec réseau.

L’audit de production 2.5.0 reste conservé comme preuve historique et n’est pas réattribué au candidat 2.5.1.

Les captures de [`audits/2026-08-25-gameplay-ux-audit.md`](audits/2026-08-25-gameplay-ux-audit.md) restent les preuves historiques 2.4.0 et ne qualifient pas le candidat 2.5.0.

## P2 restants

1. Confirmation avant écrasement d’un championnat actif.
2. Remapping complet clavier, manette et tactile.
3. Déblocages progressifs de châssis, modules, peintures et difficultés ; la qualification du Grand Open est déjà active.
4. Coupes personnalisées avec validation de règlement et rotation de pistes.
5. Audit des caméras TPS/FPS sur les 500 configurations.

## Qualification de release

- **Sources 2.7.0 : GO local sur `c16d4751…` — 12/12 suites Godot, `npm run qa` et export/stamp 9/9 PASS.**
- **Publication distante 2.7.0 : PASS — commit, CI, release GitHub, Vercel production et artefacts publics vérifiés.**
- **Publication distante 2.5.1 : historique PASS conservé ci-dessous.**

### Publication distante 2.7.0

| Gate distante 2.7.0 | Statut |
|---|---|
| Commit de release | [`64f1c4d`](https://github.com/darknigthmare/mecha-overdrive/commit/64f1c4d7f4c7c77276736bb550834a6ce5ee8361) poussé sur `main` |
| GitHub Actions | [Quality `33286966997`](https://github.com/darknigthmare/mecha-overdrive/actions/runs/33286966997) : PASS, douze suites Godot incluses |
| Tag/release GitHub | [`v2.7.0`](https://github.com/darknigthmare/mecha-overdrive/releases/tag/v2.7.0) publique, cible `64f1c4d`, ni draft ni prerelease |
| Déploiement Vercel | `dpl_CSu1EdirXKZuvY76NB87fw6scZbD` ; production `READY` ; aucun log d’erreur post-déploiement |
| Alias public | [`mecha-overdrive.vercel.app/godot3d/mecha-overdrive`](https://mecha-overdrive.vercel.app/godot3d/mecha-overdrive) : HTTP 200 avec CSP Godot/WebAssembly attendue |
| Build public | Version 2.7.0, source `c16d4751…`, PCK 44 120 612 octets et manifeste 9/9 strictement identique au local |
| Smoke public | Accueil, jeu Godot et PCK : HTTP 200 ; le contrôle navigateur automatisé n’a pas été revendiqué, le runtime Browser de l’hôte étant bloqué et Playwright Python absent |

### Publication distante 2.5.1

| Gate distante 2.5.1 | Statut |
|---|---|
| Commit de release | [`8ed5b72`](https://github.com/darknigthmare/mecha-overdrive/commit/8ed5b72a55d5ed328a375b7d1c0d0bd2d987c21d) poussé sur `main` |
| GitHub Actions | [Quality `32894483650`](https://github.com/darknigthmare/mecha-overdrive/actions/runs/32894483650) : PASS, dix suites Godot incluses |
| Tag/release GitHub | [`v2.5.1`](https://github.com/darknigthmare/mecha-overdrive/releases/tag/v2.5.1) publique, cible `8ed5b72`, ni draft ni prerelease |
| Déploiement Vercel | `dpl_4YSQLpQa1c3MRZzVu7qiauYc1Exr` ; production `READY` ; scan d’erreurs de la dernière heure vide |
| Alias public | [`mecha-overdrive.vercel.app/godot3d/mecha-overdrive`](https://mecha-overdrive.vercel.app/godot3d/mecha-overdrive) : HTTP 200 et canvas 1440 × 900 actif |
| Build public | Version 2.5.1, source `e2279876…` et 9/9 tailles/empreintes strictement identiques au `build.json` local |
| Smoke navigateur public | PASS : six infos Godot/WebGL attendues, 0 exception, warning/erreur ou requête échouée |

### Historique de publication 2.5.0

| Gate distante 2.5.0 | Statut |
|---|---|
| Commit de release | [`68b440b`](https://github.com/darknigthmare/mecha-overdrive/commit/68b440ba51adb5f73891f809099b72f45f1b9270) poussé sur `main` |
| GitHub Actions | [Quality `32874920449`](https://github.com/darknigthmare/mecha-overdrive/actions/runs/32874920449) : PASS en 1 min 40 s, neuf suites Godot incluses |
| Tag/release GitHub | [`v2.5.0`](https://github.com/darknigthmare/mecha-overdrive/releases/tag/v2.5.0) publique, cible `68b440b`, ni draft ni prerelease |
| Archive Web | 54 381 642 octets ; SHA-256 `2742fa17d186ae4047558d3b3fd46511811001d31d1b583e6fa26564d9bb005c`, digest GitHub identique |
| Déploiement Vercel | `dpl_4ywg7N5SyGddErTtFawU7f8DPFDi` ; production `READY` ; build statique 325 ms |
| Alias public | [`mecha-overdrive.vercel.app/godot3d/mecha-overdrive`](https://mecha-overdrive.vercel.app/godot3d/mecha-overdrive) : HTTP 200, HTML 5 650 octets et en-têtes Godot/CSP attendus |
| Build public | Version 2.5.0, source `73435a0e…` et 9/9 empreintes strictement identiques au `build.json` local |
| Smoke navigateur public | PASS à 844 × 390 : canvas actif, six infos Godot/WebGL attendues, 0 exception, warning/erreur ou requête échouée |

Hors périmètre de cette qualification de release : certification console/store, audit juridique externe, localisation exhaustive, réseau multijoueur et QA sur parc matériel industriel.
