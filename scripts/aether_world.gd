class_name AetherWorld
extends Node3D

## Base commune des mondes d'AETHER.

signal finished

var player: Node3D = null


func build(p: Node3D) -> void:
	player = p


func get_spawn() -> Vector3:
	return Vector3.ZERO


func get_title() -> String:
	return ""
