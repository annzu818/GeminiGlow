#version 410 compatibility

uniform mat4 gbufferProjectionInverse;
uniform mat4 gbufferModelViewInverse;
uniform float viewWidth;
uniform float viewHeight;
uniform float frameTimeCounter;

/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 color;

float hash31(vec3 p) {
    p = fract(p * vec3(443.897, 441.423, 437.195));
    p += dot(p, p.yzx + 19.19);
    return fract((p.x + p.y) * p.z);
}

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float valueNoise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash21(i);
    float b = hash21(i + vec2(1.0, 0.0));
    float c = hash21(i + vec2(0.0, 1.0));
    float d = hash21(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
    float val = 0.0;
    float amp = 0.5;
    mat2 rot = mat2(0.80, -0.60, 0.60, 0.80);
    for (int i = 0; i < 4; i++) {
        val += amp * valueNoise(p);
        p = rot * p * 2.05 + vec2(11.3, 27.9);
        amp *= 0.5;
    }
    return val;
}

void main() {
    vec2 screenUV = gl_FragCoord.xy / vec2(max(viewWidth, 1.0), max(viewHeight, 1.0));
    vec4 clipPos = vec4(screenUV * 2.0 - 1.0, 1.0, 1.0);
    vec4 viewPos = gbufferProjectionInverse * clipPos;
    vec3 viewDir = normalize(viewPos.xyz / viewPos.w);
    vec3 worldDir = normalize((gbufferModelViewInverse * vec4(viewDir, 0.0)).xyz);

    // 深い虚無の紫ベース
    vec3 skyCol = mix(vec3(0.015, 0.008, 0.032), vec3(0.065, 0.025, 0.115), 1.0 - abs(worldDir.y));

    // ゆっくりうねる紫・マゼンタ・藍の星雲
    float t = frameTimeCounter * 0.015;
    vec2 nebUV = vec2(atan(worldDir.z, worldDir.x) * 1.4, worldDir.y * 2.8);
    float n1 = fbm(nebUV + vec2(t, -t * 0.5));
    float n2 = fbm(nebUV * 2.1 - vec2(t * 0.7, t * 0.4) + n1 * 1.2);
    float nebulaBand = exp(-pow(worldDir.y * 2.2 - 0.15, 2.0));

    vec3 nebulaCol = mix(vec3(0.24, 0.07, 0.46), vec3(0.70, 0.25, 0.85), smoothstep(0.35, 0.78, n2));
    skyCol += nebulaCol * smoothstep(0.38, 0.82, n1) * (0.28 + 0.72 * nebulaBand) * 0.55;

    // 頭上やや斜めに浮かぶ神秘的な「虚無の光の輪」
    vec3 vortexDir = normalize(vec3(0.25, 0.78, -0.56));
    float vDot = max(dot(worldDir, vortexDir), 0.0);
    float ring = exp(-pow((vDot - 0.965) / 0.012, 2.0));
    float core = pow(vDot, 48.0);
    skyCol += vec3(0.78, 0.52, 1.00) * ring * 1.35;
    skyCol += vec3(0.45, 0.22, 0.72) * core * 0.65;

    // 宇宙全体に瞬く星々
    vec3 starCell = floor(worldDir * 220.0);
    float rnd = hash31(starCell);
    if (rnd > 0.9955) {
        float twinkle = 0.6 + 0.4 * sin(frameTimeCounter * 2.4 + rnd * 120.0);
        float bright = smoothstep(0.9955, 1.0, rnd) * twinkle;
        vec3 starTint = mix(vec3(0.82, 0.74, 1.00), vec3(0.70, 0.92, 1.00), fract(rnd * 29.0));
        skyCol += starTint * bright * 1.25;
    }

    color = vec4(skyCol, 1.0);
}