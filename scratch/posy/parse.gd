extends Node
func _ready() -> void:
	for f in ["res://scripts/shop.gd","res://scripts/pip_wear.gd","res://scripts/shop_view.gd","res://scripts/towns/posy_cart.gd"]: load(f)
	get_tree().quit()
