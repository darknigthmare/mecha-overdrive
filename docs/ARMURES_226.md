# Armures et traces de course · 2.26

Depuis la [version 2.27](FILMS_227.md), une piste facultative conserve aussi les traces dans les nouvelles archives. Les indications sur les films ci-dessous décrivent la version 2.26.

## Ce que le pilote voit

Les dix familles utilisent les mêmes détails de tôlerie sur les carénages peints. Sous une lumière rasante, les joints, les vis, les fentes de ventilation et les stries réagissent au déplacement de la caméra. Le relief reste aligné quand on change de peinture, quand une plaque se plie et pendant la soudure. Les réglages Série, Aluminium, Titane, Chrome, Satin et Iridium conservent leurs valeurs de métal et de rugosité propres. Le vernis est atténué sous les numéros et les sponsors.

| Situation | Effet attendu |
| --- | --- |
| Dunes, accotement ou sol meuble | La poussière monte avec la vitesse et les projections diminuent en vol. L’eau fonce la terre. |
| Glacier ou rue verglacée | La neige favorise les surfaces tournées vers le ciel. La chaleur la fait fondre. |
| Salines d’Ione | Les cristaux clairs apparaissent sur le bas de caisse au séchage. |
| Fonderie et caldeira | Les cendres s’accumulent au passage du front. |
| Pluie, abri et gué | L’abri réduit les précipitations. L’eau du gué rince les dépôts. Les pièces proches du moteur sèchent plus vite. |
| Retour immersif ou retour direct au quai | Les traces du même châssis restent visibles. Le lavage dure 2,8 secondes au box ou à moins de 9 mètres du mécha sur le quai. Le mode mouvements réduits le termine immédiatement. |

## Rendu et durée de vie

- `visual/armor_atlas.gd` produit deux textures RGBA8 de 128 × 128 avec mipmaps au premier usage. La graine locale ne modifie aucun tirage de jeu. Les trois premiers canaux de la seconde texture portent l’occlusion, la rugosité et le métal. Son alpha fournit la hauteur. Les deux images partagées représentent environ 171 Kio de texels avec mipmaps.
- `visual/aero_mesh.gd` génère les tangentes avant l’indexation. `mecha/impact_skin.gdshader` lit la carte de normales et utilise au maximum quatre lectures de hauteur supplémentaires sur les coques détaillées. La parallaxe diminue progressivement entre 3 et 9 mètres. Elle est désactivée sur les concurrents en course.
- `mecha/armor_residue.gd` conserve deux vecteurs par machine. Les reliefs et les masques de saleté utilisent les coordonnées locales de la plaque. La hauteur de projection se combine avec son niveau au repos. Les appuis et les panneaux endommagés reçoivent le même état que la coque.
- Le rejeu immédiat interpole des échantillons espacés d’environ une demi-seconde, conservés en mémoire. Le retour au garage récupère l’état final même si le pilote a rembobiné. Les films rouverts depuis une archive ne contiennent pas ces données. Les courses de rue appliquent leurs effets sur place.
- Les dépôts sont cosmétiques. Le lavage ne consomme aucun crédit et suit une minuterie indépendante de la réparation. Les formats du profil et des films restent inchangés.

## Vérification

Depuis la racine du dépôt, après import du projet, lancer `godot --headless --path godot --script res://tests/armor_finish_test.gd`. Le test contrôle les deux niveaux de détail des dix familles, les tangentes, les canaux ORM, les six finitions, les dépôts, le rejeu, la déformation et le retour immersif.

Pour contrôler l’image sur une machine de jeu, comparer quatre peintures du Raptor R2 sous le même angle au garage. Reculer la caméra pour contrôler la transition du relief. Passer ensuite dans un front de sable, revoir le départ et l’arrivée, puis rejoindre le box. Vérifier que le rinçage emporte la poussière avant la fin des réparations et que les marques de choc restent visibles pendant la soudure.
