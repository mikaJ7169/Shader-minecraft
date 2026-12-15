#version 120
#extension GL_ARB_shader_texture_lod : enable

#include "/settings.glsl"
#include "/lib/common.glsl"

const int RMG = 0;
const int noiseTextureResolution = 128;

uniform sampler2D texture;
uniform sampler2D normals;
uniform sampler2D specular;
uniform sampler2D lightmap;
uniform sampler2D noisetex;
uniform sampler2D shadowtex0;
uniform sampler2D shadowtex1;
uniform sampler2D shadowcolor0;
uniform mat4 shadowProjection;
uniform mat4 shadowModelView;
uniform mat4 gbufferProjection;
uniform mat4 gbufferModelView;
uniform mat4 gbufferModelViewInverse;
uniform vec3 sunPosition;
uniform vec3 shadowLightPosition;
uniform vec3 cameraPosition;
uniform vec3 upPosition;
uniform float viewWidth;
uniform float viewHeight;

varying vec2 texcoord;
varying vec2 lmcoord;
varying vec4 color;
varying vec3 viewPos;
varying vec3 normal;
varying vec3 worldNormal;
varying vec3 worldPosV;
varying vec3 tangent;
varying vec3 binormal;
varying vec3 worldTangent;
varying vec4 vTexCoordAtlas;

const int shadowMapResolution = 2048; // [512 1024 2048 4096]
#define SHADOW_MAPBIAS 0.0012

vec3 sampleShadow(vec3 pos){
    return texture2D(shadowcolor0, pos.xy).rgb;
}
float shadowDepth(vec3 pos, sampler2D st){
    return texture2D(st, pos.xy).z;
}

// PCF rotatif + estimation de penombre (taille apparente de la source)
float softShadow(vec3 shadowScreenPos){
#if SHADOW_FILTER == 1
    float penumbra = SHADOW_SOFTNESS;
    // penombre estimee : plus l'occlusion est loin, plus l'ombre est floue
    float dBlocker = shadowDepth(shadowScreenPos, shadowtex0);
    float dReceiver = shadowScreenPos.z;
    if (dBlocker < 1.0 && dReceiver > dBlocker) {
        penumbra = clamp((dReceiver - dBlocker) * SHADOW_SOFTNESS * 24.0, SHADOW_SOFTNESS * 0.5, 6.0);
    }
    float sum = 0.0;
    float angle = hash12(gl_FragCoord.xy) * 2.0 * PI;
    float ca = cos(angle), sa = sin(angle);
    mat2 rot = mat2(ca, -sa, sa, ca);
    for (int i = 0; i < 8; i++) {
        vec2 offs = rot * (hash22(vec2(float(i), angle)) - 0.5) * penumbra * (2.0 / float(shadowMapResolution));
        vec2 uv = shadowScreenPos.xy + offs;
        sum += step(shadowScreenPos.z - SHADOW_MAPBIAS, texture2D(shadowtex1, uv).z);
    }
    return sum / 8.0;
#else
    return step(shadowScreenPos.z - SHADOW_MAPBIAS, texture2D(shadowtex1, shadowScreenPos.xy).z);
#endif
}

// POM : parallax occlusion dans les bornes du carreau atlas (heightmap labPBR via resource pack)
vec2 parallax(vec2 uv, vec3 viewDirTS, vec2 halfTile){
    #if POM == 1
    float h0 = texture2D(normals, uv).a; // hauteur labPBR
    if (h0 <= 0.0) return uv;             // pas de heightmap -> pas de POM
    vec2 tileMin = uv - halfTile;
    vec2 tileMax = uv + halfTile;
    viewDirTS.z = abs(viewDirTS.z) + 0.05;
    vec2 deltaUV = -viewDirTS.xy / viewDirTS.z * (POM_DEPTH / 64.0) * 0.02;
    vec2 cUV = uv;
    float stepSize = 1.0 / float(POM_SAMPLES);
    float prevH = h0;
    vec2 prevUV = uv;
    for (int i = 0; i < POM_SAMPLES; i++) {
        cUV += deltaUV * stepSize * 8.0;
        if (any(lessThan(cUV, tileMin)) || any(greaterThan(cUV, tileMax))) { cUV = uv; break; }
        float h = texture2D(normals, cUV).a;
        float layer = 1.0 - float(i + 1) * stepSize;
        if (h < layer) { // intersection : interpolation lineaire
            float w = (layer - h) / ((layer - h) + (prevH - (1.0 - float(i) * stepSize)) + 1e-6);
            cUV = mix(cUV, prevUV, clamp(w, 0.0, 1.0));
            break;
        }
        prevH = h; prevUV = cUV;
    }
    return cUV;
    #else
    return uv;
    #endif
}

void main(){
    vec2 uv = texcoord;

    // POM (les textures hauteur peuvent venir d'un resource pack via _n)
    mat3 tbn = mat3(tangent, binormal, normal);
    vec3 viewDirTS = normalize(vec3(dot(-viewPos, tangent), dot(-viewPos, binormal), dot(-viewPos, normal)));
    #if POM == 1
    uv = parallax(uv, viewDirTS, vTexCoordAtlas.zw);
    #endif

    vec4 albedo = texture2D(texture, uv) * color;
    if (albedo.a < 0.1) discard;
    vec3 albedoLin = pow(albedo.rgb, vec3(2.2));

    // --- PBR : labPBR si resource pack, sinon approximation par teinte ---
    float rough, metal; float emissive = 0.0;
    vec3 specTex = texture2D(specular, uv).rgb;
    if (specTex.r > 0.0 || specTex.g > 0.0 || specTex.b > 0.0) {
        rough = clamp(1.0 - specTex.r, 0.05, 1.0);   // labPBR: r = smoothness
        metal = specTex.g;                            // labPBR: g = metalness/F0
        emissive = texture2D(specular, uv).a;         // labPBR: a = emissive
    } else {
        #if ROUGHNESS_OVERRIDE >= 0.0
        rough = ROUGHNESS_OVERRIDE;
        #else
        rough = clamp(1.0 - luminance(albedoLin.rgb) * 0.35 - albedoLin.g * 0.15, 0.08, 0.95);
        #endif
        #if METALLIC_OVERRIDE >= 0.0
        metal = METALLIC_OVERRIDE;
        #else
        metal = 0.0;
        #endif
    }
    // l'or / le fer ont de l'eclat : propage la teinte pour le speculaire
    vec3 f0 = mix(vec3(0.04), albedoLin.rgb, metal);

    // --- eclairage omni ---
    float day = dayFactor();
    vec3 sunCol = lightColor();
    vec3 torchCol = vec3(1.0, 0.55, 0.22);

    // position ecran -> shadow map
    vec3 shadowScreenPos;
    {
        vec3 feetPos = (gbufferModelViewInverse * vec4(viewPos, 1.0)).xyz;
        vec4 shadowView = shadowModelView * vec4(feetPos, 1.0);
        vec4 sp = shadowProjection * shadowView;
        shadowScreenPos = sp.xyz;
        shadowScreenPos = shadowScreenPos * 0.5 + 0.5;
    }
    float shadow = softShadow(shadowScreenPos);

    // --- SSS approxime : la lumiere traverse les feuilles/neige ---
    float sss = 0.0;
#if SSS == 1
    if (worldNormal.y > 0.9) sss = 0.0; // surfaces top
    float backLight = clamp(dot(normalize(sunPosition), -normal), 0.0, 1.0);
    sss = backLight * (1.0 - luminance(albedoLin)) * 0.35 * day * (1.0 - shadow * 0.6);
    sss *= 1.0 - rainStrength * 0.5;
#endif

    float skyAccess = lmcoord.y;
    float torchAccess = lmcoord.x;
    vec3 ambient = mix(vec3(0.03,0.04,0.06), skyColor(worldNormal, rainStrength), skyAccess * 0.9);
    vec3 torchLight = torchCol * pow(torchAccess, 2.0) * 4.0;
#if TORCH_FLICKER == 1
    torchLight *= torchFlicker(worldPosV * 0.25);
#endif

    vec3 lightDir = normalize(shadowLightPosition);
    float NdotL = clamp(dot(normal, lightDir), 0.0, 1.0);
    vec3 direct = sunCol * NdotL * shadow * 3.0;

    // speculaire GGX leger (metal lisse = eclat net, pierre = doux)
    vec3 viewDir = normalize(-viewPos);
    vec3 halfV = normalize(lightDir + viewDir);
    float NdotH = clamp(dot(normal, halfV), 0.0, 1.0);
    float a = rough * rough;
    float denom = NdotH * NdotH * (a * a - 1.0) + 1.0;
    float D = (a * a) / (PI * denom * denom);
    vec3 spec = f0 * D * NdotL * shadow * 0.25;

    vec3 result = albedoLin * (ambient + torchLight + direct) + spec * (1.0 - rough * 0.5) + albedoLin * sss * sunCol;

    // surfaces emissives (lave, feu, glowstone) : eclat naturel pour le bloom
    result += albedoLin * emissive * 4.0;

    // humidite sous la pluie : blocs exposes plus sombres et plus lisses
    float wet = rainStrength * clamp(worldNormal.y, 0.0, 1.0) * skyAccess;
    result *= mix(1.0, 0.85, wet);

    gl_FragData[0] = vec4(pow(result, vec3(1.0 / 2.2)), albedo.a);
    /* DRAWBUFFERS:0 */
}
