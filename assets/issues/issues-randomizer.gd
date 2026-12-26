class_name IssuesRandomizer extends Node2D

@export_range(0.0, 1.0) var weight_reduction_factor: float = 1
@export_range(0.0, 1.0) var weight_increase_amount: float = 0.15

var rng = RandomNumberGenerator.new()
var _weights: Array[float] = []

func init_weights(elements_length: int) -> void:
    for i in elements_length:
        _weights.append(1.0)

func init_weights_with_weights(weights: Array[float]) -> void:
    _weights = weights

func step_randomizer(index: int) -> void:
    _weights[index] -= _weights[index] * weight_reduction_factor
    for i in _weights.size():
        if i != index:
            _weights[i] += weight_increase_amount


func get_random_index(left_out: Array[int] = []) -> int:
    var weights := _weights.duplicate()
    for index in left_out:
        weights[index] = 0.0
    return rng.rand_weighted(weights)
