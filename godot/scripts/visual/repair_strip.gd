extends RefCounted

## Installed only for races with drive damage. Each strip and the projected
## service beacon share one depth-tested surface, with no collision or lights.
const HALF_LENGTH := 3.5
const HALF_LANE := 0.25
const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
varying float approach;

void vertex() {
	// At pad entry clear the entire chase camera boom, not just the cockpit.
	approach = smoothstep(15.0, 21.0, -MODELVIEW_MATRIX[3].z);
}

float wrench(vec2 p) {
	// Open jaw, forged shank and a drilled handle, on a diagonal.
	vec2 q = vec2(p.x - p.y, p.x + p.y) * 0.707107;
	vec2 jaw = q - vec2(0., 0.36);
	vec2 grip = q + vec2(0., 0.46);
	float head = max(length(jaw) - 0.264, -max(abs(jaw.x) - 0.14, -jaw.y - 0.06));
	float handle = max(abs(q.x) - 0.093, abs(q.y + 0.10) - 0.36);
	float socket = abs(length(grip) - 0.126) - 0.062;
	return min(head, min(handle, socket));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 d = abs(p);
	vec3 mint = vec3(0.21, 1.45, 0.62);
	vec3 dark = vec3(0.018, 0.095, 0.112);
	float tool = wrench(p);
	float edge = max(0.009, fwidth(tool) * 0.65);
	float key = 1.0 - smoothstep(-edge, edge, tool);
	if (UV2.y > 0.5) {
		// Octagonal locator, readable in silhouette against sky or terrain.
		float frame = max(max(d.x, d.y), (d.x + d.y) * 0.707107);
		float rim = 1.0 - smoothstep(0.03,0.055,abs(frame - 0.83));
		float ticks = step(0.91,frame) * step(frame,0.98) * step(min(d.x,d.y),0.17);
		float scan = 0.04 * sin(p.y * 115.0);
		vec3 core = mix(dark + vec3(0.,0.07 + scan,0.05), mint, max(rim,ticks));
		ALBEDO = mix(core, mint + vec3(0.55), key);
		ALPHA = approach * max(ticks, (1.0 - smoothstep(0.86,0.91,frame)) * (0.79 + max(key,rim) * 0.21));
	} else {
		// Flush segmented rails and paired inward arrows frame the exact
		// activation footprint. Cool white distinguishes the painted tool.
		float frame = max(max(d.x,d.y),d.x + d.y - 0.84);
		float rim = step(0.94,frame);
		float ribs = step(0.78,d.x) * step(d.x,0.90) * step(0.30,fract(p.y * 4.0 - d.x));
		float arrow = abs(d.x - abs(p.y) * 0.51 - 0.49);
		float mark = step(arrow,0.081) * step(d.y,0.40);
		float strip = step(0.71,d.y) * step(d.y,0.79) * step(d.x,0.71);
		vec3 panel = mix(dark, vec3(0.008,0.31,0.24), step(0.71,d.x));
		ALBEDO = mix(panel, mint, max(max(rim,ribs),max(mark,strip))) + key * vec3(1.,1.4,1.3);
		ALPHA = step(frame,1.0);
	}
}
"""


static var _compiled: Shader


static func install(track: Node3D) -> void:
	var holder := track.get_node("GameplayMarkers")
	if holder.has_node("Repair_00"):
		return
	var markers := TrackFactory.gameplay_markers(track)
	var length := TrackFactory.track_length(track)
	if _compiled == null:
		_compiled = Shader.new()
		_compiled.code = SHADER
	var material := ShaderMaterial.new()
	material.shader = _compiled
	for index in 2:
		var target := length * (0.30 if index == 0 else 0.73)
		var before := 0.0
		var after := length
		for marker: Dictionary in markers:
			var progress := float(marker.progress)
			if progress < target:
				before = maxf(before, progress)
			else:
				after = minf(after, progress)
		var middle := (before + after) * 0.5
		var lane := -0.5 if index == 0 else 0.5
		var strip := MeshInstance3D.new()
		strip.name = "Repair_%02d" % index
		strip.transform = TrackFactory.sample_pose(track, middle, lane)
		strip.mesh = _geometry(track, middle, lane, strip.transform.affine_inverse())
		strip.material_override = material
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(strip)
		markers.append({"id": "repair_%02d" % index, "kind": "repair", "progress": middle, "lane": lane, "active": true})
	track.set_meta("gameplay_markers", markers)


static func _geometry(track: Node3D, middle: float, lane: float, local: Transform3D) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_uv2(Vector2.ZERO)
	# Four sections follow bank and pitch independently at both lane edges.
	for row in 5:
		var along := row * 0.25
		var progress := middle + (2.0 * along - 1.0) * HALF_LENGTH
		for side in 2:
			var pose := TrackFactory.sample_pose(track, progress, lane + (2 * side - 1) * HALF_LANE)
			surface.set_uv(Vector2(side, along))
			surface.add_vertex(local * (pose.origin + Vector3.UP * 0.13))
	surface.set_uv2(Vector2.ONE)
	for row in 2:
		for side in 2:
			surface.set_uv(Vector2(side, row))
			surface.add_vertex(Vector3((side - 0.5) * 4.2, 1.1 + row * 4.2, 0))
	for first: int in [0, 2, 4, 6, 10]:
		for offset: int in [0, 3, 1, 0, 2, 3]:
			surface.add_index(first + offset)
	return surface.commit()
