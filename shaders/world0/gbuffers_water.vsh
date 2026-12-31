#version 410 compatibility

#include "/settings.glsl"

uniform mat4 gbufferModelView;
uniform mat4 gbufferModelViewInverse;
uniform vec3 cameraPosition;
uniform float frameTimeCounter;

in vec3 mc_Entity;

out vec2 vTexCoord;
out vec2 vLmCoord;
out vec4 vColor;
out vec3 vWorldPos;
out vec3 vPlayerPos;
out vec3 vWorldNormal;
out float vIsWater;
out float vIsPortal;

void main() {
    vTexCoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    vLmCoord  = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
    vColor    = gl_Color;

    vec4 viewPos = gl_ModelViewMatrix * gl_Vertex;
    vec4 playerPos = gbufferModelViewInverse * viewPos;
    vWorldPos = playerPos.xyz + cameraPosition;

    bool isWaterById = abs(mc_Entity.x - 10001.0) < 0.5;
    bool isWaterByTint = (gl_Color.b > gl_Color.r + 0.05) && (gl_Color.b > 0.25);
    vIsPortal = (abs(mc_Entity.x - 10007.0) < 0.5) ? 1.0 : 0.0;
    vIsWater  = (vIsPortal < 0.5 && (isWaterById || isWaterByTint)) ? 1.0 : 0.0;

    if (vIsWater > 0.5) {
        float wave = (sin(vWorldPos.x * 2.0 + frameTimeCounter * 2.2) * 0.03
                    + cos(vWorldPos.z * 2.2 + frameTimeCounter * 1.8) * 0.03)
                    * float(WAVING_STRENGTH);
        playerPos.y += wave;
        viewPos = gbufferModelView * playerPos;
    }

    vPlayerPos = playerPos.xyz;

    vec3 viewNormal = normalize(gl_NormalMatrix * gl_Normal);
    vWorldNormal = normalize((gbufferModelViewInverse * vec4(viewNormal, 0.0)).xyz);

    gl_Position = gl_ProjectionMatrix * viewPos;
}