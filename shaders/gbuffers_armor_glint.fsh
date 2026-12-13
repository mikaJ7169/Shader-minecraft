#version 120

#include "/include/settings.glsl"
#include "/include/common.glsl"
#include "/include/textures.glsl"

const int colortex0Format = RGBA16F;

/* RENDERTARGETS: 0 */

varying vec2 texcoord;
varying vec4 glcolor;

void main() {
    vec4 tex = texture2D(gtexture, texcoord);
    vec3 scene = texture2D(colortex0, texcoord).rgb;
    gl_FragData[0] = vec4(scene + tex.rgb * tex.a * glcolor.rgb * 0.8, 1.0);
}
