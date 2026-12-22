class_name Config
## Réglages globaux du jeu.
## Tout est regroupé ici pour pouvoir jouer facilement avec les paramètres.

# --- Affichage ---
## Dossier des spritesheets Fellwatch (Art: Whitecoat Pixels, Fellwatch).
const SHEETS := "res://assets/fellwatch/"
## Les sprites font 32x32 : on les affiche en x2 (pixel art net, filtre « Nearest »).
const SPRITE_SCALE := 2.0

# --- Terrain ---
## Zone de jeu (le pré). Tout ce qui bouge reste à l'intérieur.
const FIELD := Rect2(40, 40, 1200, 640)

# --- Chien (joueur) ---
const DOG_SPEED := 320.0
const DOG_RADIUS := 14.0
