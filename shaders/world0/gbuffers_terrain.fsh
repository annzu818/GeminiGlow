#version 410 compatibility

#include "/settings.glsl"

uniform sampler2D lightmap;
uniform sampler2D gtexture;
#ifdef ENABLE_SHADOWS
uniform sampler2DShadow shadowtex1;
uniform mat4 shadowModelView;
uniform mat4 shadowProjection;
#endif
uniform mat4 gbufferModelViewInverse;
uniform vec3 shadowLightPosition;
uniform vec3 sunPosition;
uniform vec3 cameraPosition;
uniform float rainStrength;
uniform float thunderStrength;
uniform float wetness;
uniform float frameTimeCounter;
uniform int isEyeInWater;
uniform int moonPhase;
uniform int heldItemId;
uniform int heldBlockLightValue;
uniform int heldItemId2;
uniform int heldBlockLightValue2;

in vec2 vTexCoord;
in vec2 vLmCoord;
in vec4 vColor;
in vec3 vViewNormal;
in vec3 vWorldNormal;
in vec3 vPlayerPos;
in vec4 vBlockFlags;
in vec4 vEnvFlags;
in float vIsSculk;
in float vIsSwamp;

/* RENDERTARGETS: 0,2,3 */
layout(location = 0) out vec4 color;
layout(location = 1) out vec4 auxOut;
layout(location = 2) out vec4 envOut;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float hash31(vec3 p) {
    p = fract(p * vec3(443.897, 441.423, 437.195));
    p += dot(p, p.yzx + 19.19);
    return fract((p.x + p.y) * p.z);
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

float getCloudShadow(vec3 worldPos, vec3 sunDir) {
    #if defined(ENABLE_CLOUDS) && defined(ENABLE_CLOUD_SHADOWS)
    if (CLOUD_AMOUNT == 0 || sunDir.y < 0.04 || rainStrength > 0.85) {
        return 1.0;
    }
    float cloudHeight = 190.0;
    float tHit = max(cloudHeight - worldPos.y, 0.0) / max(sunDir.y, 0.25);
    vec2 projXZ = worldPos.xz + sunDir.xz * min(tHit, 320.0);

    mat2 rot = mat2(0.80, -0.60, 0.60, 0.80);
    vec2 wind = vec2(frameTimeCounter * 0.045, frameTimeCounter * 0.020);
    vec2 p = projXZ * 0.017 + wind;

    float n1 = valueNoise(p);
    float n2 = valueNoise(rot * p * 2.15 - wind * 0.7);
    float density = n1 * 0.68 + n2 * 0.32;

    float coverage = mix(0.66, 0.36, float(CLOUD_AMOUNT) / 10.0);
    float cloudMask = smoothstep(coverage, coverage + 0.18, density);
    float elevFade = smoothstep(0.04, 0.18, sunDir.y) * (1.0 - rainStrength);
    return mix(1.0, 0.22, cloudMask * elevFade);
    #else
    return 1.0;
    #endif
}

#ifdef ENABLE_SHADOWS
float getShadow(vec3 playerPos, vec3 worldNormal, float NdotL, float isFoliage) {
    float distFromPlayer = length(playerPos);
    float distFade = 1.0 - smoothstep(shadowDistance * 0.80, shadowDistance * 0.98, distFromPlayer);
    if (distFade <= 0.001) return 1.0;
    if (NdotL <= 0.0 && isFoliage < 0.5) return 0.0;

    float normalOffset = (isFoliage > 0.5) ? 0.04 : mix(0.14, 0.05, clamp(NdotL, 0.0, 1.0));
    vec3 offsetPos = playerPos + worldNormal * normalOffset;
    vec4 shadowClip = shadowProjection * (shadowModelView * vec4(offsetPos, 1.0));
    vec3 shadowCoord = (shadowClip.xyz / shadowClip.w) * 0.5 + 0.5;

    if (shadowCoord.x <= 0.001 || shadowCoord.x >= 0.999 ||
        shadowCoord.y <= 0.001 || shadowCoord.y >= 0.999 ||
        shadowCoord.z <= 0.001 || shadowCoord.z >= 0.999) {
        return 1.0;
    }

    float bias = 0.0008 + 0.0016 * (1.0 - clamp(NdotL, 0.0, 1.0));
    float texelSize = 1.0 / float(shadowMapResolution);
    float shadowSum = 0.0;
    float weightSum = 0.0;

    for (int x = -1; x <= 1; x++) {
        for (int y = -1; y <= 1; y++) {
            float w = (x == 0 && y == 0) ? 2.0 : ((x == 0 || y == 0) ? 1.25 : 0.75);
            vec2 offset = vec2(float(x), float(y)) * texelSize * 1.15;
            shadowSum += texture(shadowtex1, vec3(shadowCoord.xy + offset, shadowCoord.z - bias)) * w;
            weightSum += w;
        }
    }

    return mix(1.0, shadowSum / weightSum, distFade);
}
#endif

float getCaustics(vec3 worldPos) {
    float t = frameTimeCounter * 1.45;
    vec2 p = worldPos.xz * 0.72 + worldPos.y * 0.15;
    float w1 = sin(p.x * 2.1 + sin(p.y * 1.7 + t) + t * 0.85);
    float w2 = cos(p.y * 2.3 + cos(p.x * 1.9 - t * 0.95) - t * 0.75);
    float w3 = sin((p.x + p.y) * 1.5 - t * 1.15);
    float lines = abs(w1 + w2 + w3 * 0.45);
    return pow(clamp(1.0 - lines * 0.55, 0.0, 1.0), 3.6);
}

vec3 getHeldLightColor(int itemId, float flicker) {
    if (itemId == 101) return vec3(0.28, 0.78, 1.00) * (0.95 + 0.05 * flicker);
    if (itemId == 102) return vec3(0.75, 0.96, 1.00);
    if (itemId == 103) return vec3(1.00, 0.22, 0.14) * (0.94 + 0.06 * flicker);
    return vec3(1.00, 0.62, 0.24) * (0.94 + 0.06 * flicker);
}

vec3 computeSingleHandLight(vec3 playerPos, vec3 worldNormal, int lightVal, int itemId, float isFoliage) {
    if (lightVal <= 0) return vec3(0.0);

    float level = clamp(float(lightVal) / 15.0, 0.0, 1.0);
    vec3 toLight = vec3(0.0, -0.22, 0.0) - playerPos;
    float dist = length(toLight);
    float radius = 2.5 + float(lightVal) * 0.95;
    if (dist >= radius) return vec3(0.0);

    vec3 lightDir = toLight / max(dist, 0.001);
    float atten = pow(clamp(1.0 - dist / radius, 0.0, 1.0), 1.75);
    float flicker = sin(frameTimeCounter * 6.5) * 0.55 + sin(frameTimeCounter * 14.3) * 0.45;
    float diffuse = (isFoliage > 0.5) ? 0.85 : clamp(dot(worldNormal, lightDir) * 0.55 + 0.45, 0.20, 1.0);

    return getHeldLightColor(itemId, flicker) * atten * diffuse * mix(0.45, 1.35, level);
}

vec3 getDynamicHandLight(vec3 playerPos, vec3 worldNormal, float isFoliage) {
    vec3 mainHand = computeSingleHandLight(playerPos, worldNormal, heldBlockLightValue, heldItemId, isFoliage);
    vec3 offHand  = computeSingleHandLight(playerPos, worldNormal, heldBlockLightValue2, heldItemId2, isFoliage);
    return max(mainHand, offHand);
}

void main() {
    vec4 albedo = texture(gtexture, vTexCoord) * vColor;
    if (albedo.a < 0.1) {
        discard;
    }

    float isFoliage  = vBlockFlags.x;
    float isEmissive = vBlockFlags.y;
    float isBiolum   = vBlockFlags.z;
    float isEnergy   = vBlockFlags.w;

    float isPortal   = vEnvFlags.x;
    float isSnow     = vEnvFlags.y;
    float isBamboo   = vEnvFlags.z;
    float isLeaf     = vEnvFlags.w;
    float isSculk    = vIsSculk;
    float isSwampBlk = vIsSwamp;

    vec3 viewNormal = normalize(vViewNormal);
    vec3 worldNormal = normalize(vWorldNormal);
    vec3 worldPos = vPlayerPos + cameraPosition;
    vec3 viewDir = normalize(vPlayerPos);

    vec3 sunDir = length(sunPosition) > 0.001
        ? normalize((gbufferModelViewInverse * vec4(sunPosition, 0.0)).xyz)
        : vec3(0.0, 1.0, 0.0);

    float dayFactor = smoothstep(-0.12, 0.28, sunDir.y);
    float nightFactor = smoothstep(0.08, -0.18, sunDir.y);
    float sunsetFactor = exp(-pow((sunDir.y - 0.04) / 0.22, 2.0));
    float bloodMoon = (moonPhase == 0) ? nightFactor : 0.0;
    float moonPhaseDist = abs(float(moonPhase) - 4.0) / 4.0;
    float moonLight = 0.22 + 0.78 * (moonPhaseDist * moonPhaseDist);

    vec3 lightDirView = length(shadowLightPosition) > 0.001
        ? normalize(shadowLightPosition)
        : vec3(0.0, 1.0, 0.0);
    vec3 lightDirWorld = normalize((gbufferModelViewInverse * vec4(lightDirView, 0.0)).xyz);

    float NdotL = dot(viewNormal, lightDirView);
    float sunElevationFade = smoothstep(0.02, 0.18, lightDirWorld.y);
    float skyLight = smoothstep(0.05, 0.95, vLmCoord.y);

    #ifdef ENABLE_SHADOWS
    float shadowVis = getShadow(vPlayerPos, worldNormal, NdotL, isFoliage);
    #else
    float shadowVis = 1.0;
    #endif

    float cloudShadow = getCloudShadow(worldPos, sunDir);
    float weatherCover = clamp(max(rainStrength, thunderStrength), 0.0, 1.0);
    float shadowStrength = sunElevationFade * (1.0 - weatherCover * 0.85);
    float diffuseTerm = (isFoliage > 0.5) ? 1.0 : smoothstep(0.0, 0.15, NdotL);
    float directLight = mix(1.0, shadowVis * diffuseTerm * cloudShadow, shadowStrength);

    vec3 dayShadowCol    = vec3(0.84, 0.98, 1.32);
    vec3 sunsetShadowCol = vec3(0.98, 0.72, 1.08);
    vec3 nightShadowCol  = vec3(0.68, 0.82, 1.24) * mix(0.55, 1.15, moonLight);
    vec3 bloodShadowCol  = vec3(1.12, 0.52, 0.56);
    vec3 rainShadowCol   = vec3(0.76, 0.83, 0.95);
    vec3 thunderShadowCol = vec3(0.54, 0.60, 0.76);

    vec3 envShadow = mix(nightShadowCol, dayShadowCol, dayFactor);
    envShadow = mix(envShadow, sunsetShadowCol, sunsetFactor * 0.85);
    envShadow = mix(envShadow, bloodShadowCol, bloodMoon * 0.80);
    envShadow = mix(envShadow, rainShadowCol, rainStrength * 0.82);
    envShadow = mix(envShadow, thunderShadowCol, thunderStrength * 0.70);
    vec3 shadowCol = envShadow * float(SHADOW_BRIGHTNESS);

    vec3 daySunCol    = vec3(1.12, 1.09, 1.03);
    vec3 sunsetSunCol = vec3(1.26, 0.80, 0.48);
    vec3 moonLitCol   = vec3(0.82, 0.94, 1.20) * mix(0.45, 1.22, moonLight);
    vec3 bloodLitCol  = vec3(1.26, 0.52, 0.44);

    vec3 litCol = mix(moonLitCol, daySunCol, dayFactor);
    litCol = mix(litCol, sunsetSunCol, sunsetFactor * 0.82);
    litCol = mix(litCol, bloodLitCol, bloodMoon * 0.85);
    litCol = mix(litCol, vec3(0.74, 0.80, 0.90), rainStrength * 0.82);
    litCol = mix(litCol, vec3(0.52, 0.58, 0.72), thunderStrength * 0.70);

    vec3 shadowTint = mix(shadowCol, litCol, directLight);

    vec2 lm = clamp(vLmCoord, vec2(0.03125), vec2(0.96875));
    vec3 minLight  = texture(lightmap, vec2(0.03125, 0.03125)).rgb;
    vec3 skyOnly   = max(texture(lightmap, vec2(0.03125, lm.y)).rgb - minLight, vec3(0.0));
    vec3 blockOnly = max(texture(lightmap, vec2(lm.x, 0.03125)).rgb - minLight, vec3(0.0));

    // 天気連動の空光減光（晴れ=1.0、雨=しっとり暗め、雷雨=さらに重厚な暗さ。夜間は真っ暗になりすぎないよう緩和）
    float rainDim    = mix(1.0, mix(0.80, 0.64, dayFactor), rainStrength);
    float thunderDim = mix(1.0, mix(0.76, 0.64, dayFactor), thunderStrength);
    float weatherSkyScale = rainDim * thunderDim;

    float nightSkyScale = mix(1.0, mix(0.55, 1.20, moonLight), nightFactor);
    vec3 skyLit   = skyOnly * shadowTint * nightSkyScale * weatherSkyScale;
    vec3 blockLit = blockOnly * vec3(1.10, 0.94, 0.76);
    vec3 combinedLight = max(skyLit, blockLit) + min(skyLit, blockLit) * 0.10;

    float skyLuma = dot(skyLit, vec3(0.2126, 0.7152, 0.0722));
    float torchGlow = pow(clamp(vLmCoord.x, 0.0, 1.0), 3.0) * mix(1.0, 0.22, smoothstep(0.25, 0.85, skyLuma));
    vec3 finalLight = minLight + combinedLight + vec3(0.32, 0.14, 0.03) * torchGlow;

    if (isBamboo > 0.5 && dayFactor > 0.05) {
        float backLit = pow(max(dot(viewDir, sunDir), 0.0), 3.0);
        float trans = (0.20 + 0.80 * backLit) * skyLight * shadowVis * cloudShadow * (1.0 - rainStrength * 0.8);
        finalLight += vec3(0.28, 0.52, 0.14) * trans * 0.55;
    }

    if (isEyeInWater == 1) {
        vec3 causticsCol = mix(vec3(0.16, 0.30, 0.55), vec3(0.42, 0.88, 1.00), dayFactor);
        causticsCol = mix(causticsCol, vec3(1.00, 0.64, 0.30), sunsetFactor * 0.75);
        float upMask = smoothstep(0.05, 0.70, worldNormal.y);
        float caustics = getCaustics(worldPos) * upMask * skyLight * shadowVis * (1.0 - rainStrength * 0.65);
        finalLight += causticsCol * caustics * mix(0.35, 0.85, dayFactor);
    }

    vec3 handLight = getDynamicHandLight(vPlayerPos, worldNormal, isFoliage);
    float existingLuma = dot(finalLight, vec3(0.2126, 0.7152, 0.0722));
    float darkBoost = mix(1.0, 0.25, smoothstep(0.45, 1.05, existingLuma));
    finalLight += handLight * darkBoost;

    float heatSignal = 0.0;

    if (isEmissive > 0.5) {
        float maxChan = max(albedo.r, max(albedo.g, albedo.b));
        float emitMask = smoothstep(0.60, 0.90, maxChan);
        float emitPower = mix(0.52, 0.95, max(nightFactor, weatherCover * 0.65));
        finalLight = max(finalLight, vec3(0.95)) + vec3(emitPower) * emitMask;
        heatSignal = max(heatSignal, 0.45 + 0.55 * emitMask);
    }

    #ifdef ENABLE_BIOLUM_FIREFLIES
    if (isBiolum > 0.5 && nightFactor > 0.02) {
        float maxC = max(albedo.r, max(albedo.g, albedo.b));
        float minC = min(albedo.r, min(albedo.g, albedo.b));
        float sat = (maxC - minC) / max(maxC, 0.001);
        float petalMask = smoothstep(0.22, 0.65, sat) * smoothstep(0.25, 0.70, maxC);
        float breathe = 0.72 + 0.28 * sin(frameTimeCounter * 1.9 + worldPos.x * 0.7 + worldPos.z * 0.9);
        vec3 bioTint = mix(albedo.rgb, vec3(0.35, 0.95, 0.88), 0.25);
        finalLight += (bioTint / max(albedo.rgb, vec3(0.08))) * petalMask * nightFactor * breathe * 1.15;
        heatSignal = max(heatSignal, petalMask * nightFactor * 0.35);
    }
    #endif

    #ifdef ENABLE_ENERGY_PULSE
    if (isEnergy > 0.5) {
        float wave = sin(worldPos.x * 1.6 + worldPos.y * 1.2 - worldPos.z * 1.4 - frameTimeCounter * 3.6);
        float pulse = pow(wave * 0.5 + 0.5, 4.0);
        float shimmer = 0.45 + 0.55 * pulse;

        vec3 energyCol = vec3(0.75, 0.35, 1.00);
        float mask = smoothstep(0.35, 0.75, max(albedo.r, albedo.b));

        if (isSculk > 0.5) {
            energyCol = vec3(0.06, 0.88, 0.92);
            mask = smoothstep(0.16, 0.50, max(albedo.g, albedo.b));
        } else if (albedo.r > albedo.g + 0.14 && albedo.r > albedo.b + 0.14) {
            energyCol = vec3(1.00, 0.16, 0.10);
            mask = smoothstep(0.30, 0.70, albedo.r);
        }

        finalLight += energyCol * mask * shimmer * 1.35;
        heatSignal = max(heatSignal, mask * (0.45 + 0.35 * pulse));
    }
    #endif

    vec3 shaded = albedo.rgb * finalLight;

    if (isSnow > 0.5 && isEyeInWater == 0) {
        float sunFacing = smoothstep(0.08, 0.38, dot(worldNormal, sunDir));
        float snowSunVis = shadowVis * cloudShadow * skyLight * dayFactor * sunFacing * (1.0 - rainStrength * 0.85);
        if (snowSunVis > 0.02) {
            vec3 halfVec = normalize(-viewDir + sunDir);
            float NdotH = max(dot(worldNormal, halfVec), 0.0);
            float glare = pow(NdotH, 14.0) * 0.22;

            vec3 innerSeed = floor(worldPos - worldNormal * 0.02);
            vec2 snowUV = (abs(worldNormal.y) > 0.5) ? worldPos.xz
                        : ((abs(worldNormal.x) > 0.5) ? worldPos.yz : worldPos.xy);
            float planeId = (abs(worldNormal.y) > 0.5) ? innerSeed.y
                          : ((abs(worldNormal.x) > 0.5) ? innerSeed.x : innerSeed.z);

            vec2 sp = snowUV * 26.0;
            vec2 sCell = floor(sp);
            vec2 sF = fract(sp) - 0.5;

            vec3 cellKey = vec3(sCell, planeId);
            float r1 = hash31(cellKey);
            float r2 = hash31(cellKey + vec3(19.7, 37.3, 11.1));
            float r3 = hash31(cellKey + vec3(53.1, 13.9, 29.3));

            vec2 grainCenter = (vec2(r1, r2) - 0.5) * 0.48;
            float grainMask = smoothstep(0.22, 0.04, length(sF - grainCenter));

            vec3 microNormal = normalize(worldNormal + (vec3(r1, r2, r3) - 0.5) * 1.15);
            float glint = pow(max(dot(microNormal, halfVec), 0.0), 48.0);
            float sparse = smoothstep(0.68, 0.96, r3);
            float distFade = smoothstep(18.0, 2.5, length(vPlayerPos));

            float sparkle = grainMask * glint * sparse * distFade * 0.46;

            vec3 snowSpecCol = mix(vec3(1.00, 0.98, 0.95), vec3(1.00, 0.80, 0.58), sunsetFactor);
            shaded += snowSpecCol * (glare + sparkle) * snowSunVis;
        }
    }

    float wetLevel = clamp(max(wetness, rainStrength * 0.85), 0.0, 1.0);

    if (wetLevel > 0.01 && isLeaf > 0.5 && isEyeInWater == 0) {
        float leafWet = wetLevel * smoothstep(0.25, 0.85, vLmCoord.y);
        shaded *= mix(1.0, 0.78, leafWet * 0.55);

        vec3 skyGloss = mix(vec3(0.10, 0.14, 0.22), vec3(0.55, 0.66, 0.78), dayFactor) * weatherSkyScale;
        skyGloss = mix(skyGloss, vec3(0.95, 0.58, 0.34), sunsetFactor * 0.65 * (1.0 - rainStrength * 0.8));

        vec3 halfVec = normalize(-viewDir + sunDir);
        float spec = pow(max(dot(worldNormal, halfVec), 0.0), 28.0) * (1.0 - rainStrength * 0.65) * shadowVis;
        float fresnel = 0.12 + 0.48 * pow(1.0 - max(dot(worldNormal, -viewDir), 0.0), 3.0);

        shaded += (skyGloss * fresnel * 0.34 + vec3(1.0, 0.95, 0.86) * spec * 0.42) * leafWet;
    }

    if (wetLevel > 0.01 && worldNormal.y > 0.75 && vLmCoord.y > 0.75 && isFoliage < 0.5 && isEmissive < 0.5 && isEnergy < 0.5 && isSnow < 0.5 && isEyeInWater == 0) {
        float skyOpen = smoothstep(0.75, 0.94, vLmCoord.y);
        shaded *= mix(1.0, 0.74, wetLevel * skyOpen * 0.65);

        float n1 = valueNoise(worldPos.xz * 0.24);
        float n2 = valueNoise(worldPos.xz * 0.75 + vec2(13.7, 29.1));
        float puddleNoise = n1 * 0.68 + n2 * 0.32;

        // 地面一面に広がりすぎないよう窪みに自然に溜まる面積へ調整
        float puddleShape = smoothstep(0.54, 0.64, puddleNoise);
        float puddleMask = puddleShape * smoothstep(0.05, 0.45, wetLevel) * skyOpen;

        if (puddleMask > 0.01) {
            // 水たまり直下の地面をしっかり濡らして暗くし、透け感と深みを出す
            shaded *= mix(1.0, 0.58, puddleMask);

            // 雨上がりでもわずかな風のさざ波を入れて平面のペンキ感を消す
            float t = frameTimeCounter;
            float w1 = valueNoise(worldPos.xz * 3.8 + vec2(t * 0.45, t * 0.22));
            float w2 = valueNoise(worldPos.xz * 7.5 - vec2(t * 0.32, t * 0.55));
            vec3 puddleNormal = normalize(worldNormal + vec3((w1 - 0.5) * 0.08, 0.0, (w2 - 0.5) * 0.08));

            if (rainStrength > 0.05) {
                vec2 cell = floor(worldPos.xz * 2.2);
                vec2 f = fract(worldPos.xz * 2.2) - 0.5;
                float rnd = hash21(cell);
                float phase = fract(t * 1.45 + rnd * 7.0);
                float d = length(f);
                float ripple = sin((d - phase * 0.45) * 44.0) * exp(-d * 6.5) * (1.0 - phase) * rainStrength;
                puddleNormal = normalize(puddleNormal + vec3(f.x, 0.0, f.y) * ripple * 0.95);
            }

            vec3 reflDir = reflect(viewDir, puddleNormal);
            float NdotV = clamp(dot(puddleNormal, -viewDir), 0.0, 1.0);
            // 水本来のフレネル反射：真上からは地面が透け、斜めから見ると鏡のように空が映る
            float fresnel = 0.08 + 0.92 * pow(1.0 - NdotV, 3.2);

            float reflUp = clamp(reflDir.y, 0.0, 1.0);
            vec3 dayRefl = mix(vec3(0.58, 0.78, 0.96), vec3(0.16, 0.42, 0.84), pow(reflUp, 0.65));
            vec3 nightRefl = mix(vec3(0.035, 0.065, 0.14), vec3(0.012, 0.024, 0.065), pow(reflUp, 0.65));
            vec3 skyReflCol = mix(nightRefl, dayRefl, dayFactor);
            skyReflCol = mix(skyReflCol, vec3(0.98, 0.50, 0.20), sunsetFactor * 0.88);
            skyReflCol = mix(skyReflCol, vec3(0.38, 0.09, 0.09), bloodMoon * 0.65);

            // 空の雲を水たまりにも映し込む
            #ifdef ENABLE_CLOUDS
            if (reflDir.y > 0.02 && CLOUD_AMOUNT > 0) {
                vec2 cUV = reflDir.xz / (reflDir.y + 0.14) * 1.35 + cameraPosition.xz * 0.0008 + vec2(t * 0.012, t * 0.005);
                float cNoise = valueNoise(cUV) * 0.68 + valueNoise(cUV * 2.2 - vec2(t * 0.018, 0.0)) * 0.32;
                float cCov = mix(0.66, 0.32, float(CLOUD_AMOUNT) / 10.0);
                float cMask = smoothstep(cCov, cCov + 0.25, cNoise) * smoothstep(0.02, 0.22, reflDir.y);
                vec3 cCol = mix(vec3(0.10, 0.14, 0.22), vec3(0.96, 0.98, 1.00), dayFactor);
                cCol = mix(cCol, vec3(1.00, 0.62, 0.32), sunsetFactor * 0.85);
                skyReflCol = mix(skyReflCol, cCol, cMask * 0.78 * (1.0 - weatherCover * 0.8));
            }
            #endif

            vec3 stormRefl = vec3(0.28, 0.32, 0.39) * mix(0.22, 1.0, dayFactor) * mix(1.0, 0.48, thunderStrength);
            skyReflCol = mix(skyReflCol, stormRefl, weatherCover * 0.85);

            float reflVis = mix(0.45, 1.0, shadowVis * cloudShadow);
            vec3 halfVec = normalize(-viewDir + sunDir);
            float sunGlint = pow(max(dot(puddleNormal, halfVec), 0.0), 64.0) * dayFactor * (1.0 - rainStrength * 0.85) * shadowVis * cloudShadow;

            float reflStrength = clamp(puddleMask * fresnel * 0.92 * reflVis, 0.0, 0.88);
            shaded = mix(shaded, skyReflCol, reflStrength);
            shaded += vec3(1.0, 0.96, 0.86) * sunGlint * puddleMask * 0.95;
        }
    }

    bool swampGrassTint = (vColor.r > 0.26 && vColor.g > 0.26 && vColor.r > vColor.g * 0.80 && vColor.b < vColor.g * 0.70 && worldPos.y > 58.0 && worldPos.y < 74.0);
    float swampMask = (isSwampBlk > 0.5 || swampGrassTint) ? 1.0 : 0.0;
    if (swampMask > 0.5 && nightFactor > 0.05 && worldNormal.y > 0.4) {
        float gasPulse = valueNoise(worldPos.xz * 0.35 + vec2(frameTimeCounter * 0.14, -frameTimeCounter * 0.09));
        shaded += vec3(0.10, 0.32, 0.38) * smoothstep(0.48, 0.82, gasPulse) * nightFactor * 0.35;
    }

    if (isSculk > 0.5) {
        float mist = valueNoise(worldPos.xz * 0.25 + vec2(frameTimeCounter * 0.12, frameTimeCounter * 0.08));
        shaded = mix(shaded, vec3(0.03, 0.19, 0.24), mist * 0.28);
    }

    float portalMask = (isPortal > 0.5) ? 1.0 : 0.0;
    if (portalMask > 0.5) {
        heatSignal = max(heatSignal, 0.72);
    }

    color = vec4(shaded, albedo.a);
    auxOut = vec4(clamp(heatSignal, 0.0, 1.0), portalMask, clamp(vLmCoord.y, 0.0, 1.0), 1.0);
    envOut = vec4(isSculk, swampMask, isBamboo, 1.0);
}