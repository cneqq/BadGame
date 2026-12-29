shader_type canvas_item;

// Use the same ink shadows and warm highlights on coloured art. Vertex
// tint (damage, cooldown and speaker state) is applied after grading.
varying vec4 modulation;
void vertex() {
    modulation = COLOR;
}
void fragment() {
    vec4 ink = texture(TEXTURE, UV);
    float high = max(ink.r, max(ink.g, ink.b));
    float low = min(ink.r, min(ink.g, ink.b));
    float paint = smoothstep(0.0, 0.065, high - low);
    float y = dot(ink.rgb, vec3(0.299, 0.587, 0.114));
    vec3 base = mix(vec3(y), ink.rgb, 0.93 - 0.19 * smoothstep(0.36, 0.94, high-low));
    vec3 tone = mix(vec3(0.070, 0.080, 0.125), vec3(1.0, 0.956, 0.842), y);
    float band = floor(y * 22.0 + 0.5) / 22.0;
    vec3 graded = mix(base, tone, 0.15) + (band-y)*0.46;
    COLOR = vec4(mix(ink.rgb, graded, paint), ink.a) * modulation;
}
