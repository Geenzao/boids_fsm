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
const FIELD := Rect2(32, 32, 1216, 640)  # aligné sur une grille de 32 px

# --- Chien (joueur) ---
const DOG_SPEED := 320.0
const DOG_RADIUS := 14.0
## Les moutons fuient le chien quand il est à moins de cette distance.
const DOG_FEAR_RADIUS := 140.0
## Aboiement (Espace) : le rayon de peur grandit pendant un court instant.
const BARK_FEAR_RADIUS := 240.0
const BARK_DURATION := 0.4
const BARK_COOLDOWN := 1.0

# --- Moutons (boids) ---
const SHEEP_COUNT := 25
## Vitesse « de croisière » quand le troupeau est calme (px/s).
const SHEEP_CRUISE_SPEED := 40.0
## Vitesse maximale, atteinte en fuyant (moins vite que le chien !).
const SHEEP_MAX_SPEED := 200.0
## Rayon au sol d'un mouton (pour ne pas entrer dans les obstacles).
const SHEEP_RADIUS := 12.0
## Accélération donnée par une règle de poids 1 (px/s²).
const SHEEP_STEER_ACCEL := 120.0
## Accélération maximale : plus c'est bas, plus les virages sont doux (px/s²).
const SHEEP_MAX_ACCEL := 600.0
## Vitesse à laquelle la vitesse revient à la croisière (px/s²).
const SHEEP_SPEED_RELAX := 60.0
## Rayon de perception : on ne voit que les voisins à moins de cette distance.
const NEIGHBOR_RADIUS := 90.0
## En dessous de cette distance, un voisin est « trop près ».
const SEPARATION_RADIUS := 50.0
## Distance au bord du pré à partir de laquelle on fait demi-tour.
const BOUNDS_MARGIN := 60.0
## Vitesse de variation de la direction d'errance (rad/s).
const WANDER_JITTER := 15.0
## Distance (depuis le bord d'un obstacle) à partir de laquelle on l'évite.
const AVOID_DISTANCE := 45.0

# Poids des règles (on additionne les forces pondérées).
const W_COHESION := 0.7    # aller vers le centre des voisins
const W_ALIGNMENT := 1.0   # aller dans la même direction que les voisins
const W_SEPARATION := 3.0  # ne pas se rentrer dedans
const W_BOUNDS := 2.0      # rester dans le pré
const W_WANDER := 0.3      # un peu d'errance pour que le troupeau se promène
const W_FLEE := 5.0        # fuir le chien (et plus tard les loups)
const W_AVOID := 4.0       # contourner les obstacles
const W_SEEK := 1.5        # aller vers l'enclos (la « cible »)

# --- Enclos et partie ---
## Les moutons à moins de cette distance de l'ouverture sont attirés dedans.
const PEN_ATTRACT_RADIUS := 200.0
## Durée d'une partie (s).
const GAME_DURATION := 150.0

# --- Debug ---
## Affichage des rayons, des voisins et des vitesses (touche F1).
static var show_debug := false
