#version 120

#include "/include/settings.glsl"
#include "/include/common.glsl"
#include "/include/textures.glsl"
#include "/include/noise.glsl"
#include "/include/post.glsl"

/* RENDERTARGETS: 0 */

uniform float centerDepthSmooth;

varying vec2 texcoord;

// Aberration chromatique radiale : les canaux R et B sont echantillonnes
// avec un leger decalage par rapport au centre de l'ecran.
vec3 sampleSceneCA(vec2 uv) {
    vec2 d = uv - 0.5;
    float r2 = dot(d, d);
    vec2 off = (abs(d) > 1e-5 ? d / max(length(d), 1e-5) : vec2(0.0)) * CHROMA * 0.0022 * (1.0 + r2 * 6.0);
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
    vec4 sc = gbufferProjection * vec4(normalize(sunPosition), 1.0);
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
