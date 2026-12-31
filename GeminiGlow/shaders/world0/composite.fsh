#version 410 compatibility

#include "/settings.glsl"

uniform sampler2D colortex0;
uniform sampler2D colortex2;
uniform sampler2D colortex3;
uniform sampler2D depthtex0;
uniform mat4 gbufferProjection;
uniform mat4 gbufferProjectionInverse;
uniform mat4 gbufferModelViewInverse;
uniform vec3 sunPosition;
uniform vec3 cameraPosition;
uniform float far;
uniform float near;
uniform float rainStrength;
uniform float frameTimeCounter;
uniform float viewWidth;
uniform float viewHeight;
uniform int isEyeInWater;

in vec2 vTexCoord;

/* RENDERTARGETS: 4 */
layout(location = 0) out vec4 fxOut;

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

float linearizeDepth(float d) {
    return (near * far) / max(far + d * (near - far), 0.0001);
}

float getLinearDist(vec2 uv, float d) {
    if (d >= 0.9999) return far * 2.0;
    vec3 ndc = vec3(uv, d) * 2.0 - 1.0;
    vec4 vp = gbufferProjectionInverse * vec4(ndc, 1.0);
    return length(vp.xyz / vp.w);
}

#ifdef ENABLE_SSAO
float computeSSAO(vec2 uv, float centerDepth) {
    if (centerDepth >= 0.9999) return 1.0;

    float centerLin = linearizeDepth(centerDepth);
    if (centerLin > 36.0) return 1.0;

    float radiusPx = clamp(26.0 / max(centerLin * 0.35, 1.0), 3.0, 18.0) * max(viewHeight / 720.0, 1.0);
    vec2 px = vec2(1.0 / max(viewWidth, 1.0), 1.0 / max(viewHeight, 1.0));

    const vec2 dirs[8] = vec2[8](
        vec2( 1.0,  0.0), vec2(-1.0,  0.0), vec2( 0.0,  1.0), vec2( 0.0, -1.0),
        vec2( 0.707,  0.707), vec2(-0.707,  0.707), vec2( 0.707, -0.707), vec2(-0.707, -0.707)
    );

    float occ = 0.0;
    for (int i = 0; i < 8; i++) {
        vec2 sUV = clamp(uv + dirs[i] * radiusPx * px, vec2(0.001), vec2(0.999));
        float sLin = linearizeDepth(texture(depthtex0, sUV).r);
        float diff = centerLin - sLin;
        float rangeCheck = smoothstep(2.4, 0.08, abs(diff - 0.55));
        occ += smoothstep(0.05, 0.55, diff) * rangeCheck;
    }

    float ao = 1.0 - clamp((occ / 8.0) * 1.15, 0.0, 0.52);
    return mix(ao, 1.0, smoothstep(14.0, 36.0, centerLin));
}
#endif

#ifdef ENABLE_GODRAYS
vec3 computeGodRays(vec2 uv, float centerDepth, vec3 sunDir, float sunsetVis, float bambooBoost) {
    if (sunDir.y < -0.04 || rainStrength > 0.85) {
        return vec3(0.0);
    }

    vec3 sunViewNorm = length(sunPosition) > 0.001 ? normalize(sunPosition) : vec3(0.0, 0.0, 1.0);
    float facingSun = smoothstep(-0.10, 0.45, -sunViewNorm.z);
    if (facingSun < 0.01) return vec3(0.0);

    vec4 sunClip = gbufferProjection * vec4(sunPosition, 1.0);
    if (sunClip.w <= 0.001) return vec3(0.0);
    vec2 sunScreen = (sunClip.xy / sunClip.w) * 0.5 + 0.5;

    vec2 delta = sunScreen - uv;
    float distToSun = length(delta);
    float maxTravel = min(distToSun, 0.78);
    vec2 stepVec = (delta / max(distToSun, 0.0001)) * (maxTravel / 18.0);

    float jitter = hash21(gl_FragCoord.xy + fract(frameTimeCounter * 7.3));
    vec2 curUV = uv + stepVec * jitter;

    float raySum = 0.0;
    float decay = 1.0;

    for (int i = 0; i < 18; i++) {
        curUV += stepVec;
        if (curUV.x <= 0.001 || curUV.x >= 0.999 || curUV.y <= 0.001 || curUV.y >= 0.999) break;

        float sDepth = texture(depthtex0, curUV).r;
        if (sDepth >= 0.9999) {
            float cloudGap = texture(colortex2, curUV).b;
            float gapContrast = smoothstep(0.18, 0.88, cloudGap);
            raySum += gapContrast * decay;
        }
        decay *= 0.935;
    }

    raySum /= 18.0;
    float radialFade = exp(-distToSun * 1.35);

    vec3 rayCol = mix(vec3(1.00, 0.95, 0.80), vec3(1.00, 0.58, 0.22), sunsetVis);
    rayCol = mix(rayCol, vec3(0.84, 1.00, 0.72), bambooBoost * 0.45);

    float skyCap = (centerDepth >= 0.9999) ? 0.55 : 1.0;
    float elevFade = smoothstep(-0.04, 0.10, sunDir.y);
    float strength = mix(0.68, 1.05, sunsetVis) * (1.0 + bambooBoost * 0.55) * skyCap;

    return rayCol * raySum * radialFade * facingSun * elevFade * (1.0 - rainStrength) * strength;
}

vec3 computeUnderwaterRays(vec3 worldDir, vec3 sunDir, float sceneDist, float dayFactor, float sunsetVis) {
    if (dayFactor < 0.05 || rainStrength > 0.85) return vec3(0.0);

    float sunAlign = max(dot(worldDir, sunDir), 0.0);
    vec3 sunRight = normalize(cross(vec3(0.0, 1.0, 0.0), sunDir + vec3(0.001, 0.0, 0.0)));
    vec3 sunUp = cross(sunDir, sunRight);

    float shaftSum = 0.0;
    for (int s = 0; s < 6; s++) {
        float d = 2.0 + float(s) * 3.5;
        if (d > sceneDist) break;
        vec3 p = cameraPosition + worldDir * d;
        vec2 proj = vec2(dot(p, sunRight), dot(p, sunUp));
        float w1 = valueNoise(proj * 0.28 + vec2(frameTimeCounter * 0.12, -frameTimeCounter * 0.08));
        float w2 = valueNoise(proj * 0.62 - vec2(frameTimeCounter * 0.16, frameTimeCounter * 0.10));
        float beam = pow(smoothstep(0.46, 0.86, w1 * 0.6 + w2 * 0.4), 2.2);
        float depthFade = exp(-max(62.0 - p.y, 0.0) * 0.045);
        shaftSum += beam * depthFade * exp(-d * 0.045);
    }

    shaftSum /= 6.0;
    vec3 col = mix(vec3(0.28, 0.82, 0.96), vec3(1.00, 0.66, 0.36), sunsetVis * 0.65);
    return col * shaftSum * (0.25 + 0.75 * pow(sunAlign, 2.0)) * dayFactor * (1.0 - rainStrength) * 0.85;
}
#endif

#ifdef ENABLE_INDIRECT_LIGHT
vec3 computeIndirectColorBounce(vec2 uv, float centerDist) {
    vec2 px = vec2(1.0 / max(viewWidth, 1.0), 1.0 / max(viewHeight, 1.0));
    float radius = 26.0 * max(viewHeight / 720.0, 1.0);

    const vec2 dirs[8] = vec2[8](
        vec2( 1.0,  0.0), vec2(-1.0,  0.0), vec2( 0.0,  1.0), vec2( 0.0, -1.0),
        vec2( 0.707,  0.707), vec2(-0.707,  0.707), vec2( 0.707, -0.707), vec2(-0.707, -0.707)
    );

    vec3 bounceSum = vec3(0.0);
    float weightSum = 0.0;

    for (int i = 0; i < 8; i++) {
        vec2 sUV = clamp(uv + dirs[i] * radius * px, vec2(0.001), vec2(0.999));
        float sDepth = texture(depthtex0, sUV).r;
        if (sDepth >= 0.9999) continue;

        float sDist = getLinearDist(sUV, sDepth);
        float distDiff = abs(sDist - centerDist);
        if (distDiff > 5.5) continue;

        vec3 sCol = min(texture(colortex0, sUV).rgb, vec3(2.2));
        float maxC = max(sCol.r, max(sCol.g, sCol.b));
        float minC = min(sCol.r, min(sCol.g, sCol.b));
        float sat = (maxC - minC) / max(maxC, 0.001);

        float w = (1.0 - distDiff / 5.5) * smoothstep(0.18, 0.65, sat) * smoothstep(0.08, 0.65, maxC);
        bounceSum += sCol * w;
        weightSum += 1.0;
    }

    if (weightSum < 0.5) return vec3(0.0);
    return (bounceSum / weightSum) * 0.24 * smoothstep(55.0, 12.0, centerDist);
}
#endif

void main() {
    if (isEyeInWater == 2 || isEyeInWater == 3) {
        fxOut = vec4(0.0, 0.0, 0.0, 1.0);
        return;
    }

    float depth = texture(depthtex0, vTexCoord).r;
    vec3 ndcPos = vec3(vTexCoord, depth) * 2.0 - 1.0;
    vec4 viewPos = gbufferProjectionInverse * vec4(ndcPos, 1.0);
    viewPos.xyz /= viewPos.w;

    float sceneDist = (depth < 1.0) ? length(viewPos.xyz) : far * 2.0;
    vec3 worldDir = normalize((gbufferModelViewInverse * vec4(normalize(viewPos.xyz), 0.0)).xyz);

    vec3 sunDir = length(sunPosition) > 0.001
        ? normalize((gbufferModelViewInverse * vec4(sunPosition, 0.0)).xyz)
        : vec3(0.0, 1.0, 0.0);

    float dayFactor = smoothstep(-0.12, 0.28, sunDir.y);
    float sunsetFactor = exp(-pow((sunDir.y - 0.04) / 0.22, 2.0));
    float sunsetVis = sunsetFactor * (1.0 - rainStrength * 0.8);

    vec3 totalFX = vec3(0.0);

    if (isEyeInWater == 1) {
        #ifdef ENABLE_GODRAYS
        totalFX += computeUnderwaterRays(worldDir, sunDir, sceneDist, dayFactor, sunsetVis);
        #endif
    } else {
        #ifdef ENABLE_INDIRECT_LIGHT
        if (depth < 0.9999) {
            totalFX += computeIndirectColorBounce(vTexCoord, sceneDist);
        }
        #endif

        #ifdef ENABLE_GODRAYS
        vec2 envStep = vec2(32.0 / max(viewWidth, 1.0), 32.0 / max(viewHeight, 1.0));
        float bC = texture(colortex3, vTexCoord).b;
        float bAvg = (
            bC +
            texture(colortex3, clamp(vTexCoord + vec2( envStep.x, 0.0), vec2(0.001), vec2(0.999))).b +
            texture(colortex3, clamp(vTexCoord + vec2(-envStep.x, 0.0), vec2(0.001), vec2(0.999))).b +
            texture(colortex3, clamp(vTexCoord + vec2(0.0,  envStep.y), vec2(0.001), vec2(0.999))).b +
            texture(colortex3, clamp(vTexCoord + vec2(0.0, -envStep.y), vec2(0.001), vec2(0.999))).b
        ) * 0.20;
        float bambooNearby = max(bC, bAvg);
        totalFX += computeGodRays(vTexCoord, depth, sunDir, sunsetVis, bambooNearby);
        #endif
    }

    #ifdef ENABLE_SSAO
    float ao = (isEyeInWater == 0) ? computeSSAO(vTexCoord, depth) : 1.0;
    #else
    float ao = 1.0;
    #endif

    fxOut = vec4(totalFX, ao);
}