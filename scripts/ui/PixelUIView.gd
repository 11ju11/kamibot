extends TextureRect
class_name PixelUIView
## Exibe a UI em resolução nativa, sem shader e sem upscale pixelado.
## O layout continua autorado em 640x360; o SubViewport renderiza em 1280x720
## com o root da UI escalado 2x, então o texto é rasterizado no tamanho final.

const LOGICAL_UI_SIZE := Vector2i(640, 360)
const UI_SIZE := Vector2i(1280, 720)

@export var ui_viewport: SubViewport

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	if ui_viewport == null:
		ui_viewport = get_node_or_null("UIViewport") as SubViewport
	if ui_viewport == null:
		push_warning("PixelUIView sem SubViewport")
		return
	ui_viewport.size = UI_SIZE
	ui_viewport.transparent_bg = true
	ui_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var ui_root := ui_viewport.get_node_or_null("UI") as Control
	if ui_root != null:
		ui_root.scale = Vector2(
			float(UI_SIZE.x) / float(LOGICAL_UI_SIZE.x),
			float(UI_SIZE.y) / float(LOGICAL_UI_SIZE.y))
	texture = ui_viewport.get_texture()
	# 1280x720 -> 1280x720: Nearest é 1:1, sem upscale e sem interpolação.
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stretch_mode = TextureRect.STRETCH_SCALE

func _exit_tree() -> void:
	# Evita manter a textura do SubViewport viva no desligamento.
	texture = null

func _gui_input(event: InputEvent) -> void:
	if not is_inside_tree() or not is_visible_in_tree():
		return
	var vp := ui_viewport
	if vp == null or not is_instance_valid(vp) or not vp.is_inside_tree():
		return
	if size.x <= 0.0 or size.y <= 0.0:
		return

	if event is InputEventMouse:
		var mouse := event as InputEventMouse
		var scaled: InputEventMouse = mouse.duplicate() as InputEventMouse
		scaled.position = Vector2(
			mouse.position.x * float(UI_SIZE.x) / size.x,
			mouse.position.y * float(UI_SIZE.y) / size.y)
		_push_to_viewport.call_deferred(scaled)
		return

	_push_to_viewport.call_deferred(event)


func _push_to_viewport(event: InputEvent) -> void:
	if not is_inside_tree() or not is_visible_in_tree():
		return
	var vp := ui_viewport
	if vp == null or not is_instance_valid(vp) or not vp.is_inside_tree():
		return
	if vp.get_parent() == null:
		return
	vp.push_input(event)
