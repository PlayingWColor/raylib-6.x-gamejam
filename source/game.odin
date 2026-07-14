package game

import rl "vendor:raylib"
//import "core:log"
import "core:fmt"
//import "core:c"

run: bool
entities_tex: rl.Texture
field_tex: rl.Texture
items_tex: rl.Texture
texture2: rl.Texture
texture2_rot: f32
target: rl.RenderTexture2D
frameCounter: int = 0
screenWidth: i32 = 720
screenHeight: i32 = 720

tileSize: f32 = 16
fieldWidth: f32 = 24
fieldHeight: f32 = 40

leftBound: f32 = 0
rightBound: f32 = 0
upBound: f32 = 0
downBound: f32 = 0

//game objects
GameObject :: struct {
	rect : rl.Rectangle,
	color : rl.Color,
	sprite : Sprite,
	batchIndex : int,
}

Sprite :: struct { 
	source : rl.Texture,
	rect : rl.Rectangle,

}

draw_game_object :: proc(gameObject : GameObject) {
	rl.DrawTextureRec(gameObject.sprite.source,gameObject.sprite.rect,rl.Vector2({gameObject.rect.x,gameObject.rect.y}),gameObject.color)
}

gameObjectBatch: [dynamic]^GameObject

batch_add_game_object :: proc(gameObject : ^GameObject) {
	append(&gameObjectBatch, gameObject)
	gameObject^.batchIndex = len(gameObjectBatch) - 1
}

batch_remove_game_object :: proc(gameObject : ^GameObject) {
	if(gameObject^.batchIndex < len(gameObjectBatch)) {
		unordered_remove(&gameObjectBatch, gameObject^.batchIndex)
		if(gameObject^.batchIndex != len(gameObjectBatch)) {
			gameObjectBatch[gameObject.batchIndex]^.batchIndex = gameObject^.batchIndex
			gameObject^.batchIndex = -1
		}
	}
}

batch_draw_game_objects :: proc() {
	for gameObject in gameObjectBatch {
		draw_game_object(gameObject^)
	}
}

game_object_distance :: proc(gameObject1 : GameObject, gameObject2 : GameObject) -> f32 {
	return rl.Vector2Distance(rl.Vector2({gameObject1.rect.x,gameObject1.rect.y}),rl.Vector2({gameObject2.rect.x,gameObject2.rect.y}))
}
//end game objects

//collectables
Collectable :: struct {
	gameObject : GameObject,
	value : i32,
}

valueToColor := [?]rl.Color {
	rl.WHITE,
	rl.WHITE,
	rl.WHITE,
	rl.WHITE,
	rl.WHITE,
	rl.WHITE,
	rl.WHITE,
	rl.WHITE,
}
valueToRect := [?]rl.Rectangle {
	rl.Rectangle({0,16,16,16}),
	rl.Rectangle({16,16,16,16}),
	rl.Rectangle({32,16,16,16}),
	rl.Rectangle({48,16,16,16}),
	rl.Rectangle({0,0,16,16}),
	rl.Rectangle({16,0,16,16}),
	rl.Rectangle({32,0,16,16}),
	rl.Rectangle({48,0,16,16}),
}

collectables: [dynamic]Collectable
make_collectable :: proc(newValue :i32= -1) {
	
	
	xPos := f32(rl.GetRandomValue(i32(leftBound),i32(rightBound)))
	yPos := f32(rl.GetRandomValue(i32(upBound + tileSize * 2),i32(downBound)))
	fmt.println("x: ", xPos, "y: ", yPos)
	value := newValue
	if newValue == -1 {
		value = rl.GetRandomValue(0,len(valueToColor)-1)
	}
	append(&collectables, Collectable { gameObject = { rect = rl.Rectangle({xPos,yPos,tileSize,tileSize}), color = valueToColor[value], sprite = { source = items_tex, rect = valueToRect[value] }}, value = value })
	//batch_add_game_object(&collectables[len(collectables)-1].gameObject)
}

destroy_collectable :: proc(index : int) {
	//batch_remove_game_object(&(collectables[index].gameObject))
	unordered_remove(&collectables, index)
}

gen_collectables :: proc() {
	clear(&collectables)
	for i:=0; i < 10; i += 1 {
		if i < len(witchWants) { 
			make_collectable(witchWants[i])
		} else {
			make_collectable()
		}
	}
}

//end collectables

//inventory

inventory: map[i32]i32

draw_inventory ::proc() {
	index : i32 = 0
	for key, value in inventory {
		for i :i32= 0; i < value; i+=1 {
			rl.DrawTextureRec(items_tex, valueToRect[key], rl.Vector2({tileSize + f32(index) * tileSize * 1.5, f32(screenHeight) - tileSize * 1.5}), valueToColor[key])
			index += 1
		}
	}
}

//end inventory

//witchy requirements

Level :: struct {
	time : f32,
	number : i32,
}

levels := [?] Level {
	Level { time = 60, number = 1},
	Level { time = 60, number = 2},
	Level { time = 30, number = 2},
	Level { time = 45, number = 3},
	Level { time = 30, number = 3},
	Level { time = 45, number = 4},
	Level { time = 35, number = 4},
	Level { time = 40, number = 5},
}

currentLevel := 0


WitchState :: enum{DecideWants, TellWants, Waiting, CheckInventory, TurnYouFrog, GameOver, Win}
currentWitchState: WitchState

witchWants: [dynamic]i32

witchTimer: f32 = 0.0

gen_witch_wants :: proc() {
	clear(&witchWants)
	for i:i32=0; i<levels[currentLevel].number; i += 1 {
		append(&witchWants,rl.GetRandomValue(0,len(valueToColor)-1))
	}
	witchTimer = levels[currentLevel].time
}
//inventory must contain exact ingredients
witch_happy :: proc() -> bool {
	for key, value in inventory {
		fmt.printf("(%i,%i),",key,value)
	}
	fmt.printf("\n")
	for value in witchWants {
		fmt.printf("%i,",value)
	}
	fmt.printf("\n")
	for i:= i32(len(witchWants)-1); i >= 0; i -= 1 {
		if witchWants[i] in inventory {
			if inventory[witchWants[i]] == 1 {
				delete_key(&inventory, witchWants[i])
				fmt.println("delete key : ", witchWants[i])
			} else {
				inventory[witchWants[i]] -= 1
			}
		} else {
			fmt.println("wants not in inventory")
			return false
		}
	}
	if len(inventory) == 0 {
		return true
	} else {
		fmt.println("inventory not empty:", len(inventory))
		return false
	}
}

draw_witch_wants :: proc() {
	farLeft := witch.rect.x - f32(len(witchWants)-1) * tileSize
	for i :i32= 0; i < i32(len(witchWants)); i+=1 {
		rl.DrawTextureRec(items_tex, rl.Rectangle({32,32,16,16}), rl.Vector2({farLeft + f32(i) * tileSize * 2, witch.rect.y - tileSize * 2}), valueToColor[witchWants[i]])
		rl.DrawTextureRec(items_tex, valueToRect[witchWants[i]], rl.Vector2({farLeft + f32(i) * tileSize * 2, witch.rect.y - tileSize * 2}), valueToColor[witchWants[i]])
	}
}

run_witch_state :: proc() {
	switch currentWitchState {
	case .DecideWants:
		gen_witch_wants()
		gen_collectables()
		currentWitchState = .TellWants
	case .TellWants:
		if game_object_distance(witch, player) > tileSize * 4 do currentWitchState = .Waiting
	case .Waiting:
		witchTimer -= rl.GetFrameTime()
		if game_object_distance(witch, player) < tileSize * 3 {
			currentWitchState = .CheckInventory
		} else if witchTimer <= 0 {
			witchTimer = 0
			currentWitchState = .TurnYouFrog
		}
	case .CheckInventory:
		if witch_happy() {
			currentLevel += 1
			if currentLevel < len(levels) {
				currentWitchState = .DecideWants
			} else {
				currentWitchState = .Win
			}
		} else {
			currentWitchState = .TurnYouFrog
		}
	case .TurnYouFrog:
		player.color = rl.WHITE
		player.sprite = Sprite({source = entities_tex, rect = rl.Rectangle({0,16,16,16})})
		currentWitchState = .GameOver
		currentLevel = 0
		clear(&inventory)
	case .GameOver:
	case .Win:
	}
}

//end witchy requirements

// in game gameobjects
field := GameObject { rect = rl.Rectangle({-tileSize*0.5*fieldWidth,-tileSize*0.5*fieldHeight,tileSize*fieldWidth,tileSize*fieldHeight}), color = rl.DARKGREEN }
witch := GameObject { rect = rl.Rectangle({0.0,field.rect.y + tileSize * 3,tileSize,tileSize}), color = rl.WHITE }
player := GameObject { rect = rl.Rectangle({0.0,field.rect.y + tileSize * 5,tileSize,tileSize}), color = rl.WHITE }

camera := rl.Camera2D {}
uiCamera := rl.Camera2D {}
//end in game gameobjects

//put in input file
bool_axis_input :: proc(neg : bool, pos : bool) -> f32 {
	result : f32 = 0.0
	if pos do result = result + 1.0
	if neg do result = result - 1.0
	return result
}

x_input :: proc() -> f32 {
	pos := rl.IsKeyDown(rl.KeyboardKey.RIGHT) || rl.IsKeyDown(rl.KeyboardKey.D)
	neg := rl.IsKeyDown(rl.KeyboardKey.LEFT) || rl.IsKeyDown(rl.KeyboardKey.A)
	return bool_axis_input(neg, pos)
}

y_input :: proc() -> f32 {
	pos := rl.IsKeyDown(rl.KeyboardKey.UP) || rl.IsKeyDown(rl.KeyboardKey.W)
	neg := rl.IsKeyDown(rl.KeyboardKey.DOWN) || rl.IsKeyDown(rl.KeyboardKey.S)
	return bool_axis_input(neg, pos)
}
//end input

init :: proc() {
	run = true
	//rl.SetConfigFlags({.WINDOW_RESIZABLE, .VSYNC_HINT})
	rl.InitWindow(screenWidth, screenHeight, "Odin + Raylib on the web")
	
	target = rl.LoadRenderTexture(screenWidth,screenHeight)
	rl.SetTextureFilter(target.texture, rl.TextureFilter.BILINEAR)
	
	rl.SetTargetFPS(60)
	// Anything in `assets` folder is available to load.
	entities_tex = rl.LoadTexture("assets/entities.png")
	field_tex = rl.LoadTexture("assets/field.png")
	items_tex = rl.LoadTexture("assets/items.png")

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
	camera.offset = rl.Vector2({ f32(screenWidth/2.0), f32(screenHeight/2.0) })
	camera.zoom = 3.0

	uiCamera.offset = rl.Vector2({ 0.0,f32(screenHeight) })
	uiCamera.target = rl.Vector2({ 0.0,f32(screenHeight) })
	uiCamera.zoom = 3.0
	
	leftBound = field.rect.x
	upBound = witch.rect.y + tileSize * 2
	rightBound = field.rect.x + field.rect.width - tileSize
	downBound = field.rect.y + field.rect.height - tileSize

	fmt.println("Collectable Count : ", len(collectables))
	fmt.println("Batch Draw Count : ", len(gameObjectBatch))

	gen_collectables()
	rl.GuiSetStyle(rl.GuiControl.DEFAULT, i32(rl.GuiDefaultProperty.TEXT_SIZE), 50)

	player.sprite = Sprite({source = entities_tex, rect = rl.Rectangle({0,0,16,16})})
	witch.sprite = Sprite({source = entities_tex, rect = rl.Rectangle({0,32,16,16})})
}

update :: proc() {

	frameCounter = frameCounter + 1

	run_witch_state()

	if(currentWitchState != WitchState.GameOver && currentWitchState != WitchState.Win) {
		//player movement logic
		player.rect.x = player.rect.x + x_input()
		player.rect.y = player.rect.y - y_input()

		if x_input() < 0 {
			player.sprite.rect = rl.Rectangle({16,0,16,16})
		} else if x_input() > 0 {
			player.sprite.rect = rl.Rectangle({48,0,16,16})
		} else if y_input() < 0 {
			player.sprite.rect = rl.Rectangle({0,0,16,16})
		} else if y_input() > 0 {
			player.sprite.rect = rl.Rectangle({32,0,16,16})
		}

		if (x_input() != 0 || y_input() != 0) && frameCounter/7 % 2 == 0 {
			player.sprite.rect.y += 1
		}

	}
	//stay in bounds
	if player.rect.x < leftBound do player.rect.x = leftBound
	if player.rect.y < upBound do player.rect.y = upBound
	if player.rect.x > rightBound do player.rect.x = rightBound
	if player.rect.y > downBound do player.rect.y = downBound
	camera.target = rl.Vector2({player.rect.x+player.rect.width/2, player.rect.y+player.rect.height/2})
	//collect collectables
	loop: for i:= 0; i < len(collectables); i += 1 {
		if(rl.Vector2Distance(rl.Vector2({player.rect.x,player.rect.y}),rl.Vector2({collectables[i].gameObject.rect.x,collectables[i].gameObject.rect.y})) < tileSize) {
			if(collectables[i].value in inventory) {
				inventory[collectables[i].value] += 1
			} else {
				inventory[collectables[i].value] = 1
			}
			destroy_collectable(i)
			break loop
		}
	}

	rl.BeginTextureMode(target)
		
		rl.ClearBackground(rl.BLACK)
		rl.BeginMode2D(camera)
			rl.DrawTextureRec(field_tex,rl.Rectangle({0.0,0.0,f32(field_tex.width),f32(field_tex.height)}),rl.Vector2({-f32(field_tex.width)*0.5,-f32(field_tex.height)*0.5}), rl.WHITE)
			//draw_game_object(field)
			//batch_draw_game_objects()
			for collectable in collectables {
				draw_game_object(collectable.gameObject)
			}
			draw_game_object(player)
			draw_game_object(witch)
			if currentWitchState == WitchState.TellWants do draw_witch_wants()
		rl.EndMode2D()
		rl.BeginMode2D(uiCamera)
			draw_inventory()
		rl.EndMode2D()
		if currentWitchState == WitchState.Waiting {
			timerText := fmt.ctprintf("%.0f", witchTimer)
			rl.DrawText(timerText,screenWidth / 2 - rl.MeasureText(timerText, 50) / 2, 0, 50, rl.WHITE)
		}
		if currentWitchState == WitchState.Win {
			rl.DrawText("You Win!", screenWidth / 2 - rl.MeasureText("You Win!", 50) / 2, screenHeight / 2, 50, rl.WHITE)
		}
		if currentWitchState == WitchState.GameOver {
			if rl.GuiButton(rl.Rectangle({f32(screenWidth)/2-100,f32(screenHeight)*0.75-40, 200, 80}), "Retry") {
				currentWitchState = WitchState.DecideWants
				player.sprite = Sprite({source = entities_tex, rect = rl.Rectangle({0,0,16,16})})
			}
		}
		// TODO: Draw your game screen here

		//rl.DrawRectangle(70, 90, 200, 200, rl.BLACK)
		//rl.DrawRectangle(70 + 16, 90 + 16, 200 - 32, 200 - 32, rl.RAYWHITE)
		//rl.DrawText("raylib", 70 + 200 - rl.MeasureText("raylib", 40) - 32, 90 + 200 - 40 - 24, 40, rl.BLACK)

		//rl.DrawText("6.x", 290, 90 - 26, 280, rl.BLACK)
		//rl.DrawText("GAMEJAM", 70, 90 + 210, 120, rl.MAROON)

		//if ((frameCounter/20)%2 == 1) do rl.DrawText("are you ready?", 160, 500, 50, rl.BLACK)
		
		//rl.DrawRectangleLinesEx((rl.Rectangle){ 0, 0, f32(screenWidth), f32(screenHeight) }, 16, rl.BLACK)
		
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
