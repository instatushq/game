extends Node2D

class_name Issues

const MOST_AT_ONCE: int = 3

@export var chance_of_issues: int = 50
var possible_zones: Array[IssueArea2D] = []
var current_issues: Dictionary[String, Issue] = {}
var last_entered_zone: IssueArea2D = null
var is_issue_open: bool = false
@onready var game_manager: GameManager = get_node("/root/Game/GameManager")
@onready var timer: Timer = $Timer
@onready var issue_resolved_sound: AudioStreamPlayer = $IssueSolved
@onready var issues_randomizer: IssuesRandomizer = $IssuesRandomizer
@onready var difficulty_manager: DifficultyOrganizer = DifficultyManager
@onready var first_zone: IssueArea2D = $Center
var _spawned_issues_count: int = 0
var _fixed_issues_count: int = 0

signal zone_body_entered(zone: IssueArea2D, body: Node2D)
signal zone_body_exited(zone: IssueArea2D, body: Node2D)
signal on_clear_issues(zone: IssueArea2D, issues_left: bool)
signal on_issue_generated(zone: IssueArea2D, issues_count: int)
signal on_issue_resolved(zone: IssueArea2D, issue_instance: Issue)
signal on_issue_failed(zone: IssueArea2D, issue_instance: Issue)
signal on_issue_aborted(zone: IssueArea2D, issue_instance: Issue)
signal on_issue_segment_success(zone: IssueArea2D, issue_instance: Issue)
signal on_issue_segment_failed(zone: IssueArea2D, issue_instance: Issue)

func _ready() -> void:
	possible_zones.assign(find_children("*", "IssueArea2D"))
	for zone in possible_zones:
		zone.body_entered.connect(_on_area_entered.bind(zone))
		zone.body_exited.connect(_on_area_exited.bind(zone))

	## Every run opens with the first mini game in the list.
	var possible_issues_weights: Array[float] = []
	for index in Later.mini_game_paths.size():
		possible_issues_weights.append(1.0 if index == 0 else 0.0)
	issues_randomizer.init_weights_with_weights(possible_issues_weights)

func _on_area_entered(body: Node, zone: IssueArea2D) -> void:
	last_entered_zone = zone
	zone_body_entered.emit(zone, body)

func _on_area_exited(body: Node, zone: IssueArea2D) -> void:
	if last_entered_zone == zone:
		last_entered_zone = null
	zone_body_exited.emit(zone, body)

func _input(_event: InputEvent) -> void:
	if not Input.is_action_just_pressed("interact") or game_manager.is_solving_puzzle:
		return
	var current_issue := issue_in(last_entered_zone)
	if current_issue == null:
		return
	current_issue.open_issue()
	is_issue_open = true
	game_manager.is_solving_puzzle = true
	game_manager.on_open_issue.emit(current_issue)

func has_only_first_problem() -> bool:
	return _spawned_issues_count == 1

func issue_in(zone: IssueArea2D) -> Issue:
	if zone == null:
		return null
	return current_issues.get(str(zone.get_instance_id()))

func _get_random_issueless_zone() -> IssueArea2D:
	var issueless_zones := possible_zones.filter(func(zone): return issue_in(zone) == null)
	if issueless_zones.is_empty():
		return null
	return issueless_zones.pick_random()

func _generate_random_issue(zone: IssueArea2D) -> void:
	var broken_already: Array[int] = []
	for issue in current_issues.values():
		broken_already.append(Later.mini_game_paths.find(issue.scene_file_path))
	var random_issue_index = issues_randomizer.get_random_index(broken_already)
	issues_randomizer.step_randomizer(random_issue_index)
	var issue_instance: Issue = Later.mini_games[random_issue_index].instantiate()
	issue_instance.game_manager = game_manager
	game_manager.game_track.prepare(issue_instance.track)
	get_tree().current_scene.add_child(issue_instance)
	issue_instance.issue_resolved.connect(_on_issue_resolved.bind(zone, issue_instance))
	issue_instance.issue_failed.connect(_on_issue_failed.bind(zone, issue_instance))
	issue_instance.issue_aborted.connect(_on_issue_aborted.bind(zone, issue_instance))
	issue_instance.issue_segment_success.connect(func(): on_issue_segment_success.emit(zone, issue_instance))
	issue_instance.issue_segment_failed.connect(func(): on_issue_segment_failed.emit(zone, issue_instance))
	current_issues[str(zone.get_instance_id())] = issue_instance
	zone.get_node("ErrorNoise").play(0.0)
	_spawned_issues_count += 1
	on_issue_generated.emit(zone, current_issues.size())

func _on_timer_timeout() -> void:
	if not Later.are_mini_games_ready() or current_issues.size() >= MOST_AT_ONCE: return
	if _spawned_issues_count == 0:
		_generate_random_issue(first_zone)
		return
	if has_only_first_problem() and not current_issues.is_empty(): return
	if current_issues.is_empty() or randi_range(0, 100) < chance_of_issues:
		_generate_random_issue(_get_random_issueless_zone())

func _on_issue_resolved(zone: IssueArea2D, issue_instance: Issue) -> void:
	game_manager.game_stats.repairs += 1
	_fixed_issues_count += 1
	if _fixed_issues_count % game_manager.increase_difficulty_each_game == 0:
		difficulty_manager.increase_difficulty()
	issue_instance.xp_won = game_manager.reward_fix(issue_instance.did_well)
	on_issue_resolved.emit(zone, issue_instance)
	issue_resolved_sound.play()
	_remove_issue(zone, issue_instance)

func _on_issue_failed(zone: IssueArea2D, issue_instance: Issue) -> void:
	game_manager.streak = 0
	on_issue_failed.emit(zone, issue_instance)
	_remove_issue(zone, issue_instance)

func _on_issue_aborted(zone: IssueArea2D, issue_instance: Issue) -> void:
	game_manager.streak = 0
	on_issue_aborted.emit(zone, issue_instance)
	_remove_issue(zone, issue_instance)

func _remove_issue(zone: IssueArea2D, issue_instance: Issue) -> void:
	issue_instance.queue_free.call_deferred()
	current_issues.erase(str(zone.get_instance_id()))
	is_issue_open = false
	game_manager.is_solving_puzzle = false
	game_manager.on_close_issue.emit(issue_instance)
	on_clear_issues.emit(zone, not current_issues.is_empty())
