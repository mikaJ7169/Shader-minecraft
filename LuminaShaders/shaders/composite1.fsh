#version 120

#include "/settings.glsl"
#include "/lib/common.glsl"

// composite1 : SSAO + rayons volumetriques + brouillard + particules ambiantes + aurores + eclair
uniform sampler2D colortex0;
uniform sampler2D depthtex0;
uniform sampler2D depthtex1;
uniform sampler2D noisetex;
uniform sampler2D shadowtex0;
uniform mat4 gbufferProjection;
uniform mat4 gbufferProjectionInverse;
uniform mat4 gbufferModelViewInverse;
uniform mat4 gbufferModelView;
uniform mat4 shadowProjection;
uniform mat4 shadowModelView;
uniform vec3 sunPosition;
uniform vec3 shadowLightPosition;
uniform vec3 cameraPosition;
uniform float viewWidth;
uniform float viewHeight;
uniform float far;
uniform int worldDay;

varying vec2 texcoord;

vec3 screenToView(vec2 uv, float depth){
    vec4 ndc = vec4(uv * 2.0 - 1.0, depth * 2.0 - 1.0, 1.0);
    vec4 view = gbufferProjectionInverse * ndc;
    return view.xyz / view.w;
}

// --- SSAO : creuse les recoins, jonctions de blocs et grottes ---
vec3 applySSAO(vec3 color, vec3 viewPos, vec3 normal, vec2 uv){
#if SSAO == 1
    float occ = 0.0;
    float radius = 0.6;
    vec2 rot = texture2D(noisetex, uv * viewWidth / 128.0).xy * 2.0 * PI;
    float ca = cos(rot.x), sa = sin(rot.x);
    mat2 r = mat2(ca, -sa, sa, ca);
    for (int i = 0; i < SSAO_SAMPLES; i++) {
        float a = (float(i) + hash12(vec2(float(i), uv.x * uv.y))) / float(SSAO_SAMPLES) * 2.0 * PI;
        vec2 offs = r * vec2(cos(a), sin(a)) * radius * (hash12(uv + float(i)) * 0.7 + 0.3) / vec2(viewWidth, viewHeight);
        vec3 sp = screenToView(uv + offs, texture2D(depthtex0, uv + offs).r);
        vec3 dir = sp - viewPos;
        float len = length(dir);
        float nd = dot(normalize(dir), normal);
        occ += clamp(nd * (radius - len) / radius, 0.0, 1.0);
    }
    occ = 1.0 - clamp(occ / float(SSAO_SAMPLES) * 1.6, 0.0, 1.0);
    color *= mix(1.0, occ, 0.55);
#endif
    return color;
}

// --- rayons de soleil volumetriques (god rays) via shadow map radial ---
vec3 godRays(vec3 color, vec2 uv, float depth){
#if GOD_RAYS == 1
    if (depth < 1.0 && dot(normalize(shadowLightPosition), vec3(0,0,1)) <= 0.0) return color; // source derriere
    // projection ecran de la source lumineuse
    vec3 lp = normalize(shadowLightPosition);
    vec4 clip = gbufferProjection * vec4(lp * 0.5, 1.0);
    vec2 sunUV = clip.xy / clip.w * 0.5 + 0.5;

    float dither = hash12(gl_FragCoord.xy);
    float intensity = 0.0;
    float day = dayFactor();
    float sunset = sunsetFactor();
    vec3 tint = mix(vec3(1.0, 0.55, 0.28), vec3(1.0, 0.92, 0.75), clamp(day - sunset, 0.0, 1.0));
    tint = mix(tint, vec3(0.4, 0.42, 0.5), rainStrength * 0.85);
    // sous la pluie : rayons diffus affaiblis ; traversent les feuilles via shadowtex1 (sans translucides)
    vec2 delta = (sunUV - uv) / float(GOD_RAY_SAMPLES);
    vec2 sUV = uv + delta * dither;
    for (int i = 0; i < GOD_RAY_SAMPLES; i++) {
        sUV += delta;
        float s = texture2D(shadowtex0, sUV).z;
        intensity += step(0.9999, s);
        // nuages : attenuation aleatoire lente
        intensity *= 1.0 - noise2D(sUV * 6.0 + frameTimeCounter * 0.05) * rainStrength * 0.5;
    }
    intensity /= float(GOD_RAY_SAMPLES);
    // intensite varie avec l'heure : faible matin/soir, vive au zenith
    intensity *= mix(0.25, 0.9, day) + sunset * 0.6;
    intensity *= (1.0 - rainStrength * 0.7);
    color += tint * intensity * 0.35 * step(0.0, lp.z + 0.05);
#endif
    return color;
}

void main(){
    vec2 uv = texcoord;
    float depth = texture2D(depthtex0, uv).r;
    vec3 color = texture2D(colortex0, uv).rgb;

    vec3 viewPos = screenToView(uv, depth);
    vec3 worldDir = mat3(gbufferModelViewInverse) * normalize(viewPos);

    // normale reconstruite
    vec3 v1 = screenToView(uv + vec2(1.0 / viewWidth, 0.0), texture2D(depthtex0, uv + vec2(1.0 / viewWidth, 0.0)).r);
    vec3 v2 = screenToView(uv + vec2(0.0, 1.0 / viewHeight), texture2D(depthtex0, uv + vec2(0.0, 1.0 / viewHeight)).r);
    vec3 normal = normalize(cross(v1 - viewPos, v2 - viewPos));

    if (depth < 1.0) {
        color = applySSAO(color, viewPos, normal, uv);
    }

    // brouillard de distance avec profondeur
    {
        float dist = length(viewPos);
        float fogStart = 0.02 * far;
        float density = FOG_DENSITY * (1.0 + rainStrength * 1.5);
        float f = 1.0 - exp(-max(dist - fogStart, 0.0) * 0.0008 * density);
        vec3 fogCol = skyColor(worldDir, rainStrength);
        color = mix(color, fogCol, clamp(f, 0.0, 0.95));
    }

    color = godRays(color, uv, depth);
    // eclair d'orage : illumination globale temporaire
#if LIGHTNING_LIGHT == 1
    float flash = step(0.5, hash12(vec2(float(worldDay * 1000 + int(frameTimeCounter * 20.0)), 7.0)));
    flash *= rainStrength * step(0.85, rainStrength) * step(0.5, noise2D(vec2(frameTimeCounter * 3.0, 3.7)));
    color += vec3(0.75, 0.8, 1.0) * flash * 0.35;
#endif

    // particules ambiantes : poussiere dans la lumiere, lucioles la nuit
#if AMBIENT_PARTICLES == 1
    if (depth > 0.999) {
        float day = dayFactor();
        // aurores boreales la nuit (visibles vers le nord/horizon)
#if AURORA == 1
        if (day < 0.25 && rainStrength < 0.3 && worldDir.y > 0.05) {
            float t = frameTimeCounter * 0.06;
            float band = noise2D(vec2(worldDir.x * 3.0 + t, worldDir.y * 6.0 - t));
            float curtain = smoothstep(0.45, 0.9, band) * smoothstep(0.6, 0.15, abs(worldDir.y - 0.45));
            vec3 auroraCol = mix(vec3(0.1, 0.9, 0.4), vec3(0.4, 0.2, 0.9), noise2D(vec2(worldDir.x * 2.0 - t, t)));
            color += auroraCol * curtain * 0.25 * (1.0 - day * 4.0);
        }
#endif
    } else {
        float day = dayFactor();
        vec3 wpos = cameraPosition + worldDir * length(viewPos);
        // poussiere en suspension dans les rayons
        float dust = noise3D(wpos * 0.4 + frameTimeCounter * 0.05);
        dust = smoothstep(0.75, 1.0, dust);
        color += vec3(1.0, 0.9, 0.7) * dust * 0.04 * dayFactor();
        // lucioles la nuit
        if (day < 0.2 && rainStrength < 0.3) {
            float firefly = noise3D(floor(wpos * 0.25) + vec3(0.0, frameTimeCounter * 0.3, 0.0));
            float blink = pow(max(sin(frameTimeCounter * 3.0 + firefly * 40.0), 0.0), 4.0);
            color += vec3(0.9, 0.85, 0.2) * step(0.985, firefly) * blink * 0.6;
        }
    }
#endif

    gl_FragData[0] = vec4(color, 1.0);
    /* DRAWBUFFERS:0 */
}
