package game

import rl "vendor:raylib"
//import "core:log"
//import "core:fmt"
//import "core:c"

run: bool
texture: rl.Texture
texture2: rl.Texture
texture2_rot: f32
target: rl.RenderTexture2D
frameCounter: int = 0
screenWidth: i32 = 720
screenHeight: i32 = 720
init :: proc() {
	run = true
	//rl.SetConfigFlags({.WINDOW_RESIZABLE, .VSYNC_HINT})
	rl.InitWindow(screenWidth, screenHeight, "Odin + Raylib on the web")
	
	target = rl.LoadRenderTexture(screenWidth,screenHeight)
	rl.SetTextureFilter(target.texture, rl.TextureFilter.BILINEAR)
	
	rl.SetTargetFPS(60)
	// Anything in `assets` folder is available to load.
	//texture = rl.LoadTexture("assets/round_cat.png")

	// A different way of loading a texture: using `read_entire_file` that works
	// both on desktop and web. Note: You can import `core:os` and use
	// `os.read_entire_file`. But that won't work on web. Emscripten has a way
	// to bundle files into the build, and we access those using this
	// special `read_entire_file`.
	//if long_cat_data, long_cat_ok := read_entire_file("assets/long_cat.png", context.temp_allocator) long_cat_ok {
	//	long_cat_img := rl.LoadImageFromMemory(".png", raw_data(long_cat_data), c.int(len(long_cat_data)))
	//	texture2 = rl.LoadTextureFromImage(long_cat_img)
	//	rl.UnloadImage(long_cat_img)
	//}
}

update :: proc() {

	frameCounter = frameCounter + 1
	rl.BeginTextureMode(target)
		
		rl.ClearBackground(rl.RAYWHITE)
        
		// TODO: Draw your game screen here

		rl.DrawRectangle(70, 90, 200, 200, rl.BLACK)
		rl.DrawRectangle(70 + 16, 90 + 16, 200 - 32, 200 - 32, rl.RAYWHITE)
		rl.DrawText("raylib", 70 + 200 - rl.MeasureText("raylib", 40) - 32, 90 + 200 - 40 - 24, 40, rl.BLACK)

		rl.DrawText("6.x", 290, 90 - 26, 280, rl.BLACK)
		rl.DrawText("GAMEJAM", 70, 90 + 210, 120, rl.MAROON)

		if ((frameCounter/20)%2 == 1) do rl.DrawText("are you ready?", 160, 500, 50, rl.BLACK)
		
		rl.DrawRectangleLinesEx((rl.Rectangle){ 0, 0, f32(screenWidth), f32(screenHeight) }, 16, rl.BLACK)
		
	rl.EndTextureMode()
		rl.ClearBackground(rl.RAYWHITE)
	rl.BeginDrawing()
		
		// Draw render texture to screen, scaled if required
		rl.DrawTexturePro(target.texture, rl.Rectangle({ 0, 0, f32(target.texture.width), -f32(target.texture.height) }), 
            rl.Rectangle({ 0, 0, f32(target.texture.width), f32(target.texture.height) }), rl.Vector2({ 0, 0 }), 0.0, rl.WHITE)

		// TODO: Draw everything that requires to be drawn at this point, maybe UI?

	rl.EndDrawing()

	// Anything allocated using temp allocator is invalid after this.
	free_all(context.temp_allocator)
}

// In a web build, this is called when browser changes size. Remove the
// `rl.SetWindowSize` call if you don't want a resizable game.
parent_window_size_changed :: proc(w, h: int) {
//	rl.SetWindowSize(c.int(w), c.int(h))
}

shutdown :: proc() {
	rl.UnloadRenderTexture(target)
	rl.CloseWindow()
}

should_run :: proc() -> bool {
	when ODIN_OS != .JS {
		// Never run this proc in browser. It contains a 16 ms sleep on web!
		if rl.WindowShouldClose() {
			run = false
		}
	}

	return run
}
