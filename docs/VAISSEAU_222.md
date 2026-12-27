# Le vaisseau de l’écurie

**MECHA OVERDRIVE · Circuit Zero · 2.22**

Depuis le plan du paddock ou la table de navigation du Hangar 08, choisissez **Mon vaisseau**. Vous arrivez au centre de la coursive. Pour votre première sortie, ouvrez le plan, choisissez **Cockpit**, puis activez la table dans le cercle doré. Sélectionnez Vermillon. À l’arrivée, passez voir Noor au salon, puis exposez le globe de Vermillon dans la cabine.

## Marcher à bord

Les flèches, ZQSD ou WASD déplacent le pilote. Maintenez Maj pour courir et appuyez sur V pour passer en vue haute. Vous pouvez aussi toucher le sol. Le pilote contourne les cloisons, les machines et les membres d’équipage.

**M** ouvre le plan des huit pièces. Choisissez une destination et laissez le pilote s’y rendre, ou reprenez la main à tout moment avec une direction. Dans le cercle doré, utilisez **E** ou touchez le nom de l’action. Échap ferme le panneau ouvert puis permet de débarquer.

## Les huit pièces

| Pièce | Ce que vous pouvez faire |
| --- | --- |
| Atelier | Lire la consommation des trois modules installés, régler le mécha actif ou restaurer une épave. Le retour vous ramène au banc. |
| Cockpit | Voyager gratuitement entre les huit escales, débarquer sur le quai local ou rejoindre le week-end de compétition. |
| Baie panoramique | Observer la planète locale et la coque de votre vaisseau depuis l’extérieur. Le chantier naval est accessible depuis cette vue. |
| Hangar | Attribuer une machine à chaque place, marcher jusqu’à son socle et la sélectionner pour courir. Deux châssis déjà exposés échangent leurs places. |
| Cabine | Choisir le décor Polaire, Solaire ou Canopée, exposer un globe d’escale et choisir une coupe gagnée par l’écurie. |
| Équipage | Discuter avec Noor et jusqu’à deux spécialistes de service, puis gérer les contrats et la composition de l’équipe. |
| Salle tactique | Comparer les châssis de Rook, Iris et Mara au vôtre, relire la dernière place locale disponible et vérifier les prêts et revanches. |
| Soute | Compter les cinq types de pièces, suivre les étapes de remise en état et choisir l’exemplaire restauré à montrer sur le socle. |

Le survol d’arrivée dure quatre secondes. **Arriver** termine immédiatement la séquence. Avec la réduction des mouvements activée, le voyage est direct. Chaque nouvelle escale débloque un globe. Les visites et les achats suivent le profil de jeu.

## Agrandir et personnaliser le pont

Accédez au **Chantier naval** depuis le hangar ou la baie. Pour un achat, vérifiez le solde annoncé puis appuyez une seconde fois sur le même choix. Les coques acquises restent disponibles. Les extensions suivent la flotte et les changements de livrée sont gratuits.

| Coque | Prix | Places de base | Avec galerie |
| --- | ---: | ---: | ---: |
| Relais 08 | Incluse | 2 | 3 |
| Manta | 2 450 CR | 3 | 4 |
| Argonaute | 4 550 CR | 4 | 5 |

La **galerie de stockage** coûte 780 CR. Chaque place supplémentaire allonge le côté du hangar de quatre mètres. Si vous reprenez une petite coque, les affectations des places supplémentaires sont conservées. Le **jardin de cabine** coûte 460 CR et ouvre une alcôve de six mètres avec des plantations et un banc. Les livrées Azur, Ambre, Jade et Corail changent à la fois la coque et le balisage intérieur.

## Les souvenirs de voyage

Dans le salon, choisissez une personne puis **Partager cette étape**. Chaque personne conserve un souvenir par escale. Le lien passe de Collègues à Habitués après trois escales et à Complices après six. Les spécialistes gardent leurs souvenirs en réserve. Choisissez **Repère en piste** pour obtenir la distance et le côté du secteur mobile sur le tracé principal du week-end. Sur Arc Polaire, l’équipe vous indique le pont de gauche à 265 m. Les indications de Noor permettent aussi de retrouver les commerces du quai. La confiance des pilotes rivaux se travaille séparément sur la piste.

## Vérification

Depuis la racine du dépôt, lancez `godot --headless --path godot --script res://tests/ship_walk_test.gd`. Le test utilise un profil temporaire. Il parcourt les 56 trajets entre pièces avec chacune des trois coques, vérifie les interactions, les extensions, les voyages avec et sans animation et le rechargement du profil.
