extends Button
## Borda animada de forma suave no mouse e no foco (WASD/setas).
## O texto continua nítido: só a caixa de estilo, o acento e a posição mudam.

const SLIDE := 8.0
const TIME := 0.14
const ACCENT_REST := 2.0
const ACCENT_HOT := 5.0

var _rest_x := 0.0
var _hovered := false
var _focused := false
var _was_active := false
var _tween: Tween

var _box_normal: StyleBoxFlat
var _box_hover: StyleBoxFlat
var _bg_rest := Color.BLACK
var _edge_rest := Color.BLACK
var _bg_hot := Color.BLACK
var _edge_hot := Color.BLACK

@onready var _accent: ColorRect = get_node_or_null("Accent") as ColorRect

func _ready() -> void:
	_rest_x = position.x
	var theme_normal := get_theme_stylebox("normal")
	var theme_hover := get_theme_stylebox("hover")
	if theme_normal is StyleBoxFlat and theme_hover is StyleBoxFlat:
		_box_normal = (theme_normal as StyleBoxFlat).duplicate()
		_box_hover = (theme_hover as StyleBoxFlat).duplicate()
		_bg_rest = _box_normal.bg_color
		_edge_rest = _box_normal.border_color
		_bg_hot = _box_hover.bg_color
		_edge_hot = _box_hover.border_color
		_box_hover.bg_color = _bg_rest
		_box_hover.border_color = _edge_rest
		add_theme_stylebox_override("normal", _box_normal)
		add_theme_stylebox_override("hover", _box_hover)

	if _accent != null:
		_accent.modulate.a = 0.0
		_accent.offset_right = ACCENT_REST

	mouse_entered.connect(_set_hovered.bind(true))
	mouse_exited.connect(_set_hovered.bind(false))
	focus_entered.connect(_set_focused.bind(true))
	focus_exited.connect(_set_focused.bind(false))

func _set_hovered(value: bool) -> void:
	if disabled:
		return
	if _hovered == value:
		return
	_hovered = value
	_refresh()

func _set_focused(value: bool) -> void:
	if _focused == value:
		return
	_focused = value
	_refresh()

func _refresh() -> void:
	var active := _hovered or _focused
	if active == _was_active:
		return
	_was_active = active
	_animate(active)

func _animate(active: bool) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "position:x", _rest_x + (SLIDE if active else 0.0), TIME)

	if _box_normal != null and _box_hover != null:
		if active:
			_box_hover.bg_color = _bg_rest
			_box_hover.border_color = _edge_rest
			_tween.tween_property(_box_hover, "bg_color", _bg_hot, TIME)
			_tween.tween_property(_box_hover, "border_color", _edge_hot, TIME)
		else:
			_box_normal.bg_color = _bg_hot
			_box_normal.border_color = _edge_hot
			_tween.tween_property(_box_normal, "bg_color", _bg_rest, TIME)
			_tween.tween_property(_box_normal, "border_color", _edge_rest, TIME)

	if _accent != null:
		_tween.tween_property(_accent, "modulate:a", 1.0 if active else 0.0, TIME)
		_tween.tween_property(_accent, "offset_right", ACCENT_HOT if active else ACCENT_REST, TIME)
