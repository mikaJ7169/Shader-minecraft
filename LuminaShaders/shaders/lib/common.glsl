// LuminaShaders - utilitaires communs
uniform float frameTimeCounter;
uniform float rainStrength;
uniform int worldTime;

#define PI 3.14159265359
#define SUN_ILLUM vec3(1.0, 0.9, 0.75)
#define MOON_ILLUM vec3(0.08, 0.10, 0.16)

float hash12(vec2 p){
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}
float hash13(vec3 p){
    p = fract(p * 0.1031);
    p += dot(p, p.zyx + 31.32);
    return fract((p.x + p.y) * p.z);
}
vec2 hash22(vec2 p){
    vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.xx + p3.yz) * p3.zy);
}
float noise2D(vec2 p){
    vec2 i = floor(p); vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash12(i), b = hash12(i + vec2(1,0));
    float c = hash12(i + vec2(0,1)), d = hash12(i + vec2(1,1));
    return mix(mix(a,b,f.x), mix(c,d,f.x), f.y);
}
float noise3D(vec3 p){
    vec3 i = floor(p); vec3 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float n000 = hash13(i), n100 = hash13(i + vec3(1,0,0));
    float n010 = hash13(i + vec3(0,1,0)), n110 = hash13(i + vec3(1,1,0));
    float n001 = hash13(i + vec3(0,0,1)), n101 = hash13(i + vec3(1,0,1));
    float n011 = hash13(i + vec3(0,1,1)), n111 = hash13(i + vec3(1,1,1));
    return mix(mix(mix(n000,n100,f.x), mix(n010,n110,f.x), f.y),
               mix(mix(n001,n101,f.x), mix(n011,n111,f.x), f.y), f.z);
}

float luminance(vec3 c){ return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

// heure normalisee [0,1) sur le cycle
float dayFactor(){
    return clamp(sin(float(worldTime) / 24000.0 * 2.0 * PI - PI / 2.0) * 2.0 + 0.5, 0.0, 1.0);
}
float sunsetFactor(){
    float t = fract(float(worldTime) / 24000.0);
    float d = min(abs(t - 0.0), abs(t - 0.5));
    return clamp(1.0 - d / 0.04, 0.0, 1.0);
}

vec3 skyColor(vec3 dir, float rain){
    float day = dayFactor();
    float sunset = sunsetFactor();
    float up = max(dir.y, 0.0);
    vec3 zenithDay   = mix(vec3(0.16,0.34,0.68), vec3(0.25,0.28,0.34), rain);
    vec3 horizonDay  = mix(vec3(0.62,0.76,0.92), vec3(0.55,0.55,0.58), rain);
    vec3 zenithNight  = vec3(0.010,0.014,0.030);
    vec3 horizonNight = vec3(0.030,0.040,0.070);
    vec3 sunsetH = vec3(0.95,0.48,0.22);
    vec3 zen = mix(zenithNight, zenithDay, day);
    vec3 hor = mix(horizonNight, horizonDay, day);
    hor = mix(hor, sunsetH, sunset * (1.0 - rain * 0.8));
    return mix(hor, zen, pow(up, 0.6));
}

vec3 lightColor(){
    float day = dayFactor();
    float sunset = sunsetFactor();
    vec3 sun = mix(vec3(1.0,0.45,0.15), SUN_ILLUM, clamp(day * 1.5 - sunset, 0.0, 1.0));
    sun = mix(sun, vec3(0.35,0.38,0.45), rainStrength * 0.8);
    vec3 moon = MOON_ILLUM * (1.0 - rainStrength * 0.7);
    return mix(moon, sun, day);
}

// flicker organique pour torches/feu
float torchFlicker(vec3 pos){
#if TORCH_FLICKER == 1
    float t = frameTimeCounter * 10.0;
    float n = noise3D(pos * 0.7 + vec3(t * 0.35, t * 0.21, -t * 0.17));
    float n2 = noise3D(pos * 2.3 + vec3(-t * 0.12, t * 0.43, t * 0.29));
    return 0.82 + 0.30 * n + 0.12 * n2;
#else
    return 1.0;
#endif
}

vec3 fogColor(vec3 dir, float dist, float transmittance){
    vec3 f = skyColor(dir, rainStrength);
    return f * (1.0 - transmittance);
}

// ACES tonemap
vec3 tonemapACES(vec3 x){
    const float a = 2.51, b = 0.03, c = 2.43, d = 0.59, e = 0.14;
    return clamp((x * (a * x + b)) / (x * (c * x + d) + e), 0.0, 1.0);
}
