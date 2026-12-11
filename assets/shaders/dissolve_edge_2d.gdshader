shader_type canvas_item;

uniform float dissolve_amount : hint_range(0.0, 1.0) = 0.0;
uniform float noise_scale : hint_range(0.5, 40.0) = 10.0;
uniform float edge_width : hint_range(0.01, 0.4) = 0.08;
uniform vec4 edge_color : source_color = vec4(1.0, 0.45, 0.08, 1.0);
uniform float edge_energy : hint_range(0.0, 8.0) = 2.0;
uniform vec4 albedo_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 34.345);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV) * albedo_tint;
	float n = noise(UV * noise_scale);
	float edge = dissolve_amount * (1.0 + edge_width);
	if (n < edge - edge_width) {
		discard;
	}
	float heat = clamp((edge - n) / edge_width, 0.0, 1.0);
	heat = heat * heat;
	vec3 col = mix(tex.rgb, edge_color.rgb, heat * 0.7);
	float glow = heat * edge_energy;
	COLOR = vec4(col + edge_color.rgb * glow * 0.25, tex.a);
}
