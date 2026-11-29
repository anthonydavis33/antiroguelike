@tool
class_name LitTexture
extends RefCounted
## Normal-mapped textures (wiki: art-style, dusk-lighting). A sprite PNG with a normal
## map next to it ("wardrobe.png" + "wardrobe_n.png", made with Pixellab's
## create_normal_map, OpenGL convention) is loaded as a CanvasTexture, so 2D lights
## shade it as if it had depth. Without a normal map it's the plain texture.


static func load_lit(path: String) -> Texture2D:
	var tex: Texture2D = load(path)
	var normal_path := path.get_basename() + "_n.png"
	if tex == null or not ResourceLoader.exists(normal_path):
		return tex
	var ct := CanvasTexture.new()
	ct.diffuse_texture = tex
	ct.normal_texture = load(normal_path)
	return ct
