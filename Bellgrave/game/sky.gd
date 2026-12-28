extends Node3D

## Set before adding this rig to the chapter scene.
var chapter := 0

# Sky radiance is linear HDR. Clouds alone run at half resolution; the limb,
# lunar terrain and corona stay sharp. No TIME dependency or per-frame IBL bake.
const SKY_CODE := """
shader_type sky;
render_mode use_half_res_pass;
uniform int scene_id;
uniform vec3 axis;

float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1031,.1030,.0973));
	q += dot(q,q.yzx + 33.33);
	return fract((q.x+q.y)*q.z);
}
float field(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
			   mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y);
}
float strata(vec2 p) {
	float n = 0.0, w = .5;
	for (int i=0; i<6; i++) {
		n += w*field(p);
		p = mat2(vec2(1.66,1.24),vec2(-1.24,1.66))*p + 7.3;
		w *= .51;
	}
	return n;
}
vec3 clouds(vec3 d) {
	if (d.y < .005) { return vec3(0.0); }
	// Integrate a shallow storm deck front to back. Offset the samples by
	// the viewing slope; broad banks obscure the brighter upper lobes.
	vec2 slope = d.xz/(d.y+.28);
	vec2 p = slope*2.65 + float(scene_id)*13.7;
	p += .58*vec2(field(p*1.6),field(p+26.0));
	float veil = strata(p*vec2(1.7,3.6)+51.0);
	float depth = 0.0, light = 0.0;
	for (int i=0; i<4; i++) {
		float t = float(i)/3.0;
		vec2 q = p + slope*(t-.5)*.27;
		float n = .56*field(q)+.28*field(q*2.23+7.3)+.16*field(q*5.1+t*.38);
		n += .23*(veil-.5)-.29*(t-.5)*(t-.5);
		float mass = smoothstep(.36,.64,n);
		float visible = (1.0-depth)*mass*.76;
		float facing = clamp(.5+3.2*(field(q)-field(q+axis.xz*.23)),0.0,1.0);
		light += visible*(.09+t*.56+facing*.64)*(1.0-.84*mass);
		depth += visible;
	}
	return vec3(depth,light,veil);
}
vec3 body(vec3 d, float r) {
	vec3 east = normalize(cross(axis,vec3(0,1,0)));
	vec2 uv = vec2(dot(d,east),dot(d,cross(east,axis)))/.105;
	float z = sqrt(max(0.0,1.0-r*r));
	vec2 crust = uv/(.72+.28*z);
	float rock = strata(4.0*crust+17.0);
	float dust = strata(25.0*crust);
	if (scene_id == 1) {
		float seas = smoothstep(.46,.62,rock+.14*(dust-.5));
		float light = .42+.65*z-.23*uv.x+.12*uv.y;
		return vec3(1.15,1.89,2.65)*light*(.69+.66*dust-.62*seas);
	}
	float plasma = smoothstep(-.78,.85,uv.y+.48*(rock-.5)+.18*(dust-.5));
	return mix(vec3(2.8,.57,.032),vec3(4.5,2.45,.84),plasma)*(.55+.45*z+.23*dust);
}
void sky() {
	vec3 d = EYEDIR;
	if (AT_HALF_RES_PASS) {
		COLOR = clouds(d);
		ALPHA = 1.0;
	} else {
		bool night = scene_id == 1;
		bool hell = scene_id == 2;
		float h = max(d.y,0.0);
		float r = distance(d,axis)/.105;
		vec3 horizon = night ? vec3(.038,.092,.18) : hell ? vec3(.29,.026,.018) : vec3(.61,.18,.071);
		vec3 high = night ? vec3(.002,.005,.016) : hell ? vec3(.012,.004,.014) : vec3(.015,.022,.052);
		vec3 mid = night ? vec3(.009,.028,.076) : hell ? vec3(.061,.006,.017) : vec3(.085,.041,.064);
		vec3 sky_color = mix(mix(horizon,mid,smoothstep(.0,.24,h)),high,smoothstep(.11,.56,h));
		vec3 fire = night ? vec3(.25,.58,1.05) : hell ? vec3(1.36,.092,.023) : vec3(2.13,.68,.17);
		float edge = abs(r-1.0);
		sky_color += fire*(.57*exp(-.66*r)+.46*exp(-3.8*edge));
		if (hell && r<4.0) {
			vec3 ray = normalize(d-axis*dot(d,axis)+.00001);
			float flare = strata(ray.xy*8.0+r*.6);
			sky_color += vec3(6.5,.96,.11)*(exp(-38.0*edge)+flare*flare*exp(-edge*3.8));
			sky_color = mix(vec3(.004,.001,.005)+vec3(.12,.002,.0)*exp(-20.0*edge),sky_color,smoothstep(.958,.984,r));
		} else if (!hell && r<1.02) {
			sky_color = mix(body(d,r),sky_color,smoothstep(.986,1.012,r));
		}
		vec3 c = HALF_RES_COLOR.rgb;
		float deck = smoothstep(.0,.11,h)*mix(hell ? .01 : .13,1.0,smoothstep(.79,1.75,r));
		float coverage = min(.985,c.x+.14*smoothstep(.4,.72,c.z));
		vec3 shade = high*.6+mid*.05;
		vec3 scatter = mid*.51+fire*(.035+1.28*exp(-r*.63));
		sky_color = mix(sky_color,shade,coverage*deck)+scatter*c.y*deck;
		COLOR = mix(horizon*.11,sky_color,smoothstep(-.19,.0,d.y));
	}
}
"""

func _ready() -> void:
	var id := clampi(chapter, 0, 2)
	var axis := Vector3(0.214, 0.217, -1.0).normalized()
	var shader := Shader.new()
	shader.code = SKY_CODE
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("scene_id", id)
	material.set_shader_parameter("axis", axis)
	var sky := Sky.new()
	sky.sky_material = material
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	sky.radiance_size = Sky.RADIANCE_SIZE_256

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 5.0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = [Color("929fc8"), Color("859acb"), Color("a38cae")][id]
	env.ambient_light_energy = [0.54, 0.41, 0.47][id]
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.glow_enabled = true
	env.glow_intensity = 0.39
	env.glow_hdr_threshold = 1.15
	# Retain over half of direct surface contrast at 140 m. The sky handles
	# its own aerial perspective rather than receiving a second fog layer.
	env.fog_enabled = true
	env.fog_density = [0.0029, 0.0032, 0.003][id]
	env.fog_light_color = [Color("ad7770"), Color("5477a0"), Color("9f4545")][id]
	env.fog_light_energy = [0.49, 0.43, 0.47][id]
	env.fog_sky_affect = 0.0
	env.fog_sun_scatter = 0.012
	# Keep shadowed shafts inside the key's cascades. Distant haze above
	# is cheaper than stretching the volume out to the landscape far plane.
	env.volumetric_fog_enabled = true
	env.volumetric_fog_length = 78.0
	env.volumetric_fog_density = [0.0022, 0.0018, 0.0019][id]
	env.volumetric_fog_anisotropy = 0.59
	env.volumetric_fog_ambient_inject = 0.08
	env.volumetric_fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)

	var key := DirectionalLight3D.new()
	key.name = "CelestialKey"
	key.basis = Basis.looking_at(-axis, Vector3.UP)
	key.light_color = [Color("ffad66"), Color("a3d4ff"), Color("ff683a")][id]
	key.light_energy = [3.4, 2.8, 3.15][id]
	key.light_volumetric_fog_energy = [0.68, 0.78, 0.72][id]
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 150.0
	key.directional_shadow_blend_splits = true
	key.directional_shadow_split_1 = 0.065
	key.directional_shadow_split_2 = 0.18
	key.directional_shadow_split_3 = 0.43
	add_child(key)

	# Rake the silhouette from the side opposite the key. Reuse Bounce so
	# the hearth's night override still controls both directional lights.
	var fill := DirectionalLight3D.new()
	fill.name = "Bounce"
	fill.basis = Basis.looking_at(Vector3(.95, -.3, .28), Vector3.UP)
	fill.light_color = [Color("acbff6"), Color("b5d7ff"), Color("ceb4e4")][id]
	fill.light_energy = [0.54, 0.39, 0.45][id]
	fill.light_specular = 0.64
	fill.light_volumetric_fog_energy = 0.0
	add_child(fill)
