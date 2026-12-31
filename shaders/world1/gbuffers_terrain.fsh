#version 410 compatibility

uniform sampler2D lightmap;
uniform sampler2D gtexture;
uniform float frameTimeCounter;
uniform int heldItemId;
uniform int heldBlockLightValue;
uniform int heldItemId2;
uniform int heldBlockLightValue2;

in vec2 vTexCoord;
in vec2 vLmCoord;
in vec4 vColor;
in vec3 vPlayerPos;
in vec3 vWorldNormal;

/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 color;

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
    float diffuse = clamp(dot(worldNormal, lightDir) * 0.55 + 0.45, 0.25, 1.0);

    return getHeldLightColor(itemId, flicker) * atten * diffuse * mix(0.45, 1.35, level);
}

void main() {
    vec4 albedo = texture(gtexture, vTexCoord) * vColor;
    if (albedo.a < 0.1) {
        discard;
    }

    vec3 worldNormal = normalize(vWorldNormal);
    vec3 vanillaLight = texture(lightmap, vLmCoord).rgb;

    // 頭上の星雲からの淡い紫色の立体ライティング
    vec3 endLightDir = normalize(vec3(0.25, 0.90, -0.35));
    float endDiffuse = dot(worldNormal, endLightDir) * 0.5 + 0.5;
    vec3 endTint = mix(vec3(0.68, 0.62, 0.88), vec3(1.02, 0.96, 1.18), endDiffuse);

    // エンドロッド・松明・ランタンなどの発光を強調
    float glow = pow(clamp(vLmCoord.x, 0.0, 1.0), 2.6);
    vec3 finalLight = vanillaLight * endTint + vec3(0.62, 0.44, 0.82) * glow;

    // 手持ち光源
    vec3 handLight = max(
        computeSingleHandLight(vPlayerPos, worldNormal, heldBlockLightValue, heldItemId),
        computeSingleHandLight(vPlayerPos, worldNormal, heldBlockLightValue2, heldItemId2)
    );
    float existingLuma = dot(finalLight, vec3(0.2126, 0.7152, 0.0722));
    finalLight += handLight * mix(1.0, 0.35, smoothstep(0.45, 1.25, existingLuma));

    color = vec4(albedo.rgb * finalLight, albedo.a);
}