shader_type canvas_item;

uniform vec4 baseColor : source_color = vec4(0.3058, 0.835, 0.960, 1.0);
uniform float speed = 0.5;
uniform vec4 linesColor : source_color = vec4(0.633232, 0.910156, 0.555693, 1.0);
uniform float linesColorIntensity = 5.0;
uniform float hologramTextureTiling = 8.0;
uniform float opacity : hint_range(0.0, 1.0) = 0.9;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;
	vec4 tex = texture(TEXTURE, uv);
	float line = sin((uv.y + TIME * speed * 0.08) * hologramTextureTiling * 40.0);
	line = smoothstep(0.2, 0.8, line * 0.5 + 0.5);
	float noise = hash21(vec2(floor(uv.y * 120.0), floor(TIME * 10.0)));
	float flick = mix(0.85, 1.0, noise);
	vec3 holo = mix(baseColor.rgb, linesColor.rgb * linesColorIntensity, line * 0.25);
	holo *= flick;
	float alpha = tex.a * opacity * baseColor.a;
	COLOR = vec4(holo, alpha) * tex;
	COLOR.a = alpha;
}
