#version 120

#include "/include/settings.glsl"
#include "/include/common.glsl"
#include "/include/textures.glsl"

const int colortex0Format = RGBA16F;

/* RENDERTARGETS: 0,4 */

varying vec2 texcoord;
varying vec4 glcolor;

void main() {
    vec4 tex = texture2D(gtexture, texcoord);
    if (tex.a < 0.05) {
        discard;
    }
    vec3 scene = texture2D(colortex0, texcoord).rgb;
    vec3 albedo = texture2D(colortex4, texcoord).rgb;
    vec3 crack = tex.rgb * glcolor.rgb;

    gl_FragData[0] = vec4(mix(scene, crack, tex.a * 0.55), 1.0);
    gl_FragData[1] = vec4(mix(albedo, crack, tex.a * 0.55), 1.0);
}
