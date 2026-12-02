class_name StateMachine
extends Node

var current_state: String = ""

func transition_to(next_state: String) -> void:
	current_state = next_state
