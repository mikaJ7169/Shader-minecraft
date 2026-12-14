#version 120

/* ===== include/settings.glsl ===== */
// ============================================================
//  Options utilisateur (affichees dans "Shader Pack Settings").
//  La liste de valeurs apres "//" definit les paliers du slider.
//  Cible : Minecraft 1.21.1 + OptiFine (GLSL 120).
// ============================================================

// --- Ombres ---
#define SHADOW_MAP_RES 2048 // 1024, 2048, 4096, 8192
#define SHADOW_SAMPLES 16 // 4, 8, 16, 24, 32, 48, 64
#define SHADOW_PENUMBRA 2.0 // 0.5, 1.0, 1.5, 2.0, 3.0, 4.0

// --- Reflets screen-space (SSR) ---
#define SSR_STEPS 32 // 16, 32, 48, 64, 96, 128
#define SSR_THICKNESS 0.15 // 0.05, 0.10, 0.15, 0.25, 0.40

// --- Occlusion ambiante (SSAO) ---
#define SSAO_SAMPLES 8 // 4, 8, 16, 24, 32
#define SSAO_RADIUS 1.5 // 0.5, 1.0, 1.5, 2.0, 3.0
#define SSAO_STRENGTH 1.2 // 0.0, 0.5, 1.0, 1.2, 1.6, 2.0

// --- Brouillard volumetrique / rayons de soleil ---
#define VOL_SAMPLES 32 // 16, 32, 64, 96, 128
#define GODRAYS 0 // 0, 1
#define FOG_DENSITY 0.012 // 0.0, 0.004, 0.008, 0.012, 0.02, 0.04, 0.08

// --- Eau / ciel / atmosphere ---
#define WATER_DETAIL 2.0 // 0.5, 1.0, 1.5, 2.0, 3.0
#define CLOUD_COVER 0.5 // 0.0, 0.25, 0.5, 0.7, 0.9
#define STAR_BRIGHTNESS 1.0 // 0.0, 0.5, 1.0, 1.5, 2.0
#define WETNESS 1.0 // 0.0, 0.5, 1.0
#define AURORA 1 // 0, 1
#define CAUSTICS 1 // 0, 1
#define CLOUD_SHADOWS 1 // 0, 1

// --- Lumiere ---
#define SUN_INTENSITY 1.25 // 0.5, 0.8, 1.0, 1.25, 1.6, 2.0
#define MOON_INTENSITY 0.5 // 0.1, 0.2, 0.35, 0.5, 0.8
#define AMBIENT_INTENSITY 1.0 // 0.25, 0.5, 0.75, 1.0, 1.5, 2.0
#define TORCH_INTENSITY 1.1 // 0.5, 0.8, 1.0, 1.1, 1.4, 1.8
#define FLICKER 1 // 0, 1
#define SSS 1 // 0, 1

// --- Surface (PBR) ---
#define PARALLAX 0.02 // 0.0, 0.01, 0.02, 0.035, 0.05

// --- Post-traitement ---
#define BLOOM_STRENGTH 0.35 // 0.0, 0.15, 0.25, 0.35, 0.5, 0.8
#define BLOOM_THRESHOLD 1.0 // 0.5, 0.75, 1.0, 1.5, 2.0
#define EXPOSURE 1.0 // 0.6, 0.8, 1.0, 1.2, 1.4
#define CONTRAST 1.06 // 0.9, 1.0, 1.06, 1.12, 1.2
#define SATURATION 1.12 // 0.8, 0.95, 1.0, 1.12, 1.25, 1.5
#define TEMPERATURE 0.0 // -0.15, -0.08, 0.0, 0.08, 0.15
#define VIGNETTE 0.32 // 0.0, 0.15, 0.32, 0.5, 0.7
#define DOF 0 // 0, 1
#define DOF_STRENGTH 0.6 // 0.0, 0.3, 0.6, 1.0
#define AUTO_FOCUS 1 // 0, 1
#define FOCUS_DISTANCE 12.0 // 4.0, 8.0, 12.0, 20.0, 40.0
#define FXAA 1 // 0, 1
#define CHROMA 0.35 // 0.0, 0.15, 0.35, 0.6, 1.0
#define LENS_FLARE 1 // 0, 1
#define RAIN_LENS 1 // 0, 1

/* ===== include/common.glsl ===== */
// ============================================================
//  Uniforms communs + helpers de conversion d'espaces.
//  A inclure apres settings.glsl dans chaque programme.
// ============================================================

#define PI 3.14159265359
#define TAU 6.28318530718

#define MAT_TERRAIN 0.0
#define MAT_WATER 1.0
#define MAT_SKY 2.0
#define MAT_CLOUD 3.0


uniform mat4 gbufferModelView;
uniform mat4 gbufferModelViewInverse;
uniform mat4 gbufferProjection;
uniform mat4 gbufferProjectionInverse;
uniform mat4 shadowModelView;
uniform mat4 shadowModelViewInverse;
uniform mat4 shadowProjection;

uniform vec3 cameraPosition;
uniform vec3 sunPosition;
uniform vec3 moonPosition;
uniform vec3 upPosition;
uniform vec3 shadowLightPosition;
uniform vec3 skyColor;
uniform vec3 fogColor;

uniform float near;
uniform float far;
uniform float frameTime;
uniform int frameCounter;
uniform float rainStrength;
uniform float wetness;
uniform float aspectRatio;
uniform float viewWidth;
uniform float viewHeight;
uniform float eyeAltitude;
uniform int worldTime;
uniform float hideGUI;

vec3 projectAndDivide(mat4 proj, vec3 pos) {
    vec4 h = proj * vec4(pos, 1.0);
    return h.xyz / h.w;
}

float linearizeDepth(float depth) {
    float z = depth * 2.0 - 1.0;
    return 2.0 * near * far / (far + near - z * (far - near));
}

vec3 screenToView(vec2 uv, float depth) {
    return projectAndDivide(gbufferProjectionInverse, vec3(uv * 2.0 - 1.0, depth * 2.0 - 1.0));
}

vec3 screenToWorld(vec2 uv, float depth) {
    vec3 v = screenToView(uv, depth);
    return (gbufferModelViewInverse * vec4(v, 1.0)).xyz;
}

vec3 viewToWorldDir(vec3 v) {
    return mat3(gbufferModelViewInverse) * v;
}

vec3 encodeNormal(vec3 n) { return n * 0.5 + 0.5; }
vec3 decodeNormal(vec3 n) { return normalize(n * 2.0 - 1.0); }
float encodeMat(float m) { return m / 255.0; }
float decodeMat(float a) { return a * 255.0; }
float luminance(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

float worldDayFactor() {
    float wt = float(worldTime - 24000 * (worldTime / 24000));
    float day = 1.0 - smoothstep(11500.0, 13000.0, wt);
    float dawn = smoothstep(22800.0, 24000.0, wt);
    return clamp(day + dawn, 0.0, 1.0);
}


/* ===== include/textures.glsl ===== */
// Samplers + noise texture (FRAGMENT uniquement : les samplers sont
// interdits en vertex shader en GLSL 120).

uniform sampler2D gtexture;
uniform sampler2D lightmap;
uniform sampler2D noisetex;
uniform sampler2D depthtex0;
uniform sampler2D depthtex1;
uniform sampler2D colortex0;
uniform sampler2D colortex1;
uniform sampler2D colortex2;
uniform sampler2D colortex3;
uniform sampler2D colortex4;
uniform sampler2D colortex5;
uniform sampler2D colortex6;
uniform sampler2D colortex7;
uniform sampler2D shadowtex0;
uniform sampler2D shadowtex1;
uniform sampler2D shadowcolor0;

vec4 getNoise2(vec2 coord) {
    vec2 nc = mod(floor(coord * vec2(viewWidth, viewHeight)), 64.0);
    return texture2D(noisetex, (nc + 0.5) / 64.0);
}

/* ===== include/noise.glsl ===== */
// ============================================================
//  Bruit procédural : hash, noise 2D, fbm.
// ============================================================

float hash11(float p) {
    p = fract(p * 0.1031);
    p *= p + 33.33;
    p *= p + p;
    return fract(p);
}

float hash12(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

vec2 hash22(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.xx + p3.yz) * p3.zy);
}

float snoise2(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash12(i);
    float b = hash12(i + vec2(1.0, 0.0));
    float c = hash12(i + vec2(0.0, 1.0));
    float d = hash12(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
    float v = 0.0;
    float a = 0.5;
    mat2 rot = mat2(0.8, 0.6, -0.6, 0.8);
    for (int i = 0; i < 5; i++) {
        v += a * snoise2(p);
        p = rot * p * 2.02 + vec2(3.1, 7.7);
        a *= 0.5;
    }
    return v;
}

/* ===== include/post.glsl ===== */
// ============================================================
//  Post-traitement : tonemapping ACES (fit de Narkowicz).
// ============================================================

vec3 acesFilmic(vec3 x) {
    x *= 0.6;
    return clamp((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0);
}

// ============================================================
//  FXAA reduit (version console) : anti-aliasing sur la passe
//  finale. Le pipeline classique OptiFine ne possede pas de
//  tampon temporel persistant, donc pas de TAA ; FXAA est le
//  choix le plus sur pour lisser les aretes.
// ============================================================

vec3 fxaa(sampler2D tex, vec2 uv, vec2 rcpFrame) {
    vec3 rgbNW = texture2D(tex, uv + vec2(-1.0, -1.0) * rcpFrame).rgb;
    vec3 rgbNE = texture2D(tex, uv + vec2( 1.0, -1.0) * rcpFrame).rgb;
    vec3 rgbSW = texture2D(tex, uv + vec2(-1.0,  1.0) * rcpFrame).rgb;
    vec3 rgbSE = texture2D(tex, uv + vec2( 1.0,  1.0) * rcpFrame).rgb;
    vec3 rgbM  = texture2D(tex, uv).rgb;
    float lNW = luminance(rgbNW), lNE = luminance(rgbNE);
    float lSW = luminance(rgbSW), lSE = luminance(rgbSE), lM = luminance(rgbM);
    float lMin = min(lM, min(min(lNW, lNE), min(lSW, lSE)));
    float lMax = max(lM, max(max(lNW, lNE), max(lSW, lSE)));
    vec2 dir = vec2(-(lNW + lNE - lSW - lSE), (lNW + lSW - lNE - lSE));
    float dirReduce = max((lNW + lNE + lSW + lSE) * 0.25 * 0.5, 0.0001);
    float rcpDirMin = 1.0 / (min(abs(dir.x), abs(dir.y)) + dirReduce);
    dir = clamp(dir * rcpDirMin, -8.0, 8.0) * rcpFrame;
    vec3 rgbA = 0.5 * (texture2D(tex, uv + dir * (1.0 / 3.0 - 0.5)).rgb + texture2D(tex, uv + dir * (2.0 / 3.0 - 0.5)).rgb);
    vec3 rgbB = rgbA * 0.5 + 0.25 * (texture2D(tex, uv + dir * 0.5).rgb + texture2D(tex, uv - dir * 0.5).rgb);
    float lB = luminance(rgbB);
    if (lB < lMin || lB > lMax) {
        return rgbA;
    }
    return rgbB;
}


/* RENDERTARGETS: 0 */

uniform float centerDepthSmooth;

varying vec2 texcoord;

// Aberration chromatique radiale : les canaux R et B sont echantillonnes
// avec un leger decalage par rapport au centre de l'ecran.
vec3 sampleSceneCA(vec2 uv) {
    vec2 d = uv - 0.5;
    float r2 = dot(d, d);
    vec2 off = (length(d) > 1e-5 ? d / max(length(d), 1e-5) : vec2(0.0)) * CHROMA * 0.0022 * (1.0 + r2 * 6.0);
    float g = texture2D(colortex0, uv).g;
    float r = texture2D(colortex0, clamp(uv + off, 0.001, 0.999)).r;
    float b = texture2D(colortex0, clamp(uv - off, 0.001, 0.999)).b;
    return vec3(r, g, b);
}

// Gouttes de pluie sur l'objectif : decalage local de l'uv + reflet.
vec2 rainLensOffset(vec2 uv, float t) {
    vec2 g = uv * vec2(viewWidth, viewHeight) * 0.10 + vec2(t * 3.0, t * 7.0);
    vec2 cell = floor(g);
    vec2 f = fract(g) - 0.5;
    float h = hash12(cell);
    vec2 drop = (hash22(cell + 0.37) - 0.5) * 0.6;
    float d = length(f - drop);
    float m = smoothstep(0.42, 0.12, d) * step(0.62, h);
    return (f - drop + 1e-5) * m * 0.008;
}

float rainLensGlint(vec2 uv, float t) {
    vec2 g = uv * vec2(viewWidth, viewHeight) * 0.10 + vec2(t * 3.0, t * 7.0);
    vec2 cell = floor(g);
    vec2 f = fract(g) - 0.5;
    float h = hash12(cell);
    vec2 drop = (hash22(cell + 0.37) - 0.5) * 0.6;
    float d = length(f - drop);
    float m = smoothstep(0.42, 0.12, d) * step(0.62, h);
    return m * pow(clamp(dot(normalize(f - drop + 1e-5), normalize(vec2(-0.4, 0.8))), 0.0, 1.0), 6.0);
}

// Profondeur de champ : flou de Poisson pondere par le cercle de confusion.
vec3 depthOfField(vec2 uv, float coc) {
    if (DOF == 0 || coc < 0.6) {
        return sampleSceneCA(uv);
    }
    vec2 px = 1.0 / vec2(viewWidth, viewHeight);
    vec3 acc = sampleSceneCA(uv) * 0.20;
    float wsum = 0.20;
    for (int i = 0; i < 12; i++) {
        float a = float(i) * 2.39996 + hash12(uv * 913.7 + float(frameCounter - 256 * (frameCounter / 256)));
        float r = sqrt(float(i + 1) / 13.0);
        vec2 off = vec2(cos(a), sin(a)) * r * coc * px * 2.4;
        acc += sampleSceneCA(clamp(uv + off, 0.001, 0.999));
        wsum += 1.0;
    }
    return acc / wsum;
}

// Lens flare solaire : halo + fantomes le long de l'axe soleil-centre.
vec3 lensFlare(vec2 uv, float dayF) {
    vec3 sunDirSafe = sunPosition + vec3(1e-6);
    vec4 sc = gbufferProjection * vec4(normalize(sunDirSafe), 1.0);
    vec2 sunUv = sc.xy / sc.w * 0.5 + 0.5;
    vec2 axis = sunUv - 0.5;
    float vis = smoothstep(1.25, 0.4, length((uv - sunUv) * vec2(aspectRatio, 1.0)));
    vec3 col = vec3(1.0, 0.85, 0.60) * pow(max(dot(normalize(uv - 0.5 + 1e-5), normalize(axis + 1e-5)), 0.0), 3.0) * 0.05 * vis * dayF;
    col += vec3(1.0, 0.75, 0.45) * smoothstep(0.30, 0.0, length((uv - sunUv) * vec2(aspectRatio, 1.0))) * 0.10 * dayF;
    vec3 ghostCols[3];
    ghostCols[0] = vec3(1.0, 0.4, 0.2);
    ghostCols[1] = vec3(0.3, 0.7, 1.0);
    ghostCols[2] = vec3(0.9, 0.9, 0.4);
    for (int i = 0; i < 3; i++) {
        float k = 0.45 + 0.45 * float(i);
        vec2 gp = 0.5 - axis * k;
        float gd = length((uv - gp) * vec2(aspectRatio, 1.0));
        col += ghostCols[i] * smoothstep(0.09, 0.0, gd) * 0.05 * dayF;
    }
    return col;
}

void main() {
    float depth = texture2D(depthtex0, texcoord).r;
    float lin = linearizeDepth(depth);
    float focus = AUTO_FOCUS == 1 ? linearizeDepth(clamp(centerDepthSmooth, 0.0001, 0.9999)) : FOCUS_DISTANCE;
    float coc = clamp(abs(lin - focus) / max(focus, 0.001) * DOF_STRENGTH * 22.0, 0.0, 26.0);

    vec2 suv = texcoord;
    if (RAIN_LENS == 1 && rainStrength > 0.01) {
        suv = clamp(texcoord + rainLensOffset(texcoord, frameTime) * rainStrength, 0.001, 0.999);
    }

    vec3 col = depthOfField(suv, coc);
    if (FXAA == 1) {
        col = fxaa(colortex0, suv, 1.0 / vec2(viewWidth, viewHeight));
    }
    col += texture2D(colortex6, texcoord).rgb * BLOOM_STRENGTH;
    col *= EXPOSURE;
    col = acesFilmic(col);
    col = pow(max(col, vec3(0.0)), vec3(1.0 / 2.2));

    float l = luminance(col);
    col = mix(vec3(l), col, SATURATION);
    col = (col - 0.5) * CONTRAST + 0.5;
    col *= vec3(1.0 + TEMPERATURE * 0.5, 1.0 + TEMPERATURE * 0.08, 1.0 - TEMPERATURE * 0.5);

    if (LENS_FLARE == 1) {
        col += lensFlare(texcoord, worldDayFactor());
    }
    if (RAIN_LENS == 1 && rainStrength > 0.01) {
        col += vec3(0.9, 0.95, 1.0) * rainLensGlint(texcoord, frameTime) * rainStrength * 0.35 * (0.3 + 0.7 * worldDayFactor());
    }

    vec2 q = texcoord - 0.5;
    col *= 1.0 - VIGNETTE * smoothstep(0.35, 1.1, length(q * vec2(aspectRatio, 1.0)) * 1.6);

    col += (hash12(gl_FragCoord.xy + float(frameCounter - 1000 * (frameCounter / 1000))) - 0.5) / 255.0;
    gl_FragData[0] = vec4(clamp(col, 0.0, 1.0), 1.0);
}
