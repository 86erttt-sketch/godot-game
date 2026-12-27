class_name ExteriorPalette
extends RefCounted

## Shared metre-UV surfaces. Variants belong to one district, never to Apartment.
## Keeping the source resource immutable also preserves the importer's material cache.
const PBR := {
	"ruts": preload("res://assets/materials/exterior/ruts.tres"),
	"pavement": preload("res://assets/materials/exterior/pavement.tres"),
	"powder": preload("res://assets/materials/exterior/powder.tres"),
	"panels": preload("res://assets/materials/exterior/panels.tres"),
	"render": preload("res://assets/materials/exterior/render.tres"),
	"base": preload("res://assets/materials/exterior/base.tres"),
	"cement": preload("res://assets/materials/exterior/cement.tres"),
	"redbrick": preload("res://assets/materials/exterior/redbrick.tres"),
	"paintbrick": preload("res://assets/materials/exterior/paintbrick.tres"),
	"boards": preload("res://assets/materials/exterior/boards.tres"),
	"wear": preload("res://assets/materials/exterior/wear.tres"),
	"sheet": preload("res://assets/materials/exterior/sheet.tres"),
	"glazing": preload("res://assets/materials/exterior/glazing.tres")
}

var variants: Dictionary[String, StandardMaterial3D] = {}
var bindings: Dictionary[MeshInstance3D, String] = {}
var profile := 1
var side_wings: Array[Node3D] = []
var inside_flat := false

func view_from_flat(inside: bool) -> void:
	if inside_flat == inside:
		return
	inside_flat = inside
	# Sight through two aligned 1.5 m apertures 6.5 m apart cannot
	# reach the wings at |x| >= 16 before the fence at z=40. The moon
	# is already out of range here. Leave the far block and road visible.
	for group in side_wings:
		group.visible = not inside

func surface(key: String, quality: int) -> StandardMaterial3D:
	var original: StandardMaterial3D = PBR[key]
	if quality == 1 or key == "glazing":
		return original
	var id := key + str(quality)
	if not variants.has(id):
		var mat := original.duplicate() as StandardMaterial3D
		mat.resource_name = original.resource_name
		if quality == 0:
			# One colour lookup plus roughness. Keep the snow relief under the beam.
			mat.ao_enabled = false
			if key not in ["powder", "ruts"]:
				mat.normal_enabled = false
		elif key in ["pavement", "ruts", "powder", "panels"]:
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		variants[id] = mat
	return variants[id]

func bind(node: MeshInstance3D, key: String) -> void:
	bindings[node] = key
	node.material_override = surface(key, profile)

func apply(quality: int) -> void:
	if profile == quality:
		return
	profile = quality
	for node: MeshInstance3D in bindings:
		node.material_override = surface(bindings[node], profile)
