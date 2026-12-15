#version 120

#include "/settings.glsl"

uniform sampler2D texture;
varying vec2 texcoord;
varying vec4 color;

void main(){
    vec4 c = texture2D(texture, texcoord) * color;
    // soleil/lune legement surexposes pour nourrir le bloom et le lens flare
    gl_FragData[0] = vec4(c.rgb * 2.5, c.a);
    /* DRAWBUFFERS:0 */
}
