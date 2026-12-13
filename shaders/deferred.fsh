#version 120

#include "/include/settings.glsl"
#include "/include/common.glsl"
#include "/include/textures.glsl"

const int colortex0Format = RGBA16F;

/* RENDERTARGETS: 0 */

varying vec2 texcoord;

void main() {
    gl_FragData[0] = vec4(texture2D(colortex0, texcoord).rgb, 1.0);
}
