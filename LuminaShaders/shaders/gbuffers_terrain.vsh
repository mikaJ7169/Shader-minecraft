#version 120
#extension GL_ARB_shader_texture_lod : enable

#include "/settings.glsl"
#include "/lib/common.glsl"

varying vec2 texcoord;
varying vec2 lmcoord;
varying vec4 color;
varying vec3 viewPos;
varying vec3 normal;
varying vec3 worldNormal;
varying vec3 worldPosV;
varying vec3 tangent;
varying vec3 binormal;
varying vec3 worldTangent;
varying vec4 vTexCoordAtlas; // uv + bornes atlas pour POM

attribute vec4 mc_midTexCoord;
attribute vec4 mc_Entity;

uniform vec3 cameraPosition;
uniform mat4 gbufferModelView;
uniform mat4 gbufferModelViewInverse;

void main(){
    gl_Position = ftransform();
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    lmcoord  = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
    color = gl_Color;

    viewPos = (gl_ModelViewMatrix * gl_Vertex).xyz;
    normal = normalize(gl_NormalMatrix * gl_Normal);
    worldNormal = mat3(gbufferModelViewInverse) * normal;

    vec3 worldPos3 = (gbufferModelViewInverse * vec4(viewPos, 1.0)).xyz + cameraPosition;
    worldPosV = worldPos3;

    // base tangente a partir de la normale monde
    vec3 tvec = abs(worldNormal.y) < 0.99 ? normalize(cross(worldNormal, vec3(0.0,1.0,0.0))) : vec3(1.0,0.0,0.0);
    worldTangent = tvec;
    tangent  = mat3(gbufferModelView) * tvec;
    binormal = mat3(gbufferModelView) * cross(tvec, worldNormal);

    // bornes atlas : carreau contenant l'uv
    vTexCoordAtlas.xy = texcoord;
    vTexCoordAtlas.zw = abs(mc_midTexCoord.xy - texcoord) * 2.0; // demi-taille du carreau
}
