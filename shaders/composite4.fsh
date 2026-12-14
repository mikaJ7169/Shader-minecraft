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

/* ===== include/ssr.glsl ===== */
// ============================================================
//  Reflets screen-space : raymarch dans l'espace vue contre
//  depthtex0, lecture de la couleur ecran au point d'impact.
//  A inclure apres common.glsl et settings.glsl.
// ============================================================

vec3 ssrTrace(vec2 uv, vec3 viewPos, vec3 reflDirView, out float hitMask) {
    hitMask = 0.0;
    if (reflDirView.z > -0.02) {
        return vec3(0.0);
    }
    float stepLen = max(0.06, -viewPos.z * 0.015);
    vec3 pos = viewPos;
    for (int i = 0; i < SSR_STEPS; i++) {
        pos += reflDirView * stepLen;
        stepLen *= 1.07;
        float rayZ = -pos.z;
        if (rayZ > 80.0) {
            break;
        }
        vec4 clip = gbufferProjection * vec4(pos, 1.0);
        vec3 ndc = clip.xyz / clip.w;
        vec2 suv = ndc.xy * 0.5 + 0.5;
        if (suv.x < 0.0 || suv.x > 1.0 || suv.y < 0.0 || suv.y > 1.0) {
            break;
        }
        float sceneZ = linearizeDepth(texture2D(depthtex0, suv).r);
        if (rayZ > sceneZ && rayZ - sceneZ < SSR_THICKNESS) {
            float edge = smoothstep(0.0, 0.08, suv.x) * smoothstep(1.0, 0.92, suv.x)
                       * smoothstep(0.0, 0.08, suv.y) * smoothstep(1.0, 0.92, suv.y);
            hitMask = edge;
            return texture2D(colortex0, suv).rgb;
        }
    }
    return vec3(0.0);
}

/* ===== include/sky.glsl ===== */
// ============================================================
//  Ciel : degrade atmospherique, diffusion autour du soleil,
//  lune, etoiles, brume d'horizon.
//  A inclure apres common.glsl, noise.glsl et settings.glsl.
// ============================================================

vec3 auroraLayer(vec3 dir, float nightF) {
    if (nightF <= 0.02 || dir.y < 0.02) {
        return vec3(0.0);
    }
    float az = atan(dir.x, dir.z);
    float band = fbm(vec2(az * 2.2 + frameTime * 0.02, dir.y * 6.0 - frameTime * 0.015));
    float curtain = smoothstep(0.45, 0.75, band) * smoothstep(0.02, 0.12, dir.y) * smoothstep(0.85, 0.35, dir.y);
    float wave = 0.75 + 0.25 * sin(dir.y * 40.0 + az * 6.0 + frameTime * 0.8);
    vec3 col = mix(vec3(0.05, 0.9, 0.35), vec3(0.45, 0.25, 0.95), clamp(dir.y * 2.2, 0.0, 1.0));
    return col * curtain * wave * nightF * float(AURORA) * 0.55;
}

vec3 skyColorAt(vec3 dir, vec3 sunDir, float dayF) {
    float h = clamp(dir.y, 0.0, 1.0);
    vec3 zenith = mix(vec3(0.004, 0.008, 0.020), vec3(0.10, 0.32, 0.72), dayF);
    vec3 horizon = mix(vec3(0.020, 0.030, 0.060), vec3(0.62, 0.74, 0.92), dayF);
    vec3 col = mix(horizon, zenith, pow(h, 0.55));
    float s = max(dot(dir, sunDir), 0.0);
    col += vec3(1.0, 0.75, 0.45) * pow(s, 700.0) * 3.0 * dayF;
    col += vec3(1.0, 0.62, 0.32) * pow(s, 24.0) * 0.35 * dayF;
    col += vec3(0.85, 0.55, 0.35) * pow(s, 3.0) * 0.10 * dayF;
    col = mix(col, vec3(0.55, 0.62, 0.75) * (0.15 + 0.85 * dayF), pow(1.0 - h, 8.0) * 0.8);
    // bande orangée du coucher/lever de soleil
    float se = clamp(sunDir.y, 0.0, 1.0);
    float sunset = pow(1.0 - se, 3.0) * dayF;
    col = mix(col, vec3(0.98, 0.48, 0.20) * (0.30 + 0.70 * dayF), sunset * pow(1.0 - h, 2.5) * 0.55);
    col += auroraLayer(dir, 1.0 - dayF);
    return col;
}

vec3 starLayer(vec3 dir, float intensity) {
    if (intensity <= 0.0 || dir.y <= 0.0) {
        return vec3(0.0);
    }
    vec2 uv = vec2(atan(dir.x, dir.z), asin(clamp(dir.y, -1.0, 1.0))) * 55.0;
    vec2 cell = floor(uv);
    vec2 f = fract(uv) - 0.5;
    float h = hash12(cell);
    vec3 col = vec3(0.0);
    if (h > 0.996) {
        vec2 sp = hash22(cell) - 0.5;
        float d = length(f - sp);
        float tw = 0.6 + 0.4 * sin(frameTime * 2.0 + h * 80.0);
        col = vec3(0.85, 0.90, 1.0) * smoothstep(0.10, 0.0, d) * tw * (h - 0.996) * 250.0;
    }
    return col * intensity;
}

vec3 moonLayer(vec3 dir, vec3 moonDir, float nightF) {
    float d = dot(dir, moonDir);
    float disc = smoothstep(0.99965, 0.99985, d);
    float maria = fbm(vec2(atan(dir.x, dir.z), dir.y) * 30.0);
    vec3 col = vec3(0.85, 0.88, 0.95) * disc * (0.55 + 0.45 * maria) * 1.5;
    col += vec3(0.5, 0.55, 0.7) * pow(max(d, 0.0), 900.0) * 0.4;
    col += vec3(0.35, 0.42, 0.60) * pow(max(d, 0.0), 60.0) * 0.10; // halo lunaire
    return col * nightF;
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
    vec4 gb2 = texture2D(colortex2, texcoord);
    vec4 gb3 = texture2D(colortex3, texcoord);
    vec3 data5 = texture2D(colortex5, texcoord).rgb;
    float mat = decodeMat(gb2.a);
    float smooth = gb3.r;
    float metal = gb3.g;
    if (smooth < 0.04 && metal < 0.5 && abs(mat - MAT_WATER) > 0.5) {
        gl_FragData[0] = vec4(col, 1.0);
        return;
    }
    vec3 n = normalize(decodeNormal(gb2.rgb) + vec3(1e-6));
    vec3 wp = screenToWorld(texcoord, depth);
    vec3 v = normalize(cameraPosition - wp);
    vec3 vp = screenToView(texcoord, depth);
    vec3 nView = normalize(mat3(gbufferModelView) * n);
    vec3 rView = reflect(normalize(vp), nView);

    float hit = 0.0;
    vec3 refl = ssrTrace(texcoord, vp, rView, hit);
    float dayF = worldDayFactor();
    if (hit < 0.5) {
        vec3 rW = normalize(viewToWorldDir(rView));
        refl = skyColorAt(rW, normalize(sunPosition), dayF) * (0.35 + 0.65 * dayF);
    }

    vec3 albedo = pow(max(texture2D(colortex4, texcoord).rgb, vec3(0.0)), vec3(2.2));
    vec3 f0 = mix(vec3(0.04), albedo, metal);
    float rough = clamp(1.0 - smooth, 0.03, 1.0);
    vec3 sunDirW = normalize(mat3(gbufferModelViewInverse) * normalize(shadowLightPosition));
    float ndl = max(dot(n, sunDirW), 0.0);
    vec3 F = fresnelSchlick(max(dot(n, v), 0.0), f0);
    vec3 lightCol = sunLightColor();
    float strength = abs(mat - MAT_WATER) < 0.5 ? 1.0 : max(smooth * 0.8, metal);

    col += refl * F * strength;
    col += specularGGX(n, v, sunDirW, f0, rough) * lightCol * ndl * clamp(data5.g, 0.0, 1.0) * 4.0;
    gl_FragData[0] = vec4(col, 1.0);
}
