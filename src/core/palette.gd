class_name Palette
extends RefCounted

## One palette and one toon shader for the whole game, so procedurally built meshes
## read as a single art direction instead of a pile of primitives.

const SHADER_PATH := "res://assets/materials/toon.gdshader"

const INK := Color("#0b0a12")
const STONE := Color("#4a4560")
const STONE_LIGHT := Color("#6b6480")
const STONE_DARK := Color("#2b2738")
const STEEL := Color("#8c93a8")
const STEEL_DARK := Color("#4d5266")
const GOLD := Color("#e0a94a")
const EMBER := Color("#ff6a3d")
const ARCANE := Color("#8a6bff")
const FROST := Color("#a8e9ff")
const SPARK := Color("#7fd0ff")
const BONE := Color("#d9d0c1")
const BLOOD := Color("#b03040")
const SHADOW := Color("#1a1726")
const UI_PANEL := Color("#14121d")
const UI_ACCENT := Color("#e0a94a")

static var _shader: Shader = null
static var _materials := {}


static func shader() -> Shader:
	if _shader == null:
		_shader = load(SHADER_PATH) as Shader
	return _shader


## Cached toon material. Keyed by colour + emission so repeated calls share one material.
static func toon(color: Color, emission: float = 0.0, band_count: float = 3.0) -> ShaderMaterial:
	var key := "%s|%.2f|%.1f" % [color.to_html(), emission, band_count]
	if _materials.has(key):
		return _materials[key] as ShaderMaterial
	var material := ShaderMaterial.new()
	material.shader = shader()
	material.set_shader_parameter("albedo", color)
	material.set_shader_parameter("emission_color", color)
	material.set_shader_parameter("emission_strength", emission)
	material.set_shader_parameter("rim_color", color.lerp(Color.WHITE, 0.45))
	material.set_shader_parameter("rim_power", 2.4)
	material.set_shader_parameter("bands", band_count)
	_materials[key] = material
	return material


## Unlit emissive material for VFX, beams, shields and UI-facing meshes.
static func emissive(color: Color, energy: float = 2.0) -> StandardMaterial3D:
	var key := "em|%s|%.2f" % [color.to_html(), energy]
	if _materials.has(key):
		return _materials[key] as StandardMaterial3D
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_materials[key] = material
	return material


static func element_color(element: int) -> Color:
	return Elements.color_of(element)
