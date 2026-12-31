#version 410 compatibility

#include "/settings.glsl"

// Irisにオプションを確実に認識させるための参照
#ifdef SHADOW_ENTITIES
#endif
#ifdef SHADOW_BLOCK_ENTITIES
#endif

const float shadowDistanceRenderMul = 1.0;
const float sunPathRotation = -35.0;
const float shadowIntervalSize = 2.0;
const bool shadowHardwareFiltering = true;
const bool shadowHardwareFiltering1 = true;

uniform sampler2D gtexture;

in vec2 vTexCoord;
in vec4 vColor;

layout(location = 0) out vec4 color;

void main() {
    vec4 albedo = texture(gtexture, vTexCoord) * vColor;
    if (albedo.a < 0.1) {
        discard;
    }
    color = albedo;
}