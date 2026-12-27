# MECHA OVERDRIVE · Comment donner du poids à chaque dépassement

[**Bible de Circuit Zero**](BIBLE_DU_JEU.md) · [**Règles des Convois libres**](CONVOIS_LIBRES.md) · [**Sources de conception**](#sources-de-conception)

Premier tour à l’Arc Polaire. La nacelle droite du Pod peine à suivre. Rook défend l’entrée du Sérac. Sur la gauche, la plaque froide permettrait de remettre les gaz plus tôt. Sur la droite, la corde est libre, mais le boost se coupe. La question intéressante pour le pilote est de savoir **où il accepte de perdre de la vitesse**. Une bonne préparation lui donne plusieurs réponses.

**Repère de lecture.** Le socle est l’édition Godot 3D [2.17.0](https://github.com/darknigthmare/mecha-overdrive/tree/2c8cfe0a79b74e4663a539ff0b42640cfb8bc639). Les [Convois libres](CONVOIS_LIBRES.md) ont leur propre fiche de réalisation. Les colonnes « Proposition », les scénarios du carnet, les réglages d’essai et les tests proposés décrivent des pistes de développement. Ils ne comptent ni comme fonctions livrées ni comme preuves de validation. Les références externes documentent les principes étudiés. Les personnages, lieux, équipements et enjeux de la Ligue restent ceux du jeu.

## 1. Ce que les jeux de course de modules apportent à la Ligue

| Référence et principe observé | Appui dans la version 2.17 | Proposition pour Circuit Zero |
|---|---|---|
| Galactic Racer · parcours à embranchements, essais solo, rencontres, marchands, risque de sortie de tournée [G1, G2, G4] | Les Coupes ont un calendrier fixe. Les contrats de K-17 enseignent un geste par mission. | Proposer les choix dans une tournée indépendante. Avant de partir, montrer la piste, la condition de réussite, la prime et ce que le pilote abandonne en prenant cette voie. |
| Galactic Racer · style de conduite, pièces complémentaires et défectueuses, progression temporaire et durable [G2, G4] | Le Hangar 08 gère les achats, les plans A/B, les améliorations et l’homologation. | Prêter des réglages de mission. À l’arrivée, expliquer ce que le pilote rend et ce qu’il conserve. Rendre les défauts observables sur le banc. |
| Galactic Racer · quatre familles aux manœuvres distinctes, deux régimes de poussée, influence du milieu [G3, G4] | Dix cadres, cinquante montages de locomotion par cadre, énergie et chaleur. | Faire varier le geste de sortie de courbe selon le cadre. Proposer une forte relance sensible à la température en plus du boost ordinaire. |
| Galactic Racer · chocs, ruptures physiques, rivaux et défis de paddock [G1, G2, G4] | Panneaux détachables, avaries bilatérales, rival de saison et rediffusion intégrale. | Relier la première avarie au contact qui l’a causée et donner au rival une occasion de revanche. Confier le ralenti à Nexus TV après le passage de la ligne. |
| Galactic Racer · Arcade, scénarios, épreuves courtes et tournées multijoueurs [G1, G5, G6] | Course rapide directe, Grands Prix, fantôme local et trois contrats solo. | Séparer l’entraînement avec montage imposé, les portraits des rivaux et les compétitions entre joueurs. Garder la course rapide accessible au premier lancement. |
| Episode I Racer sur PC · primes au choix, pièces usées et équipe de réparation [P1] | Prix des pièces manquantes, deux mécaniciens, robot et drone. | Faire choisir un risque financier avant le départ et une intervention au stand. L’essai d’une pièce d’occasion ne modifie aucun plan enregistré. |
| Episode I Racer sur PC · poussée préparée, moteur endommagé réparable au prix de la vitesse [P1] | Les deux flancs réagissent séparément, deux ateliers jalonnent chaque tour. | Donner un usage à la roue libre au milieu d’un peloton. Distinguer à l’écran baisse de température, récupération mécanique et restauration du blindage. |
| Racer Revenge · radar arrière, caméra de combat, éliminations, primes plafonnées au rejeu [P2] | Sept concurrents, collisions, objets, bouclier et mode Élimination. | Mettre en concurrence le passage propre et l’engagement physique. Montrer le meilleur versement atteint et le supplément encore possible. |
| Borne SEGA · leviers séparés, impulsions limitées, temps partagé aux portes et récupération sans choc [P3] | Le banc mesure déjà la demande de chaque côté. Le jeu suit les secteurs. | Étendre la commande différentielle des Convois libres à une épreuve de relais collectif. Réserver la récupération passive au règlement arcade. |
| Episode I Racer sur Game Boy Color · départ cadencé, flèches de danger, cinq meilleurs temps et rediffusion [P4] | Décompte, pénalité de départ anticipé, flèches de bifurcation, fantôme. | Récompenser le départ juste, distinguer direction et danger par la forme. Tenir un palmarès entre amis distinct du record personnel. |
| Kinect Star Wars · deux mains, deux équipements choisis au stand [P5] | Un seul objet actif en course classique. | Tester une manche d’exposition avec deux outils latéraux choisis au briefing, sans imposer de caméra de détection. |

### Ce que la tournée met déjà en relation

Le [règlement des Convois libres](../godot/scripts/systems/convoy.gd) combine plusieurs idées dans une même décision. Trois exemples permettent de lire la suite du document en distinguant le mode intégré des variantes envisagées.

- **Choisir un comportement avant la finale.** La Fonderie rapporte des ouïes qui accélèrent le refroidissement hors boost. La Faille propose un bélier qui améliore la poussée et fait davantage chauffer le réacteur en boost. Les deux pièces occupent le même embranchement. Il faut donc trancher dès la première étape [G2, G4].
- **Choisir un revenu.** Sur « Dernière coulée », une arrivée au barème garanti donne droit à 400 CR. Avec le barème à risque, un podium vaut 600 CR. Si les 400 CR ont déjà été versés, le pilote peut encore gagner 200 CR. Le choix économique du premier Racer et le plafond du second donnent une raison de refaire la course [P1, P2].
- **Choisir son rapport au peloton.** « Sous les frondes » limite les chocs entre concurrents. « Joint sous pression » accepte le contact ou le podium. « Six feux sur la glace » porte le défi sur le temps restant aux portes. L’option de chrono partagé de la section 5 reste une extension collective [P2, P3].

## 2. Les mains du pilote

### Trois gestes à éprouver au banc

1. **Armer les appuis.** Sur un départ d’essai, presser les gaz dans les 0,15 s qui suivent le feu pour comprimer les vérins ou aligner les tuyères. La relance dure 0,35 s. Un départ plus tardif reste ordinaire. Garder la détection existante du faux départ. La fenêtre se mesure sur l’horloge de simulation, soit 18 pas à 120 Hz.
2. **Choisir la dépense.** Le boost ordinaire consomme la réserve. Le mode d’essai « Décharge » exige une machine alignée pendant 0,4 s, à plus de 70 % de sa pointe. Une pression distincte libère 0,6 s de poussée et ajoute 20 points de chaleur. Interdire l’amorçage au-dessus de 75 %, en IEM ou sur la voie courte. Couper au freinage, à l’impact ou à la limite du réacteur. Aucune poussée ne se cumule avec l’autre.
3. **Doser gauche et droite.** En option, affecter une gâchette à chaque groupe moteur. La moyenne commande les gaz, la différence oriente la machine vers le côté le moins sollicité. Avec 80 % à gauche et 40 % à droite, la demande moyenne vaut 60 % et l’ordre de virage vaut 40 % à droite. Appliquer ensuite l’avarie réelle une seule fois. La direction classique garde toute sa plage avec un stick ou deux touches.

La version 2.18 applique la moyenne et la différence des deux commandes au Pod des Convois libres, avec F et J ou LT et RT. Le frein reste sur Bas ou LB. Pour étendre cet essai aux autres cadres, prévoir un frein configurable. Un écran de calibration montre repos, maximum et réponse des deux axes. Au tactile, garder les commandes ordinaires et proposer des curseurs uniquement sur demande. Tester la perte de contact d’un doigt et le débranchement de la manette pendant une poussée. Les commandes relâchées doivent revenir au neutre dès le pas suivant.

### Dix façons de négocier le même virage

Chaque ligne est un essai à faire sur **le montage d’usine**. La catégorie sportive reste attachée au cadre. Les animations et limitations physiques suivent la locomotion réellement montée. Un Raptor sur chenilles comprime sa suspension au lieu d’enfoncer un genou.

| Cadre | Proposition de manœuvre | Contrepartie et preuve à relever |
|---|---|---|
| Aether Lance P2 · Pod | Freiner brièvement la nacelle intérieure puis égaliser les deux poussées avant la relance. | Le nez rentre plus tôt. Une remise des gaz dissymétrique accroît la déviation. Comparer les temps d’alignement après un choc de chaque côté. |
| Valkyr C1 · Cycle | Charger la gyro-roue en inclinaison puis relâcher la dérive au redressement. | Une libération tardive élargit la trajectoire. Mesurer la vitesse de sortie et les passages sur l’accotement. |
| Orb S7 · Rouleur | Inverser le couple avant le sommet d’une chicane pour orienter le rebond. | Une seconde inversion immédiate prolonge l’oscillation. Compter les corrections jusqu’au retour au centre. |
| Raptor R2 · Bipède lourd | Écraser le frein au dernier appui extérieur et pivoter autour du pied posé. | Une commande tardive reporte le pivot au pas suivant. Comparer le rayon de courbe à vitesse égale. |
| Triarch T3 · Tripode | Ancrer l’appui arrière pendant un contact latéral. | La stabilité gagnée retarde le prochain changement de file. Mesurer déplacement au choc et délai de contre-braquage. |
| Fenrir Q4 · Quadrupède | Replier l’avant puis relancer avec le train arrière dans la fenêtre de reprise existante. | Une sortie en crabe dissipe l’élan. Afficher l’angle et le gain dans les 20 m suivants. |
| Mantis H6 · Hexapode | Isoler une paire d’appuis au bord boueux et conserver les quatre autres sur le ruban. | La pointe diminue pendant le délestage. Comparer la perte d’allure entre bord sec et bord humide. |
| Arachne O8 · Octopode | Décaler les deux rangées d’appuis pour franchir une jonction en conservant le cap. | L’encombrement réel demeure. Vérifier les contacts des deux flancs avec le montage Voie large. |
| Wraith V0 · Hover | Abaisser brièvement le champ de sustentation pour arrêter une glissade. | Le champ chauffe. Relever l’écart latéral gagné puis la durée de boost perdue. |
| Skimmer LS9 · Land Speeder | Orienter les ailettes à l’entrée d’une courbe longue et maintenir une dérive régulière. | Une cassure de rayon impose de freiner. Comparer vitesse moyenne et sortie de piste sur deux rayons. |

**Contrôle.** Pour chaque manœuvre, refaire l’essai sur une technologie différente et vérifier le retour visuel en cockpit ou sensorium. Si l’avantage persiste alors que le dispositif physique correspondant a disparu, l’essai a identifié une erreur de montage. Revenir aux [réactions du Pod](../godot/tests/pod_dynamics_test.gd) et au [test de trajectoire](../godot/tests/cornering_test.gd).

## 3. Huit mondes, huit lectures de piste

La version 2.17 fait varier l’emplacement de la plaque d’assistance selon la parité du tour. La branche courte coupe le boost. Les valeurs de la deuxième colonne proviennent du [système de bifurcation](../godot/scripts/world/foundry_junction.gd). Les variantes de la troisième colonne demandent une construction et un étalonnage distincts. Un changement de météo seul reste une condition de course.

| Monde et secteur | Assistance existante, impair puis pair | Proposition de parcours ou d’événement |
|---|---|---|
| Meridian · Viaduc | Charge / charge | **La Cale renversée.** Départ des docks et arrivée à l’écluse sous la navette. Un palan marque le freinage. Une ligne longue alimente la réserve, une tranchée coupe la poussée. |
| Vermillon · Héliostat | Charge / froid | **Les Ombres mobiles.** Les miroirs projettent une bande fraîche annoncée au sol. La suivre exige un détour. Contrôler que les ombres désactivées laissent toujours apparaître la zone physique. |
| Khepri · Sérac | Froid / bouclier | **Le Dégel.** Deux sorties d’épingle. Le givre évacue la chaleur et réduit le grip. La grille chaude tient la corde. Comparer les deux sorties avec un moteur asymétrique. |
| Morrigan · Gyroscope | Poussée / charge | **Le Dernier Remorqueur.** Sprint entre deux anneaux. Une travée ouvre au rythme du gyroscope, un détour reste accessible en permanence. L’essaim météorique conserve son rôle visuel. |
| Elysia · Corolle | Réparation / charge | **Le Canal des racines.** Trois portes latérales espacées sous la mousson. Chaque porte réussie donne du temps. Rater la porte préserve la ligne directe. |
| Stratos · Bobines | Bouclier / poussée | **Le Dos des tours.** Une passerelle exposée permet de profiter du sillage. Un couloir abrité impose un freinage. Les balises de vent précèdent la séparation des lignes. |
| Néréide · Diaphragme | Bouclier / réparation | **Le Puits de verre.** Descente d’un sas à l’autre. Trois balises annoncent la surpression. Traverser sous bouclier ou laisser passer le front. La marée lumineuse reste décorative. |
| Caldeira IX · Creuset | Poussée / froid | **L’Heure du creuset.** Dernière boucle réunissant freinage sur sol dégradé, porte chronométrée et arbitrage thermique. Le raccourci direct reste praticable avec une machine endommagée. |

**Mesurer une véritable alternative.** Pour chaque embranchement, comparer les deux lignes depuis le même état d’entrée à 25 %, 60 % et 90 % de chaleur. Relever au raccord le temps, la vitesse, le blindage et l’énergie. Si une voie gagne partout sur ces quatre mesures, revoir sa longueur ou son assistance. Vérifier le classement au raccord, la séparation des collisions en hauteur et le retour en piste. Un événement de porte doit posséder un identifiant par tour et par secteur pour empêcher un deuxième versement après remise sur la piste.

**Préserver les références.** Les sprints de point à point demandent un départ et une arrivée distincts. Interdire le retour automatique au premier secteur et chronométrer la dernière porte jusqu’au franchissement du nez. En sens inverse, replacer grille, chevrons, déclencheurs, plaques et caméras. Garder une clé distincte pour chaque sens et version de route. Les parcours historiques de K-17 et les anciens enregistrements restent lisibles. Voir les [contrôles des huit tracés](../godot/tests/world_routes_test.gd).

## 4. Le paddock comme lieu de décision

### Une mission de stand à prototyper

Une navette de Free Relay arrive à Néréide. Une de ses pompes correspond au modèle monté par Umbra Lab. Nyx veut publier les relevés. Rook veut protéger les convois qui empruntent le sas. La campagne laisse le joueur arbitrer une seule fois avant la manche.

| Choix | Effet de mission proposé | Issue racontée au retour |
|---|---|---|
| Prêter la pompe à Rook | Céder sa première assistance. La seconde remet les deux groupes en état. | Le registre du stand mentionne le passage de la navette. Rook fournit une référence de freinage pour le prochain essai. |
| Confier l’essai à Nyx | Franchir le sas à deux régimes distincts et finir la course. Montrer les deux mesures au bilan. | Nyx publie le relevé exploitable ou indique quelle mesure manque. La comparaison devient consultable au banc. |
| Conserver le montage | Parcourir la manche avec les deux assistances habituelles. | Le carnet garde le temps et la température de sortie. L’équipage ne reçoit aucun engagement supplémentaire. |

Le choix tient sur une fiche accessible depuis le Hangar 08. Une discussion facultative peut en préciser le contexte. Éviter qu’un trajet à pied ou qu’une scène déjà vue retarde chaque revanche. Le sponsor signé reste celui de la saison. Aucun résultat de cette mission ne peut qualifier pour le Grand Open.

### Occasion et intervention

**Comparaison proposée.** À prix neuf de 1 400 CR, une pièce d’essai cédée pour 840 CR avec remise en état facultative à 350 CR coûte au total 1 190 CR, soit 210 CR économisés. Le défaut doit être visible avant l’achat. Exemple, un injecteur chauffe plus vite après deux relances rapprochées. Le banc montre le phénomène à 0,5 s puis à 2 s d’intervalle. La version d’occasion disparaît de l’offre si le joueur possède déjà la pièce neuve. Ces montants servent à un test économique hors profil réel.

- Le **mécanicien** peut restaurer l’injecteur au prochain arrêt. Le **robot** peut à la place isoler sa fonction défectueuse, ce qui retire aussi son bonus jusqu’au stand suivant.
- Le **drone** établit un diagnostic et signale le défaut avant le départ. Le drone réparateur ramassé en course reste un objet indépendant.
- L’atelier indique prix brut, remise, coût d’intervention et solde final. L’écriture du solde et de la propriété doit réussir ensemble. Une pièce de prêt ne devient jamais un achat en chargeant un plan.
- Pour rejouer une épreuve plafonnée, verser uniquement la différence positive avec le meilleur montant déjà obtenu sur cette épreuve. Après un premier podium à risque sur « Dernière coulée », le barème garanti ne rapporte plus de crédits supplémentaires.

### Neuf portraits à proposer au carnet du Hangar 08

Chaque portrait ferait essayer une machine prêtée pendant une leçon, puis disputer une revanche. La leçon débloquerait une information de pilotage pour la revanche. Au retour, le stand reprend la machine, même après abandon. Ces propositions prolongent les rencontres du [chapitre 9 de la bible](BIBLE_DU_JEU.md#9-extensions-proposées-pour-la-prochaine-saison).

| Pilote | Leçon et objectif de revanche | Information gagnée |
|---|---|---|
| Rook Calder | Raptor à Meridian. Encaisser un choc sur la ligne d’essai, puis défendre sa place sans toucher de rail au dernier secteur. | Moment où le pied extérieur reprend la charge. |
| Mara Vex | Aether à Vermillon. Réaligner les nacelles, puis passer devant Vex après le dernier secteur intermédiaire sans la toucher. | Écart de vitesse entre les deux nacelles. |
| K-17 Sol | Triarch à Khepri. Suivre une démonstration de freinage, puis gagner 0,10 s sur sa propre épingle. | Point de lever de pied. |
| Echo Vale | Orb à Morrigan. Corriger le premier rebond, puis enchaîner les deux dérives du mémorial sans heurter de débris. | Courbe de correction latérale. |
| Tao Mercer | Mantis à Elysia. Tenir la bordure, puis franchir les trois dangers sans surchauffe. | Tracé de la zone de grip stable. |
| Iris Quell | Valkyr à Stratos. Conserver une cellule et l’utiliser après le dernier virage pour dépasser. | Longueur de relance disponible jusqu’à la ligne. |
| Nyx Amani | Wraith à Néréide. Stabiliser le champ avant le sas, puis le quitter avec plus de la moitié du blindage. | Phase de pression du sas. |
| Brakk Orlov | Arachne sur Circuit Zero. Résister à la poussée adverse, puis décrocher le podium sans objet offensif. | Largeur libre au prochain contact. |
| Sable-9 | Skimmer sur deux mondes. Battre deux références distinctes avec deux technologies de déplacement. | Superposition des pertes d’allure à la sortie des courbes. |

Un rival nommé dans l’objectif doit être présent sur la grille. Si la manche est une démonstration enregistrée, indiquer clairement le statut du fantôme. Lors d’une reprise, conserver le prêt et le rival d’origine. Un essai ne doit jamais effacer les six plans du pilote.

## 5. Contacts et épreuves alternatives

**Lire la menace.** Deux chevrons en périphérie indiquent le flanc menacé. Leur remplissage suit le rapprochement. L’indicateur s’efface si le concurrent se trouve sur la branche superposée sans collision possible. Une commande de vue élargie reste facultative. Le champ se rétablit au relâchement du bouton, sans modifier la caméra préférée.

**Attribuer un contact.** Relever le premier contact appuyé d’une paire, le flanc et l’impulsion. Dans le prototype de duel, si l’adversaire heurte un obstacle dans les 1,2 s et qu’aucun troisième pilote ne l’a frappé, proposer un crédit de manœuvre. Un contact continu, une collision purement visuelle ou une immunité active ne créent aucun deuxième point. Un dépassement propre confirmé pendant 1 s après dégagement donne le même point. Un seul point par adversaire et par tour, avec une explication au bilan. Ce score ne transforme pas un abandon en victoire.

| Format à essayer | Règle de décision | Cas limite à traiter |
|---|---|---|
| **Arène du Conseil** | Trois secteurs éliminatoires à huit, cinq puis trois pilotes. Les deux premiers disputent un dernier sprint à machines identiques. | Neutraliser les collisions pendant la transition. Couper le chrono une seule fois si la rupture et l’arrivée ont lieu au même pas. |
| **Relais de balises** | Variante coopérative. La première machine franchissant chaque porte rend du temps à toute l’équipe. Le dernier équipier doit rentrer avant zéro. | Deux pilotes passent ensemble. Une seule recharge. Un retour en arrière ne rouvre aucune porte. |
| **Trois cartouches** | Dépenser trois impulsions au maximum. Un passage propre restaure progressivement la disponibilité du moteur. | Interdire les autres sources de propulsion gratuite. Les ateliers et la réparation active restent désactivés dans cette variante. |
| **Deux avant-bras** | Au stand, choisir un outil défensif et un correcteur thermique. Chacun possède une commande et une charge. | Le sensorium montre deux commandes latérales même sans bras physiques. Les boîtes d’objets classiques restent absentes. |
| **Essais d’usine** | Un cadre de série, une cible de distance en poussée, un plafond de chaleur et une médaille de précision. | Une sortie d’essai laisse la tournée, les crédits et les records ordinaires intacts. |
| **Coupe d’atelier** | Ordonner les pistes, régler les tours, les avaries et les objets. Séparer la grille de catégorie et l’Open. | Recopier le calendrier officiel ne crée ni titre ni maîtrise de saison. |

**Élargir le catalogue [G6, G7].** Pour chaque future machine, associer sa fiche d’atelier, une scène d’apprentissage, un défi à montage fixe, un temps de référence et une livrée de maîtrise. Attribuer le décor de bannière à la mission et le motif de carrosserie à la maîtrise. Proposer une patine de compétition réglable distincte des traces d’avarie. Au lancement de l’essai, masquer la patine ne doit jamais modifier la silhouette, l’empreinte au sol, la poussée ni les dégâts.

## 6. Lisibilité et rediffusion

- **Piste.** Une flèche simple indique la direction, une fourche annonce le choix, une barre hachurée ferme une voie et une clé désigne l’atelier. Vérifier les formes sans couleur, à contre-jour et en mouvement réduit.
- **Cockpit.** Montrer d’abord le danger imminent puis la poussée du côté affaibli. Afficher les temps intermédiaires après la sortie de courbe. Sur une petite largeur, garder le côté et le pourcentage avant le nom de la pièce.
- **Son.** À gauche ou à droite, le régime irrégulier doit suivre l’avarie. Au freinage, faire entendre le verrouillage d’un appui sur le Raptor et la décroissance des turbines sur le Pod. Une alarme brève prime sur le commentaire. En mono, le côté reste écrit. Tester aussi la course muette.
- **Nexus TV.** Marquer le premier choc, la rupture et le retour de puissance. Sur demande, montrer trois secondes avant et deux secondes après l’incident. La caméra suit le flanc réellement atteint. Une seconde lecture ne relance aucun calcul de score.
- **Commandes.** Proposer les préréglages AZERTY, QWERTY et gaucher avant la réaffectation complète. Signaler les conflits entre frein, boost et outil. Préserver une sortie de secours pour revenir aux réglages d’origine. Remplacer les gestes rapides obligatoires par une action maintenue de même durée.

## 7. Jouer à plusieurs, chantier séparé

Le périmètre de la 2.17 reste le solo local. Les références distinguent taille de course, groupe d’amis et salon privé [G5, G6, G8]. Pour la Ligue, conserver le plafond physique actuel de huit machines tant que les départs, dégagements et performances ne permettent pas davantage.

| Palier proposé | Expérience | Condition avant extension |
|---|---|---|
| 1 · À tour de rôle | Cinq temps sur le même appareil, manche d’essai avec prêt commun, fantôme du meilleur passage. | Séparer pilote, montage, version de physique et clé de parcours. Un invité ne remplace jamais le record personnel du titulaire. |
| 2 · Écran partagé | Deux vues locales, une piste, une horloge et des commandes attribuées par périphérique. | Mesurer le coût des deux vues. Vérifier que la déconnexion d’une manette ne donne jamais le contrôle des deux pilotes au même joueur. |
| 3 · Salon privé | Inviter des pilotes pour une course courte de catégorie ou un Open. Compléter la grille avec l’IA sur demande. | Le groupe valide son règlement avant le départ. Le serveur fixe la grille, l’ordre des arrivées et les collisions. Aucun gain de carrière locale pendant l’essai. |
| 4 · Tournée compétitive | Série courte, attribution équitable des pièces, finale éliminatoire, spectateurs et distinctions visuelles. | Tester les arrivées tardives entre manches, les déconnexions, l’égalité de ressources et l’absence de bonus permanent lié au rang. |

## 8. Comment juger les prototypes

| Décision à prendre | Vérification proposée | Signal de correction |
|---|---|---|
| La double commande mérite-t-elle sa place ? | Même pilote, même Pod, dix passages avec chaque commande. Noter temps, sorties et corrections en panne. | Le pilotage ordinaire perd une manœuvre ou le réglage supprime l’effet d’une avarie. |
| La tournée change-t-elle les décisions ? | Rejouer chaque bifurcation avec moteur intact puis endommagé. Comparer les temps et les interventions choisies. | La même branche domine tous les cas, ou le pilote ne sait pas quelle prime il a engagée. |
| La course de contact reste-t-elle une course ? | Sur dix grilles identiques, comparer conduite propre et offensive. Isoler les gains d’une collision répétée avec la même cible. | Les contacts en boucle rapportent plus que le dépassement ou l’IA ferme une ligne encore occupée. |
| Les récompenses résistent-elles aux interruptions ? | Forcer un échec d’écriture, réessayer deux fois, rouvrir le profil et consulter Nexus TV. | Paiement doublé, perte de plan, modification du classement de Coupe ou effacement du fantôme. |
| Les réglages rendent-ils le jeu plus lisible ? | Faire exécuter le même geste en TPS, vue interne et tactile, avec gros texte, mouvement réduit et son coupé. | Danger masqué, commande coincée, saisie simultanée perdue ou affichage réservé à la couleur. |

Points de départ dans les essais du dépôt · [grilles](../godot/tests/category_pack_test.gd) · [collisions](../godot/tests/physics_hazard_test.gd) · [profil](../godot/tests/career_integrity_test.gd) · [plans](../godot/tests/garage_plans_test.gd) · [fantômes](../godot/tests/time_trial_echo_test.gd) · [rediffusions](../godot/tests/director_test.gd).

## Sources de conception

Consultation du **27 décembre 2026**. Le relevé couvre les fonctions publiquement décrites, avec les ajouts pertinents pour la course. Les nombres de variantes de tracés divergent selon le décompte des sens inversés. Le relevé retient les sept environnements confirmés au lancement et distingue toujours parcours, sens et épreuve.

| Repère | Document et passage consulté | Ce qui motive l’adaptation |
|---|---|---|
| G1 | [StarWars.com, lancement du 6 octobre](https://www.starwars.com/news/star-wars-galactic-racer), paragraphes sur la septième destination, le paddock et la campagne | Lieux, atelier, concurrence entre pilotes, scénarios et arcade. |
| G2 | [Xbox Wire, entretien avec Fuse Games](https://news.xbox.com/en-us/2026/10/06/star-wars-galactic-racer-crashing-with-consequence/), explications sur les tentatives, les pièces, les accidents et la finale en ligne | Séparation des progressions, coût d’une sortie, incidents procéduraux et rôle des spectateurs. |
| G3 | [StarWars.com, guide des véhicules](https://www.starwars.com/news/star-wars-galactic-racer-vehicle-guide), quatre sections par famille | Virages, freinage aérodynamique, maniabilité, inertie et relance. |
| G4 | [OverTake, essai après lancement](https://www.overtake.gg/news/star-wars-galactic-racer-review-the-racing-game-that-drew-in-a-non-star-wars-fan.4918/), rubriques Events, Ramjet, Takedowns et Racing | Observation de la variété des épreuves, des effets du milieu et de la préparation au départ. |
| G5 | [GamingTrend, essai](https://gamingtrend.com/reviews/star-wars-galactic-racer-review/), rubriques Multiplayer et Arcade · [Secret Mode, fiche de lancement](https://www.wearesecretmode.com/news/star-wars-galactic-racer-launch), capacité annoncée | Tours et courses rapides avec ou sans spécialisation, jusqu’à douze joueurs selon le format. |
| G6 | [Secret Mode, mise à jour du 7 décembre](https://www.wearesecretmode.com/news/star-wars-galactic-racer-speed-legends-update) · [annonces de l’équipe sur Steam](https://steamcommunity.com/app/4078430/announcements/), Speed Legends Update, rubriques contenus, commandes et corrections | Deux pilotes de pods et deux épreuves arcade supplémentaires, huit scénarios de pilotes, quinze pièces, vingt-cinq rangs et six défis multijoueurs, attribution des touches et salons privés jusqu’à six avec IA. Les véhicules payants ont des épreuves dédiées. |
| G7 | [Fiche Steam](https://store.steampowered.com/app/4078430/STAR_WARS_Galactic_Racer/?l=english), Just Updated et Digital Deluxe Edition · [StarWars.com, extension](https://www.starwars.com/news/star-wars-galactic-racer-dlc), ajouts gratuits et packs | La version Deluxe associe trois véhicules à trois épreuves, des habillages, une bannière et un livre d’art. L’extension de décembre distingue quatre véhicules payants des ajouts gratuits. Pour le Hangar, proposer un défi et une fiche de fabrication par nouveau cadre, avec récompense esthétique. |
| G8 | [Twisted Voxel, correctif du 22 octobre](https://twistedvoxel.com/star-wars-galactic-racer-quality-of-life-update/), commandes et taille du groupe · [Gematsu, annonce de novembre](https://www.gematsu.com/2026/11/star-wars-galactic-racer-to-add-split-screen-supported-free-play-mode-in-early-2027) | Préréglages clavier et groupes agrandis en octobre, avant la réaffectation complète de décembre. Le jeu libre avec écran partagé jusqu’à quatre est **annoncé pour début 2027**. |
| P1 | [LucasArts, manuel PC d’Episode I Racer](https://files.replacementdocs.com/Star_Wars_-_Episode1_Racer_-_AU_Manual_-_PC.pdf), choix de piste et d’atelier, achat des pièces, réparation et Boost Mode, p. 8–11 et 15–18 | Répartition des prix, pièces de récupération, équipe d’atelier, poussée et température. |
| P2 | [LucasArts, manuel PS2 de Racer Revenge](https://manuals.plus/m/60d8c260c5d6f45592f9c6caf80967bbae5197e1c03792564b8be4692022416e), commandes, radar, réparation et Tournament Mode Scoring | Contacts, angles morts, vitesse pendant la réparation et limite des gains de rejeu. |
| P3 | [SEGA, manuel de Racer Arcade](https://aurcade.com/games/manuals/00000542.pdf), commandes et règles, p. 33–34 imprimées | Leviers indépendants, impulsions, prolongation du chrono et récupération après choc. |
| P4 | [Manuel Game Boy Color d’Episode I Racer](https://www.thegameisafootarcade.com/wp-content/uploads/2017/06/Star-Wars-Episode-I-Racer-Game-Manual.pdf), p. 10–13 et 16–17 | Départ synchronisé, formes des balises, records échangés entre joueurs et rediffusion. |
| P5 | [Co-Optimus, essai de Kinect Star Wars](https://www.co-optimus.com/review/1031/page/2/kinect-star-wars-co-op-review.html), p. 2, passage sur la course de modules | Direction par côté et équipements associés aux deux mains. |
