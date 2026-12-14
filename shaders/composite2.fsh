#version 120

#ifndef RGBA16F
#define RGBA16F 32859 // GL_RGBA16F
#endif

/* ===== include/settings.glsl ===== */
// ============================================================
//  Options utilisateur (affichees dans "Shader Pack Settings").
//  La liste de valeurs apres "//" definit les paliers du slider.
//  Cible : Minecraft 1.21.1 + OptiFine (GLSL 120).
// ============================================================

// --- Ombres ---
#define SHADOW_MAP_RES 4096 // 1024, 2048, 4096, 8192
#define SHADOW_SAMPLES 24 // 4, 8, 16, 24, 32, 48, 64
#define SHADOW_PENUMBRA 2.0 // 0.5, 1.0, 1.5, 2.0, 3.0, 4.0

// --- Reflets screen-space (SSR) ---
#define SSR_STEPS 64 // 16, 32, 48, 64, 96, 128
#define SSR_THICKNESS 0.15 // 0.05, 0.10, 0.15, 0.25, 0.40

// --- Occlusion ambiante (SSAO) ---
#define SSAO_SAMPLES 16 // 4, 8, 16, 24, 32
#define SSAO_RADIUS 1.5 // 0.5, 1.0, 1.5, 2.0, 3.0
#define SSAO_STRENGTH 1.2 // 0.0, 0.5, 1.0, 1.2, 1.6, 2.0

// --- Brouillard volumetrique / rayons de soleil ---
#define VOL_SAMPLES 64 // 16, 32, 64, 96, 128
#define GODRAYS 1 // 0, 1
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
#define MOON_INTENSITY 0.35 // 0.1, 0.2, 0.35, 0.5, 0.8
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
#define DOF 1 // 0, 1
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


const int colortex0Format = RGBA16F;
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

/* ===== include/distort.glsl ===== */
// ============================================================
//  Shadow map : resolution, distorsion de la projection et
//  conversion monde -> espace ecran de l'ombre.
//  A inclure apres settings.glsl.
// ============================================================

const int shadowMapResolution = SHADOW_MAP_RES;
const float shadowDistanceRenderMul = 1.0;
const bool shadowtex0Nearest = true;
const bool shadowtex1Nearest = true;
const bool shadowcolor0Nearest = true;

vec3 distortShadowClipPos(vec3 p) {
    float d = length(p.xy) + 0.1;
    p.xy /= d;
    p.z *= 0.5;
    return p;
}

/* ===== include/shadows.glsl ===== */
// ============================================================
//  Echantillonnage de la shadow map : ombre dure + ombre coloree
//  (transparence) + PCF doux avec noyau en spirale de Vogel.
//  A inclure apres common.glsl et distort.glsl.
// ============================================================

vec3 getShadow(vec3 ssp) {
    if (ssp.x < 0.0 || ssp.x > 1.0 || ssp.y < 0.0 || ssp.y > 1.0 || ssp.z > 1.0) {
        return vec3(1.0);
    }
    float transparent = step(ssp.z, texture2D(shadowtex0, ssp.xy).r);
    if (transparent > 0.5) {
        return vec3(1.0);
    }
    float opaque = step(ssp.z, texture2D(shadowtex1, ssp.xy).r);
    if (opaque < 0.5) {
        return vec3(0.0);
    }
    vec4 sc = texture2D(shadowcolor0, ssp.xy);
    return sc.rgb * (1.0 - sc.a);
}

vec3 getSoftShadow(vec4 clipPos, vec2 uv, float radiusPx) {
    vec3 accum = vec3(0.0);
    float th = getNoise2(uv).r * TAU;
    for (int i = 0; i < SHADOW_SAMPLES; i++) {
        float fi = float(i) + 0.5;
        float r = radiusPx * sqrt(fi / float(SHADOW_SAMPLES));
        float a = fi * 2.39996 + th;
        vec2 off = vec2(cos(a), sin(a)) * r * 2.0 / float(shadowMapResolution);
        vec4 cp = clipPos + vec4(off, 0.0, 0.0);
        cp.xyz = distortShadowClipPos(cp.xyz);
        vec3 ssp = cp.xyz / cp.w * 0.5 + 0.5;
        accum += getShadow(ssp);
    }
    return accum / float(SHADOW_SAMPLES);
}


/* RENDERTARGETS: 0,5 */

varying vec2 texcoord;

void main() {
    vec3 scene = texture2D(colortex0, texcoord).rgb;
    float depth = texture2D(depthtex0, texcoord).r;
    float mat = decodeMat(texture2D(colortex2, texcoord).a);
    float prevSsao = texture2D(colortex5, texcoord).r;
    float shadow = 1.0;
    if (depth < 1.0 && abs(mat - MAT_CLOUD) > 0.5) {
        vec3 wp = screenToWorld(texcoord, depth);
        vec3 n = normalize(decodeNormal(texture2D(colortex2, texcoord).rgb));
        vec3 sunDirW = normalize(mat3(gbufferModelViewInverse) * normalize(shadowLightPosition));
        float ndl = dot(n, sunDirW);
        float bias = clamp(0.002 * (1.0 - max(ndl, 0.0)), 0.0006, 0.02);
        vec4 clip = shadowProjection * (shadowModelView * vec4(wp, 1.0));
        clip.z -= bias;
        float dist = length(wp - cameraPosition);
        shadow = max(luminance(getSoftShadow(clip, texcoord, SHADOW_PENUMBRA * (1.0 + dist * 0.01))), 0.08);
    }
    gl_FragData[0] = vec4(scene, 1.0);
    gl_FragData[1] = vec4(prevSsao, shadow, 0.0, 1.0);
}
