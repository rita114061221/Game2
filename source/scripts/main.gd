extends Node3D

const FONT_PATH := "res://assets/fonts/NotoSansTC-VF.ttf"
const SAVE_PATH := "user://assistive_lab_progress.cfg"

const CASES := [
	{
		"title": "CASE 01  /  光的訊號",
		"symptom": "LED 接上電源後仍然不亮。先觀察 LED 長短腳，再檢查電流路徑。",
		"diagnosis": ["LED 方向反接", "D5 沒有設定輸出", "電阻太大"],
		"explanations": ["LED 反向偏壓時不導通。", "數位腳位需先設為輸出。", "電阻會限制流過 LED 的電流。"],
		"right_diagnosis": 0,
		"right_explanation": 0,
		"code": "// LED 閃爍測試\nconst int ledPin = 5;\n\nvoid setup() {\n  pinMode(ledPin, OUTPUT);\n}\n\nvoid loop() {\n  digitalWrite(ledPin, HIGH);\n  delay(500);\n  digitalWrite(ledPin, LOW);\n  delay(500);\n}",
		"fault_text": "LED 陽極與陰極接反",
		"clue": "紅色探棒顯示 LED 兩端沒有正向壓降。沿著 D5 到 GND 檢查電流方向。",
		"concept": "LED 極性 · 220 Ω 限流 · 數位輸出",
		"score_weights": [25, 35, 25, 15],
	},
	{
		"title": "CASE 02  /  安全的每一步",
		"symptom": "距離數值持續更新，但遇到障礙物時蜂鳴器沒有聲音。",
		"diagnosis": ["D3 蜂鳴器訊號線未接", "Echo 沒有收到回波", "距離門檻設太低"],
		"explanations": ["D3 無法把控制訊號送到蜂鳴器。", "Echo 脈衝用來計算超音波往返時間。", "門檻只決定何時警示，不會讓蜂鳴器斷線。"],
		"right_diagnosis": 0,
		"right_explanation": 0,
		"code": "// 超音波距離與提示音\nconst int trigPin = 9;\nconst int echoPin = 10;\nconst int buzzerPin = 3;\n\nvoid setup() {\n  pinMode(trigPin, OUTPUT);\n  pinMode(echoPin, INPUT);\n  pinMode(buzzerPin, OUTPUT);\n}\n\nvoid loop() {\n  digitalWrite(trigPin, LOW);\n  delayMicroseconds(2);\n  digitalWrite(trigPin, HIGH);\n  delayMicroseconds(10);\n  digitalWrite(trigPin, LOW);\n  long duration = pulseIn(echoPin, HIGH);\n  float distance = duration * 0.0343 / 2;\n  if (distance < 80) tone(buzzerPin, 880);\n  else noTone(buzzerPin);\n}",
		"fault_text": "D3 到蜂鳴器的訊號線中斷",
		"clue": "HC-SR04 讀到 62 cm、Echo 約 3.6 ms；D3 是 0.0 V，蜂鳴器 OFF。檢查輸出路徑。",
		"concept": "Trig / Echo · 脈衝轉距離 · 門檻式提示",
		"score_weights": [25, 35, 30, 10],
	}
]

const TERMINAL_POS := {
	"D5": Vector3(-1.558, 0.785, 0.34),
	"D9": Vector3(-1.35, 0.785, 0.34),
	"D10": Vector3(-1.298, 0.785, 0.34),
	"D3": Vector3(-1.662, 0.785, 0.34),
	"GND": Vector3(-2.99, 0.785, 0.34),
	"R220_A": Vector3(-0.70, 0.76, -0.19),
	"R220_B": Vector3(-0.22, 0.76, -0.19),
	"LED_A": Vector3(0.75, 0.59, -0.20),
	"LED_K": Vector3(0.87, 0.615, -0.20),
	"TRIG": Vector3(1.52, 0.75, 0.73),
	"ECHO": Vector3(1.65, 0.75, 0.73),
	"BUZZER_PLUS": Vector3(1.91, 0.87, -0.82),
	"BUZZER_GND": Vector3(1.64, 0.87, -0.82),
	"SENSOR_GND": Vector3(1.77, 0.75, 0.73),
}

var level := 0
var score := -1
var completed: Array[int] = []
var scores := {0: -1, 1: -1}
var wires: Array[Dictionary] = []
var wire_nodes: Array[Node3D] = []
var terminals: Dictionary = {}
var selected_terminal := ""
var diagnosed := -1
var explained := -1
var camera_pivot: Node3D
var camera: Camera3D
var asset_root: Node3D
var ui: CanvasLayer
var root_control: Control
var left_panel: PanelContainer
var right_panel: PanelContainer
var code_panel: PanelContainer
var code_editor: CodeEdit
var title_label: Label
var score_label: Label
var clue_label: Label
var result_label: Label
var wire_label: Label
var case_label: Label
var diagnosis_picker: OptionButton
var explanation_picker: OptionButton
var key_label: Label
var test_button: Button
var next_case_button: Button
var sound_button: Button
var sound_muted := false
var dragging_look := false
var last_mouse := Vector2.ZERO
var save_config := ConfigFile.new()
var font_resource: Font

func _ready() -> void:
	_load_progress()
	_build_world()
	_build_ui()
	_set_case(min(completed.size(), 1) if completed.size() > 0 else 0)
	_layout_ui()
	get_viewport().size_changed.connect(_layout_ui)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_SIZE_CHANGED and is_instance_valid(root_control):
		_layout_ui()

func _load_progress() -> void:
	if save_config.load(SAVE_PATH) != OK:
		return
	completed = save_config.get_value("progress", "completed", [])
	scores = save_config.get_value("progress", "scores", {0: -1, 1: -1})

func _save_progress() -> void:
	save_config.set_value("progress", "completed", completed)
	save_config.set_value("progress", "scores", scores)
	save_config.save(SAVE_PATH)

func _build_world() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("121820")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("82919b")
	environment.ambient_light_energy = 0.56
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = environment
	add_child(world)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-52, -25, 0)
	key.light_color = Color("ffe1b0")
	key.light_energy = 1.35
	key.shadow_enabled = true
	add_child(key)

	var fill := OmniLight3D.new()
	fill.position = Vector3(0, 3.4, 1.6)
	fill.light_color = Color("e4efff")
	fill.light_energy = 1.2
	fill.omni_range = 11
	add_child(fill)

	camera_pivot = Node3D.new()
	camera_pivot.position = Vector3(0, 2.7, 5.8)
	add_child(camera_pivot)
	camera = Camera3D.new()
	camera.fov = 52
	camera.position = Vector3.ZERO
	camera_pivot.add_child(camera)
	camera.look_at(Vector3(0, 0.75, -0.1), Vector3.UP)

	asset_root = Node3D.new()
	asset_root.name = "WorkshopAssets"
	add_child(asset_root)
	if ResourceLoader.exists("res://assets/models/assistive_lab_assets.glb"):
		var model_scene = load("res://assets/models/assistive_lab_assets.glb") as PackedScene
		if model_scene:
			asset_root.add_child(model_scene.instantiate())
	else:
		_build_procedural_workbench()
	_build_terminals()
	_build_wire_root()

func _material(color: Color, rough := 0.6, metal := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = rough
	material.metallic = metal
	return material

func _box(parent: Node3D, name: String, position: Vector3, size: Vector3, material: Material, bevel := 0.04) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = name
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.material_override = material
	instance.position = position
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	body.add_child(shape)
	instance.add_child(body)
	parent.add_child(instance)
	return instance

func _cylinder(parent: Node3D, name: String, position: Vector3, radius: float, height: float, material: Material, sides := 24) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = name
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	instance.mesh = mesh
	instance.material_override = material
	instance.position = position
	parent.add_child(instance)
	return instance

func _build_procedural_workbench() -> void:
	var wood := _material(Color("66533f"), 0.38)
	var trim := _material(Color("303b43"), 0.48, 0.2)
	var pcb := _material(Color("25677a"), 0.36, 0.15)
	var plastic := _material(Color("ddd8c9"), 0.68)
	var black := _material(Color("171e23"), 0.46, 0.1)
	var metal := _material(Color("a9b5b4"), 0.27, 0.72)
	var amber := _material(Color("efaa52"), 0.32, 0.05)
	var red := _material(Color("da6654"), 0.32)
	var blue := _material(Color("648ac1"), 0.32)
	_box(asset_root, "Workbench top", Vector3(0, 0.35, -0.45), Vector3(7.4, 0.28, 4.8), wood)
	_box(asset_root, "Workbench front", Vector3(0, 0.12, 1.84), Vector3(7.4, 0.18, 0.12), trim)
	_box(asset_root, "Backboard", Vector3(0, 2.08, -2.75), Vector3(7.4, 3.25, 0.18), _material(Color("252f38"), 0.8))
	for x in [-3.18, 3.18]:
		for z in [-2.1, 1.45]:
			_box(asset_root, "Bench leg", Vector3(x, -0.91, z), Vector3(0.16, 2.2, 0.16), trim)
	for x in range(-14, 15):
		for y in range(0, 7):
			_cylinder(asset_root, "Pegboard hole", Vector3(float(x) * 0.23, 1.2 + float(y) * 0.23, -2.64), 0.019, 0.025, _material(Color("151b20"), 0.8), 8)

	# Arduino-like controller with USB port, IC, headers, and status LED.
	_box(asset_root, "Arduino board", Vector3(-2.25, 0.57, 0.10), Vector3(1.5, 0.12, 1.05), pcb)
	_box(asset_root, "USB shell", Vector3(-3.02, 0.62, 0.12), Vector3(0.20, 0.18, 0.38), metal)
	_box(asset_root, "Microcontroller", Vector3(-2.19, 0.66, 0.13), Vector3(0.43, 0.09, 0.34), black)
	_box(asset_root, "Power regulator", Vector3(-2.72, 0.66, -0.16), Vector3(0.17, 0.12, 0.24), black)
	for i in range(7):
		var z := -0.33 + float(i) * 0.14
		_box(asset_root, "Header pad", Vector3(-1.57, 0.65, z), Vector3(0.10, 0.09, 0.075), metal)
	for i in range(7):
		var z2 := -0.33 + float(i) * 0.14
		_box(asset_root, "Header pad", Vector3(-2.99, 0.65, z2), Vector3(0.10, 0.09, 0.075), metal)
	_cylinder(asset_root, "Green power LED", Vector3(-1.68, 0.66, 0.36), 0.055, 0.06, _material(Color("83e2aa"), 0.2), 16)

	# Breadboard with raised rails, center trench, and contact holes.
	_box(asset_root, "Breadboard", Vector3(0.15, 0.53, 0.15), Vector3(2.35, 0.14, 1.42), plastic)
	_box(asset_root, "Breadboard trench", Vector3(0.15, 0.61, 0.15), Vector3(0.08, 0.015, 0.91), _material(Color("a8a293"), 0.85))
	_box(asset_root, "Positive rail", Vector3(0.15, 0.61, -0.46), Vector3(2.08, 0.018, 0.018), red)
	_box(asset_root, "Negative rail", Vector3(0.15, 0.61, -0.40), Vector3(2.08, 0.018, 0.018), blue)
	for row in range(5):
		for col in range(22):
			var px := -0.79 + float(col) * 0.089
			var pz := -0.26 + float(row) * 0.105
			_cylinder(asset_root, "Breadboard socket", Vector3(px, 0.612, pz), 0.014, 0.009, black, 8)
			_cylinder(asset_root, "Breadboard socket", Vector3(px, 0.612, pz + 0.49), 0.014, 0.009, black, 8)

	# LED and resistor: clearly distinguish polarity and resistor color bands.
	_cylinder(asset_root, "LED body", Vector3(0.82, 0.79, 0.20), 0.085, 0.14, _material(Color("df694c"), 0.23), 20)
	_cylinder(asset_root, "LED rim", Vector3(0.82, 0.72, 0.20), 0.10, 0.025, metal, 20)
	_box(asset_root, "LED long lead", Vector3(0.76, 0.67, 0.20), Vector3(0.025, 0.19, 0.025), metal)
	_box(asset_root, "LED short lead", Vector3(0.88, 0.64, 0.20), Vector3(0.025, 0.13, 0.025), metal)
	_box(asset_root, "Resistor body", Vector3(-0.48, 0.75, 0.20), Vector3(0.35, 0.09, 0.11), _material(Color("dfc79c"), 0.58))
	for x in [-0.57, -0.48, -0.39]:
		_box(asset_root, "Resistor color band", Vector3(x, 0.80, 0.20), Vector3(0.025, 0.095, 0.115), amber if x != -0.48 else red)
	for x in [-0.70, -0.26]:
		_box(asset_root, "Resistor lead", Vector3(x, 0.70, 0.20), Vector3(0.22, 0.018, 0.018), metal)

	# Ultrasonic module, twin metal transducers, and piezo buzzer.
	_box(asset_root, "HC-SR04 board", Vector3(1.62, 0.58, -1.12), Vector3(1.34, 0.12, 0.64), pcb)
	for x in [1.27, 1.97]:
		_cylinder(asset_root, "Ultrasonic transducer rim", Vector3(x, 0.71, -1.12), 0.255, 0.16, metal, 32)
		_cylinder(asset_root, "Ultrasonic transducer diaphragm", Vector3(x, 0.80, -1.12), 0.190, 0.055, _material(Color("36444a"), 0.25, 0.35), 32)
		_cylinder(asset_root, "Ultrasonic center", Vector3(x, 0.832, -1.12), 0.06, 0.012, _material(Color("9eada9"), 0.3, 0.5), 24)
	_cylinder(asset_root, "Buzzer body", Vector3(1.77, 0.67, 0.80), 0.29, 0.22, black, 32)
	_cylinder(asset_root, "Buzzer inset", Vector3(1.77, 0.79, 0.80), 0.22, 0.025, trim, 32)
	_cylinder(asset_root, "Buzzer opening", Vector3(1.77, 0.81, 0.80), 0.11, 0.018, black, 24)
	for angle in range(0, 360, 45):
		var a := deg_to_rad(float(angle))
		_cylinder(asset_root, "Buzzer grille", Vector3(1.77 + cos(a) * 0.165, 0.81, 0.80 + sin(a) * 0.165), 0.018, 0.018, metal, 8)

	# Softbox and a compact oscilloscope add scale and a realistic workbench feel.
	_box(asset_root, "Scope housing", Vector3(-2.65, 1.40, -2.25), Vector3(1.65, 0.88, 0.22), trim)
	_box(asset_root, "Scope glass", Vector3(-2.65, 1.41, -2.12), Vector3(1.40, 0.58, 0.025), _material(Color("111d22"), 0.22, 0.12))
	_box(asset_root, "Scope trace", Vector3(-2.65, 1.42, -2.095), Vector3(1.08, 0.015, 0.008), _material(Color("f1bd5a"), 0.25))
	for x in [-2.35, 2.35]:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(x, 3.55, 0.1)
		lamp.light_color = Color("ffd99c")
		lamp.light_energy = 0.8
		lamp.omni_range = 4.5
		add_child(lamp)

func _build_wire_root() -> void:
	var start_edges: Array = []
	if level == 0:
		start_edges = [["D5", "R220_A"], ["R220_B", "LED_K"], ["LED_A", "GND"]]
	else:
		start_edges = [["D9", "TRIG"], ["ECHO", "D10"], ["SENSOR_GND", "GND"], ["BUZZER_GND", "GND"]]
	for pair in start_edges:
		_add_wire(String(pair[0]), String(pair[1]), false)

func _build_terminals() -> void:
	terminals.clear()
	for id in TERMINAL_POS:
		var area := Area3D.new()
		area.name = "Terminal_" + String(id)
		area.position = TERMINAL_POS[id]
		area.set_meta("terminal_id", String(id))
		area.collision_layer = 2
		area.collision_mask = 0
		var collision := CollisionShape3D.new()
		var sphere := SphereShape3D.new()
		sphere.radius = 0.105
		collision.shape = sphere
		area.add_child(collision)
		var pip := MeshInstance3D.new()
		var pip_mesh := SphereMesh.new()
		pip_mesh.radius = 0.075
		pip_mesh.height = 0.15
		pip.mesh = pip_mesh
		pip.material_override = _terminal_material(String(id))
		area.add_child(pip)
		var label_3d := Label3D.new()
		label_3d.text = String(id)
		label_3d.font_size = 28
		label_3d.pixel_size = 0.004
		label_3d.position = Vector3(0.0, 0.14, 0.0)
		label_3d.outline_size = 6
		label_3d.modulate = Color("e8ebdf")
		area.add_child(label_3d)
		asset_root.add_child(area)
		terminals[String(id)] = area

func _terminal_material(id: String) -> Material:
	var color := Color("d6c782")
	if id.contains("GND"):
		color = Color("77a0eb")
	elif id in ["D5", "D9", "D10", "D3"]:
		color = Color("edb65a")
	var material := _material(color, 0.26, 0.48)
	material.emission_enabled = true
	material.emission = color * 0.32
	return material

func _add_wire(a: String, b: String, replace := true) -> void:
	if a == b or not terminals.has(a) or not terminals.has(b):
		return
	if replace:
		for i in range(wires.size() - 1, -1, -1):
			var edge: Dictionary = wires[i]
			if edge["a"] == a or edge["b"] == a or edge["a"] == b or edge["b"] == b:
				wires.remove_at(i)
				if i < wire_nodes.size() and is_instance_valid(wire_nodes[i]):
					wire_nodes[i].queue_free()
					wire_nodes.remove_at(i)
	var node := Node3D.new()
	node.name = "Wire_%s_%s" % [a, b]
	var p1: Vector3 = TERMINAL_POS[a]
	var p2: Vector3 = TERMINAL_POS[b]
	var distance := p1.distance_to(p2)
	var direction := (p2 - p1).normalized()
	var cylinder := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.024
	mesh.bottom_radius = 0.024
	mesh.height = distance
	mesh.radial_segments = 8
	cylinder.mesh = mesh
	var wire_color := Color("d97854")
	if a.contains("GND") or b.contains("GND"):
		wire_color = Color("668be2")
	elif a in ["D3", "D5", "D9", "D10"] or b in ["D3", "D5", "D9", "D10"]:
		wire_color = Color("e8b857")
	cylinder.material_override = _material(wire_color, 0.36)
	cylinder.position = (p1 + p2) * 0.5
	cylinder.basis = Basis(Quaternion(Vector3.UP, direction))
	node.add_child(cylinder)
	asset_root.add_child(node)
	wires.append({"a": a, "b": b})
	wire_nodes.append(node)
	_update_wire_label()

func _build_ui() -> void:
	ui = CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	root_control = Control.new()
	root_control.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	root_control.mouse_filter = Control.MOUSE_FILTER_PASS
	ui.add_child(root_control)
	font_resource = _load_font()

	var top := PanelContainer.new()
	top.name = "Topbar"
	top.add_theme_stylebox_override("panel", _panel_style(Color("ea161d26"), Color("43505d"), 8))
	root_control.add_child(top)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 18)
	top.add_child(top_row)
	var brand := Label.new()
	brand.text = "ASSISTIVE  LAB  /  智慧輔具工程師"
	_set_font(brand, 17, Color("edf0ed"), true)
	top_row.add_child(brand)
	title_label = Label.new()
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_set_font(title_label, 14, Color("efbd59"), true)
	top_row.add_child(title_label)
	score_label = Label.new()
	_set_font(score_label, 14, Color("efbd59"), true)
	top_row.add_child(score_label)
	var mute := Button.new()
	sound_button = mute
	mute.text = "♪ 音效開"
	mute.pressed.connect(_toggle_sound)
	_style_button(mute, false)
	top_row.add_child(mute)

	left_panel = PanelContainer.new()
	left_panel.name = "CaseFile"
	left_panel.add_theme_stylebox_override("panel", _panel_style(Color("f019202b"), Color("53616f"), 8))
	root_control.add_child(left_panel)
	var left_box := VBoxContainer.new()
	left_box.name = "VBoxContainer"
	left_box.add_theme_constant_override("separation", 9)
	left_panel.add_child(left_box)
	case_label = Label.new()
	_set_font(case_label, 12, Color("efbd59"), true)
	left_box.add_child(case_label)
	var symptom := Label.new()
	symptom.name = "Symptom"
	symptom.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	symptom.custom_minimum_size.y = 74
	_set_font(symptom, 13, Color("e6e9e7"))
	left_box.add_child(symptom)
	var workflow := Label.new()
	workflow.text = "偵查流程  ·  線索 → 檢查 → 修復 → 重測"
	_set_font(workflow, 11, Color("aab2b6"))
	left_box.add_child(workflow)
	clue_label = Label.new()
	clue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	clue_label.custom_minimum_size.y = 72
	clue_label.add_theme_stylebox_override("normal", _panel_style(Color("c6242c35"), Color("697784"), 5))
	_set_font(clue_label, 11, Color("d5d9d7"))
	left_box.add_child(clue_label)
	var diagnosis_title := Label.new()
	diagnosis_title.text = "選擇最可能的故障原因"
	_set_font(diagnosis_title, 11, Color("efbd59"), true)
	left_box.add_child(diagnosis_title)
	diagnosis_picker = OptionButton.new()
	diagnosis_picker.item_selected.connect(func(index: int): diagnosed = index)
	left_box.add_child(diagnosis_picker)
	var explanation_title := Label.new()
	explanation_title.text = "原因說明"
	_set_font(explanation_title, 11, Color("efbd59"), true)
	left_box.add_child(explanation_title)
	explanation_picker = OptionButton.new()
	explanation_picker.item_selected.connect(func(index: int): explained = index)
	left_box.add_child(explanation_picker)
	key_label = Label.new()
	_set_font(key_label, 12, Color("95a1a7"), true)
	left_box.add_child(key_label)

	right_panel = PanelContainer.new()
	right_panel.name = "Diagnostics"
	right_panel.add_theme_stylebox_override("panel", _panel_style(Color("f019202b"), Color("53616f"), 8))
	root_control.add_child(right_panel)
	var right_box := VBoxContainer.new()
	right_box.add_theme_constant_override("separation", 11)
	right_panel.add_child(right_box)
	var meter_title := Label.new()
	meter_title.text = "電路診斷台  /  5 V"
	_set_font(meter_title, 13, Color("edf0ed"), true)
	right_box.add_child(meter_title)
	result_label = Label.new()
	result_label.text = "SIMULATION  READY\n\n距離　62 cm\nEcho　3.6 ms\nD3　0.0 V\nBUZZER　OFF"
	result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_label.custom_minimum_size.y = 175
	result_label.add_theme_stylebox_override("normal", _panel_style(Color("bd10151b"), Color("48545e"), 5))
	_set_font(result_label, 13, Color("efbd59"))
	right_box.add_child(result_label)
	wire_label = Label.new()
	_set_font(wire_label, 11, Color("9ea9af"))
	right_box.add_child(wire_label)
	test_button = Button.new()
	test_button.text = "▶  測試電路"
	test_button.custom_minimum_size.y = 44
	test_button.pressed.connect(_test_circuit)
	_style_button(test_button, true)
	right_box.add_child(test_button)
	var next_button := Button.new()
	next_case_button = next_button
	next_button.text = "下一關  →"
	next_button.pressed.connect(_next_case)
	next_button.disabled = 0 not in completed
	_style_button(next_button, false)
	right_box.add_child(next_button)
	var reset_button := Button.new()
	reset_button.text = "重設接線與程式"
	reset_button.pressed.connect(_reset_case)
	_style_button(reset_button, false)
	right_box.add_child(reset_button)

	code_panel = PanelContainer.new()
	code_panel.name = "CodePanel"
	code_panel.add_theme_stylebox_override("panel", _panel_style(Color("f019202b"), Color("53616f"), 8))
	root_control.add_child(code_panel)
	var code_box := VBoxContainer.new()
	code_box.add_theme_constant_override("separation", 7)
	code_panel.add_child(code_box)
	var code_header := HBoxContainer.new()
	code_box.add_child(code_header)
	var code_title := Label.new()
	code_title.text = "ARDUINO SKETCH  /  可編輯程式"
	_set_font(code_title, 11, Color("efbd59"), true)
	code_header.add_child(code_title)
	var reset_code_button := Button.new()
	reset_code_button.text = "還原範例"
	reset_code_button.pressed.connect(_reset_code)
	_style_button(reset_code_button, false)
	code_header.add_child(reset_code_button)
	code_editor = CodeEdit.new()
	code_editor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	code_editor.gutters_draw_line_numbers = true
	code_editor.draw_tabs = true
	code_editor.auto_brace_completion_enabled = true
	code_editor.add_theme_color_override("background_color", Color("10151b"))
	code_editor.add_theme_color_override("font_color", Color("dbe2df"))
	code_editor.add_theme_color_override("line_number_color", Color("7a858c"))
	_set_font(code_editor, 12, Color("dbe2df"))
	code_box.add_child(code_editor)

func _load_font() -> Font:
	if ResourceLoader.exists(FONT_PATH):
		return load(FONT_PATH)
	var system_font := SystemFont.new()
	system_font.font_names = PackedStringArray(["Microsoft JhengHei", "Noto Sans CJK TC", "Noto Sans TC", "Arial"])
	return system_font

func _set_font(control: Control, size: int, color: Color, bold := false) -> void:
	control.add_theme_font_override("font", font_resource)
	control.add_theme_font_size_override("font_size", size)
	control.add_theme_color_override("font_color", color)
	if bold:
		control.add_theme_color_override("font_hover_color", color)

func _panel_style(bg: Color, border: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	return style

func _style_button(button: Button, primary: bool) -> void:
	button.add_theme_font_override("font", font_resource)
	button.add_theme_font_size_override("font_size", 12)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("efbd59") if primary else Color("2a333e")
	normal.border_color = Color("efbd59") if primary else Color("576575")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(5)
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	normal.content_margin_top = 7
	normal.content_margin_bottom = 7
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_color_override("font_color", Color("20242a") if primary else Color("e3e8e5"))
	button.add_theme_color_override("font_hover_color", Color("20242a") if primary else Color("efbd59"))

func _layout_ui() -> void:
	if not is_instance_valid(root_control):
		return
	var viewport := get_viewport().get_visible_rect().size
	var compact := viewport.x < 1080
	var margin := 16.0 if compact else 22.0
	var side := 224.0 if compact else 292.0
	var top_height := 58.0
	var footer_height := 224.0 if viewport.y > 760 else 190.0
	root_control.size = viewport
	var top := root_control.get_node_or_null("Topbar") as PanelContainer
	if top:
		top.position = Vector2(margin, 12)
		top.size = Vector2(viewport.x - margin * 2.0, top_height)
	left_panel.position = Vector2(margin, top_height + 26.0)
	left_panel.size = Vector2(side, maxf(250.0, viewport.y - top_height - footer_height - 50.0))
	right_panel.position = Vector2(viewport.x - side - margin, top_height + 26.0)
	right_panel.size = Vector2(side, maxf(250.0, viewport.y - top_height - footer_height - 50.0))
	code_panel.position = Vector2(margin + side + 12.0, viewport.y - footer_height - 15.0)
	code_panel.size = Vector2(maxf(360.0, viewport.x - (side + margin) * 2.0 - 24.0), footer_height)

func _set_case(index: int) -> void:
	level = clampi(index, 0, CASES.size() - 1)
	score = scores.get(level, -1)
	diagnosed = -1
	explained = -1
	var data: Dictionary = CASES[level]
	if is_instance_valid(case_label):
		case_label.text = data["title"]
		left_panel.get_node("VBoxContainer/Symptom").text = data["symptom"]
		clue_label.text = "量測線索\n" + data["clue"]
		diagnosis_picker.clear()
		explanation_picker.clear()
		diagnosis_picker.add_item("選擇故障原因…")
		for item in data["diagnosis"]:
			diagnosis_picker.add_item(item)
		explanation_picker.add_item("選擇原因說明…")
		for item in data["explanations"]:
			explanation_picker.add_item(item)
		code_editor.text = data["code"]
		title_label.text = "MISSION  %02d  /  %s" % [level + 1, data["title"].split("/")[1].strip_edges()]
		key_label.text = "KEY %02d  ·  %s" % [level + 1, "已取得" if level in completed else "通過測試後解鎖"]
		if level > 0 and 0 not in completed:
			test_button.disabled = true
		else:
			test_button.disabled = false
	if is_instance_valid(next_case_button):
		next_case_button.disabled = not (level == 0 and 0 in completed) and not (level == 1 and 1 in completed)
		_update_score_text()
		_update_wire_label()
		if is_instance_valid(result_label):
			result_label.text = "SIMULATION  READY\n\n距離　62 cm\nEcho　3.6 ms\nD3　0.0 V\nBUZZER　OFF"
		_clear_wires()
		_build_wire_root()

func _clear_wires() -> void:
	for node in wire_nodes:
		if is_instance_valid(node):
			node.queue_free()
	wire_nodes.clear()
	wires.clear()

func _update_score_text() -> void:
	if not is_instance_valid(score_label):
		return
	score_label.text = "本關分數  %s" % ("—" if score < 0 else "%03d / 100" % score)

func _update_wire_label() -> void:
	if is_instance_valid(wire_label):
		wire_label.text = "WIRES  %02d\n點選起點，再點選目的端" % wires.size()

func _is_connected(a: String, b: String) -> bool:
	for edge in wires:
		if (edge["a"] == a and edge["b"] == b) or (edge["a"] == b and edge["b"] == a):
			return true
	return false

func _wiring_valid() -> bool:
	if level == 0:
		return _is_connected("D5", "R220_A") and _is_connected("R220_B", "LED_A") and _is_connected("LED_K", "GND")
	return _is_connected("D9", "TRIG") and _is_connected("ECHO", "D10") and _is_connected("SENSOR_GND", "GND") and _is_connected("D3", "BUZZER_PLUS") and _is_connected("BUZZER_GND", "GND")

func _code_valid() -> bool:
	var comments := RegEx.new()
	comments.compile("(?s)/\\*.*?\\*/|//[^\\n]*")
	var code := comments.sub(code_editor.text, "", true).to_lower().replace(" ", "").replace("\t", "").replace("\n", "")
	if level == 0:
		var pin_ok := code.contains("pinmode(5,output)") or (code.contains("ledpin=5") and code.contains("pinmode(ledpin,output)"))
		var high_ok := code.contains("digitalwrite(5,high)") or code.contains("digitalwrite(ledpin,high)")
		var low_ok := code.contains("digitalwrite(5,low)") or code.contains("digitalwrite(ledpin,low)")
		return pin_ok and high_ok and low_ok and code.contains("delay(")
	var trig_ok := code.contains("pinmode(9,output)") or (code.contains("trigpin=9") and code.contains("pinmode(trigpin,output)"))
	var echo_ok := code.contains("pinmode(10,input)") or (code.contains("echopin=10") and code.contains("pinmode(echopin,input)"))
	var buzzer_ok := code.contains("pinmode(3,output)") or (code.contains("buzzerpin=3") and code.contains("pinmode(buzzerpin,output)"))
	var tone_ok := code.contains("tone(buzzerpin,") or code.contains("tone(3,") or code.contains("analogwrite(3,")
	return trig_ok and echo_ok and buzzer_ok and code.contains("pulsein(") and (code.contains("0.034") or code.contains("58")) and code.contains("distance<") and tone_ok

func _test_circuit() -> void:
	var wire_ok := _wiring_valid()
	var code_ok := _code_valid()
	var diag_ok := diagnosis_picker.selected == int(CASES[level]["right_diagnosis"]) + 1
	var explain_ok := explanation_picker.selected == int(CASES[level]["right_explanation"]) + 1
	var weights: Array = CASES[level]["score_weights"]
	var earned := (int(weights[0]) if diag_ok else 0) + (int(weights[1]) if wire_ok else 0) + (int(weights[2]) if code_ok else 0) + (int(weights[3]) if explain_ok else 0)
	score = earned
	scores[level] = earned
	_update_score_text()
	_save_progress()
	var lines := "SIMULATION  %s\n\n" % ("PASS" if wire_ok and code_ok else "FAULT FOUND")
	lines += "距離　62 cm\nEcho　3.6 ms\nD3　%s\n蜂鳴器　%s\n\n" % ["5.0 V" if wire_ok and code_ok else "0.0 V", "ON / LED 閃爍" if wire_ok and code_ok else "OFF / 無輸出"]
	lines += "診斷　%s\n接線　%s\n程式　%s\n說明　%s\n" % ["✓" if diag_ok else "—", "✓" if wire_ok else "×", "✓" if code_ok else "×", "✓" if explain_ok else "—"]
	result_label.text = lines
	if wire_ok and code_ok and diag_ok and explain_ok:
		if level not in completed:
			completed.append(level)
		_save_progress()
		key_label.text = "KEY %02d  ·  已取得" % (level + 1)
		result_label.text += "\nKEY UNLOCKED  ·  %03d / 100" % earned
	else:
		result_label.text += "\n提示：沿訊號方向逐段檢查，保留你的程式編輯。"
	if is_instance_valid(next_case_button):
		next_case_button.disabled = not (level == 0 and 0 in completed) and not (level == 1 and 1 in completed)

func _reset_code() -> void:
	code_editor.text = String(CASES[level]["code"])

func _reset_case() -> void:
	_clear_wires()
	_build_wire_root()
	diagnosed = -1
	explained = -1
	diagnosis_picker.select(0)
	explanation_picker.select(0)
	score = -1
	scores[level] = -1
	_save_progress()
	_update_score_text()
	result_label.text = "SIMULATION  READY\n\n距離　62 cm\nEcho　3.6 ms\nD3　0.0 V\nBUZZER　OFF"

func _next_case() -> void:
	if level == 0 and 0 in completed:
		_set_case(1)
	elif level == 1 and 1 in completed:
		_show_learning_summary()

func _show_learning_summary() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "Assistive Lab  /  學習成果"
	dialog.dialog_text = "兩關完成。\n\n01 LED：極性、220 Ω 限流電阻、數位輸出與閃爍程式。\n02 智慧導盲輔具：Trig/Echo、脈衝時間換算距離、門檻判斷與蜂鳴器輸出。\n\n本機模擬分數：%d / 100、%d / 100。\n此遊戲為低電壓模擬練習，不代表真實輔具或實作能力認證。" % [scores.get(0, 0), scores.get(1, 0)]
	root_control.add_child(dialog)
	dialog.popup_centered(Vector2i(620, 360))

func _toggle_sound() -> void:
	sound_muted = not sound_muted
	if is_instance_valid(sound_button):
		sound_button.text = "♪ 音效關" if sound_muted else "♪ 音效開"

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and get_viewport().gui_get_hovered_control() != null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			selected_terminal = ""
			_update_wire_label()
		elif event.keycode == KEY_R and event.ctrl_pressed:
			_reset_case()
		elif event.keycode in [KEY_W, KEY_A, KEY_S, KEY_D] and not code_editor.has_focus():
			var direction := Vector3.ZERO
			if event.keycode == KEY_W: direction.z = -0.18
			if event.keycode == KEY_S: direction.z = 0.18
			if event.keycode == KEY_A: direction.x = -0.18
			if event.keycode == KEY_D: direction.x = 0.18
			camera_pivot.position += camera_pivot.global_basis * direction
			camera_pivot.position.x = clampf(camera_pivot.position.x, -0.65, 0.65)
			camera_pivot.position.z = clampf(camera_pivot.position.z, 4.0, 6.3)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			var terminal_id := _pick_terminal(event.position)
			if terminal_id != "":
				if selected_terminal == "":
					selected_terminal = terminal_id
					_update_wire_label()
				else:
					_add_wire(selected_terminal, terminal_id)
					selected_terminal = ""
				_update_wire_label()
			else:
				dragging_look = true
				last_mouse = event.position
		else:
			dragging_look = false
	elif event is InputEventMouseMotion and dragging_look:
		var delta: Vector2 = event.position - last_mouse
		last_mouse = event.position
		camera_pivot.rotation.y -= delta.x * 0.003
		camera.rotation.x = clampf(camera.rotation.x - delta.y * 0.002, -0.25, 0.38)
	elif event is InputEventScreenTouch and event.pressed:
		var id := _pick_terminal(event.position)
		if id != "":
			if selected_terminal == "":
				selected_terminal = id
			else:
				_add_wire(selected_terminal, id)
				selected_terminal = ""
			_update_wire_label()

func _pick_terminal(screen_position: Vector2) -> String:
	var origin := camera.project_ray_origin(screen_position)
	var end := origin + camera.project_ray_normal(screen_position) * 30.0
	var query := PhysicsRayQueryParameters3D.create(origin, end, 2)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return ""
	var collider = hit.get("collider")
	if collider is Area3D and collider.has_meta("terminal_id"):
		return String(collider.get_meta("terminal_id"))
	return ""
