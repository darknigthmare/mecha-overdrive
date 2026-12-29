# Après la pluie · MECHA OVERDRIVE 2.27.0

Pour voir le quartier sous la pluie, rejoignez Néréide depuis le Grand Tour. Choisissez **Hangar à pied → Plan → Ville** puis franchissez la porte. L’hôtel permet de changer l’heure. Marchez jusqu’au virage ouest et regardez la roue derrière le viaduc. En **Ultra**, observez ensuite les flaques au pied de la galerie.

## Six nouveautés à essayer

1. **Rejouer les trois tours.** Terminez une [course urbaine](REPLAY_URBAIN_227.md) et sélectionnez **Revoir la course**. Appuyez sur Page suivante pour trouver un temps fort, puis revenez cinq secondes en arrière. Passez au quart de la vitesse, changez de pilote avec P et de caméra avec V. Le classement et les gains restent ceux du premier passage.
2. **Retrouver les traces sur le blindage.** Après une épreuve de Ligue ou de l’Atlas, reprenez le [film dans Nexus TV](FILMS_227.md) et remontez de l’arrivée à la grille. Les sept paramètres de dépôt suivent le curseur pour chacun des huit pilotes. Un film enregistré avant la 2.27 reste lisible avec sa finition d’origine.
3. **Regarder l’équipe au travail.** Dans le [box ou sur le quai](ATELIER_227.md), la rampe s’ajuste aux plaques des dix familles. La pulvérisation suit le rinçage pendant 2,8 secondes. L’eau résiduelle rejoint les grilles puis les torches des mécaniciens reprennent leur travail. Le lavage n’ajoute aucun délai obligatoire avant le podium.
4. **Distinguer le relief des chaussées.** La poussière, le gel, la cendre ou la végétation teintent les irrégularités du pavage. Sur sol mouillé, le reflet de chaque machine reprend sa couleur et son boost. La hauteur de la voie évite de projeter un mécha du pont sur la chaussée inférieure. En Ultra les impacts de gouttes forment des anneaux près de la caméra.
5. **Se situer dans les rues.** Chaque quartier possède son installation industrielle mobile à l’ouest. Les fenêtres, balcons et toitures sont assemblés avec la ville. La météo se déplace dans le repère du monde, y compris à pied. La galerie et les huit auvents abritent les passants. En course, chaque machine visible soulève un sillage selon sa vitesse.
6. **Mesurer la fluidité.** Revenez au menu principal puis ouvrez **Options → Fluidité**. Pour comparer deux réglages, répétez le même passage. Les mesures de la session couvrent séparément l’atelier, la marche, les rues en course, la Ligue et l’Atlas. Le mode Auto peut avoir changé de niveau pendant un passage. L’écran indique alors les deux extrêmes.

## Lire la ville

| Port | Repère à l’ouest | Atmosphère |
|---|---|---|
| Meridian | Creuset basculant | Étincelles ascendantes |
| Vermillon | Héliostat à facettes | Sable en rafales |
| Khepri | Trépan hélicoïdal | Neige oblique |
| Morrigan | Anneaux sur cardan | Éclats en suspension |
| Elysia | Serre rotative | Spores en dérive |
| Stratos | Éolienne tripale | Pluie traversière |
| Néréide | Roue à aubes | Averse dense |
| Caldeira IX | Presse géothermique | Retombées de cendres |

Les animations de la ville et des particules prennent l’heure de la course pendant une lecture. Les contrôles inversent aussi les marques de freinage et les événements de glissière. Le quartier conserve le dernier film local jusqu’au départ suivant ou à la sortie de la ville. Il reste distinct de l’archive Nexus TV.

## Comprendre les réglages

| Profil | Définition 3D | Atmosphère par quartier | Sillages du peloton |
|---|---|---|---|
| Éco | 70 % | Repère statique et teintes de chaussée | Aucun |
| Équilibré | 85 % | 304 particules, 640 sous la pluie | 88 particules |
| Ultra | 100 % | 736 particules, 1 536 sous la pluie | 208 particules |
| Auto | Adaptative | Budget du niveau actif | Budget du niveau actif |

Les deux lots de particules sont dessinés par instanciation. Les animations réduites figent l’installation et la surface, suppriment la pluie en mouvement et les sillages. Les reflets utilisent des projections approximatives des machines et des panneaux. La météo visuelle complète les événements de piste existants, sans second calcul d’adhérence.

Le graphe lit les 240 dernières images de gauche à droite. Les deux lignes marquent 16,7 ms et 33,3 ms. Les pointes au-delà de 60 ms sont plafonnées sur le dessin uniquement. Le nombre d’images par seconde divise le nombre d’images par leur durée totale. La médiane donne le milieu de la série triée. Le P95 indique le temps sous lequel se situent 95 % des images. Une médiane basse et un P95 haut signalent des à-coups.

Les menus principaux, les films, les changements d’activité et les interruptions de plus de 500 ms sont écartés. Le conseil exige au moins 60 images dans une activité. **Effacer les mesures** conserve les paliers appris par Auto. Changer de qualité ouvre une nouvelle série. Aucun relevé ne quitte l’appareil.

[Guide de pilotage](guide-circuit-zero.html#apres) · [Contrôles de version](QA_REPORT.md) · [Éclat des circuits](ECLAT_226.md)
