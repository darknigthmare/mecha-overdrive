# Essais et qualifications du Grand Tour

Ouvrez **Hangar à pied → Plan → Championnat**. À Meridian, choisissez le sponsor de la manche et installez votre équipe au paddock. Vous pouvez rejoindre la tribune, prendre la piste ou passer directement au contrôle technique.

## Première sortie

1. Choisissez **Tribune**. Les sept pilotes quittent le box les uns après les autres. La commande de changement de vue permet de suivre un autre pilote. À la fin de la séance, **Classement → Chronos** affiche leurs meilleurs tours et les écarts. Vous pouvez aussi sortir par la pause. Une séance interrompue laisse les temps précédents intacts.
2. Choisissez **Prendre la piste**. Le mécha sort automatiquement du box par la voie intérieure des stands. La commande de direction et l’accélérateur prennent le relais à la sortie. Repérez la bifurcation de la Fonderie et économisez du boost pour la ligne droite.
3. **Le premier passage sur la ligne lance votre chronomètre.** Le temps entre la sortie du box et cette ligne reste hors classement. Cherchez une aspiration utile sans vous retrouver bloqué juste avant le prochain virage.
4. Aux deux intermédiaires, l’écran affiche votre écart avec le pilote ayant effectué le meilleur passage au même endroit dans cette sortie. Un signe moins indique que vous êtes en avance. Si personne n’est encore passé, vous lisez votre temps cumulé depuis la ligne.
5. Le deuxième passage sur la ligne arrête votre chrono. Si d’autres pilotes roulent encore, la vue bascule en tribune. Votre temps reste figé pendant que vous suivez la fin de leur tentative.
6. Entre deux sorties, ouvrez **Garage**. Modifiez la locomotion ou les modules, puis relancez les essais. Les tours libres restent distincts des qualifications.

## Décisions de la direction de course

| Signal | En piste | Conduite conseillée |
|---|---|---|
| Vert | Circulation libre, chronomètre individuel | Préparer la sortie du prochain virage. |
| Jaune | Après un contact appuyé, le secteur reste signalé quatre secondes. De 115 m avant le choc à 35 m après, le boost est coupé et un ralentissement s’applique au-dessus de 108 km/h. | Freiner avant le secteur et conserver de la place pour les autres pilotes. |
| Rouge | Un choc violent ou la destruction d’un mécha interrompt le peloton et les chronomètres pendant trois secondes. | Repérer la trajectoire à reprendre. Le signal de dégagement annonce la reprise. |

La direction de course applique les mêmes consignes aux sept adversaires. La séance reste sans objets offensifs. Les pilotes prennent en compte le trafic, les dangers et leur propre machine, y compris les changements d’écurie. L’assistance de rattrapage des courses classiques est désactivée.

## Construire la grille

- **Contrôle technique** vérifie le montage. La peinture peut changer. Le remplacement d’un élément sous scellé impose de repasser par les essais puis de faire contrôler la nouvelle configuration.
- **Lancer la qualification** ouvre une nouvelle séance avec les mêmes pilotes. Chaque mécha est libéré à 0,72 seconde du précédent. Son temps dépend exclusivement de ses deux franchissements de la ligne.
- **Nouvelle tentative** permet de se qualifier à nouveau avec le montage scellé. Le meilleur tour de chaque pilote est conservé. Un tour plus lent ou un abandon ne remplace jamais un temps valide. Pour renoncer à la nouvelle tentative, choisissez **Conserver la grille**.
- **Classement → Chronos** trie les huit pilotes et indique l’écart au meilleur tour. Un tiret indique un tour manquant ou abandonné. Un pilote sans chrono part après les pilotes chronométrés.
- **Grille** confirme la position de départ. Le classement du championnat reste indépendant. Les essais et qualifications ne versent aucune prime et ne remplacent ni les records de course ni le dernier film officiel.

La durée de conduite est limitée à cinq minutes par sortie. Après votre arrivée, les pilotes encore en piste disposent d’au plus 45 secondes dans cette limite. Si votre mécha est détruit ou si vous manquez la ligne avant la clôture, reprenez la séance. Un abandon en tribune ne compte aucun tour pour votre pilote.

Les sauvegardes antérieures à la version 2.25 conservent la grille déjà obtenue. La présentation indique que seul votre chrono était enregistré. Une nouvelle qualification remplace cette ancienne grille. Les temps de séance sont remis à zéro au changement de planète.

## Vérification

Le [test de séance](../godot/tests/track_session_test.gd) lance une qualification à huit sur la Fonderie. Il simule la commande d’accélération et les incidents, puis vérifie les passages des huit pilotes, les temps intermédiaires, la grille issue des chronos, l’observation, la sauvegarde, le refus des données corrompues et la conservation des meilleurs tours.

Le [test de navigation](../godot/tests/weekend_test.gd) rejoint les tribunes par le menu, revient aux essais, consulte les chronos et suit les étapes du championnat jusqu’à la saison suivante. Il injecte les temps et les résultats pour contrôler les classements et les récompenses sur huit manches.
