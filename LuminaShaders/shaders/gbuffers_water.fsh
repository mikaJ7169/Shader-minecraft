#version 120

#include "/settings.glsl"
#include "/lib/common.glsl"

uniform sampler2D texture;
uniform sampler2D lightmap;
uniform vec3 cameraPosition;

varying vec2 texcoord;
varying vec2 lmcoord;
varying vec4 color;
varying vec3 viewPos;
varying vec3 normal;
varying vec3 worldPos;

void main(){
    vec4 albedo = texture2D(texture, texcoord) * color;
    vec3 albedoLin = pow(albedo.rgb, vec3(2.2));

    // normales de surface animees par le vent
    float t = frameTimeCounter * WATER_SPEED;
    float nx = noise2D(worldPos.xz * 1.2 + vec2(t * 0.8, t * 0.4)) - 0.5;
    float nz = noise2D(worldPos.xz * 1.2 - vec2(t * 0.5, t * 0.9)) - 0.5;
    float ripple = 0.12 + rainStrength * 0.18;
    vec3 n = normalize(normal + vec3(nx, 0.0, nz) * ripple * 2.0);

    vec3 ambient = mix(vec3(0.03,0.04,0.06), skyColor(n, rainStrength), lmcoord.y * 0.9);
    float day = dayFactor();
    vec3 result = albedoLin * ambient * 1.5;

    // transparence variant avec la profondeur (les composites affinent)
    gl_FragData[0] = vec4(pow(result, vec3(1.0 / 2.2)), albedo.a);
    /* DRAWBUFFERS:0 */
}
