# Iron Man · Mark 85

[Ouvrir le projet Studio](outputs/NANOTECH/IronMan_V2.rbxlx) · [Plaques V2](outputs/Mark85_V2_Plaques.build) · [Armure assemblée V2](outputs/Mark85_V2_Assemblee.build)

![Capture du test R6 dans Studio](outputs/NANOTECH/Test_IronMan.jpg)

## Reprendre sur un autre ordinateur

Clone le dépôt privé ou télécharge le ZIP et décompresse-le. Dans Roblox Studio, ouvre **outputs/NANOTECH/IronMan_V2.rbxlx** et lance **Play**. Approche-toi du bouton rouge et clique pour enfiler ou retirer l’armure. Les panneaux apparaissent au lancement. Le fichier NANOTECH_DEMO.rbxlx est la démo antérieure servant de base au générateur.

## État des tests

Le test local sur avatar R6 dans Studio a confirmé le suivi des 69 panneaux pendant la marche, puis leur retour au repos. Les 1 077 blocs visuels de la V2 comprennent 1 011 blocs métalliques et 66 néons. Le script serveur masque le corps pendant le port de l’armure.

Les fichiers .build contiennent aussi un bouton, deux délais et un Cake. Ils décrivent des positions statiques. Le mouvement de la démo dépend du script serveur Studio. Le déploiement dans Build A Boat For Treasure et le multijoueur restent à vérifier.

## Fichiers et reconstruction

- **outputs/** contient les prototypes, les versions assemblées et séparées, la variante V3 sans néon et les aperçus. Simulation.gif illustre un mouvement hors jeu.
- **work/mk2.py** produit les deux .build V2 et les positions de chaque panneau dans panelsV2.json. Il utilise les fonctions de model.py. Les fichiers mk.py et suit.py conservent les prototypes.
- **work/studio.py** utilise ces positions et la démo de base pour générer IronMan_V2.rbxlx et work/iron.lua. Modifie le générateur pour conserver les changements après reconstruction.

Depuis la racine du dépôt, avec Python 3.10 ou plus récent, les commandes suivantes régénèrent et remplacent les sorties V2. Ferme d’abord le fichier Studio et sauvegarde tes modifications.

```sh
python -m pip install -r requirements.txt
python -X utf8 work/mk2.py
python -X utf8 work/studio.py
python -X utf8 work/verify.py
```

Le contrôle local vérifie les données et le projet XML. Il ne lance pas Roblox. Les logiciels externes, la vidéo de référence et les identifiants de connexion ne sont pas inclus.

## Plan pour le lecteur du F/A-18

[Mark85_Rouge.Build](plans/Mark85_Rouge.Build) contient 1 078 MetalBlock et 1 JetPack. Utiliser le plan local dans le dossier AUTOBUILD du lecteur. Le catalogue en ligne du F/A-18 ne consulte pas ce dépôt privé.

Pour régénérer le plan depuis la racine avec Lune, exécuter `lune run work/export_jetpack.luau`. Le script conserve les 1 077 pièces de la variante sans néon, ajoute un raccord invisible au cou et place le jetpack à côté. Il remplace uniquement le plan généré.

Le lecteur a été testé hors jeu. L’armure reste ancrée. Le plan ne fixe pas les pièces à l’avatar et ne déclenche pas le vol.

## Porter l’armure dans le jeu avec son inventaire

**outputs/INGAME/ARMURE_JEU.luau** ajoute un onglet **Suit** à la fenêtre du F/A-18, et ouvre cette fenêtre si besoin. Le plan Mark85_Plaques_Jeu.Build est lu en ligne et n’est pas enregistré sur la machine ; le dépôt doit donc être accessible publiquement.

1. **Build** : les 69 plaques sont posées à plat sur le terrain, en grille carrée, avec 1 077 MetalBlock et 1 JetPack de l’inventaire. Le JetPack est facultatif. Rien n’est posé s’il manque des MetalBlock.
2. **Equip** : sans lancer le bateau. Le PropertiesTool libère les plaques sur le terrain (réglage Anchored), elles se placent sur l’avatar, R6 ou R15, puis le jetpack, rendu invisible, vient dans le dos et s’active si son modèle le permet.
3. **Unequip** : les plaques reviennent à leur place et sont ancrées de nouveau.

`python -X utf8 work/ingame.py` régénère ces deux fichiers depuis work/iron.lua, la V3 sans néon et plans/Mark85_Rouge.Build. La logique se trouve dans work/ingame_moteur.luau. Elle a été testée hors jeu avec un plan neutre, jamais dans Build A Boat For Treasure.
