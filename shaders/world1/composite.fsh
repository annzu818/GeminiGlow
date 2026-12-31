#version 410 compatibility

#include "/settings.glsl"

/*
const int colortex0Format = RGBA16F;
const int colortex1Format = RGBA16F;
*/

uniform sampler2D colortex0;
uniform sampler2D depthtex0;
uniform mat4 gbufferProjectionInverse;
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
        vec3 endFog = vec3(0.055, 0.024, 0.095);
        float fogFactor = clamp(pow(dist / max(far, 1.0), 1.9) * 0.68, 0.0, 0.78);
        sceneColor = mix(sceneColor, endFog, fogFactor);
    }

    // エンドの光の輪・エンドロッド・エンドクリスタルを幻想的にブルーム抽出
    float luma = dot(sceneColor, vec3(0.2126, 0.7152, 0.0722));
    float threshold = (depth >= 0.9999) ? 0.85 : 0.82;
    float bright = smoothstep(threshold, threshold + 0.50, luma);
    vec3 bloomExtract = min(sceneColor * bright, vec3(4.0));

    color = vec4(sceneColor, 1.0);
    bloomOut = vec4(bloomExtract, 1.0);
}