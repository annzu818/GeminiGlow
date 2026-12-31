// GeminiGlow シェーダー設定（Iris専用最適化版）

// --- 影の設定 ---
#define ENABLE_SHADOWS
const int shadowMapResolution = 2048; // [512 1024 2048 4096]
const float shadowDistance = 80.0; // [48.0 64.0 80.0 112.0 144.0]
#define SHADOW_BRIGHTNESS 0.45 // [0.25 0.35 0.45 0.55 0.65]
#define ENABLE_CLOUD_SHADOWS
#define ENABLE_SSAO
#define SHADOW_ENTITIES
//#define SHADOW_BLOCK_ENTITIES

// --- 雨の濡れ・乾き速度（秒） ---
const float wetnessHalfLife = 12.0;
const float drynessHalfLife = 75.0;

// --- 空・雲の設定 ---
#define ENABLE_CLOUDS
#define CLOUD_AMOUNT 5 // [0 1 2 3 4 5 6 7 8 9 10]
#define ENABLE_MILKY_WAY

// --- 揺れの設定 ---
#define WAVING_STRENGTH 1.0 // [0.0 0.5 1.0 1.5 2.0]

// --- ブルーム・演出の設定 ---
#define ENABLE_BLOOM
#define BLOOM_STRENGTH 1.0 // [0.5 1.0 1.5 2.0]
#define ENABLE_GODRAYS
#define ENABLE_INDIRECT_LIGHT
#define ENABLE_AUTO_EXPOSURE
#define ENABLE_RAIN_LENS
#define ENABLE_CHROMATIC_ABERRATION

// --- 独自ギミック設定 ---
#define ENABLE_BIOLUM_FIREFLIES
//#define ENABLE_PLANET_SKY
#define ENABLE_SPEED_LINES
#define ENABLE_CAVE_HEARTBEAT
#define ENABLE_ENERGY_PULSE
#define ENABLE_GRAVITY_LENS
#define ENABLE_THERMO