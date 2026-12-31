#version 410 compatibility

uniform mat4 gbufferModelViewInverse;

out vec2 vTexCoord;
out vec2 vLmCoord;
out vec4 vColor;
out vec3 vPlayerPos;
out vec3 vWorldNormal;

void main() {
    vTexCoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    vLmCoord  = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
    vColor    = gl_Color;

    vec4 viewPos = gl_ModelViewMatrix * gl_Vertex;
    vPlayerPos = (gbufferModelViewInverse * viewPos).xyz;

    vec3 rawNormal = gl_NormalMatrix * gl_Normal;
    vec3 viewNormal = length(rawNormal) > 0.001 ? normalize(rawNormal) : vec3(0.0, 1.0, 0.0);
    vWorldNormal = normalize((gbufferModelViewInverse * vec4(viewNormal, 0.0)).xyz);

    gl_Position = gl_ProjectionMatrix * viewPos;
}