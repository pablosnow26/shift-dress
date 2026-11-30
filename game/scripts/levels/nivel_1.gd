extends Node2D

@onready var vestido: Node2D = $Vestido
@onready var spawn: Marker2D = $Probador/Spawn


func _ready() -> void:
	vestido.global_position = spawn.global_position
