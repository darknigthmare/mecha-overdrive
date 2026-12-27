# Les circuits évolutifs

**MECHA OVERDRIVE · Circuit Zero · 2.22**

Pour voir une transformation complète, lancez une **course rapide de trois tours** avec des adversaires et les avaries activées. Sur Arc Polaire, prenez le pont de gauche au premier passage sur le tracé principal. Au tour suivant, surveillez les dalles brisées et rabattez-vous à droite.

Les transformations sont aussi actives pendant la course du week-end. Les essais, les qualifications, les sorties libres, les chronos, les contrats K-17 et les convois gardent leur piste habituelle.

## Quand changer de ligne

Le secteur mesure 40 m et occupe un seul côté. À 68 m de l'entrée, le tableau de bord recommande un côté si aucun message prioritaire n'occupe déjà la place. **GAIN** indique la ligne rapide, **VERS** la voie de dégagement. Sur place, le portique vert signale un passage favorable et le rouge un danger.

Au premier puis au deuxième tour, dès que le mécha de tête a dépassé la sortie de 4 m, les balises passent à l'orange. La piste attend 1,5 s puis change progressivement pendant 1,15 s. Tout le peloton voit la même installation. Si vous avez pris du retard, le pont peut déjà être tombé à votre arrivée. Les concurrents anticipent l'état du passage à leur arrivée et tiennent compte du trafic.

## Repères par tracé

Les distances indiquent le milieu du secteur en mètres depuis le départ. **G** désigne la moitié gauche et **D** la moitié droite. L'entrée se trouve 20 m en amont et la sortie 20 m en aval. Pour les autres points de repère, voir le [carnet des quatre tracés](TRACES_221.md).

| Circuit | Installation | Principal | Court | Endurance | Technique |
| --- | --- | ---: | ---: | ---: | ---: |
| Fonderie Néon | Monte-charge | 227 D | 240 G | 204 D | 353 G |
| Faille Écarlate | Passe du Sirocco | 310 G | 250 D | 1 180 G | 955 D |
| Arc Polaire | Pont de glace | 265 G | 260 D | 390 G | 316 D |
| Cimetière Orbital | Réacteur | 310 D | 219 G | 502 D | 188 G |
| Canopée d’Azura | Passerelle | 288 G | 199 D | 1 060 G | 187 D |
| Couronne Tempête | Bobines | 318 D | 254 G | 490 D | 909 G |
| Tranchée Hadale | Purge | 119 G | 297 D | 1 009 G | 285 D |
| Circuit Zero | Coulée | 337 D | 770 G | 548 D | 284 G |

- **Monte-charge**. Les plaques montent et descendent. Gardez les gaz sur la rampe pour profiter de l'induction. Le gain augmente avec la hauteur de la plateforme.
- **Passe du Sirocco**. Le sable freine au premier passage. La tempête dégage ensuite une ligne rapide. Dès que la balise vire au vert, visez le côté précédemment ensablé.
- **Pont de glace et passerelle**. Le tablier surélevé de 2,45 m porte d'abord le mécha. Quand il s'effondre, les dalles déplacées endommagent la coque et repoussent vers le centre. La traversée reste possible à vitesse réduite.
- **Réacteur**. Le champ allège progressivement le mécha. Sa vitesse augmente et les corrections latérales demandent davantage d'anticipation.
- **Bobines et purge**. Les rafales et les jets poussent vers le centre. L'effet s'intensifie à chaque transformation. Laissez de l'espace si un adversaire arrive sur votre flanc.
- **Coulée**. La lave gagne du terrain depuis le bord extérieur jusqu'à proximité de l'axe de la piste. Elle fait monter la température et ronge la coque.

## Après un contact

Un choc important entre deux méchas peut abandonner des pièces sur leur trajectoire. Elles retombent pendant 0,85 s avant de devenir dangereuses et restent au sol jusqu'à l'arrivée. Si vous êtes dans l'axe, le tableau de bord indique la distance et suggère un côté pour les éviter. Chaque amas ne peut infliger qu'un choc par tour à chaque concurrent.

La course admet jusqu'à six amas, espacés de plus de 24 m. La grille, les stands, les bifurcations, les raccourcis, les chevrons, les dangers fixes et le secteur mobile restent dégagés de ces débris.

## Films et vérification

Le film conserve les instants des transformations et les positions des pièces. Revenir avant un choc fait disparaître ses débris. Revenir avant l'effondrement rétablit le tablier. Les films antérieurs conservent leur piste d'origine.

Depuis la racine du jeu, exécutez `godot --headless --path godot --script res://tests/race_changes_test.gd` pour contrôler les 32 emplacements, les voies de dégagement, les décisions de l'IA et la lecture d'un film sauvegardé.
