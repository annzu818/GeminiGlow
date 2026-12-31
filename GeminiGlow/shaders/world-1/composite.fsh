#version 410 compatibility

#include "/settings.glsl"

/*
const int colortex0Format = RGBA16F;
const int colortex1Format = RGBA16F;
*/

uniform sampler2D colortex0;
uniform sampler2D depthtex0;
uniform mat4 gbufferProjectionInverse;
uniform vec3 fogColor;
uniform float far;

in vec2 vTexCoord;

/* RENDERTARGETS: 0,1 */
layout(location = 0) out vec4 color;
layout(location = 1) out vec4 bloomOut;

void main() {
    vec3 sceneColor = texture(colortex0, vTexCoord).rgb;
    float depth = texture(depthtex0, vTexCoord).r;

    if (depth < 1.0) {
        vec3 ndcPos = vec3(vTexCoord, depth) * 2.0 - 1.0;
        vec4 viewPos = gbufferProjectionInverse * vec4(ndcPos, 1.0);
        viewPos.xyz /= viewPos.w;

        float dist = length(viewPos.xyz);
        vec3 netherFog = mix(fogColor, vec3(0.32, 0.08, 0.04), 0.25);
        float fogFactor = 1.0 - exp(-pow(dist / max(far * 0.65, 1.0), 1.45));
        sceneColor = mix(sceneColor, netherFog, clamp(fogFactor, 0.0, 0.88));
    }

    // 溶岩やグロウストーンを強めにブルーム抽出
    float luma = dot(sceneColor, vec3(0.2126, 0.7152, 0.0722));
    float bright = smoothstep(0.78, 1.35, luma);
    vec3 bloomExtract = min(sceneColor * bright, vec3(4.5));

    color = vec4(sceneColor, 1.0);
    bloomOut = vec4(bloomExtract, 1.0);
}