extends RefCounted

# Same sampler as IllustratedHeroes, including for atlas regions in the HUD.
static func smooth(art:Texture2D)->CanvasTexture:
	var canvas:=CanvasTexture.new()
	canvas.diffuse_texture=art
	canvas.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	canvas.texture_repeat=CanvasItem.TEXTURE_REPEAT_DISABLED
	return canvas
