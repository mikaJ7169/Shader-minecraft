#version 120

#include "/settings.glsl"
#include "/lib/common.glsl"

varying vec4 color;
varying vec3 viewDir;

void main(){
    // ciel procedural vivant : degrade, crepuscule, pluie
    vec3 dir = normalize(viewDir);
    vec3 sky = skyColor(dir, rainStrength);

    // etoiles la nuit
    float day = dayFactor();
    if (dir.y > 0.0 && day < 0.3 && rainStrength < 0.5) {
        float starNoise = hash13(floor(dir * 180.0));
        float star = step(0.9985, starNoise) * (1.0 - rainStrength * 2.0);
        star *= 0.5 + 0.5 * sin(frameTimeCounter * 2.0 + starNoise * 40.0);
        sky += vec3(star) * (1.0 - day * 4.0) * 0.8;
    }

    gl_FragData[0] = vec4(sky, 1.0);
    /* DRAWBUFFERS:0 */
}
