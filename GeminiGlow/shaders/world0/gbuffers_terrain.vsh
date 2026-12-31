#version 410 compatibility

#include "/settings.glsl"

uniform mat4 gbufferModelView;
uniform mat4 gbufferModelViewInverse;
uniform vec3 cameraPosition;
uniform float frameTimeCounter;
uniform float rainStrength;

in vec3 mc_Entity;
in vec2 mc_midTexCoord;
#ifdef IRIS_FEATURE_BLOCK_EMISSION_ATTRIBUTE
in vec4 at_midBlock;
#endif

out vec2 vTexCoord;
out vec2 vLmCoord;
out vec4 vColor;
out vec3 vViewNormal;
out vec3 vWorldNormal;
out vec3 vPlayerPos;
out vec4 vBlockFlags; // x: foliage, y: emissive, z: biolum, w: energy
out vec4 vEnvFlags;   // x: portal, y: snow, z: bamboo, w: leaf
out float vIsSculk;
out float vIsSwamp;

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
    vLmCoord  = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
    vColor    = gl_Color;

    float isLeaf     = (abs(mc_Entity.x - 10003.0) < 0.5) ? 1.0 : 0.0;
    float isBamboo   = (abs(mc_Entity.x - 10009.0) < 0.5) ? 1.0 : 0.0;
    float isSculk    = (abs(mc_Entity.x - 10011.0) < 0.5) ? 1.0 : 0.0;
    float isFoliage  = (abs(mc_Entity.x - 10002.0) < 0.5 || isLeaf > 0.5 || abs(mc_Entity.x - 10005.0) < 0.5 || isBamboo > 0.5) ? 1.0 : 0.0;
    float isEmissive = (abs(mc_Entity.x - 10004.0) < 0.5) ? 1.0 : 0.0;
    float isBiolum   = (abs(mc_Entity.x - 10005.0) < 0.5) ? 1.0 : 0.0;
    float isEnergy   = (abs(mc_Entity.x - 10006.0) < 0.5 || isSculk > 0.5) ? 1.0 : 0.0;

    float isPortal   = (abs(mc_Entity.x - 10007.0) < 0.5) ? 1.0 : 0.0;
    float isSnow     = (abs(mc_Entity.x - 10008.0) < 0.5) ? 1.0 : 0.0;
    float isSwamp    = (abs(mc_Entity.x - 10010.0) < 0.5) ? 1.0 : 0.0;

    #ifdef IRIS_FEATURE_BLOCK_EMISSION_ATTRIBUTE
    if (at_midBlock.w >= 4.0 && isEnergy < 0.5 && isPortal < 0.5 && isBiolum < 0.5) {
        isEmissive = 1.0;
    }
    #endif

    vBlockFlags = vec4(isFoliage, isEmissive, isBiolum, isEnergy);
    vEnvFlags   = vec4(isPortal, isSnow, isBamboo, isLeaf);
    vIsSculk    = isSculk;
    vIsSwamp    = isSwamp;

    vec4 viewPos = gl_ModelViewMatrix * gl_Vertex;
    vec4 playerPos = gbufferModelViewInverse * viewPos;
    vec3 worldPos = playerPos.xyz + cameraPosition;

    bool isTopVertex = vTexCoord.y < mc_midTexCoord.y;
    playerPos.xyz += getWindOffset(worldPos, mc_Entity.x, isTopVertex, vLmCoord.y);

    vPlayerPos = playerPos.xyz;
    vViewNormal = normalize(gl_NormalMatrix * gl_Normal);
    vWorldNormal = normalize((gbufferModelViewInverse * vec4(vViewNormal, 0.0)).xyz);

    gl_Position = gl_ProjectionMatrix * (gbufferModelView * playerPos);
}