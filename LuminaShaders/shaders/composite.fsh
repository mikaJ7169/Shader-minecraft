#version 120

#include "/settings.glsl"
#include "/lib/common.glsl"

// composite : anti-aliasing temporel (TAA)
uniform sampler2D colortex0;
uniform sampler2D colortex5;
uniform sampler2D depthtex0;
uniform float viewWidth;
uniform float viewHeight;
uniform float frame;

varying vec2 texcoord;

void main(){
#if TAA == 1
    vec2 px = 1.0 / vec2(viewWidth, viewHeight);

    vec3 curr = texture2D(colortex0, texcoord).rgb;
    vec3 hist = texture2D(colortex5, texcoord).rgb;

    // clamp de l'historique au voisinage (evite le ghosting)
    vec3 nMin = vec3(1e9), nMax = vec3(-1e9);
    for (int x = -1; x <= 1; x++) {
        for (int y = -1; y <= 1; y++) {
            vec3 c = texture2D(colortex0, texcoord + vec2(x, y) * px).rgb;
            nMin = min(nMin, c); nMax = max(nMax, c);
        }
    }
    hist = clamp(hist, nMin, nMax);

    // pixels ou le mouvement est fort (bords) : favoriser le present
    float blend = 0.10;
    float d = texture2D(depthtex0, texcoord).r;
    if (d > 0.999) blend = 0.25; // ciel : historique plus stable
    vec3 result = mix(curr, hist, blend);
    gl_FragData[0] = vec4(result, 1.0);
    gl_FragData[1] = vec4(result, 1.0);
    /* DRAWBUFFERS:05 */
#else
    gl_FragData[0] = vec4(texture2D(colortex0, texcoord).rgb, 1.0);
    /* DRAWBUFFERS:0 */
#endif
}
