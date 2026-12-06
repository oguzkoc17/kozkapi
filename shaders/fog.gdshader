shader_type canvas_item;

uniform float density = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 uv = floor(UV * vec2(320.0, 180.0)) / vec2(320.0, 180.0);
	float n = noise(uv * 5.0 + vec2(TIME * 0.12, 0.0)) * 0.65 + noise(uv * 13.0 - vec2(TIME * 0.2, TIME * 0.03)) * 0.35;
	float edge = smoothstep(0.1, 0.75, distance(UV, vec2(0.5)));
	COLOR = vec4(0.62, 0.66, 0.76, density * n * (0.35 + edge));
}
