#version 410 compatibility

uniform vec3 fogColor;

/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 color;

void main() {
    vec3 netherSky = mix(fogColor, vec3(0.28, 0.06, 0.03), 0.30);
    color = vec4(netherSky, 1.0);
}