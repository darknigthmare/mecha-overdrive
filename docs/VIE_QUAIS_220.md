# Hangar 08 · Les arrivages et les rivaux

## Voir les deux pièces arriver

Ouvrez **Hangar à pied → Plan → La casse**. À la première visite ou lorsque la sélection change, deux manutentionnaires arrivent des côtés du comptoir. Le premier dépose le colis 01 à gauche. Le second apporte le colis 02 à droite. Les étiquettes reprennent les noms et l’ordre des deux fiches du vendeur. Un cercle, trois barrettes et un losange distinguent aussi les noyaux, les pièces de mobilité et les utilitaires.

On peut consulter le stock et acheter pendant le déchargement. Les manutentionnaires laissent le centre libre. Après la livraison, les colis restent sur le comptoir. Avec **Animations réduites**, les colis sont déjà posés et le classement reste lisible sur les quais.

Le nom du commerçant apparaît sous l’enseigne. Chaque escale a son vendeur de neuf et son responsable de la casse. Leurs tenues et leurs couleurs changent avec le port.

## Retrouver les rivaux à leur rampe

Au retour de la course, le classement détermine les gestes et le dialogue des trois pilotes. Leur position dans le hangar reste la même pour qu’on puisse les rejoindre avec le plan.

| Quai | Avant la course | Victoire ou podium | Au-delà de la troisième place |
|---|---|---|---|
| 02 · Rook Calder | Resserre le moyeu sur la caisse de son équipe | Brandit sa clé en cas de victoire ou salue le stand | Se penche pour contrôler le jeu du moyeu |
| 03 · Iris Quell | Suit les relevés sur sa tablette | Lève le bras pour fêter son meilleur passage ou montre son temps de secteur | Compare les écarts sur la tablette |
| 04 · Mara Vex | Échauffe ses poignets et tourne le buste | Lève les deux bras pour une victoire ou un seul pour une autre place sur le podium | Se penche et reprend son souffle |

Un pilote absent du classement reste au stand comme observateur. Il peut conseiller une trajectoire sans annoncer de place.

## Vérification

Le [test de la vie des quais](../godot/tests/dock_life_test.gd) contrôle les colis avant et après rotation, le signal de réception, les cinq situations de chaque rival et le mode à mouvements réduits. Le [test de promenade](../godot/tests/dock_walk_test.gd) parcourt les 132 trajets entre les douze points d’interaction.
