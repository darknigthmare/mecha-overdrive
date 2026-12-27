# Lire les circuits depuis le paddock

**MECHA OVERDRIVE · Circuit Zero · 2.19.0**

[Guide des Convois libres](CONVOIS_LIBRES.md) · [Bible du jeu](BIBLE_DU_JEU.md) · [Étude de conception](INSPIRATIONS_COURSE.md)

## Un repère pour chaque décision

Dans [son entretien avec Unreal Engine](https://www.unrealengine.com/developer-interviews/fuse-games-uses-ue5-to-make-a-fast-and-authentic-star-wars-racing-game), Fuse Games décrit le travail manuel des grands repères de *Galactic Racer* et la manière dont la densité du décor évolue avec l’éloignement. La Ligue reprend ce principe à sa manière. Le pilote identifie d’abord une silhouette comme le palan ou les anneaux. Les chevrons et le losange donnent ensuite la décision à prendre à hauteur de piste. Leur forme permet de les reconnaître en plus de leur teinte.

## Choisir une ligne quand le peloton se resserre

À la Fonderie, la première bifurcation oppose le viaduc de recharge au tunnel court. Le deuxième choix arrive après les débris. On voit le palan, puis deux tracés au sol. À droite, les chevrons jaunes permettent de prendre de la vitesse sans vider le réacteur. À gauche, le losange bleu rend toute la réserve. Si un adversaire occupe les chevrons, passez à gauche et dépensez la recharge à la sortie du virage. Au tour suivant, essayez de conserver votre position sur la ligne rapide.

Les huit circuits disposent maintenant de cette seconde décision. La route reste ouverte sur toute sa largeur. Vous pouvez sortir du couloir à tout instant pour dépasser, esquiver ou revenir chercher l’atelier. Rater l’induction ne déclenche aucune pénalité. Le calcul du tour et les points de reprise restent ceux de la piste principale.

## Repères en course

Les distances sont mesurées depuis la ligne de départ sur l’axe de référence du circuit. La dernière colonne indique la voie et l’effet du losange au portique, vus du pilote.

| Circuit et repère | Secteur | Trajectoire rapide | Service |
|---|---|---|---|
| Fonderie Néon · le palan de la Cale | 445–596 m | Partir à gauche, viser la droite au palan, ressortir à gauche | Gauche · recharge |
| Faille Écarlate · les Miroirs | 608–814 m | Attendre à gauche sous les panneaux solaires avant de traverser vers la droite | Droite · froid |
| Arc Polaire · les aiguilles du Dégel | 520–697 m | Entrer à droite, préparer la gauche avant l’épingle puis doubler à droite | Droite · froid |
| Cimetière Orbital · les anneaux des Remorqueurs | 594–795 m | Enchaîner gauche, droite, gauche, droite entre les cadres espacés | Gauche · bouclier |
| Canopée d’Azura · le Canal des racines | 553–741 m | Depuis le milieu, tenir la gauche sous les montants inclinés puis ressortir à droite | Droite · réparation |
| Couronne Tempête · le Dos des tours | 590–791 m | Couper de droite à gauche, rejoindre le milieu puis préparer la sortie à gauche | Droite · recharge |
| Tranchée Hadale · les sas du Puits de verre | 568–761 m | Partir à gauche, serrer à droite sous le sas puis prolonger la courbe à gauche | Gauche · bouclier |
| Circuit Zero · le toit du Fourneau | 747–874 m | Après la jonction du Creuset, tenir la gauche puis traverser à droite avant de redresser | Gauche · froid |

**Chevrons jaunes.** Le centre de la machine doit suivre la bande. Avec les gaz, sans freinage ni boost, le cœur de la bande augmente de 28 % la poussée et de 14 % la vitesse de pointe. L’assistance diminue sur les bords. La poussée ordinaire du boost prend le dessus quand on l’active. La chaleur et les dégâts moteur continuent à limiter les performances.

**Losange bleu.** Passez sur le milieu de la plaque. La recharge remplit la réserve. Le froid efface la chaleur du réacteur et rend jusqu’à la moitié de la réserve. Le bouclier garantit au moins quatre secondes de protection. La réparation rétablit les moteurs et rend jusqu’à 34 % du blindage maximal. L’objet déjà porté reste en place. Chaque plaque ne sert qu’une fois par pilote et par tour, y compris après un retour au dernier point de reprise.

**Peloton.** Les pilotes préparant une relance anticipent la courbe de la bande. Avec une réserve faible, une coque abîmée ou un réacteur trop chaud, ils peuvent viser le service correspondant. Le trafic et les dangers gardent la priorité. Les panneaux indiquent la voie, la forme au sol distingue les deux fonctions et le HUD avertit de l’approche. Les alertes d’avarie et de bord de piste restent prioritaires.

## Où les essayer

Dans **Hangar à pied**, rejoignez le PC de piste ou la table de navigation. Faites défiler les huit circuits pour lire les conseils de trajectoire. **Régler mon mécha** permet de revoir le montage avant le départ. **Rejoindre la grille** lance la course rapide en grille mixte avec les avaries actives et la difficulté Pilote.

Les courses rapides, les Grands Prix, les éliminations et les Convois libres permettent d’essayer ces trajectoires. Elles fonctionnent aussi pendant les épreuves sans objets. Les contrats K-17 et les contre-la-montre conservent leurs conditions antérieures. Les anciennes rediffusions s’ouvrent sur leur circuit d’origine. Les nouvelles mémorisent la version du tracé.

Sur la Canopée, activez les avaries pour comparer la plaque bleue et l’atelier vert plus loin sur la droite. L’atelier rétablit les moteurs. La plaque bleue soigne aussi la coque. Face à un adversaire proche du contact, le gain de position peut justifier de rester sur les chevrons et d’attendre l’atelier.

## Ce que les essais mesurent

Le [test des huit lignes](../godot/tests/track_lines_test.gd) compare deux passages du Pod avec la même loi de direction et les gaz ouverts. Dans le premier passage, le champ d’induction est actif. Dans le second, son effet est désactivé. L’essai utilise les distances réelles du secteur et son tracé latéral, avec un départ lancé 15 m en amont. Il isole la mécanique en retirant la poussée latérale des virages, les adversaires, les objets, la météo et le boost.

| Circuit | Champ actif | Champ désactivé | Gain sur le secteur |
|---|---:|---:|---:|
| Fonderie Néon | 2,208 s | 2,358 s | 0,150 s |
| Faille Écarlate | 2,875 s | 3,142 s | 0,267 s |
| Arc Polaire | 2,525 s | 2,717 s | 0,192 s |
| Cimetière Orbital | 2,858 s | 3,075 s | 0,217 s |
| Canopée d’Azura | 2,633 s | 2,875 s | 0,242 s |
| Couronne Tempête | 2,833 s | 3,058 s | 0,225 s |
| Tranchée Hadale | 2,750 s | 2,950 s | 0,200 s |
| Circuit Zero | 1,908 s | 2,017 s | 0,108 s |

Les gains sont calculés avant arrondi à la milliseconde. L’équilibrage final demande des essais avec différents pilotes en trafic. Le test vérifie aussi la séparation des lignes, la largeur disponible pour les machines de 9,5 m, les effets de chaque plaque sur deux tours, le refus d’une deuxième activation du même service après une reprise et la conservation des anciens tracés.

## Trois évolutions à tester ensuite

1. **Reconnaissance depuis les stands.** Donner au pilote une touche pour revoir le virage qui l’intéresse au ralenti, avec sa propre trajectoire sur le ruban. Le premier essai porterait sur l’épingle du Dégel. Vérifier si un deuxième passage réduit les sorties de piste.
2. **Conseil du mécanicien fondé sur la course précédente.** Afficher la chaleur et le niveau de réserve réellement mesurés à l’approche du portique. Si le pilote a pris la recharge à pleine réserve, proposer un essai sur les chevrons avant de suggérer un achat.
3. **Comparaison de deux réglages du hangar.** Lancer deux départs identiques, avec les plans A et B et la même météo. Comparer le temps entre l’entrée et la sortie, le blindage restant et la réserve de boost. Éviter de désigner comme meilleur un réglage qui gagne un dixième au prix de toute la réserve.

Ces trois propositions restent à développer. Le [module de tracé](../godot/scripts/world/track_lines.gd) centralise déjà la trajectoire, le service, le texte du briefing et le repère visible.
