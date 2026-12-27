# Le Grand Tour des huit mondes

Depuis **Hangar à pied**, ouvrez le plan avec **M**, puis choisissez **Championnat**. Le cockpit de votre vaisseau donne accès au même championnat. Votre saison reprend à l’étape enregistrée. Les dix coupes par catégorie et le Grand Open restent accessibles séparément.

## Le premier week-end à Meridian

1. **Arrivez en orbite.** Choisissez un sponsor pour cette manche. Sillage verse 180 CR à l’arrivée. Fulgur demande un podium pour 420 CR. Bastion verse 310 CR si vous terminez avec au moins 75 % de blindage. Un abandon ne rapporte aucune prime.
2. **Installez le box.** Vérifiez les noms des mécaniciens et les durées des services. Vous pouvez sortir du championnat pour recruter un spécialiste, modifier votre mécha ou visiter la ville. Rouvrez ensuite la même manche.
3. **Essayez la piste.** Chaque sortie libre dure un tour. Relancez une séance autant de fois que vous le souhaitez. Votre meilleur temps reste visible pendant les essais. L’étape est facultative.
4. **Passez le contrôle.** L’inspecteur vérifie la famille de locomotion, les modules possédés, leur compatibilité et le budget de puissance. Le sceau identifie le châssis, sa série restaurée éventuelle, les trois modules, la locomotion et les quatre améliorations. Un changement de montage impose un nouveau contrôle et annule l’ancien chrono. Changer de peinture reste possible.
5. **Qualifiez-vous.** Bouclez un tour au départ de la grille. Votre temps réel est comparé aux sept chronos de référence calculés pour le tracé. Les pilotes adverses ne roulent pas en même temps que vous pendant cette séance. Une sortie inachevée peut être reprise.
6. **Découvrez le plateau.** Les flèches permettent de parcourir les huit présentations dans l’ordre des chronos. Consultez le profil, le châssis et le temps de chacun. Vous pouvez rejoindre directement la grille.
7. **Prenez le départ.** Les sept autres pilotes courent en temps réel. Les avaries, les évolutions du circuit, les objets et les stands sont actifs. Pressez **P** ou le bouton **Stands** pour choisir le service. **Échap** met la partie en pause.
8. **Rejoignez le podium.** Après le classement ou la relecture, choisissez **Podium et presse**. La cérémonie affiche les pilotes classés, votre gain de places, les points, le bonus du sponsor et le temps perdu aux stands. Le résultat est enregistré avant l’entretien.
9. **Donnez votre réaction.** Vous pouvez remercier l’équipe, saluer vos rivaux ou annoncer votre prochaine victoire. La réponse est conservée. Le départ vers la prochaine planète vous ramène à la sélection du sponsor.

## Calendrier et choix de trajectoire

| Manche | Escale | Format | Tours | Repère |
| --- | --- | --- | ---: | --- |
| 1 | Meridian | Principal | 3 | Monte-charge à droite avant la bifurcation |
| 2 | Vermillon | Court | 3 | Passage à travers le sable |
| 3 | Khepri | Technique | 3 | Pont de glace à surveiller au retour |
| 4 | Morrigan | Endurance | 4 | Réacteur à gravité variable |
| 5 | Elysia | Court | 3 | Passerelle qui cède |
| 6 | Stratos | Technique | 3 | Déport près des bobines |
| 7 | Néréide | Principal | 3 | Courant transversal |
| 8 | Caldeira IX | Endurance | 4 | Coulée de lave qui gagne sur la piste |

## Points et réputation

Les huit places rapportent respectivement **25, 18, 15, 12, 10, 8, 6 et 4 points**. Une élimination ou un abandon classé ne rapporte aucun point. En cas d’égalité pour le titre, le chrono de qualification de la finale départage les pilotes. Une nouvelle saison remet les points à zéro et conserve les titres, le respect et la réputation.

La réputation gagne un point par tranche complète de quatre points de course. Un sponsor satisfait ajoute 3 CR par point de réputation déjà acquis, dans la limite de 80 CR par manche. Remercier l’équipe rapporte deux points de réputation. Saluer les concurrents rapporte un point de réputation et un de respect. Annoncer une victoire rapporte sept points si vous gagnez la prochaine manche et en coûte deux sinon. Cette dernière option disparaît en finale.

En ville, retrouvez les résultats au kiosque de presse. De retour au hangar, les pilotes peuvent évoquer votre réponse. Si vous avez quitté le championnat avant la conférence, ouvrez-le à nouveau pour terminer l’entretien. Les récompenses d’arrivée ne sont pas versées une seconde fois.

## Vérification

Le [test du Grand Tour](../godot/tests/weekend_test.gd) restaure le premier mécha depuis l’interface, lance les essais et la qualification avec le contrôleur de course, vérifie la dernière ligne, puis injecte les arrivées pour parcourir les huit manches, la presse et le renouvellement de la saison. Il vérifie aussi le refus d’un changement de machine sous scellé, d’une seconde prime et des points après abandon.
