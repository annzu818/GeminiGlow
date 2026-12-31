<div align="center">
  <!-- アイコン画像をリポジトリ内の assets/icon.png に置くと表示されます -->
  <img src="./assets/icon.png" alt="GeminiGlow Icon" width="140" />

  <h1>GeminiGlow Shader Pack</h1>

  <p>
    <strong>A lightweight, atmospheric Iris-exclusive shader pack for Minecraft Java Edition</strong><br />
    軽量さと高い没入感の両立を目指した、Iris 専用の Minecraft シェーダーパック
  </p>

  <p>
    <img src="https://img.shields.io/badge/Minecraft-26.3-52a535?style=for-the-badge" alt="Minecraft 26.3" />
    <img src="https://img.shields.io/badge/Loader-Iris%20Exclusive-7b68ee?style=for-the-badge" alt="Iris Exclusive" />
    <a href="https://modrinth.com/shader/geminiglow-shader-pack/">
      <img src="https://img.shields.io/badge/Download-Modrinth-1bd96a?style=for-the-badge&logo=modrinth&logoColor=white" alt="Modrinth" />
    </a>
    <a href="./LICENSE.txt">
      <img src="https://img.shields.io/badge/License-MIT-blue?style=for-the-badge" alt="MIT License" />
    </a>
  </p>

  <p>
    <a href="#english">🇺🇸 English</a> &nbsp;|&nbsp; <a href="#日本語">🇯🇵 日本語</a>
  </p>
</div>

---

<a id="english"></a>

## 🇺🇸 English

**GeminiGlow** is a lightweight, atmospheric **Iris-exclusive** shader pack for Minecraft Java Edition by **acl403**.  
Designed to keep vanilla playability clean and crisp while elevating atmosphere, it leverages Iris-specific optimizations (reduced-resolution effects, quarter-res bloom, conditional shadow pass skipping) alongside a suite of toggleable visual gimmicks.

> [!WARNING]
> **Iris Shaders Exclusive — Not Compatible with OptiFine**  
> Tested on **Minecraft 26.3** with **Iris Shaders**. Because this pack relies on Iris-specific pipeline features (`size.buffer`, conditional pass skipping, shadow controls, and automatic block emission attributes), it will not work on OptiFine.

### 📸 Screenshots

<!-- スクショを assets/ フォルダに入れたら、以下のファイル名を書き換えてください -->
| Sunset & Water | Night & 3D Fireflies |
| :---: | :---: |
| ![Sunset](./assets/screenshot_sunset.jpg) | ![Night](./assets/screenshot_night.jpg) |
| **Rain Puddles & Rainbow** | **Atmosphere & Shadows** |
| ![Rain](./assets/screenshot_rain.jpg) | ![Day](./assets/screenshot_day.jpg) |

### ✨ Key Features

- **Sky, Weather & Time:** Atmospheric scattering, 3-stage weather lighting (Clear / Rain / Thunderstorm), procedural clouds & cloud shadows, double rainbows after rain, lunar-linked night brightness, Blood Moon, auroras, Milky Way, and high-altitude cloud seas.
- **Lighting & Shadows:** Smooth hardware-filtered shadows, SSAO contact shadows, colored indirect lighting, above/underwater godrays, auto exposure, fast quarter-res bloom, dynamic hand light, and automatic modded light block emission.
- **Water, Snow & Biomes:** Depth-based water transparency, sunset reflections, translucent waterfalls with spray, underwater caustics, powder snow & lava fog, sparkling snow crystals, reflective rain puddles with cloud reflections, wet glossy leaves, pitch-responsive raindrops (auto-disabled under roofs), plus custom Nether & End lighting.
- **Bilingual Settings UI:** Full **English & Japanese** shader settings menu with `Low` / `Medium (Recommended)` / `High` presets.

### 🎮 Unique Gimmicks (All Toggleable)

| Gimmick | How to Use / Notes |
| :--- | :--- |
| **Spyglass Thermography** | Move a spyglass to your **offhand (`F` key)** and zoom in *(or mainhand spyglass + redstone item in offhand)*. |
| **Bioluminescent Plants & 3D Fireflies** | Flowers glow softly at night while 3D fireflies drift outdoors (automatically culled indoors). |
| **Sprint & Elytra Radial Blur** | Smooth radial motion blur and subtle chromatic aberration at high speed. |
| **Living Energy Pulse** | Flowing light waves across redstone, sculk, and amethyst. |
| **Portal Gravitational Distortion** | Space-warping lens distortion near Nether and End portals. |
| **Cave Heartbeat Immersion** | Atmospheric pulse and desaturation in unlit, pitch-dark caves. |
| **Alien Sky** | Adds a ringed planet and shooting stars *(OFF by default — enable in `Shader Pack Settings → Unique Gimmicks`)*. |

### 📥 Installation

1. Install **[Iris Shaders](https://modrinth.com/mod/iris)** for **Minecraft 26.3**.
2. Download the latest release `.zip` from **[Modrinth](https://modrinth.com/shader/geminiglow-shader-pack/)** or the **[Releases](https://github.com/annzu818/GeminiGlow/releases)** page.
3. Place the `.zip` file directly into `.minecraft/shaderpacks` (**do not unzip it**).
4. In-game, go to **Options → Video Settings → Shader Packs**, select **GeminiGlow**, and click **Apply**.

> [!TIP]
> Avoid using GitHub's green **Code → Download ZIP** button to install directly—it wraps the pack in an extra folder. Always download the ready-to-use `.zip` from **Modrinth** or **GitHub Releases**.

### ⚡ Performance Tips

- Switch the profile preset to **Low** for lighter hardware.
- Around bases with many chests, signs, or item frames, keep **Block Entity Shadows** disabled for a large FPS boost.
- Turning off **Real-time Shadows** skips the shadow pass completely.

### 🐛 Bug Reports & Feedback

Found a visual bug or have a suggestion? Feel free to open an **[Issue](https://github.com/annzu818/GeminiGlow/issues)** with your Minecraft version, Iris version, GPU model, and a screenshot if possible.

### 📄 License

This project is licensed under the **MIT License** — see [`LICENSE.txt`](./LICENSE.txt) for details.

---

<a id="日本語"></a>

## 🇯🇵 日本語

**GeminiGlow** は、軽量さと高い没入感の両立を目指して制作した **Iris 専用** の Minecraft シェーダーパックです（制作：**acl403**）。  
バニラの遊びやすさを損なわずに、自然で美しい空・水・影・天候表現を楽しめるほか、設定画面から個別にオン／オフできる独自ギミックを多数搭載しています。

> [!WARNING]
> **Iris Shaders 専用（OptiFine 非対応）**  
> **Minecraft 26.3 ＋ Iris Shaders** 環境で動作確認を行っています。低解像度バッファや影パス制御、自動発光属性など Iris 専用機能を使用しているため、OptiFine では動作しません。

### ✨ 主な特徴

- **空・天候・時間:** 時間帯ごとの大気散乱、晴れ・雨・雷雨の3段階の空気感、カスタム雲と雲の影、雨上がりの二重の虹、月齢連動の月明かり・天の川、紅月、オーロラ、高地の雲海。
- **ライティング・影:** 滑らかなリアルタイム影、接触影（SSAO）、色付き間接光、地上／水中の薄明光線（ゴッドレイ）、屋内外の自動露出、高速1/4解像度ブルーム、動的ハンドライト、MOD光源の自動発光対応。
- **水・雪・雨・ディメンション:** 水深透明度、夕焼け反射、飛沫付き滝、水底コースティクス、粉雪／溶岩専用フォグ、太陽で瞬く雪の結晶、空や雲が映る水たまりと濡れた葉の光沢、屋根の下で自動オフになるカメラ雨粒、ネザー／エンド専用ライティング。
- **日本語・英語メニュー両対応:** `軽量` / `標準（推奨）` / `高画質` プリセットを完備。

### 🎮 独自ギミック（すべて設定メニューから個別 ON/OFF 可能）

| ギミック | 使い方・特徴 |
| :--- | :--- |
| **望遠鏡サーモグラフィー** | 望遠鏡を**左手（オフハンド：Fキー）**に持ち替えて覗き込むと熱源探知モードに切り替え *(右手望遠鏡＋左手レッドストーン系アイテムでも起動)*。 |
| **夜光植物＆3Dホタル** | 夜に花やキノコが淡く光り、屋外に3Dホタルが舞います（屋根のある屋内では自動で非表示）。 |
| **疾走・エリトラ放射ブラー** | 高速移動時に画面端へ滑らかな放射ブラーと色収差を追加。 |
| **生きたエネルギー脈動** | レッドストーン・スカルク・アメジストを光の波が脈打ちます。 |
| **ポータル空間ゆがみ** | ネザー／エンドポータル周囲の空間が重力レンズのように歪みます。 |
| **洞窟の心拍演出** | 光源のない真っ暗な洞窟での緊張感を高める視覚演出。 |
| **異世界スカイ** | 環付き惑星と流れ星を表示 *（初期オフ：`シェーダーパック設定 → 独自ギミック設定` から有効化）*。 |

### 📥 導入方法

1. **Minecraft 26.3** 向けの **[Iris Shaders](https://modrinth.com/mod/iris)** を導入します。
2. **[Modrinth](https://modrinth.com/shader/geminiglow-shader-pack/)** または **[Releases](https://github.com/annzu818/GeminiGlow/releases)** から最新の `.zip` ファイルをダウンロードします。
3. ダウンロードした `.zip` ファイルは**解凍せず**、そのまま `.minecraft/shaderpacks` フォルダへ入れます。
4. Minecraft を起動し、**設定 → ビデオ設定 → シェーダーパック** から **GeminiGlow** を選んで **適用** をクリックします。

> [!TIP]
> GitHub 右上の緑色ボタン（**Code → Download ZIP**）からダウンロードすると二重フォルダ構造になりそのまま読み込めません。導入用ファイルは必ず **Modrinth** または **GitHub Releases** からダウンロードしてください。

### ⚡ 軽量化のヒント

- 動作が重い場合は、まずプリセットを **軽量** に切り替えてみてください。
- チェスト・看板・額縁が多い拠点では、**チェスト・看板の影** をオフにすると大きく快適になります。
- さらに軽さを優先したい場合は **リアルタイム影** をオフにすると影パス自体がスキップされます。

### 🐛 不具合報告・フィードバック

描画の不具合やご要望がありましたら、**[Issues](https://github.com/annzu818/GeminiGlow/issues)** からお気軽にご報告ください（Minecraft バージョン・Iris バージョン・GPU名・スクリーンショットがあると助かります）。

### 📄 ライセンス

本プロジェクトは **MIT License** の下で公開されています。詳細は [`LICENSE.txt`](./LICENSE.txt) をご確認ください。

---

<div align="center">
  <sub>Made by <strong>acl403</strong> for Minecraft 26.3 & Iris Shaders</sub>
</div>
