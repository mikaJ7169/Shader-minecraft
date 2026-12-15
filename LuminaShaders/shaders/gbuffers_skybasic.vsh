#version 120

varying vec4 color;
varying vec3 viewDir;

void main(){
    gl_Position = ftransform();
    color = gl_Color;
    viewDir = (gl_ModelViewMatrix * gl_Vertex).xyz;
}
