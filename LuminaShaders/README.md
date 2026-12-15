# LuminaShaders

Shaderpack pour **Minecraft 1.21.1 + OptiFine**, fidèle à une vision : une lumière qui paraît naturelle, comme si Minecraft avait toujours ressemblé à ça.

## Installation
1. Installez **OptiFine 1.21.1** (le pack est optimisé pour OptiFine : profils LOW/MEDIUM/HIGH, options en jeu).
2. Copiez le dossier `LuminaShaders` dans `.minecraft/shaderpacks/`.
3. Options Vidéo > Shaders > sélectionnez `LuminaShaders` puis *Shader Settings*.

## Contenu

**Lumière & ombres** — god rays volumétriques (intensité selon l'heure), ombres PCF douces avec pénombre estimée selon la distance de l'occlusion, SSAO, flicker organique des torches, SSS approximé sur la végétation.

**Eau** — vagues de Gerstner simplifiées sensibles au vent/pluie, réflexions SSR jamais figées + reflet du ciel et scintillement solaire (Fresnel), réfraction avec transparence selon la profondeur, caustiques au fond.

**Matériaux (PBR)** — support labPBR (`_n`/`_s` d'un resource pack : normales, roughness, metallic, émissif), POM avec clamp par carreau d'atlas, repli PBR automatique par teinte (l'or brille plus que la pierre), heat haze au-dessus de la lave.

**Atmosphère** — brouillard de distance, ciel procédural (crépuscules dégradés, étoiles scintillantes), aurores boréales nocturnes, poussière en suspension, lucioles, éclairs d'orage avec illumination temporaire.

**Post-traitement** — bloom subtil, color grading chaud au crépuscule / froid à midi, TAA, DoF très légère, motion blur discret, aberration chromatique imperceptible, lens flare et halo lunaire discrets, tonemap ACES.

**Détails vivants** — ombres dynamiques des mobs/joueur via shadow map, flicker des flammes, pluie qui assombrit et lisse les blocs exposés.

## Recommandations
- Pour le **POM** complet, utilisez un resource pack labPBR (ex. **PBR textured packs**) ; sans heightmap, le pack bascule automatiquement en repli.
- Profil **LOW** pour les PC modestes ; **HIGH** est cinématique.
- `Fog density`, `Water speed`, etc. sont réglables dans Shader Settings.
