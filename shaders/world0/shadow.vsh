#version 410 compatibility

#include "/settings.glsl"

uniform mat4 shadowModelView;
uniform mat4 shadowModelViewInverse;
uniform vec3 cameraPosition;
uniform float frameTimeCounter;
uniform float rainStrength;

in vec2 mc_Entity;
in vec2 mc_midTexCoord;

out vec2 vTexCoord;
out vec4 vColor;

vec3 getWindOffset(vec3 worldPos, float blockId, bool isTopVertex, float skyLight) {
    float windStrength = smoothstep(0.2, 0.9, skyLight) * (1.0 + rainStrength * 0.8) * float(WAVING_STRENGTH);

    if ((abs(blockId - 10002.0) < 0.5 || abs(blockId - 10005.0) < 0.5) && isTopVertex) {
        float t = frameTimeCounter * 2.4;
        float dx = sin(t + worldPos.x * 0.8 + worldPos.z * 0.5) * 0.09
                 + sin(t * 2.1 + worldPos.x * 1.7) * 0.03;
        float dz = cos(t * 0.9 + worldPos.z * 0.8 + worldPos.x * 0.4) * 0.07;
        return vec3(dx, 0.0, dz) * windStrength;
    }

    if (abs(blockId - 10003.0) < 0.5) {
        float t = frameTimeCounter * 1.8;
        float dx = sin(t + worldPos.x * 0.7 + worldPos.y * 0.5 + worldPos.z * 0.4) * 0.055;
        float dy = cos(t * 1.3 + worldPos.x * 0.5 + worldPos.z * 0.6) * 0.03;
        float dz = cos(t * 0.85 + worldPos.z * 0.7 + worldPos.y * 0.4) * 0.055;
        return vec3(dx, dy, dz) * windStrength;
    }

    if (abs(blockId - 10009.0) < 0.5) {
        float t = frameTimeCounter * 1.6;
        float dx = sin(t + worldPos.x * 0.45 + worldPos.y * 0.22 + worldPos.z * 0.45) * 0.038;
        float dz = cos(t * 0.85 + worldPos.z * 0.45 + worldPos.y * 0.20) * 0.032;
        return vec3(dx, 0.0, dz) * windStrength;
    }

    return vec3(0.0);
}

void main() {
    vTexCoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    vColor    = gl_Color;

    vec4 shadowViewPos = gl_ModelViewMatrix * gl_Vertex;

    bool isGrass  = abs(mc_Entity.x - 10002.0) < 0.5 || abs(mc_Entity.x - 10005.0) < 0.5;
    bool isLeaf   = abs(mc_Entity.x - 10003.0) < 0.5;
    bool isBamboo = abs(mc_Entity.x - 10009.0) < 0.5;

    if (isGrass || isLeaf || isBamboo) {
        vec2 lmCoord = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
        vec4 playerPos = shadowModelViewInverse * shadowViewPos;
        vec3 worldPos = playerPos.xyz + cameraPosition;
        bool isTopVertex = vTexCoord.y < mc_midTexCoord.y;
        playerPos.xyz += getWindOffset(worldPos, mc_Entity.x, isTopVertex, lmCoord.y);
        shadowViewPos = shadowModelView * playerPos;
    }

    gl_Position = gl_ProjectionMatrix * shadowViewPos;
}