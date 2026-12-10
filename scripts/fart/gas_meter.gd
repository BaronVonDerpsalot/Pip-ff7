class_name GasMeter
extends Resource
## How much gas someone has for farting: Pip's on a screen (FartPower), and the same meter for fart moves in a
## fight, so turn-based combat can spend from it. Refills on its own over time with `tick`. Nothing here knows
## about Pip, the screen or a fight; ask it `can_afford`, `spend`, `add` and listen to `gas_changed`.

## Gas went up or down (or the capacity changed).
signal gas_changed(gas: float, capacity: float)
## A spend was refused, or gas hit zero.
signal ran_dry

@export var capacity := 100.0:
	set(value):
		capacity = maxf(value, 1.0)
		gas = minf(gas, capacity)
		gas_changed.emit(gas, capacity)
@export var gas := 100.0:
	set(value):
		var was := gas
		gas = clampf(value, 0.0, capacity)
		if not is_equal_approx(gas, was):
			gas_changed.emit(gas, capacity)
## Gas back per second, before `tick`'s rate. 0 = it never refills on its own (a fight may want that).
@export var refill_per_second := 6.0


## True if there's at least this much gas.
func can_afford(cost: float) -> bool:
	return gas + 0.001 >= cost


## Takes `cost` gas and returns true, or takes none and returns false if there isn't enough.
func spend(cost: float) -> bool:
	if not can_afford(cost):
		ran_dry.emit()
		return false
	gas -= cost
	if gas <= 0.001:
		ran_dry.emit()
	return true


func add(amount: float) -> void:
	gas += amount


func fill() -> void:
	gas = capacity


## 0 empty .. 1 full.
func share() -> float:
	return gas / capacity


## Refills for `delta` seconds; `rate` speeds it up or slows it (Pip refills faster sitting down).
func tick(delta: float, rate := 1.0) -> void:
	if refill_per_second > 0.0 and gas < capacity:
		gas += refill_per_second * rate * delta
