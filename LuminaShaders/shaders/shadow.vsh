#version 120
#extension GL_ARB_shader_texture_lod : enable

#include "/settings.glsl"
#include "/lib/common.glsl"

varying vec2 texcoord;
varying vec3 worldPos;

void main(){
    gl_Position = ftransform();
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    worldPos = (gl_ModelViewMatrix * gl_Vertex).xyz;
}
