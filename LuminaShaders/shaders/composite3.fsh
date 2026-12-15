#version 120

#include "/settings.glsl"

// composite3 : prefiltrage du bloom (extraction des hautes lumieres)
uniform sampler2D colortex0;
uniform float viewWidth;
uniform float viewHeight;
uniform float frameTimeCounter;

varying vec2 texcoord;

void main(){
#if BLOOM == 1
    vec3 c = texture2D(colortex0, texcoord).rgb;
    vec3 bright = max(c - vec3(0.6), vec3(0.0)) / (1.0 - 0.6);
    // dithering temporel pour eviter le banding
    bright *= 0.9 + 0.1 * fract(sin(dot(gl_FragCoord.xy, vec2(12.9898, 78.233)) + frameTimeCounter) * 43758.5453);
    gl_FragData[0] = vec4(bright, 1.0);
#else
    gl_FragData[0] = vec4(0.0);
#endif
    /* DRAWBUFFERS:3 */
}
