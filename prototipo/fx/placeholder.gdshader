shader_type spatial;
render_mode unshaded;

uniform vec3 color_a : source_color = vec3(0.0, 0.0, 0.0);
uniform vec3 color_b : source_color = vec3(0.0, 1.0, 1.0);
uniform vec2 cells = vec2(8.0, 8.0);

void fragment() {
	vec2 cell = floor(UV * cells);
	ALBEDO = mod(cell.x + cell.y, 2.0) < 1.0 ? color_a : color_b;
}
