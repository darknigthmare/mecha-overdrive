# Les circuits urbains

**Dans le hangar à pied, ouvrez le plan, choisissez Ville et franchissez le portique avec E.** Dans le quartier, touchez **Circuit** ou choisissez **Circuit urbain** sur le plan. Les tribunes proposent aussi **Piloter en ville**. Le sprint à pronostics reste disponible sur son anneau.

## Un premier départ à Meridian

1. Dans la fiche de la course, choisissez **Galerie**. Le pilote rejoint les chevrons jaunes en passant entre les commerces. Au sol, le premier point correspond à une recharge à droite dans le sens de la course. Une direction interrompt la marche guidée.
2. Appuyez sur **E** sur le repère et choisissez **Virage 1**. Le cercle turquoise se trouve au pied du premier toit. Les points lumineux au-dessus montrent la courbe du futur viaduc. Les deux autres haltes indiquent le second virage et la recharge proche de la ligne.
3. Choisissez **Prendre le départ**. Les passants dégagent les deux avenues et le marchand déplace son chariot. Les six sections du circuit, la galerie couverte et les gradins sud se mettent en place dans le quartier. Votre mécha rejoint Rook Calder, Iris Quell et Mara Vex pour trois tours.
4. Suivez la corde sur le premier toit. Les stries orange à l’extérieur indiquent la zone exposée. À la descente, déportez-vous à droite pour récupérer la première recharge, puis à gauche au retour devant le hangar. Chaque passage sur une série de chevrons rend jusqu’à 23 points de boost et retire jusqu’à 18 points de chaleur. Vous avez six occasions par course.
5. Le passage du joueur à l’arrivée fixe sa place et son temps. Les rues rouvrent en quelques secondes. Fermez la fiche avec **Retour** pour retrouver votre pilote là où vous aviez laissé la visite. Regardez la ligne et le sol près des points de contact. Les marques sur les viaducs repartent avec eux, celles sur la chaussée restent jusqu’à la prochaine grille ou au départ du quartier.

## Carnet de reconnaissance

Les distances arrondies incluent le dénivelé. Gauche et droite désignent les côtés du pilote dans le sens de la marche. Les quartiers alternent le sens du départ. Le recul des bâtiments détermine la position des rampes. Chaque épingle a sa propre largeur.

| Escale | Circuit | Tour | Galerie | Ligne | Risque à l’extérieur |
|---|---|---:|---|---|---|
| Meridian | La coulée des forges | 180 m | Droite | Gauche | Vapeur des fours |
| Vermillon | La passe des voiles | 190 m | Gauche | Droite | Sable |
| Khepri | Le vitrage bleu | 173 m | Droite | Droite | Givre |
| Morrigan | Les tours jumelles | 198 m | Gauche | Gauche | Pesanteur variable |
| Elysia | La passerelle des lianes | 182 m | Gauche | Droite | Pollen chaud |
| Stratos | La ligne des paratonnerres | 189 m | Droite | Gauche | Rafales latérales |
| Néréide | La levée des écluses | 181 m | Gauche | Gauche | Pluie |
| Caldeira IX | Les hauts d’obsidienne | 192 m | Droite | Droite | Évents volcaniques |

## Commandes et résultats

L’accélération est automatique. Le mécha suit le tracé et vous contrôlez la position latérale, le frein, le dérapage et le boost. Utilisez les commandes de course configurées ou les cinq boutons tactiles. Deux doigts peuvent tenir une direction et le boost simultanément. **Vue** alterne poursuite et plan large. Le réglage de réduction des mouvements conserve la vue large. La bague turquoise et le point blanc identifient le joueur. **Pause** permet de reprendre ou de rouvrir les rues.

Les quatre pilotes utilisent la simulation des châssis à 60 pas par seconde. Le réglage de transmission urbain réduit les écarts de pointe et d’accélération. Les plus grands modèles sont adaptés au gabarit de cette piste étroite. Le joueur conserve ses modules, sa locomotion, ses améliorations, sa livrée et sa couleur. Les adversaires choisissent leur ligne en fonction du trafic, du virage et de la prochaine recharge.

Chaque escale conserve séparément la meilleure place et le meilleur chrono. Vous pouvez améliorer l’un sans perdre l’autre. Une sortie avant l’arrivée ou le délai de 150 secondes laisse les records intacts. L’épreuve locale ne verse aucun crédit et laisse le Grand Tour, les paris et les records de Ligue inchangés.

## Vérification

Depuis la racine du dépôt, après import du projet, exécutez les deux suites.

```sh
godot --headless --path godot --script res://tests/town_circuit_test.gd
godot --headless --path godot --script res://tests/dock_town_test.gd
```

La première suite parcourt les quatre haltes de chacune des huit villes, échantillonne les deux bords et trois lignes de conduite au-dessus des bâtiments, utilise deux doigts simulés, vérifie pause et abandon, pilote trois tours avec les rivaux et recharge les records. La seconde rejoue les parcours piétons entre les onze adresses, les commerces, les sprints en tribune et les contrats.
