#version 440
// Фото печатным растром в три краски, как в манге. Рисуется прямо из картинки
// уведомления: отдельной программы нет, поэтому растру неоткуда слететь.
// Телеграм шлёт 64×64: увеличиваем плавно, подчёркиваем контуры, тянем контраст.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float side;   // сторона в точках экрана
    float cell;   // шаг растра в точках экрана
    float grain;  // сторона самого фото
};
layout(binding = 1) uniform sampler2D source;
const vec3 INK = vec3(0.051, 0.051, 0.063), RED = vec3(0.761, 0.271, 0.165), PAPER = vec3(0.945, 0.925, 0.878);
float luma(vec2 uv) {
    vec4 c = texture(source, uv);   // цвет уже умножен на прозрачность: пустое выходит чёрным
    return dot(c.rgb, vec3(0.299, 0.587, 0.114));
}
vec4 cubic(float x) {   // Катмулл-Ром
    float a = x * x, b = a * x;
    return vec4(-0.5 * b + a - 0.5 * x, 1.5 * b - 2.5 * a + 1.0, -1.5 * b + 2.0 * a + 0.5 * x, 0.5 * b - 0.5 * a);
}
float smoothLuma(vec2 uv, vec2 n) {
    vec2 p = uv * n - 0.5, i = floor(p), f = p - i;
    vec4 wx = cubic(f.x), wy = cubic(f.y);
    float s = 0.0;
    for (int y = 0; y < 4; y++) for (int x = 0; x < 4; x++)
        s += wx[x] * wy[y] * luma((i + vec2(x, y) - 0.5) / n);
    return s;
}
void main() {
    vec2 n = vec2(grain), dot0 = (floor(qt_TexCoord0 * side) + 0.5), uv = dot0 / side;
    float v = smoothLuma(uv, n), blur = 0.0, mean = 0.0, sq = 0.0;
    for (int y = -2; y <= 2; y++) for (int x = -2; x <= 2; x++) blur += luma(uv + vec2(x, y) * 0.9 / n);
    v += 1.2 * (v - blur / 25.0);
    // Свет и тень всего фото: по сетке в середине кружка.
    for (int y = 0; y < 12; y++) for (int x = 0; x < 12; x++) {
        float l = luma(vec2(0.17) + 0.66 * (vec2(x, y) + 0.5) / 12.0);
        mean += l; sq += l * l;
    }
    mean /= 144.0;
    float dev = max(0.06, sqrt(max(0.0, sq / 144.0 - mean * mean)));
    v = clamp(0.5 + (v - mean) / (3.4 * dev), 0.0, 1.0);
    // Сетка точек под 45 градусов.
    vec2 g = vec2(dot0.x + dot0.y, dot0.x - dot0.y) * 3.14159265 / cell;
    float t = 0.5 + 0.24 * (cos(g.x) + cos(g.y));
    float level = floor(v * 2.0 * 0.9999 + (1.0 - t));
    fragColor = vec4(level < 0.5 ? INK : level < 1.5 ? RED : PAPER, 1.0) * qt_Opacity;
}
