extends StaticBody2D

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var luz: PointLight2D = $PointLight2D

var tempo: float = 0.0

func _ready() -> void:
	if sprite:
		sprite.play(&"default")
		
	if luz:
		luz.visible = true
		_configurar_luz()

func _configurar_luz() -> void:
	luz.color = Color(1.0, 0.65, 0.25, 1.0)
	luz.texture_scale = 1.2
	luz.energy = 0.9
	
	var grad_tex := GradientTexture2D.new()
	grad_tex.fill = GradientTexture2D.FILL_RADIAL
	grad_tex.fill_from = Vector2(0.5, 0.5)
	grad_tex.fill_to = Vector2(1.0, 0.5)
	grad_tex.width = 128
	grad_tex.height = 128
	
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.25, 0.70, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.85, 0.4, 1.0),
		Color(1.0, 0.55, 0.15, 0.75),
		Color(0.8, 0.25, 0.05, 0.25),
		Color(0.0, 0.0, 0.0, 0.0)
	])
	grad_tex.gradient = grad
	luz.texture = grad_tex

func _process(delta: float) -> void:
	if luz and luz.visible:
		tempo += delta * 7.0
		luz.energy = 0.85 + (sin(tempo) * 0.08) + (sin(tempo * 2.7) * 0.04)
