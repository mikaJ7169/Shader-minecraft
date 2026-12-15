#define SHADOW_QUALITY 1 // [0 1 2] Qualite de la carte d'ombres (0=512 1=2048 2=4096)
#define SHADOW_SOFTNESS 1.0 // [0.5 1.0 1.5 2.0 3.0] Douceur de la penombre
#define SHADOW_FILTER 1 // [0 1] PCF rotatif + penombre estimee

#define GOD_RAYS 1 // [0 1] Rayons de soleil volumetriques
#define GOD_RAY_SAMPLES 16 // [8 16 24 32 48 64] Echantillons des rayons volumetriques
#define SSAO 1 // [0 1] Occlusion ambiante en espace ecran
#define SSAO_SAMPLES 8 // [4 8 12 16 20] Echantillons SSAO
#define TORCH_FLICKER 1 // [0 1] Flamme organique des torches
#define SSS 1 // [0 1] Sub-surface scattering approxime (vegetation, neige)

#define WATER_WAVES 1 // [0 1] Vagues et ondulations
#define WATER_SPEED 1.0 // [0.5 1.0 1.5 2.0] Vitesse de l'eau
#define WATER_REFLECT 1 // [0 1] Reflexions dynamiques (SSR + ciel)
#define WATER_REFRACT 1 // [0 1] Refraction et profondeur visible
#define CAUSTICS 1 // [0 1] Caustiques au fond de l'eau

#define POM 1 // [0 1] Parallax occlusion mapping
#define POM_DEPTH 0.35 // [0.1 0.2 0.35 0.5 0.75] Profondeur du relief POM
#define POM_SAMPLES 32 // [16 32 48 64] Pas de raymarching POM
#define FORCE_ROUGHNESS 0 // [0 1] Forcer la rugosite (1 = actif)
#define ROUGHNESS_VALUE 0.5 // [0.1 0.3 0.5 0.7 0.9] Rugosite forcee
#define FORCE_METALLIC 0 // [0 1] Forcer la metallicite (1 = actif)
#define METALLIC_VALUE 0.0 // [0.0 0.2 0.5 0.8 1.0] Metallicite forcee
#define HEAT_HAZE 1 // [0 1] Distorsion de l'air au-dessus de la lave/feu

#define FOG_DENSITY 1.0 // [0.5 1.0 1.5 2.0] Densite du brouillard de distance
#define AURORA 1 // [0 1] Aurores boreales la nuit
#define AMBIENT_PARTICLES 1 // [0 1] Poussiere lumineuse / lucioles
#define LENS_FLARE 1 // [0 1] Lens flare discret vers le soleil
#define MOON_HALO 1 // [0 1] Halo lunaire
#define LIGHTNING_LIGHT 1 // [0 1] Eclairage global temporaire des eclairs

#define BLOOM 1 // [0 1] Bloom subtil
#define BLOOM_STRENGTH 1.0 // [0.4 0.6 0.8 1.0 1.2] Intensite du bloom
#define COLOR_GRADING 1 // [0 1] Etalonnage chaud au crepuscule, froid a midi
#define TAA 1 // [0 1] Anti-aliasing temporel (TAA)
#define DOF 1 // [0 1] Profondeur de champ tres legere
#define DOF_STRENGTH 0.4 // [0.0 0.2 0.4 0.6 0.8] Intensite du DoF
#define MOTION_BLUR 1 // [0 1] Motion blur tres leger
#define MOTION_BLUR_STRENGTH 0.4 // [0.2 0.4 0.6] Intensite du motion blur
#define CHROMATIC_ABERRATION 1 // [0 1] Aberration chromatique discrete
#define VIGNETTE 1 // [0 1] Vignettage doux
