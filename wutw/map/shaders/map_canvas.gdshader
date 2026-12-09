shader_type canvas_item;

uniform vec3 shading_color: source_color = vec3(1);

void fragment() {
	COLOR.rgb *= shading_color;
}
