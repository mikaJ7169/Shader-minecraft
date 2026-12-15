#version 120

#include "/settings.glsl"
#include "/lib/common.glsl"

uniform sampler2D texture;
uniform sampler2D lightmap;
uniform sampler2D shadowtex1;
uniform mat4 shadowProjection;
uniform mat4 shadowModelView;
uniform mat4 gbufferModelViewInverse;
uniform vec3 shadowLightPosition;

varying vec2 texcoord;
varying vec2 lmcoord;
varying vec4 color;
varying vec3 viewPos;
varying vec3 normal;

void main(){
    vec4 albedo = texture2D(texture, texcoord) * color;
    if (albedo.a < 0.1) discard;
    vec3 albedoLin = pow(albedo.rgb, vec3(2.2));

    // ombres portees dynamiques des mobs/joueur via la shadow map
    float shadow = 1.0;
    {
        vec3 feetPos = (gbufferModelViewInverse * vec4(viewPos, 1.0)).xyz;
        vec4 sp = shadowProjection * (shadowModelView * vec4(feetPos, 1.0));
        vec3 ssp = sp.xyz * 0.5 + 0.5;
        shadow = step(ssp.z - 0.0012, texture2D(shadowtex1, ssp.xy).z);
    }

    vec3 sunCol = lightColor();
    vec3 lightDir = normalize(shadowLightPosition);
    float NdotL = clamp(dot(normal, lightDir), 0.0, 1.0);
    vec3 ambient = mix(vec3(0.03,0.04,0.06), skyColor(normal, rainStrength), lmcoord.y * 0.9);
    vec3 torch = vec3(1.0, 0.55, 0.22) * pow(lmcoord.x, 2.0) * 4.0;
#if TORCH_FLICKER == 1
    torch *= torchFlicker(viewPos * 0.5);
#endif
    vec3 direct = sunCol * NdotL * shadow * 3.0;

    vec3 result = albedoLin * (ambient + torch + direct);
    gl_FragData[0] = vec4(pow(result, vec3(1.0 / 2.2)), albedo.a);
    /* DRAWBUFFERS:0 */
}
