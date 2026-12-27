# Les Convois libres

**MECHA OVERDRIVE · Circuit Zero · Saison 03 · 2.18.0**

[Retour à la bible](BIBLE_DU_JEU.md) · [Étude des jeux de course et extensions proposées](INSPIRATIONS_COURSE.md)

Dans la dernière caisse du Hangar 08, il y a de quoi fabriquer une pièce sans demander à Meridian Apex de la vendre. Rook a les moules. Brakk peut faire partir une navette avant le soir. Impossible d’être aux deux départs. Le lot que vous choisissez change la façon dont vous piloterez contre Mara Vex.

## Prendre le départ

Ouvrez **Jouer → Les Convois libres** dans l’édition Godot 3D. Sur la première carte, choisissez **Dernière coulée** puis **Changer** et **Pod vectoriel**. Pour apprendre la conduite, gardez la prime sur objectif. Attendez la fin du décompte. Prenez la voie de gauche au premier tour pour repérer les services. Réservez la corde de droite au passage où le boost est déjà coupé.

- Chaque tournée comprend **quatre étapes**. Les trois premières proposent deux missions au choix. La quatrième se joue sur Circuit Zero. Le premier succès final ouvre une variante pour les tournées suivantes.
- Chaque grille mélange **huit concurrents** en classe préparée et difficulté Pilote. Les dix architectures sont disponibles à chaque nouvelle étape. Le châssis du hangar reste sélectionné hors tournée.
- Confirmer le départ fixe la mission, le châssis et le barème. Une interruption du navigateur permet de repartir au début de la même étape. La sauvegarde ne mémorise aucune position en pleine course.
- Vous partez avec **deux secours**. Manquer l’objectif ou abandonner dans le menu Pause coûte un secours. Après le premier échec, la même mission reste engagée. Au second, les pièces sont rendues et la tournée repart du début. Pour tout reprendre volontairement, choisissez **Abandonner la tournée** et confirmez.
- Les trois pièces gagnées restent actives si vous changez de machine. Vous les rendez à la fin de la tournée. Les crédits, les meilleurs versements par mission et le nombre de livraisons réussies restent au profil. Ni la Charte libre ni la qualification au Grand Open ne dépendent de ce mode.

## Les huit missions

| Étape et mission | Circuit et pilote | Condition à l’arrivée | Gain temporaire | Base / podium |
|---|---|---|---|---|
| 1 · Dernière coulée | Fonderie Néon · Rook Calder | Finir deux tours | Ouïes de coulée | 400 / 600 CR |
| 1 · Courrier de braise | Faille Écarlate · Brakk Orlov | Finir le sprint d’un tour parmi les cinq premiers | Bélier thermique | 550 / 825 CR |
| 2 · Sous les frondes | Canopée d’Azura · Tao Mercer | Finir deux tours avec au maximum deux chocs appuyés contre des concurrents | Bobine de mousse | 650 / 975 CR |
| 2 · Six feux sur la glace | Arc Polaire · K-17 Sol | Passer six portes en deux tours avant épuisement du temps | Flanc flottant | 700 / 1 050 CR |
| 3 · La ligne de fuite | Couronne Tempête · Iris Quell | Devancer Iris en deux tours | Collecteur de sillage | 800 / 1 200 CR |
| 3 · Joint sous pression | Tranchée Hadale · Nyx Amani | Finir deux tours avec au moins un choc appuyé contre un concurrent ou monter sur le podium | Purge rapide | 750 / 1 125 CR |
| 3 · La place du silence | Cimetière Orbital · Echo Vale | Finir sur le podium en deux tours | Collecteur de sillage | 950 / 1 425 CR |
| 4 · La dixième caisse | Circuit Zero · Mara Vex | Terminer parmi les quatre premiers **et** devant Mara après trois tours | Livraison et retour au Hangar 08 | 1 400 / 2 100 CR |

**Retrouver Echo.** Après une première livraison, passez par la Canopée. Echo remplace alors Iris à l’étape 3. Passer par l’Arc Polaire maintient le duel contre Iris. Nyx reste disponible dans les deux cas. Il existe huit parcours pour une première tournée. Les deux variantes avec Echo portent à dix le nombre de parcours distincts sur l’ensemble des tournées.

**Lire la grille.** Les quatre premières missions du tableau se courent sans objets. Les deux dernières étapes les autorisent. Toutes gardent les avaries, la météo, les bifurcations et la possibilité de revoir la course dans Nexus TV. Les objectifs et leurs primes restent extérieurs aux chronos et au classement des Coupes.

## La conduite du Pod

| Geste | Commande classique | Deux leviers dans le Pod du convoi |
|---|---|---|
| Accélérer en ligne droite | Flèche haute ou RB | Maintenir **F et J** ou presser **LT et RT** à parts égales |
| Aller à droite | Flèche droite ou stick | Pousser davantage à gauche, avec **F** ou **LT** |
| Aller à gauche | Flèche gauche ou stick | Pousser davantage à droite, avec **J** ou **RT** |
| Freiner, dériver, booster | Bas, Ctrl, Maj ou LB, B, X | Identique |
| Réparer en roulant | Relâcher gaz et boost | Relâcher les deux leviers, les gaz ordinaires et le boost |

Les leviers prennent la main sur les gaz et la direction dès qu’ils sont sollicités. Leur moyenne commande la poussée et leur différence le braquage. À 80 % à gauche et 40 % à droite, on obtient 60 % de gaz et 40 % de direction vers la droite. Les deux leviers relâchés, la conduite habituelle reprend. Une pression trop tôt déclenche la pénalité de départ. Le tactile conserve ses commandes habituelles. Sur les autres cadres, F et J ne remplacent aucune commande.

**Moteur touché.** Lorsque la poussée est réduite, roulez sans gaz ni boost pendant 0,90 s pour rétablir les deux moteurs. La réparation active retire immédiatement 12 % de la vitesse courante. Elle ne rend aucun blindage. Les ateliers verts et la récupération naturelle restent disponibles. La jauge de réparation s’interrompt à la remise des gaz.

**Porte après porte.** Le chronomètre de l’Arc Polaire est individuel. Les deux lignes intermédiaires et la ligne de départ comptent à chaque tour. La réserve initiale vaut un secteur à 73 % de la pointe du châssis, arrondi au dixième de seconde, plus 3,5 s. Chacune des cinq premières portes rend un secteur. Reculer puis repasser ne rend pas de temps. La sixième ferme la mission. Le temps doit encore être positif au franchissement.

**Contacts.** Seuls les chocs entre concurrents qui déclenchent une avarie comptent. Le seuil interne est strictement supérieur à 0,52 point d’impact, avec 0,65 s entre deux chocs comptés. Un tir, une glissière, un frottement léger ou une touche bloquée par le bouclier ne comptent pas. Le tableau de bord suit les chocs, les portes ou la position du rival selon la mission.

## Préparer la finale

| Choix | Effet mesuré dans le modèle | Quand le choisir |
|---|---|---|
| Ouïes de coulée | +40 % de refroidissement du réacteur hors boost | Alterner poussées courtes et dérives |
| Bélier thermique | +15 % de poussée moteur et +20 % de chaleur produite par le boost | Relancer tôt après le virage, couper avant la zone chaude |
| Bobine de mousse | −25 % d’énergie consommée en boost | Allonger les accélérations sans changer le plafond de chaleur |
| Flanc flottant | −35 % de dégâts de contact entre machines sur coque et moteurs | Traverser un groupe serré avec un cadre fragile |
| Collecteur de sillage | +60 % de recharge d’aspiration | Refaire sa réserve derrière Vex avant de déboîter |
| Purge rapide | Réparation active en 0,45 s | Remettre un moteur en état avant la sortie d’une épingle |

**Exemple de choix.** Prendre le bélier puis le flanc permet de relancer après un heurt. La chaleur reste le point faible. En troisième étape, affronter Iris donne de l’énergie supplémentaire dans son sillage. Choisir Nyx réduit le temps de réparation. Les deux choix conduisent à la même finale avec deux manières différentes de la gagner.

## Crédits et reprise

Avec **Objectif validé**, une réussite paie le montant de base. Avec **Objectif + podium**, elle paie 150 % de la base si vous terminez dans les trois premiers. Hors podium vous pouvez valider la mission et recevoir la pièce, mais aucun crédit. Un échec ne paie rien. Le jeu ne prélève jamais de mise.

Chaque mission ne verse que la différence positive avec le meilleur versement antérieur. À la Fonderie, 400 CR de base puis un podium majoré à 600 CR donnent respectivement 400 et 200 CR. Un troisième succès rapporte zéro. Le maximum cumulé sur les huit missions est **9 300 CR**. Les primes de la saison restent séparées.

La route, la pièce et le crédit sont enregistrés ensemble. Un disque indisponible bloque le départ. Un échec d’écriture au résultat donne accès à **Réessayer la sauvegarde**. Les profils v6 plus anciens repartent avec une tournée vierge. Le passage entre un fichier local et le site public ne transfère pas la sauvegarde du navigateur.

## Repères techniques

Le [règlement](../godot/scripts/systems/convoy.gd) définit les missions et les primes. La [conduite](../godot/scripts/race/convoy_drive.gd) porte les effets et le chrono. La [session](../godot/scripts/systems/game_session.gd) construit la grille et le [profil](../godot/scripts/systems/save_system.gd) vérifie le résultat avant paiement. Les pièces réelles du hangar restent intactes.

Les tests couvrent [l’écran de départ](../godot/tests/convoy_menu_test.gd), [la conduite et les portes](../godot/tests/convoy_drive_test.gd) et [les choix, la reprise et le versement](../godot/tests/convoy_season_test.gd). Le mode fonctionne en solo face à l’IA. La commande tactile différentielle, les salons, le passage de relais collectif et le marché d’occasion sont décrits dans [les pistes de développement](INSPIRATIONS_COURSE.md).
