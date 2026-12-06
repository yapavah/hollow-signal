extends Node3D

var generator_used := false
var power_on := false
var radio_scary := false
var radio_used := false
var monster_active := false
var objective := "OBJECTIVE\nRestore power to the station."

@onready var player: CharacterBody3D = $Player
@onready var objective_label: Label = $Player/UI/Objective
@onready var prompt: Label = $Player/UI/Prompt
@onready var message: Label = $Player/UI/Message
var monster: Node3D

func _ready() -> void:
    build_world()
    monster = build_monster()
    objective_label.text = objective
    message.text = "Emergency generator located in Maintenance Room B."
    await get_tree().create_timer(4.0).timeout
    message.text = ""

func make_material(color: Color, texture_path: String = "", roughness: float = 0.85, metallic: float = 0.0) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = roughness
    mat.metallic = metallic
    if texture_path != "":
        var tex := load(texture_path) as Texture2D
        if tex:
            mat.albedo_texture = tex
            mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    return mat

func box(pos:Vector3, size:Vector3, color:Color, box_name:String, texture_path:String = "", roughness:float = 0.85, metallic:float = 0.0) -> StaticBody3D:
    var b:=StaticBody3D.new()
    b.name=box_name; b.position=pos
    var m:=MeshInstance3D.new(); var mesh:=BoxMesh.new()
    mesh.size=size
    var mat:=make_material(color, texture_path, roughness, metallic)
    mesh.material=mat; m.mesh=mesh; b.add_child(m)
    var c:=CollisionShape3D.new(); var s:=BoxShape3D.new(); s.size=size; c.shape=s; b.add_child(c)
    add_child(b); return b

func build_world():
    box(Vector3(0,-.15,0),Vector3(28,.3,52),Color(1,1,1),"Floor","res://assets/textures/floor_dirty.png",.92)
    box(Vector3(0,3.2,0),Vector3(28,.3,52),Color(1,1,1),"Ceiling","res://assets/textures/concrete_dirty.png",.95)
    box(Vector3(-14,1.5,0),Vector3(.4,3,52),Color(1,1,1),"LeftWall","res://assets/textures/concrete_dirty.png",.9)
    box(Vector3(14,1.5,0),Vector3(.4,3,52),Color(1,1,1),"RightWall","res://assets/textures/concrete_dirty.png",.9)
    box(Vector3(-7,1.5,-6),Vector3(14,3,.35),Color(1,1,1),"CrossA","res://assets/textures/concrete_dirty.png",.9)
    box(Vector3(7,1.5,6),Vector3(14,3,.35),Color(1,1,1),"CrossB","res://assets/textures/concrete_dirty.png",.9)
    box(Vector3(-7,1.5,18),Vector3(14,3,.35),Color(1,1,1),"CrossC","res://assets/textures/concrete_dirty.png",.9)
    box(Vector3(7,1.5,-18),Vector3(14,3,.35),Color(1,1,1),"CrossD","res://assets/textures/concrete_dirty.png",.9)
    var gen:=box(Vector3(8.5,1,20),Vector3(4,2,2),Color(1,1,1),"GENERATOR","res://assets/textures/painted_metal.png",.5,.65)
    gen.set_meta("interactable",true); gen.set_meta("kind","generator"); gen.set_meta("prompt","[E] START GENERATOR")

    # Communications room prop. It becomes usable after the generator starts.
    var radio:=box(Vector3(-9,1.0,-20),Vector3(2.2,1.6,1.2),Color(1,1,1),"RADIO","res://assets/textures/painted_metal.png",.45,.55)
    radio.set_meta("interactable",true); radio.set_meta("kind","radio"); radio.set_meta("prompt","[E] USE RADIO")

    var door:=box(Vector3(0,1.5,25),Vector3(6,3,.35),Color(1,1,1),"EXIT","res://assets/textures/painted_metal.png",.6,.7)
    door.set_meta("interactable",true); door.set_meta("kind","door"); door.set_meta("prompt","[E] OPEN EMERGENCY DOOR")
    for p in [Vector3(-9,.7,-12),Vector3(9,.7,-10),Vector3(-9,.7,10),Vector3(9,.7,2)]:
        box(p,Vector3(2,1.4,1.2),Color(1,1,1),"Crate","res://assets/textures/old_grime.png",.88)
    for z in range(-20,25,5):
        var l:=OmniLight3D.new(); l.position=Vector3(0,2.8,z); l.light_energy=.5; l.omni_range=7
        l.light_color=Color(.55,.62,.72); add_child(l)

func build_monster()->Node3D:
    var n:=Node3D.new(); n.name="TheListener"; n.visible=false
    var mat:=StandardMaterial3D.new(); mat.albedo_color=Color(.006,.006,.008); mat.roughness=1
    var body:=MeshInstance3D.new(); var cm:=CapsuleMesh.new(); cm.radius=.45; cm.height=2.2; cm.material=mat; body.mesh=cm; body.position.y=1.1; n.add_child(body)
    var head:=MeshInstance3D.new(); var sm:=SphereMesh.new(); sm.radius=.48; sm.height=.9; sm.material=mat; head.mesh=sm; head.position.y=2.25; n.add_child(head)
    add_child(n); return n

func _process(_delta):
    var hit: Node = get_interactable()
    prompt.text=""
    if hit:
        prompt.text=hit.get_meta("prompt")
    if Input.is_key_pressed(KEY_E) and hit and not has_meta("e_lock"):
        set_meta("e_lock",true); interact(hit)
        await get_tree().create_timer(.35).timeout; remove_meta("e_lock")
    if Input.is_key_pressed(KEY_R) and not has_meta("r_lock"):
        set_meta("r_lock",true); radio_event()
        await get_tree().create_timer(.4).timeout; remove_meta("r_lock")

func get_interactable() -> Node:
    var from: Vector3 = player.global_position + Vector3(0, 1.35, 0)
    var forward: Vector3 = -player.global_transform.basis.z
    var to: Vector3 = from + forward * 4.5
    var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
    q.exclude = [player.get_rid()]
    var res: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
    if not res.is_empty() and res.has("collider"):
        var collider: Node = res["collider"]
        if collider.has_meta("interactable"):
            return collider

    # Small proximity fallback so the interaction is not defeated by a tiny
    # crosshair/raycast mismatch. Humanity has suffered enough from bad hitboxes.
    var best: Node = null
    var best_dist := 3.0
    for child in get_children():
        if child.has_meta("interactable"):
            var d: float = player.global_position.distance_to(child.global_position)
            if d < best_dist:
                var dir: Vector3 = (child.global_position - player.global_position).normalized()
                if forward.dot(dir) > 0.25:
                    best = child
                    best_dist = d
    return best

func interact(obj: Node) -> void:
    var kind: String = obj.get_meta("kind")
    if kind == "generator" and not generator_used:
        generator_used = true
        power_on = true
        message.text = "The generator coughs awake."
        await get_tree().create_timer(1.8).timeout
        message.text = "Every radio in the station just turned on."
        await get_tree().create_timer(2.2).timeout
        message.text = "RADIO: \"He's here.\""
        await get_tree().create_timer(2.0).timeout
        objective = "OBJECTIVE\nFind the communications room."
        objective_label.text = objective
        message.text = "The radio room is at the far end of the station."
        monster.visible = true
        monster_active = true
        monster.global_position = player.global_position + player.global_transform.basis.z * 13.0
    elif kind == "radio":
        if not power_on:
            message.text = "The radio is dead. It needs power."
        elif not radio_used:
            radio_used = true
            message.text = "RADIO: \"Do not answer me.\""
            await get_tree().create_timer(2.5).timeout
            objective = "OBJECTIVE\nGet to the emergency exit."
            objective_label.text = objective
            message.text = "Something moved in the hallway."
        else:
            await radio_event()
    elif kind == "door":
        if not power_on:
            message.text = "The emergency door has no power."
        else:
            message.text = "The door won't open. Something is holding it shut."
            await get_tree().create_timer(2.0).timeout
            message.text = "RADIO: \"You already left.\""
            await get_tree().create_timer(3.0).timeout
            objective = "OBJECTIVE\nFind another way out."
            objective_label.text = objective
            message.text = ""

func radio_event() -> void:
    if not power_on:
        message.text="Static. Nothing but static."
    elif not radio_scary:
        radio_scary=true
        message.text="RADIO: \"Don't turn the lights back on.\""
        await get_tree().create_timer(2.5).timeout
        player.flashlight.visible=false
        await get_tree().create_timer(1.2).timeout
        player.flashlight.visible=player.flashlight_on
        message.text=""
    else:
        message.text="RADIO: \"I'm standing behind you.\""
        await get_tree().create_timer(2).timeout
        message.text=""

func _physics_process(delta):
    if monster_active:
        var d:=player.global_position-monster.global_position; d.y=0
        if d.length()>4:
            monster.global_position+=d.normalized()*0.8*delta
            monster.look_at(Vector3(player.global_position.x,monster.global_position.y,player.global_position.z),Vector3.UP)
