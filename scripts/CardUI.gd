class_name CardUI
extends PanelContainer
## Visual for a single card. Used in the battle hand, the camp deck list,
## and the card shop. Emits `pressed` when clicked; whoever spawned it
## decides what a click means (play it, buy it, remove it...).

signal pressed(card_ui: CardUI)

const KIND_COLORS: Array[Color] = [
	Color(0.75, 0.30, 0.28),  # Attack
	Color(0.30, 0.55, 0.40),  # Skill
]

var card: CardData
var affordable := true

@onready var cost_label: Label = %CostLabel
@onready var title_label: Label = %TitleLabel
@onready var art_rect: TextureRect = %Art
@onready var desc_label: Label = %Desc


func setup(data: CardData) -> void:
	card = data
	if not is_node_ready():
		await ready
	cost_label.text = str(data.cost)
	title_label.text = data.title
	desc_label.text = data.description
	art_rect.texture = data.art
	var style := get_theme_stylebox("panel").duplicate()
	if style is StyleBoxFlat:
		style.border_color = KIND_COLORS[clampi(data.kind, 0, KIND_COLORS.size() - 1)]
	add_theme_stylebox_override("panel", style)


func set_affordable(value: bool) -> void:
	affordable = value
	modulate = Color.WHITE if value else Color(0.55, 0.55, 0.65)


func _ready() -> void:
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton \
			and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		accept_event()
		pressed.emit(self)


func _on_mouse_entered() -> void:
	pivot_offset = size / 2.0
	scale = Vector2(1.07, 1.07)
	z_index = 1


func _on_mouse_exited() -> void:
	scale = Vector2.ONE
	z_index = 0
