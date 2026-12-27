# Les huit villes des circuits

**MECHA OVERDRIVE · Circuit Zero · 2.22**

Depuis **Hangar à pied**, ouvrez le **Plan** avec **M**, choisissez **Ville**, puis entrez avec **E**. Vous pouvez aussi marcher jusqu’au portique ouest du hangar. La ville dépend de l’escale où le vaisseau est amarré.

## Première sortie

Empruntez l’avenue aux chevrons. Elle relie le hangar aux tribunes. Dans les rues latérales, les anneaux lumineux indiquent les comptoirs. La place et ses ruelles occupent **96 × 60 m**. Huit équipes tiennent les comptoirs, un marchand se déplace avec son chariot et six passants traversent le quartier.

| Action | Commande |
|---|---|
| Marcher | Flèches, ZQSD, WASD ou toucher le sol |
| Courir | Maintenir Maj en marchant |
| Trouver une adresse | M ou Plan, puis une des onze destinations |
| Interrompre un trajet guidé | Prendre une direction |
| Passer en vue haute | V ou Vue |
| Parler ou entrer | E, Entrée ou bouton du lieu |
| Quitter une activité | Échap ou Retour |
| Revenir au hangar | Bouton de retour, Échap dans la rue ou anneau du hangar |

Le guidage contourne les bâtiments. Le marchand attend le pilote qui l’a choisi sur le plan. Les réglages de grands caractères et de réduction des mouvements s’appliquent en ville.

## Une soirée au quartier

- **Cantine.** Partagez le plat de bienvenue avec le pilote favori du quartier. Demandez-lui un conseil de course ou écoutez les résultats du dernier week-end.
- **Presse.** Consultez votre place sur la grille, votre résultat et les points accumulés. Dédiez la une aux mécaniciens ou annoncez un duel. Les résidents et les supporters réagissent à cette réponse.
- **Résidences.** Recueillez les conseils du voisinage et rejoignez à pied le club des supporters ou la cantine.
- **Supporters.** Signez des autographes au fan-club du quartier pour obtenir une remise chez le marchand.
- **Marchand ambulant.** Le fanion coûte 75 CR. Le repas et les autographes retirent chacun 15 CR, pour un prix minimum de 45 CR. L’achat demande confirmation. Le fanion reste visible sur l’épaule en ville, même après un voyage. Revenez chez le marchand de son escale pour le retirer ou le rééquiper.
- **Hôtel.** Attendez le soir ou dormez jusqu’à l’aube. Chaque ville mémorise son propre éclairage. Le calendrier du championnat reste inchangé.
- **Marché de nuit.** Une fois la nuit tombée, faites-vous présenter les épaves de la casse. Le [guide de restauration](CASSE_222.md) détaille les pièces récupérables et les tarifs. La casse du hangar reste ouverte de jour.

| Escale | Quartier | Plat de bienvenue | Fan-club | Fanion |
|---|---|---|---|---|
| Meridian | Les Forges | Galette de braise | Rook Calder | Enclume |
| Vermillon | Les Cinq Voiles | Sorbet de dattes | Iris Quell | Vent solaire |
| Khepri | Rue du Givre | Bouillon de racines | Mara Vex | Cristal |
| Morrigan | Arc des Pilotes | Perles d’agrumes | Iris Quell | Orbite |
| Elysia | Bourg des Cimes | Fruit de la serre | Rook Calder | Feuille d’azur |
| Stratos | Le Paratonnerre | Crêpe ionisée | Mara Vex | Double éclair |
| Néréide | Les Écluses | Algues grillées | Iris Quell | Nautile |
| Caldeira IX | Place du Cratère | Pain d’obsidienne | Mara Vex | Magma |

## Arcade et sponsors

Les trois défis locaux se partagent **une bourse de 260 CR par ville**. Vous pouvez changer d’objectif jusqu’à l’encaissement. Vos meilleurs résultats locaux comptent même s’ils ont précédé le choix du défi. Retournez au comptoir **Sponsors** pour réclamer la prime. Le sponsor du week-end reste indépendant.

| Partenaire | Défi | Comment jouer |
|---|---|---|
| Sillage | Passer 6 portes sur 10 | Au simulateur, le châssis équipé accélère seul. Maintenez les flèches gauche et droite ou les touches à l’écran pour franchir les ouvertures. |
| Fulgur | Réagir en 450 ms au plus | À la borne de départ, attendez le vert puis appuyez sur E ou Partir. Un faux départ ou une attente de plus de quatre secondes invalide la tentative. |
| Bastion | Trouver le vainqueur du sprint | Aux tribunes, choisissez un pilote avant le départ et restez jusqu’au classement. Le pronostic est gratuit. |

## Tribune du sprint

Trois concurrents contrôlés par l’IA disputent quatre tours en couloirs séparés. Les réglages de moteur tournent entre les manches. Le départ court privilégie la relance et la pointe aide sur les longues lignes droites. Le bandeau suit les tours, le classement en direct et les chronos d’arrivée. La vue panoramique couvre le circuit. **Changer de vue** permet de suivre le leader quand les mouvements de caméra sont activés.

Vous pouvez assister à une manche sans donner de pronostic. Si vous quittez avant l’arrivée, la manche reste disponible. Cette épreuve locale conserve ses propres résultats et laisse les records et classements officiels intacts.

## Vérification

Depuis le répertoire du projet Godot, lancez `godot --headless --path . --script res://tests/dock_town_test.gd`. Le test couvre les 880 trajets dirigés entre les onze adresses des huit villes, les deux mini-jeux, les huit sprints, les remises, les primes et la reprise de la collection sur disque.
