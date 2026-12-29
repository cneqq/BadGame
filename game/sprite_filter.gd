extends RefCounted

# Small sprites share the crisp edges of the original regional props.
static func sprite(art:Texture2D)->CanvasTexture:
	var canvas:=smooth(art)
	canvas.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	return canvas

static func smooth(art:Texture2D)->CanvasTexture:
	var canvas:=CanvasTexture.new()
	canvas.diffuse_texture=art
	canvas.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	canvas.texture_repeat=CanvasItem.TEXTURE_REPEAT_DISABLED
	return canvas
