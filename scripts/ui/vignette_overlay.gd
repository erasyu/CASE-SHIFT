extends ColorRect

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var sh := load("res://assets/shaders/vignette.gdshader") as Shader
	if sh:
		var mat := ShaderMaterial.new()
		mat.shader = sh
		material = mat
	color = Color.WHITE