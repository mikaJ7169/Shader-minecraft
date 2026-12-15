#version 120

#include "/settings.glsl"
#include "/lib/common.glsl"

varying vec2 texcoord;
varying vec2 lmcoord;
varying vec4 color;
varying vec3 viewPos;
varying vec3 normal;
varying vec3 worldPos;

uniform vec3 cameraPosition;
uniform mat4 gbufferModelViewInverse;

void main(){
    gl_Position = ftransform();
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    lmcoord  = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
    color = gl_Color;
    viewPos = (gl_ModelViewMatrix * gl_Vertex).xyz;
    normal = normalize(gl_NormalMatrix * gl_Normal);
    worldPos = (gbufferModelViewInverse * vec4(viewPos, 1.0)).xyz + cameraPosition;

#if WATER_WAVES == 1
    // vagues : superposition d'ondes de gerstner simplifiees, sensible au vent (pluie = plus agite)
    if (gl_Position.z < 0.0) { // garde le deplacement dans le frustum classique
        float t = frameTimeCounter * WATER_SPEED;
        float amp = 0.05 + rainStrength * 0.10;
        float w1 = sin(worldPos.x * 0.8 + t * 1.6) + sin(worldPos.z * 0.6 + t * 1.1);
        float w2 = sin((worldPos.x + worldPos.z) * 1.7 - t * 2.3) * 0.5;
        float w3 = noise2D(worldPos.xz * 0.5 + t * 0.3) * 2.0 - 1.0;
        float h = (w1 + w2 + w3 * 0.5) * amp;
        gl_Position.y += h;
    }
#endif
}
