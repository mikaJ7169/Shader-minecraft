#version 120

#include "/settings.glsl"
#include "/lib/common.glsl"

uniform sampler2D texture;
varying vec2 texcoord;
varying vec3 worldPos;

void main(){
    vec4 color = texture2D(texture, texcoord) * gl_Color;
#if TORCH_FLICKER == 1
    // rend la flamme vivante dans les reflexions/bloom
    float f = torchFlicker(worldPos * 0.5);
    color.rgb *= mix(1.0, f, step(0.001, color.r - color.b));
#endif
    gl_FragData[0] = color;
}
