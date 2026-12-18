shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap;
uniform vec3 walker = vec3(0.0);
uniform bool flowers = false;
uniform bool simple_wind = false;
varying float sunlit;
varying float tip;

void vertex() {
	vec3 pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME;
	float lane = dot(pos.xz, vec2(.53, .34)) - 1.96*t;
	if (!simple_wind) {lane += 1.2*sin(.52*pos.z + .63*t);}
	float gust = smoothstep(.01, .99, .51 + .49*sin(lane));
	float fine = simple_wind ? 0. : sin(pos.z*3.4 + pos.x*2.2 + t*3.6);
	tip = clamp(VERTEX.y * 2.42, 0., 1.);
	vec2 offset = pos.xz-walker.xz;
	float near_foot = (1.-smoothstep(.12,.83,length(offset))) * (1.-smoothstep(.06,.42,walker.y));
	vec2 breeze = vec2(.14+.43*gust+.11*fine,.09+.09*sin(lane+1.57)+.035*fine);
	breeze += offset*near_foot*2.4;
	float height = VERTEX.y;
	vec2 shift = breeze*height*tip;
	vec3 bend = vec3(shift.x, -height*(dot(breeze,breeze)*.28+near_foot*.39), shift.y);
	// Use rotation only. Gusts sweep across clumps regardless of their orientation.
	VERTEX += transpose(mat3(MODEL_MATRIX)) * bend / max(.36,dot(MODEL_MATRIX[1].xyz,MODEL_MATRIX[1].xyz));
	NORMAL = vec3(0.,1.,0.);
	sunlit = simple_wind ? gust : .65*gust + .35*sin(.32*pos.x + .19*pos.z - .87*t);
}
void fragment() {
	vec3 col = COLOR.rgb;
	if (!flowers) {
		col *= mix(vec3(.44,.58,.72),vec3(1.01,1.02,.94),tip);
		col += vec3(.18,.125,.025)*tip*sunlit;
	}
	ALBEDO = col;
	EMISSION = col * (flowers ? .18 : .048);
}
