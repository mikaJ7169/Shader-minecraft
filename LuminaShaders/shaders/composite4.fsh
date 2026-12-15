#version 120

#include "/settings.glsl"

// composite4 : flou horizontal du bloom
uniform sampler2D colortex3;
uniform float viewWidth;
uniform float viewHeight;

varying vec2 texcoord;

void main(){
#if BLOOM == 1
    vec2 px = vec2(4.0 / viewWidth, 4.0 / viewHeight);
    vec3 sum = vec3(0.0);
    float wsum = 0.0;
    for (int i = -6; i <= 6; i++) {
        float w = exp(-float(i * i) / 18.0);
        sum += texture2D(colortex3, texcoord + vec2(px.x * float(i), 0.0)).rgb * w;
        wsum += w;
    }
    gl_FragData[0] = vec4(sum / wsum, 1.0);
#else
    gl_FragData[0] = vec4(0.0);
#endif
    /* DRAWBUFFERS:3 */
}
