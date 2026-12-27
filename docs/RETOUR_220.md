# Retour de course au hangar

**Depuis la 2.21.0** · [Quartiers](QUARTIERS_221.md) · [32 tracés](TRACES_221.md) · [Écurie](ECURIE_221.md) · [Essais, rivalités et débrief](PADDOCK_221.md)

Après une course mouvementée, rejoignez **Mon mécha**. La plate-forme présente la machine dans son état à l’arrivée. À moins de neuf mètres du centre de la plate-forme, vous déclenchez dix secondes d’intervention. Le travail se met en pause si vous vous éloignez ou ouvrez le plan. Vous pouvez faire le tour du mécha pour suivre les gestes des mécaniciens.

| État à l’arrivée | Sur la plate-forme |
|---|---|
| Transmission gauche ou droite abîmée | Un mécanicien vise le panneau du côté touché. Les côtés sont ceux du pilote assis dans le mécha. |
| Les deux transmissions abîmées | Deux mécaniciens travaillent en même temps. |
| Blindage seul endommagé | Le mécanicien se place devant la coque. |
| Mécha intact ou entièrement réparé en piste | La plate-forme reste dégagée. |

Le pourcentage indique la progression du travail. Les panneaux se redressent puis la livrée retrouve son état initial. Le réglage de réduction des mouvements stabilise les gestes et le faisceau.

## Effet sur la partie

L’équipe intervient gratuitement. Vous pouvez repartir immédiatement avec toutes les performances du mécha. Le résultat, les records et les crédits restent inchangés.

Le profil conserve les dégâts du dernier retour sur le châssis concerné jusqu’à la fin de l’intervention ou jusqu’au retour de course suivant. Si vous rechargez le profil entre-temps, l’intervention reprend depuis son début. La plate-forme présente le mécha de la course pendant les réparations, même si vous avez depuis sélectionné un autre châssis.

La [session de course](../godot/scripts/systems/game_session.gd) relève le blindage manquant et l’usure résiduelle des transmissions quand cette option est active. Une surchauffe passagère ou une réparation déjà effectuée en piste ne réapparaît pas au hangar.

Le [test de retour](../godot/tests/dock_repair_test.gd) vérifie la sauvegarde, les gains, la position des mécaniciens, la réduction des mouvements et la restauration des dix châssis.
