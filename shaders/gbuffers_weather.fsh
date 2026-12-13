#version 120

#include "/include/settings.glsl"
#include "/include/common.glsl"
#include "/include/textures.glsl"

const int colortex0Format = RGBA16F;

/* RENDERTARGETS: 0,2,3 */

varying vec2 texcoord;
varying vec4 glcolor;

void main() {
    vec4 tex = texture2D(gtexture, texcoord);
    if (tex.a < 0.05) {
        discard;
    }
    vec3 streak = tex.rgb * glcolor.rgb * 1.6 + 0.25;

    gl_FragData[0] = vec4(streak, 1.0);
    gl_FragData[1] = vec4(encodeNormal(vec3(0.0, 1.0, 0.0)), encodeMat(MAT_CLOUD));
    gl_FragData[2] = vec4(0.0, 0.0, 1.0, 1.0);
}
