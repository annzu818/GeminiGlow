#version 410 compatibility

uniform sampler2D lightmap;
uniform sampler2D gtexture;
uniform sampler2D depthtex1;
uniform mat4 gbufferProjectionInverse;
uniform mat4 gbufferModelViewInverse;
uniform vec3 sunPosition;
uniform vec3 moonPosition;
uniform vec3 fogColor;
uniform float viewWidth;
uniform float viewHeight;
uniform float frameTimeCounter;
uniform float rainStrength;
uniform float thunderStrength;
uniform int moonPhase;
uniform int heldItemId;
uniform int heldBlockLightValue;
uniform int heldItemId2;
uniform int heldBlockLightValue2;

in vec2 vTexCoord;
in vec2 vLmCoord;
in vec4 vColor;
in vec3 vWorldPos;
in vec3 vPlayerPos;
in vec3 vWorldNormal;
in float vIsWater;
in float vIsPortal;

/* RENDERTARGETS: 0,2,3 */
layout(location = 0) out vec4 color;
layout(location = 1) out vec4 auxOut;
layout(location = 2) out vec4 envOut;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float waterNoise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash21(i);
    float b = hash21(i + vec2(1.0, 0.0));
    float c = hash21(i + vec2(0.0, 1.0));
    float d = hash21(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float waterHeight(vec2 p, float t) {
    mat2 rot1 = mat2(0.80, -0.60, 0.60, 0.80);
    mat2 rot2 = mat2(0.64,  0.77, -0.77, 0.64);

    vec2 p1 = p * 0.55 + vec2(t * 0.30, t * 0.14);
    vec2 p2 = (rot1 * p) * 1.15 + vec2(-t * 0.24, t * 0.36);
    vec2 p3 = (rot2 * p) * 2.25 + vec2(t * 0.42, -t * 0.28);

    return waterNoise(p1) * 0.52 + waterNoise(p2) * 0.31 + waterNoise(p3) * 0.17;
}

vec2 getRainRipples(vec2 xz, float dist) {
    if (rainStrength < 0.02 || dist > 32.0) return vec2(0.0);

    vec2 totalGrad = vec2(0.0);
    float distFade = smoothstep(32.0, 8.0, dist);

    for (int layer = 0; layer < 2; layer++) {
        float scale = (layer == 0) ? 1.85 : 2.95;
        vec2 offset = (layer == 0) ? vec2(0.0) : vec2(17.3, 41.9);
        vec2 p = xz * scale + offset;
        vec2 cell = floor(p);
        vec2 f = fract(p) - 0.5;

        float rnd = hash21(cell);
        vec2 center = (vec2(rnd, fract(rnd * 31.7)) - 0.5) * 0.38;
        vec2 diff = f - center;
        float d = length(diff);

        float phase = fract(frameTimeCounter * (1.25 + float(layer) * 0.35) + rnd * 9.0);
        float radius = phase * 0.46;
        float wave = sin((d - radius) * 46.0) * exp(-abs(d - radius) * 16.0) * (1.0 - phase);
        vec2 dir = diff / max(d, 0.001);
        totalGrad += dir * wave;
    }

    return totalGrad * rainStrength * distFade * 0.42;
}

vec3 getWaterNormal(vec3 worldPos, vec3 baseNormal, float dist, float skyOpen, float waterfallMask) {
    float t = frameTimeCounter;
    float distAtten = mix(1.0, 0.32, smoothstep(16.0, 85.0, dist));

    if (waterfallMask > 0.5) {
        vec3 tangent = (abs(baseNormal.x) > 0.5) ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
        float horiz = (abs(baseNormal.x) > 0.5) ? worldPos.z : worldPos.x;
        float eps = 0.06;

        vec2 uv0 = vec2(horiz * 4.8, worldPos.y * 1.15 + t * 5.2);
        vec2 uvT = vec2((horiz + eps) * 4.8, worldPos.y * 1.15 + t * 5.2);
        vec2 uvY = vec2(horiz * 4.8, (worldPos.y + eps) * 1.15 + t * 5.2);

        float h0 = waterNoise(uv0) * 0.65 + waterNoise(uv0 * 2.1 + vec2(3.7, t * 2.2)) * 0.35;
        float hT = waterNoise(uvT) * 0.65 + waterNoise(uvT * 2.1 + vec2(3.7, t * 2.2)) * 0.35;
        float hY = waterNoise(uvY) * 0.65 + waterNoise(uvY * 2.1 + vec2(3.7, t * 2.2)) * 0.35;

        float strength = 0.14 * distAtten;
        float dT = (h0 - hT) / eps * strength;
        float dY = (h0 - hY) / eps * strength * 0.55;
        return normalize(baseNormal + tangent * dT + vec3(0.0, dY, 0.0));
    }

    vec2 p = worldPos.xz;
    float eps = 0.08;

    float h0 = waterHeight(p, t);
    float hx = waterHeight(p + vec2(eps, 0.0), t);
    float hz = waterHeight(p + vec2(0.0, eps), t);

    float strength = 0.34 * distAtten;

    float dx = (h0 - hx) / eps * strength;
    float dz = (h0 - hz) / eps * strength;

    float flatWeight = smoothstep(0.2, 0.8, abs(baseNormal.y));
    vec2 rainRipple = (skyOpen > 0.72) ? getRainRipples(p, dist) * flatWeight : vec2(0.0);

    return normalize(baseNormal + vec3(dx + rainRipple.x, 0.0, dz + rainRipple.y) * mix(0.2, 1.0, flatWeight));
}

vec3 getHeldLightColor(int itemId, float flicker) {
    if (itemId == 101) return vec3(0.28, 0.78, 1.00) * (0.95 + 0.05 * flicker);
    if (itemId == 102) return vec3(0.75, 0.96, 1.00);
    if (itemId == 103) return vec3(1.00, 0.22, 0.14) * (0.94 + 0.06 * flicker);
    return vec3(1.00, 0.62, 0.24) * (0.94 + 0.06 * flicker);
}

vec3 computeSingleHandLight(vec3 playerPos, vec3 worldNormal, int lightVal, int itemId) {
    if (lightVal <= 0) return vec3(0.0);

    float level = clamp(float(lightVal) / 15.0, 0.0, 1.0);
    vec3 toLight = vec3(0.0, -0.22, 0.0) - playerPos;
    float dist = length(toLight);
    float radius = 2.5 + float(lightVal) * 0.95;
    if (dist >= radius) return vec3(0.0);

    vec3 lightDir = toLight / max(dist, 0.001);
    float atten = pow(clamp(1.0 - dist / radius, 0.0, 1.0), 1.75);
    float flicker = sin(frameTimeCounter * 6.5) * 0.55 + sin(frameTimeCounter * 14.3) * 0.45;
    float diffuse = clamp(dot(worldNormal, lightDir) * 0.55 + 0.45, 0.20, 1.0);

    return getHeldLightColor(itemId, flicker) * atten * diffuse * mix(0.45, 1.35, level);
}

vec3 getDynamicHandLight(vec3 playerPos, vec3 worldNormal) {
    vec3 mainHand = computeSingleHandLight(playerPos, worldNormal, heldBlockLightValue, heldItemId);
    vec3 offHand  = computeSingleHandLight(playerPos, worldNormal, heldBlockLightValue2, heldItemId2);
    return max(mainHand, offHand);
}

vec3 computeSkyReflection(vec3 reflectDir, vec3 sunDir, float dayFactor, float nightFactor, float sunsetFactor, float bloodMoon) {
    float up = clamp(reflectDir.y, 0.0, 1.0);

    vec3 dayZenith     = vec3(0.14, 0.40, 0.86);
    vec3 dayHorizon    = vec3(0.62, 0.82, 0.98);
    vec3 sunsetZenith  = vec3(0.32, 0.16, 0.42);
    vec3 sunsetMid     = vec3(0.95, 0.36, 0.18);
    vec3 sunsetHorizon = vec3(1.00, 0.58, 0.14);
    vec3 nightZenith   = mix(vec3(0.012, 0.022, 0.060), vec3(0.055, 0.010, 0.015), bloodMoon);
    vec3 nightHorizon  = mix(vec3(0.035, 0.068, 0.145), vec3(0.19, 0.032, 0.030), bloodMoon);

    vec3 baseZenith  = mix(nightZenith, dayZenith, dayFactor);
    vec3 baseHorizon = mix(nightHorizon, dayHorizon, dayFactor);
    vec3 baseSky = mix(baseHorizon, baseZenith, pow(up, 0.62));

    vec3 sunsetSky = mix(sunsetHorizon, sunsetMid, smoothstep(0.0, 0.32, up));
    sunsetSky = mix(sunsetSky, sunsetZenith, smoothstep(0.22, 0.85, up));

    vec3 skyCol = mix(baseSky, sunsetSky, clamp(sunsetFactor * 0.98, 0.0, 1.0));

    float sunDot = max(dot(reflectDir, sunDir), 0.0);
    skyCol += vec3(1.0, 0.48, 0.10) * sunsetFactor * (0.35 + 0.85 * pow(sunDot, 1.5)) * 0.72;

    bool isAuroraNight = (moonPhase == 2 || moonPhase == 4 || moonPhase == 6);
    if (isAuroraNight && nightFactor > 0.05 && rainStrength < 0.8) {
        float shimmer = waterNoise(reflectDir.xz * 3.0 + vec2(frameTimeCounter * 0.08, 0.0));
        vec3 auroraTint = mix(vec3(0.12, 0.85, 0.52), vec3(0.55, 0.25, 0.88), shimmer);
        skyCol += auroraTint * shimmer * nightFactor * (1.0 - rainStrength) * 0.24;
    }

    float stormDark = mix(1.0, 0.44, thunderStrength);
    vec3 rainZenith  = mix(vec3(0.025, 0.032, 0.050), vec3(0.20, 0.24, 0.31), dayFactor) * stormDark;
    vec3 rainHorizon = mix(vec3(0.042, 0.050, 0.075), vec3(0.36, 0.40, 0.47), dayFactor) * stormDark;
    vec3 rainSky = mix(rainHorizon, rainZenith, pow(up, 0.6));
    skyCol = mix(skyCol, rainSky, max(rainStrength, thunderStrength) * 0.88);

    return skyCol;
}

void main() {
    vec4 albedo = texture(gtexture, vTexCoord) * vColor;

    vec3 sunDir = length(sunPosition) > 0.001
        ? normalize((gbufferModelViewInverse * vec4(sunPosition, 0.0)).xyz)
        : vec3(0.0, 1.0, 0.0);
    vec3 moonDir = length(moonPosition) > 0.001
        ? normalize((gbufferModelViewInverse * vec4(moonPosition, 0.0)).xyz)
        : -sunDir;

    float dayFactor = smoothstep(-0.12, 0.28, sunDir.y);
    float nightFactor = smoothstep(0.08, -0.18, sunDir.y);
    float sunsetFactor = exp(-pow((sunDir.y - 0.04) / 0.22, 2.0));
    float bloodMoon = (moonPhase == 0) ? nightFactor : 0.0;

    float weatherSkyScale = mix(1.0, mix(0.82, 0.68, dayFactor), rainStrength)
                          * mix(1.0, mix(0.78, 0.66, dayFactor), thunderStrength);
    float skyOnlyWeight = smoothstep(0.15, 0.95, vLmCoord.y) * (1.0 - smoothstep(0.35, 0.90, vLmCoord.x));
    vec3 light = texture(lightmap, vLmCoord).rgb * mix(1.0, weatherSkyScale, skyOnlyWeight);

    float torchGlow = pow(clamp(vLmCoord.x, 0.0, 1.0), 3.0);
    light += vec3(0.42, 0.20, 0.04) * torchGlow;

    vec3 baseNormal = normalize(vWorldNormal);
    vec3 handLight = getDynamicHandLight(vPlayerPos, baseNormal);
    float existingLuma = dot(light, vec3(0.2126, 0.7152, 0.0722));
    float darkBoost = mix(1.0, 0.30, smoothstep(0.45, 1.15, existingLuma));
    light += handLight * darkBoost;

    if (vIsPortal > 0.5) {
        vec3 portalCol = albedo.rgb * (light + vec3(1.8, 0.8, 2.2));
        color = vec4(portalCol, albedo.a);
        auxOut = vec4(0.75, 1.0, 0.0, 1.0);
        envOut = vec4(0.0, 0.0, 0.0, 0.0);
        return;
    }

    if (vIsWater < 0.5) {
        color = vec4(albedo.rgb * light, albedo.a);
        auxOut = vec4(0.0, 0.0, 0.0, 0.0);
        envOut = vec4(0.0, 0.0, 0.0, 0.0);
        return;
    }

    float dist = length(vPlayerPos);
    float waterfallMask = smoothstep(0.55, 0.15, abs(baseNormal.y));
    vec3 waterNormal = getWaterNormal(vWorldPos, baseNormal, dist, vLmCoord.y, waterfallMask);
    vec3 viewDir = vPlayerPos / max(dist, 0.001);

    vec2 screenUV = gl_FragCoord.xy / vec2(max(viewWidth, 1.0), max(viewHeight, 1.0));
    float bottomDepth = texture(depthtex1, screenUV).r;
    float waterThickness = 14.0;
    if (bottomDepth < 0.9999) {
        vec3 bNdc = vec3(screenUV, bottomDepth) * 2.0 - 1.0;
        vec4 bView = gbufferProjectionInverse * vec4(bNdc, 1.0);
        bView.xyz /= bView.w;
        waterThickness = max(length(bView.xyz) - dist, 0.0);
    }
    float depthFactor = 1.0 - exp(-waterThickness * 0.22);

    float skyVis = smoothstep(0.10, 0.95, vLmCoord.y);

    vec3 reflectDir = reflect(viewDir, waterNormal);
    reflectDir.y = max(reflectDir.y, 0.01);
    reflectDir = normalize(reflectDir);

    float NdotV = clamp(dot(waterNormal, -viewDir), 0.0, 1.0);
    float fresnel = 0.18 + 0.82 * pow(1.0 - NdotV, 2.6);
    float reflFactor = clamp(mix(fresnel, max(fresnel, 0.56), sunsetFactor * 0.65) * skyVis, 0.0, 0.92);
    reflFactor *= mix(1.0, 0.36, waterfallMask);

    vec3 shallowTint = mix(vec3(0.14, 0.62, 0.66), vec3(0.05, 0.14, 0.26), nightFactor);
    vec3 deepTint    = mix(vec3(0.02, 0.16, 0.34), vec3(0.015, 0.04, 0.11), nightFactor);
    vec3 waterTint = mix(shallowTint, deepTint, depthFactor);
    waterTint = mix(waterTint, vec3(0.22, 0.04, 0.05), bloodMoon * 0.75);
    waterTint = mix(waterTint, vec3(0.62, 0.28, 0.15), sunsetFactor * 0.68);
    float tintWeight = mix(0.45, 0.78, depthFactor) * mix(1.0, 0.58, waterfallMask);
    vec3 waterBase = mix(albedo.rgb, waterTint, tintWeight) * light;

    vec3 skyRefl = computeSkyReflection(reflectDir, sunDir, dayFactor, nightFactor, sunsetFactor, bloodMoon);
    vec3 finalColor = mix(waterBase, skyRefl, reflFactor);

    finalColor += handLight * darkBoost * (0.16 + 0.24 * reflFactor);

    bool isMoon = sunDir.y < -0.04;
    vec3 activeLightDir = isMoon ? moonDir : sunDir;
    vec3 moonGlisten = mix(vec3(0.64, 0.84, 1.00), vec3(1.00, 0.24, 0.18), bloodMoon);
    vec3 glistenColor = isMoon
        ? moonGlisten
        : mix(vec3(1.00, 0.44, 0.10), vec3(1.00, 0.96, 0.86), smoothstep(0.0, 0.28, sunDir.y));

    float lightAboveHorizon = smoothstep(-0.08, 0.06, activeLightDir.y);

    vec3 halfVec = normalize(-viewDir + activeLightDir);
    float NdotH = max(dot(waterNormal, halfVec), 0.0);
    float softSheen  = pow(NdotH, 24.0) * (isMoon ? 0.22 : mix(0.34, 0.62, sunsetFactor));
    float sharpGlint = pow(NdotH, 125.0) * (isMoon ? 0.85 : mix(1.25, 1.65, sunsetFactor));

    float horizLen = length(viewDir.xz);
    vec2 viewXZ = horizLen > 0.001 ? (viewDir.xz / horizLen) : vec2(0.0, 1.0);
    vec2 lightXZ = length(activeLightDir.xz) > 0.001 ? normalize(activeLightDir.xz) : viewXZ;
    float azimuthAlign = max(dot(viewXZ, lightXZ), 0.0);

    float rippleGlint = pow(smoothstep(0.0, 0.18, dot(waterNormal.xz, lightXZ) + 0.05), 2.0);
    float shimmerRoad = pow(azimuthAlign, isMoon ? 16.0 : mix(12.0, 7.5, sunsetFactor))
                      * (0.10 + 0.42 * rippleGlint)
                      * smoothstep(0.15, 0.55, horizLen)
                      * mix(1.0, 1.75, sunsetFactor)
                      * (1.0 - waterfallMask);

    float rawSpec = (softSheen + sharpGlint + shimmerRoad)
                  * skyVis * lightAboveHorizon * (1.0 - rainStrength * 0.85);
    float specStrength = rawSpec / (1.0 + rawSpec * 0.62);

    finalColor += glistenColor * specStrength;

    if (sunsetFactor > 0.05 && rainStrength < 0.8 && waterfallMask < 0.5) {
        float sunsetPath = pow(azimuthAlign, 4.5) * smoothstep(0.12, 0.65, horizLen) * (0.35 + 0.65 * rippleGlint);
        finalColor += vec3(1.00, 0.42, 0.12) * sunsetPath * sunsetFactor * skyVis * (1.0 - rainStrength) * 0.45;
    }

    float foamMask = 0.0;
    if (waterfallMask > 0.02) {
        float fallHoriz = (abs(baseNormal.x) > 0.5) ? vWorldPos.z : vWorldPos.x;
        float t = frameTimeCounter;

        float streak1   = waterNoise(vec2(fallHoriz * 7.5,        vWorldPos.y * 0.90 + t * 5.2));
        float streak2   = waterNoise(vec2(fallHoriz * 15.0 + 7.3, vWorldPos.y * 1.65 + t * 8.4));
        float fineSpray = waterNoise(vec2(fallHoriz * 26.0 - 3.1, vWorldPos.y * 4.20 + t * 11.5));

        float ribbons  = smoothstep(0.56, 0.88, streak1 * 0.55 + streak2 * 0.45);
        float droplets = smoothstep(0.64, 0.92, fineSpray) * smoothstep(0.40, 0.72, streak1);
        float splashZone = (1.0 - smoothstep(0.20, 1.20, waterThickness)) * smoothstep(0.35, 0.78, streak2);

        float fallFoam = ribbons * 0.48 + droplets * 0.30 + splashZone * 0.32;
        foamMask = max(foamMask, waterfallMask * clamp(fallFoam, 0.0, 0.68));
    }

    float edgeNoise = waterNoise(vWorldPos.xz * 5.5 + frameTimeCounter * 0.7) * 0.6
                    + waterNoise(vWorldPos.xz * 12.0 - frameTimeCounter * 1.1) * 0.4;
    float edgeFoam = (baseNormal.y > 0.75 ? 1.0 : 0.0)
                   * (1.0 - smoothstep(0.02, 0.24, waterThickness))
                   * smoothstep(0.58, 0.86, edgeNoise) * 0.28;
    foamMask = clamp(max(foamMask, edgeFoam), 0.0, 0.72);

    vec3 foamTint = mix(vec3(0.86, 0.93, 0.98), vec3(1.00, 0.88, 0.78), sunsetFactor * 0.6);
    vec3 foamCol = foamTint * light;
    finalColor = mix(finalColor, foamCol, foamMask * 0.58);

    float baseAlpha = mix(0.24, 0.90, depthFactor);
    float surfaceAlpha = clamp(max(baseAlpha, reflFactor * 0.85) + specStrength * 0.25 + foamMask * 0.20, 0.22, 0.95);
    float fallAlpha = mix(0.38, 0.72, foamMask);
    float alpha = mix(surfaceAlpha, fallAlpha, waterfallMask);

    color = vec4(finalColor, alpha);
    auxOut = vec4(0.0, 0.0, clamp(vLmCoord.y, 0.0, 1.0), 1.0);
    envOut = vec4(0.0, 0.0, 0.0, 0.0);
}