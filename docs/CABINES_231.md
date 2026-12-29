# Du quai à la cabine · 2.31

Dans le garage, choisis un pilote puis ouvre la vue de l’équipe. Le pilote rejoint le personnel au sol. En revenant à la machine, il reprend sa place sous la verrière. En course, passe en vue intérieure sur un châssis habité. Les deux anneaux réagissent séparément au braquage, à la poussée et aux chocs de chaque côté. Le mode de mouvement réduit stabilise les commandes et le pilote, tout en conservant les indications lumineuses.

| Pilote | Contact avec la machine |
| --- | --- |
| Oko · Neris | Deux pinces épaisses à bords dentelés entourent les récepteurs. |
| Vaï · Dorsan | Chaque patte avant prend appui sur le disque par trois griffes. |
| Ssil · Savax | Une paire de palpes labiaux se courbe sur chaque contact. |
| Khelt · Orvek | Les pinces fines de la mante se ferment autour du disque. |
| Nao · Mycèle | Cinq radicelles à extrémités pâles se répartissent sur chaque plaque. |
| Tor · Lithra | Trois facettes de quartz prolongent chaque pointe de roche. |
| Eïra · Aélis | Le bord souple de chaque aile vient couvrir le contact. |
| Ulm · Ophyre | Trois tentacules épais convergent vers chaque récepteur. |
| Voa · Sériel | Cinq filaments aux extrémités corail effleurent chaque anneau. |
| Oss · Kélide | Deux bras aplatis à nervures orange actionnent les plaques. |
| Miiri · Nébril | Deux groupes de six individus restent en suspension devant les capteurs. |
| Lyss · Vélume | Trois rubans aplatis de chaque côté épousent la courbure du disque. |

Le changement reste visuel. Les entrées, la physique, l’ancrage des caméras et les performances de la machine sont identiques. Les trois châssis téléopérés conservent leur vue par capteurs. Une machine de prêt ou de collection garde sa livrée, le joueur conserve le pilote et la tenue associés à son châssis sélectionné.

## Où les retrouver

- Sur le quai, quatre voyageurs côtoient deux porteurs. Quatre autres circulent en ville. Leur répartition varie selon le port. Le personnel qui manie les outils garde ses articulations et ses accessoires.
- Sur la grille, Nyx, Tao, Sable et Brakk représentent quatre des nouvelles morphologies. Le podium reprend l’apparence de la course, y compris si un changement de livrée a eu lieu.
- Le garage et le podium utilisent le modèle articulé. La verrière et les passants utilisent une silhouette compacte, limitée à une surface et 1 950 triangles. La cabine adapte uniformément la taille de l’occupant. Son inclinaison suit le braquage, le freinage et la surpoussée.
- Chaque commande intérieure regroupe ses composants sur une surface. Les sept cabines gardent leur plafond de 24 surfaces de géométrie et 3 500 triangles pour l’intérieur. Seul le joueur charge ces commandes.

## Contrôle local

Depuis la racine du dépôt, avec Godot 4.7.2 et le projet déjà importé, exécuter les contrôles suivants.

```sh
godot --headless --path godot --script res://tests/xeno_cockpit_test.gd
godot --headless --path godot --script res://tests/pilot_presence_test.gd
godot --headless --path godot --script res://tests/paddock_population_test.gd
godot --headless --path godot --script res://tests/dock_life_test.gd
godot --headless --path godot --script res://tests/paddock_rivals_test.gd
```
