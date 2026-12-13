#version 120

#include "/include/settings.glsl"
#include "/include/common.glsl"
#include "/include/textures.glsl"
#include "/include/noise.glsl"
#include "/include/materials.glsl"

const int colortex0Format = RGBA16F;

/* RENDERTARGETS: 0,1,2,3,4 */

varying vec2 texcoord;
varying vec2 lmcoord;
varying vec4 glcolor;
varying vec3 normal;
varying vec3 viewPos;
varying vec3 worldPos;

void main() {
    vec4 raw = texture2D(gtexture, texcoord);

    // Parallaxe legere : la luminance de la texture sert de heightmap.
    vec2 puv = texcoord;
    if (PARALLAX > 0.0) {
        vec3 vd = normalize(viewPos);
        float h = luminance(raw.rgb);
        puv = clamp(texcoord - vd.xy * (h - 0.5) * PARALLAX / max(-vd.z, 0.25), 0.001, 0.999);
    }
    vec4 tex = texture2D(gtexture, puv);
    if (tex.a < 0.1) {
        discard;
    }
    vec3 albedo = tex.rgb * glcolor.rgb;
    float lum = luminance(tex.rgb);
    float emiss = smoothstep(0.82, 1.0, lmcoord.x) * smoothstep(0.28, 0.5, lum);
    if (isEmissiveBlock(blockEntityId)) {
        emiss = 1.0;
    }
    float wet = clamp(rainStrength * WETNESS, 0.0, 1.0);
    float metal = isMetalBlock(blockEntityId) ? 1.0 : 0.0;
    float translucent = isTranslucentBlock(blockEntityId) ? 1.0 : 0.0;
    float smooth = clamp(mix(0.06, 0.55, wet) + emiss * 0.2 + metal * 0.75, 0.0, 1.0);

    gl_FragData[0] = vec4(albedo, 1.0);
    gl_FragData[1] = vec4(lmcoord, 0.0, translucent);
    gl_FragData[2] = vec4(encodeNormal(normalize(normal)), encodeMat(MAT_TERRAIN));
    gl_FragData[3] = vec4(smooth, metal, emiss, wet);
    gl_FragData[4] = vec4(albedo, 1.0);
}
