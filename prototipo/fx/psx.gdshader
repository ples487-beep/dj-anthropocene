shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform float rows = 360.0;
uniform float color_levels = 32.0;
uniform float dither = 1.0;

const float BAYER[16] = float[16](
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0
);

void fragment() {
	vec2 grid = vec2(rows * SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, rows);
	vec2 cell = floor(SCREEN_UV * grid);
	vec3 color = texture(screen_texture, (cell + 0.5) / grid).rgb;
	ivec2 p = ivec2(mod(cell, 4.0));
	float threshold = (BAYER[p.y * 4 + p.x] / 16.0 - 0.5) * dither;
	float steps = color_levels - 1.0;
	color = clamp(floor(color * steps + threshold + 0.5) / steps, 0.0, 1.0);
	COLOR = vec4(color, 1.0);
}
