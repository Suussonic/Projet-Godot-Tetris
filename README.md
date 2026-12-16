# Jeu Tetris sous Godot et Machine Learning

Ce dépôt contient deux variantes du même jeu. Elles partagent les bases du
Tetris (grille, pièces, rotations, lignes et score), mais répondent à des
objectifs différents : jouer soi-même ou expérimenter un agent qui apprend à
jouer automatiquement.

## Comparaison rapide

| Projet | Dossier Godot | Fonctionnement | Intérêt principal |
|---|---|---|---|
| **Tetris classique** | [`tetris/tetris`](tetris/tetris/) | Le joueur déplace et tourne les pièces. | Jouer et servir de référence pour les règles et le comportement du Tetris. |
| **Tetris avec apprentissage (ML)** | [`tetris-ml`](tetris-ml/) | Un agent choisit automatiquement une position et une rotation pour chaque pièce. | Observer et expérimenter l’apprentissage d’une stratégie de jeu. |

## 1. Tetris classique

Le projet [Tetris classique](tetris/tetris/) est la version destinée au jeu
manuel. Le joueur contrôle les pièces qui tombent, complète des lignes et
essaie de maximiser son score. La vitesse augmente au fil des lignes effacées.

Les contrôles utilisent les actions de direction de Godot : gauche et droite
pour déplacer la pièce, bas pour accélérer sa descente et haut pour la tourner.
Le bouton **Nouvelle partie** relance une partie.

## 2. Tetris avec apprentissage (ML)

Le projet [Tetris ML](tetris-ml/) joue sans intervention du joueur. Pour chaque
pièce, il simule les rotations et les colonnes possibles, puis choisit le
placement qu’il estime le meilleur.

La stratégie repose sur un modèle simple à poids ajustables — pas sur un réseau
de neurones. Elle évalue notamment le nombre de lignes complétées, la hauteur
des colonnes, les trous sous les pièces et les différences de hauteur entre
colonnes. Une mise à jour de type **différence temporelle** ajuste les poids à
partir des résultats. Le mode d’exploration peut aussi laisser l’agent essayer
des placements moins bien notés.

Les raccourcis définis par le projet sont :

- **Espace** : bascule l’exploration entre désactivée et une faible valeur.
- **Entrée** : verrouille les poids pour l’évaluation ou réactive leur
  ajustement avec un faible taux d’apprentissage.

Les parties s’enchaînent automatiquement. Les meilleurs poids et les scores
utilisés pour suivre la progression restent en mémoire pendant l’exécution ;
le code ne les enregistre pas dans un fichier pour les réutiliser après la
fermeture du jeu.

## Lancer un projet

Ouvrir le fichier `project.godot` correspondant dans Godot, puis lancer le
projet :

- Tetris classique : [`tetris/tetris/project.godot`](tetris/tetris/project.godot)
- Tetris ML : [`tetris-ml/project.godot`](tetris-ml/project.godot)