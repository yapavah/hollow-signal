extends CharacterBody3D

@export var walk_speed := 3.2
@export var sprint_speed := 5.8
@export var mouse_sensitivity := 0.0025
@export var max_stamina := 100.0

var gravity := 12.0
var pitch := 0.0
var stamina := 100.0
var can_move := true
var flashlight_on := true

@onready var camera: Camera3D = $Camera3D
@onready var flashlight: SpotLight3D = $Camera3D/Flashlight
@onready var controls: ColorRect = $UI/Controls
@onready var stamina_bar: ProgressBar = $UI/Stamina

func _ready() -> void:
    Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
    var shape := CapsuleShape3D.new()
    shape.radius = 0.35
    shape.height = 1.8
    $CollisionShape3D.shape = shape

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and can_move and not controls.visible:
        rotate_y(-event.relative.x * mouse_sensitivity)
        pitch = clamp(pitch - event.relative.y * mouse_sensitivity, -1.45, 1.45)
        camera.rotation.x = pitch
    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_F:
                flashlight_on = not flashlight_on
                flashlight.visible = flashlight_on
            KEY_H:
                controls.visible = not controls.visible
                can_move = not controls.visible
                Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE if controls.visible else Input.MOUSE_MODE_CAPTURED)
            KEY_ESCAPE:
                Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and not controls.visible:
        Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _physics_process(delta: float) -> void:
    if not can_move:
        velocity = Vector3.ZERO
        return
    var v := Vector2.ZERO
    if Input.is_key_pressed(KEY_A): v.x -= 1.0
    if Input.is_key_pressed(KEY_D): v.x += 1.0
    if Input.is_key_pressed(KEY_W): v.y -= 1.0
    if Input.is_key_pressed(KEY_S): v.y += 1.0
    v = v.normalized()
    var dir := (transform.basis * Vector3(v.x,0,v.y)).normalized()
    var sprinting := Input.is_key_pressed(KEY_SHIFT) and v.length() > 0.0 and stamina > 0.5
    var speed := sprint_speed if sprinting else walk_speed
    if sprinting:
        stamina = max(0.0, stamina - 28.0 * delta)
    else:
        stamina = min(max_stamina, stamina + 18.0 * delta)
    stamina_bar.value = stamina
    velocity.x = dir.x * speed
    velocity.z = dir.z * speed
    if not is_on_floor(): velocity.y -= gravity * delta
    else: velocity.y = -0.2
    move_and_slide()


func _enter_tree() -> void:
    # Physical first-person flashlight model, attached below the camera.
    var grip := MeshInstance3D.new()
    grip.name = "FlashlightBody"
    var cylinder := CylinderMesh.new()
    cylinder.top_radius = 0.075
    cylinder.bottom_radius = 0.095
    cylinder.height = 0.42
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.025,0.028,0.032)
    mat.metallic = 0.65
    mat.roughness = 0.3
    cylinder.material = mat
    grip.mesh = cylinder
    grip.rotation_degrees = Vector3(90,0,0)
    grip.position = Vector3(0.30,-0.30,-0.52)
    $Camera3D.add_child.call_deferred(grip)
