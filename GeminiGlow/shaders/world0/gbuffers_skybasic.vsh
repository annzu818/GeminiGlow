#version 410 compatibility

out vec4 vStarData;

void main() {
    gl_Position = ftransform();

    // バニラの星頂点を判別してフラグメントシェーダーへ渡す
    bool isStar = (abs(gl_Color.r - gl_Color.g) < 0.001) &&
                  (abs(gl_Color.g - gl_Color.b) < 0.001) &&
                  (gl_Color.r > 0.01);
    vStarData = vec4(gl_Color.rgb, isStar ? 1.0 : 0.0);
}