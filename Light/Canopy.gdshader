shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap;
uniform vec3 tint : source_color;
varying vec3 spot;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	spot=p;
	VERTEX += NORMAL*(.081*sin(p.x*4.1+p.z*5.)*sin(p.y*6.)+.035*sin(p.y*8.5+p.z*3.));
	VERTEX.x+=.048*sin(TIME*1.45+p.y*.88+p.z);
	NORMAL = normalize(NORMAL+vec3(0.,.44,0.));
}
void fragment(){
	vec3 p=spot;
	float ripple = sin(4.*p.x+2.65*p.z)*sin(5.5*p.y+3.3*p.z) + .34*sin(p.x*19.+p.z*11.+p.y*13.);
	float fleck = smoothstep(.52,.64,ripple);
	ALBEDO=tint*(.94+.072*ripple)+vec3(.115,.11,.032)*fleck;
	EMISSION=tint*.065;
}
