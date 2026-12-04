extends SceneTree
func _init():
	var paths = [
		"res://assets/models/shiftfloor.glb",
		"res://assets/models/interview2.glb",
		"res://assets/models/archive_cls.glb",
		"res://assets/models/elliot_vane.glb",
		"res://assets/models/clara_orth.glb",
		"res://assets/models/owen_pike.glb",
	]
	for p in paths:
		var res = load(p)
		print("LOAD ", p, " -> ", res)
		if res == null:
			continue
		var n = res.instantiate()
		get_root().add_child(n)
		var meshes = []
		_collect(n, meshes)
		print("  meshes=", meshes.size())
		var aabb = AABB()
		var first = true
		for m in meshes:
			print("   mesh_node=", m.get_path(), " mesh=", m.mesh)
			if m.mesh == null:
				continue
			var la = m.mesh.get_aabb()
			print("   local_aabb=", la)
			for i in range(8):
				var w = m.global_transform * la.get_endpoint(i)
				if first:
					aabb = AABB(w, Vector3.ZERO)
					first = false
				else:
					aabb = aabb.expand(w)
		print("  WORLD_AABB pos=", aabb.position, " size=", aabb.size)
		n.queue_free()
	quit()
func _collect(node, out):
	if node is MeshInstance3D:
		out.append(node)
	for c in node.get_children():
		_collect(c, out)
