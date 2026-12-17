shader_type canvas_item;
render_mode unshaded;
uniform sampler2D src : filter_nearest, repeat_disable;
void fragment() { COLOR = texture(src, UV); }
