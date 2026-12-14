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

/* ===== include/lighting.glsl ===== */
// ============================================================
//  Eclairage PBR : Fresnel de Schlick, GGX, ambient
//  hemispherique, couleur soleil/lune, scintillement.
//  A inclure apres common.glsl, noise.glsl et settings.glsl.
// ============================================================

vec3 sunLightColor() {
    float d = worldDayFactor();
    vec3 moon = vec3(0.30, 0.42, 0.85) * MOON_INTENSITY;
    vec3 sun = vec3(1.0, 0.88, 0.70) * SUN_INTENSITY;
    return mix(moon, sun, d);
}

vec3 fresnelSchlick(float cosTheta, vec3 f0) {
    return f0 + (1.0 - f0) * pow(clamp(1.0 - cosTheta, 0.0, 1.0), 5.0);
}

float distributionGGX(float ndh, float a) {
    float a2 = a * a;
    float f = (ndh * a2 - ndh) * ndh + 1.0;
    return a2 / (PI * f * f);
}

float geometrySmith(float ndv, float ndl, float a) {
    float k = (a + 1.0) * (a + 1.0) / 8.0;
    float gv = ndv / (ndv * (1.0 - k) + k);
    float gl = ndl / (ndl * (1.0 - k) + k);
    return gv * gl;
}

// Scintillement des torches : bruit temporel par cellule de bloc.
float torchFlicker(vec3 wp, float t) {
    float cell = hash11(floor(wp.x * 2.3) * 17.0 + floor(wp.y * 2.3) * 31.0 + floor(wp.z * 2.3) * 47.0);
    float n = snoise2(vec2(t * 11.0, cell * 57.0)) * 0.5 + 0.5;
    return 0.78 + 0.42 * n;
}

vec3 specularGGX(vec3 n, vec3 v, vec3 l, vec3 f0, float rough) {
    vec3 h = normalize(v + l);
    float ndv = max(dot(n, v), 0.0001);
    float ndl = max(dot(n, l), 0.0);
    float ndh = max(dot(n, h), 0.0);
    float a = max(rough * rough, 0.0001);
    vec3 F = fresnelSchlick(max(dot(h, v), 0.0), f0);
    float D = distributionGGX(ndh, a);
    float G = geometrySmith(ndv, ndl, a);
    return F * D * G / max(4.0 * ndv * ndl, 0.001);
}

/* ===== include/water.glsl ===== */
// ============================================================
//  Eau : hauteur de vague procédurale (sines + bruit) et normale
//  par differences finies.
//  A inclure apres common.glsl, noise.glsl et settings.glsl.
// ============================================================

float waveHeight(vec2 p, float t) {
    float d = WATER_DETAIL;
    float h = 0.0;
    h += sin(p.x * 1.5 * d + t * 1.7) * 0.35;
    h += sin(p.y * 2.3 * d - t * 1.3) * 0.25;
    h += sin((p.x + p.y) * 3.1 * d + t * 2.1) * 0.15;
    h += (snoise2(p * 1.2 * d + vec2(t * 0.8, -t * 0.6)) - 0.5) * 0.60;
    h += (snoise2(p * 3.7 * d - vec2(t * 1.1, t * 0.9) + 11.0) - 0.5) * 0.25;
    return h;
}

// Caustiques : deux couches de bruit "pincé" qui simulent la focalisation
// de la lumiere a travers la surface de l'eau.
float caustics(vec2 p, float t) {
    vec2 q = p * 1.6;
    float c = 0.0;
    c += pow(clamp(1.0 - abs(snoise2(q * 1.4 + vec2(t * 0.35, -t * 0.22))) * 2.0, 0.0, 1.0), 8.0);
    c += pow(clamp(1.0 - abs(snoise2(q * 3.2 - vec2(t * 0.27, t * 0.31) + 5.0)) * 2.0, 0.0, 1.0), 10.0);
    return clamp(c * 1.6, 0.0, 1.0);
}

vec3 calcWaterNormal(vec3 worldPos, float t, float dist) {
    float e = 0.06 + dist * 0.004;
    float hL = waveHeight(worldPos.xz - vec2(e, 0.0), t);
    float hR = waveHeight(worldPos.xz + vec2(e, 0.0), t);
    float hD = waveHeight(worldPos.xz - vec2(0.0, e), t);
    float hU = waveHeight(worldPos.xz + vec2(0.0, e), t);
    float strength = 2.2 / clamp(dist * 0.02 + 0.4, 0.4, 2.0);
    return normalize(vec3((hL - hR) * strength, 2.0 * e, (hD - hU) * strength));
}


/* RENDERTARGETS: 0 */

varying vec2 texcoord;

void main() {
    vec3 col = texture2D(colortex0, texcoord).rgb;
    float depth = texture2D(depthtex0, texcoord).r;
    if (depth >= 1.0) {
        gl_FragData[0] = vec4(col, 1.0);
        return;
    }
    vec4 gb1 = texture2D(colortex1, texcoord);
    vec4 gb2 = texture2D(colortex2, texcoord);
    vec4 gb3 = texture2D(colortex3, texcoord);
    vec3 data5 = texture2D(colortex5, texcoord).rgb;
    float mat = decodeMat(gb2.a);
    vec3 n = normalize(decodeNormal(gb2.rgb));
    vec2 lm = gb1.rg;
    float ssao = clamp(data5.r, 0.0, 1.0);
    float shadow = clamp(data5.g, 0.0, 1.0);
    float emiss = gb3.b;
    float dayF = worldDayFactor();
    vec3 sunDirW = normalize(mat3(gbufferModelViewInverse) * normalize(shadowLightPosition));
    vec3 lightCol = sunLightColor();
    float ndl = max(dot(n, sunDirW), 0.0);
    vec3 wp = screenToWorld(texcoord, depth);

    vec3 skyAmb = mix(vec3(0.060, 0.080, 0.150), vec3(0.30, 0.40, 0.62), dayF) * AMBIENT_INTENSITY;
    vec3 groundAmb = mix(vec3(0.030, 0.026, 0.022), vec3(0.10, 0.085, 0.065), dayF) * AMBIENT_INTENSITY;
    vec3 ambient = mix(groundAmb, skyAmb, n.y * 0.5 + 0.5) * (0.25 + 0.75 * lm.g) * max(ssao, 0.30) + vec3(0.04);
    vec3 blockLight = vec3(1.0, 0.52, 0.20) * (lm.r * lm.r * 1.6 + lm.r * 0.4) * TORCH_INTENSITY;
    if (FLICKER == 1) {
        blockLight *= mix(1.0, torchFlicker(wp, frameTime), lm.r);
    }
    vec3 direct = lightCol * ndl * shadow * max(smoothstep(0.0, 0.35, lm.g), 0.25);
    if (CLOUD_SHADOWS == 1) {
        float cn = fbm(wp.xz * 0.008 + vec2(frameTime * 0.010, frameTime * 0.003));
        float csh = mix(1.0, smoothstep(0.35, 0.75, cn), 0.65 * CLOUD_COVER);
        direct *= csh;
    }

    vec3 result;
    if (abs(mat - MAT_WATER) < 0.5) {
        vec3 refr = pow(max(col, vec3(0.0)), vec3(2.2));
        refr *= exp(-vec3(0.55, 0.22, 0.12) * gb1.b * 0.6);
        refr = mix(refr, vec3(0.015, 0.075, 0.13) * (0.25 + 0.75 * lm.g) * (0.4 + 0.6 * dayF),
                   clamp(gb1.b * 0.22, 0.0, 0.85));
        refr = mix(refr, vec3(0.75, 0.82, 0.88) * (0.25 + 0.75 * lm.g), clamp(gb1.a, 0.0, 1.0) * 0.85);
        result = refr;
        if (CAUSTICS == 1) {
            float ca = caustics(wp.xz, frameTime);
            result += vec3(0.35, 0.75, 0.85) * ca * lightCol * ndl * shadow * clamp(gb1.b * 0.6, 0.0, 1.0) * 0.9;
        }
    } else {
        vec3 albedo = pow(max(col, vec3(0.0)), vec3(2.2));
        result = albedo * (direct + ambient + blockLight * ssao);
        result += albedo * emiss * 4.0;
        if (SSS == 1 && gb1.a > 0.5) {
            float back = pow(max(dot(-sunDirW, n), 0.0), 1.5);
            result += albedo * back * lightCol * shadow * 0.7 * dayF;
        }
    }
    gl_FragData[0] = vec4(result, 1.0);
}
