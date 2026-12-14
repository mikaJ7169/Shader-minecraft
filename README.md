# Mistral Ultra Shaders — pack de shaders Minecraft 1.21.1 (OptiFine)

**Nom du pack : « Mistral Ultra Shaders 1.21.1 »** — c'est le nom du fichier zip (`dist/Mistral-Ultra-Shaders-1.21.1.zip`) qui s'affiche dans la liste *Options vidéo > Shaders* d'OptiFine (le nom affiché est celui du fichier .zip ; il n'existe pas de champ « nom » dans `shaders.properties`, d'où le zip nommé et le `pack.mcmeta` descriptif).

Pack de shaders complet (format classique **OptiFine**, **GLSL 120**) pensé pour le rendu le plus beau possible : ombres douces haute résolution, réflexions screen-space, eau animée avec réfraction/réflexion/écume/caustiques, brouillard volumétrique avec rayons de soleil, SSAO, bloom HDR, tonemapping ACES, étalonnage colorimétrique, profondeur de champ, aurores boréales, scintillement des torches, sous-surface scattering, parallaxe de surface, gouttes de pluie sur l'objectif, aberration chromatique, lens flare et FXAA.

## Installation (Minecraft 1.21.1)

1. Installe **OptiFine HD UJ pour 1.21.1** (ou Iris Shaders + Sodium, le pack GLSL 120 est compatible avec les deux).
2. Télécharge le pack **nommé** : [`dist/Mistral-Ultra-Shaders-1.21.1.zip`](dist/Mistral-Ultra-Shaders-1.21.1.zip) (bouton Download sur la page du fichier, ou `Code > Download ZIP` puis renommer le zip en `Mistral-Ultra-Shaders-1.21.1.zip`). Le zip fourni dans `dist/` a déjà `shaders/` à sa racine — place-le tel quel dans `.minecraft/shaderpacks/`. Si tu utilises le ZIP GitHub, recompresse le contenu du dossier racine pour que `shaders/` soit à la racine du zip.
3. Lance le jeu : **Options vidéo > Shaders** > sélectionne **Mistral Ultra Shaders 1.21.1** (le nom vient du fichier zip).
4. Ouvre **Shader Pack Settings** pour régler tous les effets (voir ci-dessous).

> Le pack est écrit en `#version 120` (`varying`, `texture2D`, `gl_FragData`), le dialecte supporté par OptiFine 1.21.1 et Iris. Tous les `#include` ont été **inlinés** : chaque shader est autonome. En cas d'erreur, consulte `.minecraft/logs/latest.log` : les lignes `[Shaders] ... error` / `0(<ligne>) : error C...` juste au-dessus de `Invalid program "<nom>"` donnent la cause exacte — copie-les dans la PR si besoin.

## Aperçu du rendu sans lancer Minecraft

Ouvre [`preview/index.html`](preview/index.html) dans un navigateur : une scène voxel WebGL reproduit l'essentiel du rendu — ombres douces PCF, god rays, eau (réflexion planaire + réfraction + écume + caustiques), bloom HDR, ACES, aurores la nuit, **météo dynamique (clair, nuageux, pluie, neige, orage avec éclairs)**, mouillage du sol, gouttes de pluie sur l'objectif, brouillard, couchers de soleil orangés.

Réglages : menu déroulant météo (ou mode Auto qui cycle), cases à cocher (god rays, ombres, bloom, réflexions, aurores), curseur d'heure ; glisser = orbite, molette = zoom ; compteur FPS en bas à droite ; toute erreur JS s'affiche dans l'encadré rouge en haut à droite.

Test headless (auto-correction sans navigateur) : `node preview/test.mjs` — mock WebGL + lint GLSL (précision des uniforms partagés VS/FS, varyings, délimiteurs) + 98 frames réparties sur 30 scénarios météo/heure.

## Pipeline de rendu

| Passe | Rôle |
|---|---|
| `shadow` | Shadow map avec distorsion + `SHADOW_MAP_RES` réglable (jusqu'à 8192) |
| `gbuffers_terrain/entities/hand` | G-buffers : albédo, lightmap, normale monde, lillance/métal/émissif/translucide, mouillage |
| `gbuffers_water` | Normale de vagues procédurale, réfraction écran, écume de rivage, profondeur d'eau |
| `gbuffers_skybasic` | Ciel atmosphérique, soleil, lune + halo, étoiles scintillantes, aurores boréales, brume d'horizon |
| `gbuffers_clouds` | Nuages procéduraux (fbm) avec auto-ombrage et fondu à distance |
| `gbuffers_textured/block/weather/damagedblock/armor_glint` | Passes auxiliaires (items, entités de bloc, pluie, fissures, reflet d'armure) |
| `composite` | Passe d'initialisation (copie scène HDR) |
| `composite1` | SSAO (échantillonnage hémisphère) |
| `composite2` | Ombres PCF douces (spirale de Vogel, pénombre réglable) |
| `composite3` | Éclairage différé : soleil/lune + ombres, ambiant hémisphérique, torches avec scintillement, SSS, caustiques, eau |
| `composite4` | Réflexions screen-space (raymarch) + spéculaire GGX + Fresnel de Schlick (métaux colorés) |
| `composite5` | Brouillard volumétrique en hauteur + god rays échantillonnés dans la shadow map |
| `composite6/7`, `deferred1` | Bloom HDR (seuil + double flou gaussien) |
| `final` | DOF (autofocus via `centerDepthSmooth`), FXAA, aberration chromatique, lens flare, gouttes de pluie, ACES, gamma, saturation/contraste/température, vignettage, dithering |

Les tampons scène/bloom (`colortex0/6/7`) sont en **RGBA16F** pour préserver la plage HDR.

## Réglages (Shader Pack Settings)

- **LIGHTING** : `SHADOW_MAP_RES`, `SHADOW_SAMPLES`, `SHADOW_PENUMBRA`, intensités soleil/lune/ambiant/torches, `FLICKER`, `SSS`, `SSAO_*`, `SSR_*`
- **ATMOSPHERE** : `FOG_DENSITY`, `VOL_SAMPLES`, `GODRAYS`, `CLOUD_COVER`, `WATER_DETAIL`, `WETNESS`, `STAR_BRIGHTNESS`, `AURORA`
- **SURFACE** : `CAUSTICS`, `PARALLAX`
- **POSTFX** : `BLOOM_*`, `EXPOSURE`, `CONTRAST`, `SATURATION`, `TEMPERATURE`, `VIGNETTE`, `DOF`/`DOF_STRENGTH`/`AUTO_FOCUS`/`FOCUS_DISTANCE`, `FXAA`, `CHROMA`, `LENS_FLARE`, `RAIN_LENS`
- **Profils** : `LOW`, `MEDIUM`, `ULTRA` (bouton *Profiles* dans le menu)

## Notes techniques

- **Anti-aliasing** : le pipeline classique d'OptiFine ne fournit pas de tampon temporel persistant entre images, donc pas de TAA ; le pack utilise **FXAA** (`FXAA=1`), le choix le plus sûr pour lisser les arêtes. Le **DOF** est lui purement spatial (cercle de confusion depuis la profondeur).
- **Matériaux PBR** : la classification métal/translucide/émissif se fait par `blockEntityId` dans `include/materials.glsl` (identifiants 1.21.1 ; ajustez-les si vous ciblez une autre version).
- **Entités** : les ombres des mobs sont dynamiques (elles passent par la même shadow map que le terrain).

## Conseils de performance

- PC très puissant : profil `ULTRA` (`SHADOW_MAP_RES 8192`, `SHADOW_SAMPLES 64`, `SSR_STEPS 128`, `VOL_SAMPLES 128`, `SSAO_SAMPLES 32`).
- Si les perfs baissent : descends d'abord `SHADOW_MAP_RES`, puis `VOL_SAMPLES` et `SSR_STEPS`.

## Structure du dépôt

```
shaders/
  shaders.properties        # écrans, sliders et profils du menu
  shadow.vsh/.fsh           # passe shadow map
  gbuffers_*.vsh/.fsh       # passes géométrie
  composite.vsh/.fsh + composite1..7  # SSAO, ombres, éclairage, SSR, volumétrie, bloom
  deferred.vsh/.fsh + deferred1       # flou de bloom
  final.vsh/.fsh            # DOF, FXAA, tonemapping + post-traitement
  include/                  # bibliothèques GLSL (settings, common, materials, sky, water, ...)
preview/index.html          # aperçu WebGL autonome du rendu
```
