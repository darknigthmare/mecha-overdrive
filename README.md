# MECHA OVERDRIVE — Circuit Zero

**Repérez les recharges à pied dans les rues de Meridian, puis défiez trois rivaux sur les toits. La Ligue vivante ajoute huit circuits urbains aux 32 tracés de Ligue et aux 36 courses des six territoires ouverts.**

[**Jouer en 3D**](https://mecha-overdrive.vercel.app/godot3d/mecha-overdrive) · [**Préparer un départ**](https://mecha-overdrive.vercel.app/docs/atlas-rivages) · [**Guide de pilotage**](https://mecha-overdrive.vercel.app/docs/guide-circuit-zero) · [**Édition légère**](https://mecha-overdrive.vercel.app/#arcade)

![Accueil de MECHA OVERDRIVE dans le moteur Web](media/stand/accueil.jpg)

La capture montre le menu en jeu sur une illustration originale générée avec OpenAI pour ce projet. Sa provenance est documentée dans [`docs/ASSET_PROVENANCE.md`](docs/ASSET_PROVENANCE.md).

## Saison 03 · La Couronne libre

[**Bible du jeu**](docs/BIBLE_DU_JEU.md) · [**Progression et preuves**](docs/PROGRESSION.md) · [**Audit et captures**](docs/audits/2.24.0.md)

### 2.31.0 · Corps étrangers

**Douze espèces non humanoïdes rejoignent les six bipèdes.** Oko marche sur huit pattes, Nao est une colonie de champignons et Miiri un banc qui pilote autour d’un relais commun. Les douze dossiers illustrés dans **Codex → Univers** décrivent comment ces espèces se déplacent et communiquent.

- Ouvrez **Pilotes → Au sol** ou **En suspension**. Utilisez les onglets, les flèches gauche et droite depuis la liste, les touches de page ou **LB et RB**.
- Validez une licence. **Morphologie** montre le corps entier. **T** ou **X** lance un essai en deux temps. Dans **Capteurs**, cette commande déclenche la radio.
- **Affecter** enregistre le pilote sur le châssis actif, sans frais. Le choix reste visuel. Les performances dépendent de la machine.
- Explorez un port à pied. Quatre voyageurs non humanoïdes circulent sur le quai et quatre autres en ville. Les porteurs et les techniciens qui travaillent avec des outils gardent leur équipement.

[Les douze fiches et les captures](docs/guide-circuit-zero.html#pilotes231) · [Au sol](docs/SOL_231.md) · [En suspension](docs/PELAGIQUES_231.md) · [Dans la cabine](docs/CABINES_231.md)

Pour recréer les fichiers autonomes, exécutez `node tools/portable.mjs` pour le jeu et `node tools/portable-guide.mjs` pour le guide illustré. Les douze dossiers et leurs captures restent disponibles sans réseau. Le lien vers l’Atlas ouvre une page externe.

![Les deux groupes de Miiri en mouvement autour du relais dans le hangar](media/stand/miiri.jpg)

### 2.30.0 · Sous la verrière

Dans **Pilotes**, choisissez une des six licences bipèdes pour l’essayer en 3D. **Affecter** enregistre ce choix sur le châssis actif, sans frais. **Retour** quitte l’essai.

**I** ou **Y** ouvre la cabine. Choisissez la combinaison, le portrait ou la machine. **T** ou **X** lance le contrôle correspondant. Les mains se referment, la radio appelle le stand ou le moteur passe du ralenti à la pleine charge avant de refroidir. La vue animée a sa propre mesure dans **Options → Fluidité**.

[Visite guidée](docs/VERRIERE_230.md) · [Visages et parole](docs/VISAGES_230.md) · [Gants et interactions](docs/GANTS_230.md) · [Guide illustré](docs/guide-circuit-zero.html#stand229)

### 2.29.0 · Avant la grille

Depuis le stand, **I** ou **Y** ouvre **Inspection 3D**. Passez de la combinaison au portrait et à la machine équipée. Utilisez **J** et **L**, les gâchettes hautes ou un glissement pour pivoter. À la manette, **A** valide et **B** revient en arrière.

Dans **Jouer**, parcourez les quatre formats pour afficher le plan et le relief d’un tour. Dans **Hangar à pied**, choisissez une adresse sur le plan. Les repères de la visière suivent alors le chemin au sol.

[Commandes et inspection](docs/AVANT_GRILLE_229.md) · [Visages](docs/VISAGES_229.md) · [Silhouettes](docs/SILHOUETTES_229.md) · [Visière](docs/VISEUR_229.md)

### 2.28.0 · Au ras de la piste

Dans le hangar, appuyez deux fois sur **V** pour passer à hauteur du pilote. Faites glisser la vue ou utilisez **J** et **L** pour suivre une caisse de votre rampe au support suspendu. En ville, regardez les bornes de l’arcade et revenez au marché après la tombée de la nuit.

Une fois la course terminée, choisissez **Revoir la course** et activez **T** ou **TV**. Huit postes par circuit filment le duel. Passez au rival avec **P** et remontez au contact. La caméra reprend le même angle au même instant.

[Commandes et circuit](docs/PISTE_228.md) · [Ponts roulants](docs/QUAIS_228.md) · [Vitrines](docs/VITRINES_228.md) · [Volets de refroidissement](docs/REFROIDISSEMENT_228.md)

### 2.27.0 · Après la pluie

Reprenez une course de rue depuis les résultats et suivez le rival qui vous a dépassé. La barre de lecture permet de remonter au contact et de le revoir au quart de la vitesse. Les huit quartiers ont chacun un repère mécanique et une météo qui suit le curseur. À Néréide, la pluie forme des anneaux dans les flaques en Ultra.

Dans Nexus TV, les nouveaux films conservent les traces du passage dans les dunes, la neige ou l’eau. Les mécaniciens accompagnent le lavage au retour. Pour mesurer le coût des effets sur votre appareil, ouvrez **Options → Fluidité** après une partie.

[Visite des huit quartiers](docs/APRES_LA_PLUIE_227.md) · [Relecture en ville](docs/REPLAY_URBAIN_227.md) · [Films de Ligue et de l’Atlas](docs/FILMS_227.md) · [Équipe de maintenance](docs/ATELIER_227.md)

### 2.26.0 · Éclat des circuits

Au départ, la lumière passe sous le rideau du box et glisse sur les plaques du mécha. En ville, les supporters se lèvent au passage du leader. Les appuis suivent le relief et les impacts détachent des plaques de glissière. Au retour, le lavage révèle les rayures laissées par la course.

Essayez **Hangar à pied → Plan → Championnat → Écuries** pour inspecter les machines, puis les rues de Néréide pour les reflets sous la galerie. En **Ultra**, testez le miroir de Nacre au ras de la mer. Le mode **Auto** ajuste la 3D séparément dans chaque activité.

[Les dix nouveautés](docs/ECLAT_226.md) · [Armures et lavage](docs/ARMURES_226.md) · [Appuis et glissières](docs/APPUIS_226.md) · [Pilotes et tribunes](docs/PILOTES_226.md)

### 2.25.0 · Ligue vivante

Les huit villes accueillent chacune une épreuve de trois tours dans les rues que le pilote peut visiter à pied. La ligne choisie et la surface modifient les appuis des dix familles. Les sept rivaux du Grand Tour roulent pendant les essais et les qualifications. Les arrêts, transferts et dépenses suivent le classement de chaque manche.

Pour essayer la première boucle, ouvrez **Hangar à pied → Plan → Ville** et entrez avec **E**. Choisissez **Circuit → Galerie** pour reconnaître les chevrons, puis **Prendre le départ**. Pour voir les machines des rivaux, revenez au plan et choisissez **Championnat → Écuries**. Après les qualifications, **Vestiaires et grille** ouvre le départ à pied et la voie de formation. **Départ** lance directement la manche.

[Visite et radio](docs/LIGUE_225.md) · [Courses urbaines](docs/RUES_225.md) · [Appuis](docs/MORPHOLOGIES_225.md) · [Séances en piste](docs/SEANCES_225.md)

### 2.24.0 · Rivages

**Premier départ conseillé** · Ouvrez [Le Chant des essaims](https://mecha-overdrive.vercel.app/godot3d/mecha-overdrive#atlas=race.or_delta.OBO) et choisissez votre châssis. Gardez une grille de votre catégorie ou activez Open. À chaque fourche, la porte bleue raccourcit le trajet et l’or recharge le réacteur. Vous pouvez changer d’avis pendant la course.

- **Retrouver les lieux de la course.** Après l’arrivée, passez en exploration. Ouvrez la carte pour choisir un convoi, une espèce à photographier, un front local ou le prochain relais du récit *La treizième place*. Trois portes par monde permettent de poursuivre le voyage ailleurs.
- **Dessiner sa spéciale.** Reliez de quatre à quinze repères au doigt, à la souris ou à la manette. Essayez [OR-IMQWVU](https://mecha-overdrive.vercel.app/godot3d/mecha-overdrive#atlas=OR-IMQWVU) en solo pour enregistrer un fantôme. Inversez le sens puis partez à huit. Les records des parcours personnels sont séparés du classement officiel.
- **Partir en raid.** Douze séries de quatre étapes se jouent en catégorie unique. Le menu Terres libres permet de reprendre la série suspendue. La Coupe et le Grand Tour gardent leur propre progression.

![Départ en terrain ouvert sur Orée](media/preview-rivages.jpg)

[Atlas local](docs/atlas-rivages.html) · [Captures en jeu et essais](docs/audits/2.24.0.md) · [Crédits](CREDITS.md)

### 2.23.0 · Grand Tour et Terres libres

Depuis **Hangar à pied → Plan**, explorez les villes, visitez votre vaisseau, réparez les épaves ou inscrivez-vous au **Championnat**. Depuis **Terres libres**, rejoignez les quatre régions ouvertes et les raids. Une coupe, un raid et un week-end du Grand Tour peuvent être repris séparément.

[Circuits évolutifs](docs/PISTES_222.md) · [Villes](docs/VILLES_222.md) · [Épaves](docs/CASSE_222.md) · [Arrêts aux stands](docs/STANDS_222.md) · [Vaisseau](docs/VAISSEAU_222.md) · [Championnat](docs/GRAND_TOUR_222.md)

### 2.18.0 · Terres libres

**Accueil → Terres libres → Kharis → Exploration libre**. Choisissez le Pod, partez entre les miroirs et visez une voie haute rose. La première traversée complète recharge le réacteur. Sur Nacre, prenez de l’élan avant un anneau violet. Sur Vesper, passez sous le train. Sur Silex, cherchez la sortie du puits sans suivre le convoi.

- **Quatre régions de 1,92 km de côté.** Chacune offre quatre sprints de point à point et une Ruée à quatre signaux. Gardez une grille dédiée ou choisissez explicitement le format mixte en course rapide. Pas de tours ni d’armes en terrain libre.
- **En exploration**, M ou Select ouvre la carte et le journal. Rejoignez un relais, entrez dans une aire de départ verte ou choisissez une mission de courrier. Espace ou A change la cible ou lance l’épreuve dans son aire. En Ruée, comparez les ordres possibles depuis votre position réelle.
- **Cinq raids** traversent les quatre territoires. Chaque série possède sa propre récompense. Une Coupe et un raid en cours peuvent coexister. La suspension conserve les points et reprend à la grille de la manche en cours.
- **Douze livraisons, 24 archives, 24 records de saut et 16 voies hautes** jalonnent les régions. Pause → Studio photo fige l’exploration, y compris pendant une livraison. Choisissez le cadrage, le soleil et la météo puis enregistrez le PNG.
- **Commandes et règles**. Options → Commandes permet de changer les onze actions au clavier et à la manette. Le bouton de classe du briefing compare les pièces choisies et celles qui prendront le départ. Les gains sont calculés sur la durée de référence du couple parcours et catégorie.
- **Web hors ligne**. Depuis le menu principal du jeu 3D, choisissez Hors ligne puis Installer en restant connecté. Attendez la confirmation avant de quitter. Une fois la copie prête, rouvrez la même adresse dans le même navigateur. Le stockage peut être évincé par le navigateur. Mettre à jour conserve la précédente copie en cas d’échec de vérification. La copie du jeu et les sauvegardes de pilote sont indépendantes.

![Au-dessus du bassin de Kharis](docs/audits/assets/2.18.0-after/kharis-sky.jpg)

| Nacre · Sillages | Vesper · Viaduc | Silex · Ligne de départ |
|---|---|---|
| ![Écume sous les pattes](docs/audits/assets/2.18.0-after/nacre-traces.jpg) | ![Train au-dessus du lac](docs/audits/assets/2.18.0-after/vesper-bridge-0.jpg) | ![Départ du port](docs/audits/assets/2.18.0-after/silex-start.jpg) |

[Relevés de 208 courses](docs/audits/2.18.0-grilles.csv) · [Détail des 46 critères acquis sur 54](docs/progression.html) · [Retour au chantier](CONTINUATION.md)

### 2.22.0 · Le Grand Tour

Dans **Hangar à pied**, ouvrez le plan avec **M**. Choisissez **Ville** et suivez le pilote jusqu’au portique ouest. Entrez avec **E**. **Mon vaisseau**, **Épaves** et **Championnat** sont également accessibles depuis le plan.

[Circuits évolutifs](docs/PISTES_222.md) · [Villes](docs/VILLES_222.md) · [Épaves](docs/CASSE_222.md) · [Arrêts aux stands](docs/STANDS_222.md) · [Vaisseau](docs/VAISSEAU_222.md) · [Championnat](docs/GRAND_TOUR_222.md)

Sur le Grand Tour, utilisez **P** avant la ligne pour réserver un arrêt. En course rapide, activez les avaries et choisissez au moins deux tours.

### 2.21.0 · Du quai à la piste

Depuis **Hangar à pied**, ouvrez le plan avec **M** et choisissez **Belvédère** pour traverser le quartier Est. Au comptoir, essayez une pièce en deux passages. En cabine, sélectionnez le tracé puis **Reconnaissance → Piloter** pour travailler un secteur. Appuyez sur **G** dans votre navette pour recruter un spécialiste, ou près du mécha au sol pour étudier un incident de la dernière course.

[Quartiers](docs/QUARTIERS_221.md) · [32 tracés](docs/TRACES_221.md) · [Écurie](docs/ECURIE_221.md) · [Essais, rivalités et débrief](docs/PADDOCK_221.md)

### 2.20.0 · Les huit escales

Dans **Hangar à pied → Plan → Escales**, voyagez vers Elysia. Au quai 01, ouvrez la console de bord et choisissez **Reconnaissance**. Repérez la serre, lancez la course, puis ouvrez la grille de droite avec le boost. Les concurrents peuvent emprunter le passage jusqu’à l’arrivée.

Après la course, revenez voir les mécaniciens, parlez aux pilotes et suivez le déchargement à la casse. Chaque escale a deux marchands et une spécialité.

[Escales et reconnaissance](docs/ESCALES_220.md) · [Réparations](docs/RETOUR_220.md) · [Rivaux et livraisons](docs/VIE_QUAIS_220.md) · [Raccourcis](docs/RACCOURCIS_220.md)

### 2.19.0 · Hangar à pied

**Accueil → Hangar à pied**. Marchez jusqu’au quai 02 avec les flèches ou ZQSD. Suivez la rampe et ouvrez la console avec E. Rook explique où placer le mécha sous le palan de la Fonderie. Essayez ses deux trajectoires depuis la cabine. Pour rejoindre la casse, ouvrez le plan avec M. Pour un réglage immédiat, **Atelier** reste disponible dès l’accueil.

[Guide de visite](docs/HANGAR_08.md) · [Achat et remise en état](docs/COMMERCES_219.md) · [Lecture des huit tracés](docs/TRACES_219.md) · [Guide interactif et simulateur de primes](docs/guide-circuit-zero.html)

L’export Web utilise toutes les parties indiquées dans `godot3d/build.json`. Déployez le dossier `godot3d/` entier. Après un export Godot 4.7.2, `npm run stamp:godot-web` prépare ces parties et leurs empreintes. Pour recréer le fichier autonome hors ligne, lancez `node tools/portable.mjs` avec un chemin de sortie inédit. Les sources du projet et le mode Canvas historique restent distincts.

### 2.18.0 · Les Convois libres

**Jouer → Les Convois libres** met les dix châssis sur une grille mixte. Choisissez une mission, une machine et une prime. Trois pièces empruntées en route changent votre conduite face à Mara Vex. Le Pod accepte deux leviers avec F et J ou LT et RT. Pour réparer en roulant, relâchez les gaz et le boost.

[Guide et huit missions](docs/CONVOIS_LIBRES.md) · [Étude de conception et pistes de développement](docs/INSPIRATIONS_COURSE.md) · [Tests](docs/QA_REPORT.md)

La commande `node tools/portable.mjs` produit un fichier HTML autonome depuis l’export 3D déjà validé. Ouvrez-le sur ordinateur dans un navigateur récent compatible avec WebGL 2. Utilisez le serveur local pour la sauvegarde la plus prévisible.

### 2.17.0 · Écuries en piste

**Atelier → Livrée** propose quatre onglets. Sélectionnez la teinte, réglez le motif, la finition et l’accent, puis choisissez vos marques. Le bouton Numéro active les deux chiffres. Pose déplace et redimensionne le groupe sur les flancs. Les sponsors peints sont indépendants du contrat de saison.

**Mes plans** ou la touche **P** ouvre six emplacements par châssis. Gardez une idée de montage avant d’acheter les pièces. Alternez A et B pour comparer les deux machines sous le même angle avec six indices, le solde et le prix des pièces manquantes. Charger un plan le rappelle dans l’atelier. L’achat se confirme séparément.

**Équipe** propose dix-huit pilotes animés. Sept machines montrent le pilote au poste de conduite et les commandes adaptées en vue intérieure. Les trois autres se pilotent à distance.

**Sur les huit circuits**, cherchez les flèches avant la bifurcation. À gauche, la plaque d’assistance change de place selon le tour. À droite, la corde est courte et le boost se coupe. Les contrats de K-17 gardent leur parcours de référence.

![Numéro et sponsor au hangar](docs/audits/assets/2.17.0-after/marks.jpg)

### 2.16.0 · Signatures de piste

Dans le volet de personnalisation de l’**Atelier**, choisissez la livrée, essayez les effets et écoutez le moteur. Dans **Pièces**, changez le profil de chaque élément. **Équipe** cadre le pilote entre les deux mécaniciens. Enregistrez pour conserver ces choix sur ce châssis. Ils sont gratuits et ne changent aucune statistique.

Dans **Jouer → Course rapide → Fonderie Néon**, comparez le tunnel de droite et le viaduc de gauche. À l’arrivée, ouvrez la rediffusion puis **Intégrale**. Le bouton **Nexus TV** à l’accueil permet de rouvrir la dernière course. La touche **P** ouvre le studio photo.

![L’équipe du stand](docs/audits/assets/2.16.0-after/crew-0.jpg)

### 2.15.0 · Nexus TV

![Un départ sous le soleil de la Faille Écarlate](media/preview-nexus.jpg)

Dans **Options**, choisissez un cycle de 96 secondes ou fixez le soleil au jour, au couchant ou à la nuit. Lancez une course sous la mousson pour voir les projections des concurrents. Le podium donne accès aux dernières secondes de la course, sous quatre angles et à trois vitesses. La voix TV est facultative et dépend des voix françaises disponibles sur la machine.

[Galerie et limites du rendu](docs/audits/2.15.0.md) · [État des vérifications](docs/QA_REPORT.md)

### 2.14.0 · Fronts stellaires

![Un Pod sous l’orage à Couronne Tempête](media/preview-fronts.jpg)

- **Jouer → Course rapide → Pod vectoriel → Couronne Tempête**. Surveillez la prévision puis le bulletin en haut de l’écran. L’orage arrive après quatre secondes. Les flaques restent visibles après l’averse. V permet de passer derrière la verrière.
- **Carrière**. Choisissez une écurie parmi trois, lisez les offres de sponsor puis signez pour la saison 03. Affrontez votre rival et visez les dix premières victoires en Coupe de catégorie. Chacune donne 300 CR de maîtrise.
- **Atelier → Essais → Pannes**. Endommagez un flanc jusqu’à la rupture du panneau puis déclenchez la réparation. En piste, un atelier vert peut remettre la pièce en place.
- **Options → Qualité 3D**. Auto ajuste les nuages, les précipitations et la résolution de la scène en course. Les trois modes fixes gardent le rendu choisi et l’interface reste nette.

[Huit événements et leurs effets](docs/audits/2.14.0.md) · [100 courses de contrôle](docs/audits/2.14.0-grilles.md) · [Suivi de la saison](docs/progression.html)

### 2.13.0 · Le relais de K-17

Sept pilotes ont disparu au-delà de la Porte. Ouvrez **Jouer → Contrats de K-17** ou retrouvez votre progression dans **Carrière**. Trois missions solo de deux tours vous attendent.

| Contrat | Objectif | Première réussite |
|---|---|---|
| Le silence de Khepri | Après la surchauffe, relâchez les gaz et le boost pendant 0,8 s ou traversez un atelier. | 600 CR |
| Les voix de l’épave | Traversez une bande verte à gauche et une à droite, dans l’ordre de votre choix. | 900 CR |
| Sept feux dans l’orage | Au second tour, gagnez au moins 0,05 s sur deux secteurs du premier tour. | 1 200 CR et teinte Givre |

![Les trois contrats de K-17 et leurs récompenses](docs/audits/assets/2.13.0-after/k17-list.jpg)

Les rivaux attendent d’avoir dégagé votre machine avant de se rabattre. Sur [80 grilles simulées](docs/audits/2.13.0-grilles.md), les huit pilotes ont terminé chaque course avec les objets et les avaries activés.

### Piloter et entretenir sa machine

Dans **Jouer**, choisissez une épreuve puis une architecture. Course rapide, Élimination et Contre-la-montre ouvrent ensuite la sélection du circuit. Pour une Coupe, le calendrier est imposé. **Reprendre** rappelle la grille et les points. **Hangar** permet de comparer un montage avant achat et **Carrière** affiche les records.

En **Course rapide** ou en **Élimination**, les avaries moteur sont actives par défaut. Le réglage se trouve sur la fiche avant le départ. Une touchette appuyée peut faire tirer la machine vers la gauche ou la droite. Contre-braquez et coupez les gaz, utilisez le drone ou visez la clé verte de l’atelier. Deux passages par tour permettent de réparer les moteurs sans consommer d’objet.

![Aether Lance P2 rejoint l’atelier sur la Faille Écarlate](docs/audits/assets/2.12.0-after/05-atelier.jpg)

Dans **Atelier → Essais → Pannes**, déclenchez **Choc gauche**, puis **Plein gaz**, **Relâcher** et **Réparer**. Observez la déformation du côté touché et le retour des pièces en place en 0,96 s.

Dans **Atelier → Essais**, sélectionnez le Pod vectoriel et comparez **Dérive G** puis **Choc D**. Les deux moteurs travaillent séparément. Choisissez une pièce dans la liste pour l’observer en gros plan. **Cycle auto** déroule dix essais sans dépenser de crédits. En course, **V** ouvre la vue interne et ses cinq indicateurs.

![Aether Lance P2 en essai de poussée](docs/audits/assets/2.11.0-after/01-banc.jpg)

En **Contre-la-montre**, terminez une épreuve pour enregistrer un fantôme local. Relancez le même parcours avec le même châssis et les mêmes règles. Un écart négatif au passage d’un secteur indique votre avance. Le bouton de l’avant-course permet de masquer le fantôme.

En virage, corrigez votre trajectoire avant de toucher la glissière. Plus vous roulez vite, plus le mécha part vers l’extérieur. Le freinage et la dérive réduisent cette poussée.

Le [tableau en ligne](https://mecha-overdrive.vercel.app/docs/progression) suit 54 objectifs. Ouvrez [le tableau interactif](docs/progression.html) localement pour filtrer les statuts. Après une modification de la grille, exécutez `node tools/progress.mjs --write`, puis `npm run progress` pour contrôler les totaux, les images et les preuves.

![Vue Godot du Pod en piste](docs/audits/assets/2.10.0-after/14-course.jpg)

En course, placez-vous dans le sillage d’un rival à plus de 80 km/h. Dès que le cadran affiche **ASPIRATION**, votre réserve augmente. Décalez-vous et utilisez Maj pour doubler. Le boost, la dérive et le freinage interrompent la recharge par aspiration.

## Les deux éditions

| Édition | Emplacement | Contenu | Exécution |
|---|---|---|---|
| **Godot 3D — principale** | `godot/` + `godot3d/` | 10 catégories, 500 locomotions, 8 circuits, 32 tracés, 6 territoires, 36 courses de terrain, 12 raids, 10 coupes dédiées + 1 Open, garage 3D, mobile, TPS/cockpit/sensorium et sauvegarde v6 | Godot **4.7.2** ou navigateur WebGL2 |
| **Web — compagnon autonome** | racine du dépôt | 8 châssis, Course rapide, Grand Prix et Contre-la-montre, PWA hors ligne | Navigateur moderne, Node.js facultatif |

Le projet Godot déclare la version `2.24.0`. Le [rapport de qualification](docs/QA_REPORT.md) recense les essais réalisés et leurs limites.

## Jouer en ligne

- **Godot 3D** [`mecha-overdrive.vercel.app/godot3d/mecha-overdrive`](https://mecha-overdrive.vercel.app/godot3d/mecha-overdrive)
- [**Portail**](https://mecha-overdrive.vercel.app) et [édition web légère](https://mecha-overdrive.vercel.app/#arcade)

L’export Godot est mono-thread et WebGL2. Il prend en charge clavier, manette et une surface tactile responsive à dix commandes sur mobile. Son premier chargement transfère le runtime WebAssembly et requiert une connexion ; l’édition web légère reste la variante PWA hors ligne.

## Lancer l’édition Godot 3D

### Depuis le navigateur

La préparation de la course se fait par étapes. **Options → Ombres en piste** permet de choisir les ombres de contact, activées par défaut sur le Web, ou les ombres dynamiques, activées par défaut dans l’application native.

Ouvrez l’URL Godot 3D ci-dessus puis cliquez dans le jeu avant de piloter, afin d’autoriser l’audio du navigateur. La sauvegarde `user://` est conservée dans le stockage du site lorsque le navigateur l’autorise.

### Depuis l’éditeur

1. Installer **Godot 4.7.2** standard.
2. Dans le gestionnaire de projets, choisir **Importer**.
3. Sélectionner `godot/project.godot`.
4. Ouvrir le projet puis lancer la scène principale avec `F6`/`F5` selon le contexte, ou le projet avec `F5`.

La scène de démarrage configurée est `res://scenes/app.tscn`. Le renderer utilise le mode **GL Compatibility**, adapté à une plage matérielle large.

### Depuis un terminal

Si l’exécutable est disponible sous le nom `godot` :

```bash
godot --editor --path godot
godot --path godot
```

Sous Windows, remplacez `godot` par le chemin de `Godot_v4.7.2-stable_win64.exe` ou de sa variante console.

## Contenu Godot 3D

### Le Grand Tour des Huit Mondes

Les Portes du Nexus transportent la Ligue à travers huit mondes et trois galaxies. Le joueur représente le Hangar 08, dernière écurie indépendante, face à Mara Vex, double championne de Meridian Apex. Une troisième Couronne donnerait à son consortium le contrôle technique de la grille pendant dix cycles : remporter une Coupe, rejoindre le Grand Open et battre Vex sur Circuit Zero protège la Charte libre et ses cinq cents façons de construire une machine.

L’introduction en trois chapitres, les huit archives et l’onglet Codex des dix pilotes rendent cet enjeu visible avant et entre les courses. La finale du Grand Open déclenche un épilogue propre à la Couronne.

### Dix architectures jouables

| Architecture | Mécha | Identité de pilotage |
|---|---|---|
| Bipède lourd | **Raptor R2** | pas lents, masse élevée et changements de cap anticipés |
| Tripode | **Triarch T3** | transferts d’appui méthodiques et ancrage vectoriel |
| Quadrupède | **Fenrir Q4** | accélération et reprise prédatrice |
| Hexapode | **Mantis H6** | précision technique et hors-piste |
| Octopode | **Arachne O8** | masse, blindage et bélier |
| Hover | **Wraith V0** | sustentation, dérive longue et terrain meuble |
| Pod vectoriel | **Aether Lance P2** | bi-nacelles, pointe extrême et braquage exigeant à haute vitesse |
| Cycle | **Valkyr C1** | inclinaison, lean-drift et relance gyroscopique |
| Rouleur sphérique | **Orb S7** | inertie omnidirectionnelle, pivot et rebond |
| Land Speeder | **Skimmer LS9** | effet de sol, grandes courbes et freinage glissé |

### Dix catégories et onze championnats

Chaque architecture forme une catégorie de course : **Pod, Cycle, Rouleur, Bipède lourd, Tripode, Quadrupède, Hexapode, Octopode, Hover et Land Speeder**. Les cinq divisions historiques restent des affinités techniques pour les modules ; elles ne servent plus à mélanger deux architectures sur une grille dédiée.

Course rapide et Élimination utilisent exclusivement la catégorie du châssis actif. Les dix Coupes de catégorie disputent quatre manches avec un roster stable et une seule architecture, mais plusieurs variantes modulaires. Le mélange des dix catégories n’est autorisé que lorsque le joueur choisit explicitement **Open / Toutes catégories** ou le **Grand Open des Huit Mondes**. Gagner une Coupe qualifie le joueur pour cet Open de huit circuits, dont Circuit Zero est la finale. Une saison Open active est reprise au lieu d’être écrasée.

Les 50 locomotions modulaires de chaque châssis permettent roues, jambes, chenilles, appuis distribués, sphère, gyro-cycle, hover, pods, rail ou turbines selon le montage. Elles changent le visuel et les statistiques, mais pas la catégorie homologuée du cadre : un Raptor sur chenilles reste engagé en Bipède lourd.

Les classes **Série**, **Préparé** et **Prototype** imposent réellement leurs politiques de modules et leurs plafonds d’amélioration.

### Quatre modes

- **Course rapide** (`quick`) : grille complète, objets et classement.
- **Contre-la-montre** (`time_trial`) : un pilote, sans objets.
- **Élimination** (`elimination`) : le dernier concurrent est éliminé à intervalle régulier.
- **Grand Prix** (`grand_prix`) : dix coupes de catégorie de quatre manches et un Open de huit manches, avec points cumulés et roster persistant.

### Huit circuits

- **Fonderie Néon** — monde-forge Meridian ;
- **Faille Écarlate** — planète Vermillon ;
- **Arc Polaire** — lune cryo Khepri ;
- **Cimetière Orbital** — anneau de Morrigan.
- **Canopée d’Azura** — forêt-monde Elysia ;
- **Couronne Tempête** — cité-ciel Stratos ;
- **Tranchée Hadale** — océan de Néréide ;
- **Circuit Zero** — Caldeira IX, tracé originel et finale de la Couronne.

Les circuits sont assemblés en 3D par `TrackFactory` à partir de huit profils géométriques et de dangers jouables distincts. Leurs chaussées font 35 à 42 m pour homologuer trois méchas de 9,5 m côte à côte ; la grille 2 × 4, les contacts, les limites de voie et les dépassements IA tiennent compte des gabarits. Les profils Canopée et Glacier restent continus après enrichissement. Les dix silhouettes procédurales gagnent une couche de panneaux, actuateurs, capteurs, évents et détails propre à chaque architecture ; les décors séparent avant-plan, monuments, infrastructures et silhouettes lointaines. Vingt-et-un assets bitmap originaux OpenAI couvrent méchas, cockpits, pistes, décors, introduction et équipe du garage.

### Combat et progression

La branche Godot contient huit objets : décharge ion, EMP, bouclier phase, cellule Overdrive, charge gravitique, drone réparateur, onde cinétique et Railburst. Le garage place le vrai mécha en plein écran derrière des panneaux HUD translucides, conserve rotation/zoom entre les changements et expose peintures, améliorations, **trois emplacements modulaires** — noyau, mobilité, utilitaire — avec 18 modules visibles, ainsi qu’un sélecteur de **50 locomotions par châssis**. Deux mécanos humanoïdes, un robot-outilleur et un drone diagnostic travaillent autour de la machine avec la texture OpenAI dédiée. Dix technologies se combinent à cinq géométries et modifient réellement le visuel et les statistiques.

## Contrôles Godot

| Action | Clavier | Manette | Mobile |
|---|---|---|---|
| Accélérer | `Z`, `W` ou `↑` | `RB` | GAZ |
| Freiner | `S` ou `↓` | `LB` | FREIN |
| Diriger | `Q`/`D`, `A`/`D` ou `←`/`→` | stick gauche | GAUCHE / DROITE |
| Dérive | `Ctrl` ou `C` | `B` | DRIFT |
| Surcharge | `Maj` ou `X` | `X` | BOOST |
| Utiliser l’objet | `Espace`, `E` ou `Entrée` | `A` | OBJET |
| Recaler le mécha | `R` | `L3` | RESET |
| Pause | `Échap` | `Start` | PAUSE |
| Réserver un arrêt | `P` | Croix haut | STANDS |
| Réacteurs du Pod | `F`, `J` | `LT`, `RT` | Double commande en option |
| Carte en terrain libre | `M` | `Select` | CARTE |
| Basculer TPS / vue interne | `V` ou `Tab` | `Y` | CAM |

Le menu et les écrans garage, codex et résultats acceptent aussi les actions d’interface standard de Godot.

## Sauvegarde Godot v6

Le service autoloadé `SaveSystem` écrit un profil JSON versionné dans :

```text
user://mecha_overdrive_profile.json
```

La sauvegarde v6 conserve notamment :

- nom du pilote, crédits et châssis actif ;
- peintures et niveaux d’amélioration par châssis ;
- records par circuit et mode ;
- inventaire de modules possédés et loadout modulaire propre à chacun des dix châssis ;
- locomotion choisie pour chacun des dix châssis, avec migration automatique vers le montage constructeur ;
- vue caméra TPS/interne sélectionnée, le châssis choisissant cockpit ou sensorium ;
- statistiques de carrière, contrats de K-17 réussis et accès à la teinte Givre
- identité de la coupe, catégorie exacte, règlement dédié/Open, classe de performance, locomotions du roster, points et manche suivante ;
- accessibilité et volumes audio.

Les données sont normalisées à la lecture. L’achat des pièces, la peinture et l’équipement du loadout sont appliqués par une seule transaction avec retour arrière en cas d’échec. L’écriture passe par un fichier temporaire puis une sauvegarde de secours ; un fichier illisible est archivé avant reconstruction d’un profil sain. Un abandon ou DNF compte comme course, mais ne peut accorder ni crédits ni record.

## Contrôle qualité

### Agrégat structurel et web

Node.js 18 ou plus récent suffit ; le projet n’a aucune dépendance npm d’exécution.

```bash
npm run qa
```

Cette commande exécute la QA web (`npm test`) puis le validateur structurel Godot (`tools/validate-godot.mjs`). Elle ne remplace pas le parseur ni le runtime Godot.

### Import et smoke test Godot

```bash
godot --headless --path godot --editor --quit
godot --headless --path godot --script res://tests/smoke_test.gd
godot --headless --path godot --script res://tests/race_category_test.gd
godot --headless --path godot --script res://tests/runtime_flow_test.gd
godot --headless --path godot --script res://tests/mecha_detail_test.gd
godot --headless --path godot --script res://tests/mecha_animation_test.gd
godot --headless --path godot --script res://tests/track_scenery_production_test.gd
```

Le premier passage force l’import et le parse des ressources. Le smoke vérifie le catalogue, la sauvegarde et la simulation déterministe. Le flux runtime traverse la vraie application du menu à une course 3D, puis aux résultats et au retour menu. Les trois suites de production mesurent les meshes/triangles des dix architectures, les animations mécaniques et les budgets multi-LOD des huit circuits.

## Édition web autonome

L’édition web reste à la racine du dépôt. Elle propose huit architectures, quatre circuits, trois modes, huit objets, une IA à sept rivaux, un garage persistant, les commandes clavier/manette/tactile et une PWA hors ligne après la première ouverture via HTTP/HTTPS.

### Lancement web

Sous Windows, `LANCER_JEU.bat` démarre un serveur local. Sous macOS/Linux :

```bash
chmod +x LANCER_JEU.sh
./LANCER_JEU.sh
```

Ou directement avec Node.js :

```bash
npm start
```

L’adresse par défaut est `http://127.0.0.1:8080/index.html`. `index.html` peut aussi être ouvert directement, mais le service worker exige HTTP/HTTPS.

La sauvegarde web est indépendante de celle de Godot et reste dans le `localStorage` du navigateur sous la clé `mecha_overdrive_circuit_zero_save_v1`.

### Contrôles web

| Action | Clavier | Manette | Tactile |
|---|---|---|---|
| Accélérer | `Z`, `W` ou `↑` | gâchette droite | GAZ |
| Freiner | `S` ou `↓` | gâchette gauche | FREIN |
| Diriger | `Q`/`D`, `A`/`D` ou `←`/`→` | stick gauche | gauche / droite |
| Surcharge | `Maj` ou `X` | `X` | BOOST |
| Dérive | `Ctrl` ou `C` | `B` | DRIFT |
| Objet | `Espace`, `E` ou `Entrée` | `A` | OBJET |
| Recalage | `R` | View | RESET |
| Pause | `Échap` ou `P` | Menu | PAUSE |

## Structure du dépôt

```text
MECHA_OVERDRIVE/
├── godot/                         édition principale Godot 3D
│   ├── project.godot
│   ├── scenes/                    app, menu, garage, codex, résultats
│   ├── scripts/                   données, systèmes, course, UI, audio, fabriques visuelles
│   ├── assets/textures/openai/    vingt-et-un assets bitmap et manifeste de provenance
│   ├── assets/                    key art original intégré
│   └── tests/
│       ├── smoke_test.gd          contrat déterministe headless
│       ├── race_category_test.gd   dix physiques, dix grilles fermées et Open
│       ├── runtime_flow_test.gd   flux menu/course/résultats headless
│       ├── mecha_detail_test.gd   densité et budgets des dix architectures
│       ├── mecha_animation_test.gd locomotions et mouvement réduit
│       └── track_scenery_production_test.gd  huit décors multi-LOD
├── godot3d/                       export Web Godot 4.7.2 vérifié et publiable
├── index.html                     édition web Canvas pseudo-3D
├── js/                            moteur, données, rendu et UI web
├── tests/                         QA Node et parcours navigateur web
├── tools/                         serveurs et validateurs
├── media/                         visuels web et key art
├── docs/                          conception, architecture, QA et provenance
├── manifest.webmanifest           manifeste PWA
├── service-worker.js              cache hors ligne web
└── vercel.json                    déploiement statique de l’édition web
```

## Documentation

- [`godot/README.md`](godot/README.md) — démarrage, contrôles et smoke test Godot.
- [`docs/ARCHITECTURE_TECHNIQUE.md`](docs/ARCHITECTURE_TECHNIQUE.md) — architecture des deux éditions.
- [`docs/QA_REPORT.md`](docs/QA_REPORT.md) — gates de release et résultats confirmés.
- [`docs/GAME_DESIGN_DOCUMENT.md`](docs/GAME_DESIGN_DOCUMENT.md) — vision, modes et équilibrage historique.
- [`docs/LORE.md`](docs/LORE.md) — univers, pilotes et circuits.
- [`docs/ASSET_PROVENANCE.md`](docs/ASSET_PROVENANCE.md) — origine des assets créés pour le projet.
- [`docs/ROADMAP.md`](docs/ROADMAP.md) — pistes d’évolution.
- [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) — attribution du runtime Godot et de ses composants.

## Publication

Vercel héberge le lanceur et l’édition web légère sur [`mecha-overdrive.vercel.app`](https://mecha-overdrive.vercel.app), ainsi que l’export jouable Godot 3D sous `/godot3d/mecha-overdrive`. `godot3d/build.json` atteste les empreintes des artefacts et leur synchronisation avec les sources ; `npm run validate` refuse un export incomplet, altéré ou obsolète.

## Licence

Le dépôt est `UNLICENSED` et attribué à **Darknigthmare**. Aucun asset provenant des franchises ou jeux cités comme inspirations de genre n’est inclus.

---

Conception initiale : **Darknigthmare**
Édition principale : **Godot 4.7.2 / GDScript / 3D procédurale**
Édition compagnon : **HTML5 / CSS / Canvas 2D / JavaScript / Web Audio / PWA**
