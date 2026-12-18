shader_type spatial;
// THE-177 recolour test: shift the hue of two colour windows of a baked albedo (roof, trim) in the shader.
uniform sampler2D albedo : source_color, filter_linear_mipmap;
uniform float roof_hue = 0.40;   // centre of the roof colour window (0..1)
uniform float roof_width = 0.08;
uniform float roof_shift = 0.0;
uniform float roof_val = 1.0;
uniform float trim_hue = 0.07;   // brown trim
uniform float trim_width = 0.04;
uniform float trim_sat_min = 0.45;
uniform float trim_shift = 0.0;
uniform float trim_sat = 1.0;
uniform float trim_val = 1.0;
vec3 rgb2hsv(vec3 c){ vec4 K=vec4(0.,-1./3.,2./3.,-1.); vec4 p=mix(vec4(c.bg,K.wz),vec4(c.gb,K.xy),step(c.b,c.g)); vec4 q=mix(vec4(p.xyw,c.r),vec4(c.r,p.yzx),step(p.x,c.r)); float d=q.x-min(q.w,q.y); float e=1e-10; return vec3(abs(q.z+(q.w-q.y)/(6.*d+e)),d/(q.x+e),q.x); }
vec3 hsv2rgb(vec3 c){ vec3 p=abs(fract(c.xxx+vec3(1.,2./3.,1./3.))*6.-3.); return c.z*mix(vec3(1.),clamp(p-1.,0.,1.),c.y); }
float win(float h,float c,float w){ float d=abs(h-c); d=min(d,1.-d); return 1.0-smoothstep(w*0.6,w,d); }
void fragment(){
	vec3 c = texture(albedo, UV).rgb;
	vec3 hsv = rgb2hsv(c);
	float m_roof = win(hsv.x, roof_hue, roof_width) * smoothstep(0.2,0.35,hsv.y);
	float m_trim = win(hsv.x, trim_hue, trim_width) * smoothstep(trim_sat_min-0.1, trim_sat_min, hsv.y) * (1.0 - m_roof);
	vec3 r = hsv;
	r.x = fract(r.x + roof_shift*m_roof + trim_shift*m_trim);
	r.z *= mix(1.0, roof_val, m_roof) * mix(1.0, trim_val, m_trim);
	r.y *= mix(1.0, trim_sat, m_trim);
	ALBEDO = hsv2rgb(r);
	ROUGHNESS = 0.9; METALLIC = 0.0;
}
