extends SceneTree

const Meadow = preload("res://assets/flora/meadow.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var flowers := Meadow.new()
	root.add_child(flowers)
	var bounds := AABB(Vector3(-500,-1,-500),Vector3(1000,5,1000))
	flowers.reserve(100,bounds)
	assert(flowers.geometry.surface_get_array_len(0) == 12 * flowers.plants_per_cell)
	assert(flowers.geometry.surface_get_array_index_len(0) == 18 * flowers.plants_per_cell)
	for i in 100:
		var key := Vector2i(i%10,i/10)
		flowers.set_cell(key,Vector3(key.x-5,0,key.y-5),i%4)
	assert(flowers.capacity == 100)
	flowers.erase_cell(Vector2i.ZERO)
	assert(flowers.cells.size() == 99 and flowers.cells[Vector2i(9,9)].slot == 0)
	flowers.set_cell(Vector2i.ONE,Vector3.ONE,2,0.5)
	assert(flowers.cells[Vector2i.ONE].growth == 0.5)
	if DisplayServer.get_name() != "headless":
		var camera := Camera3D.new()
		root.add_child(camera)
		camera.position = Vector3(0,4,5)
		camera.look_at(Vector3.ZERO)
		if "--million" in OS.get_cmdline_user_args():
			flowers.plants_per_cell = 100
			flowers.scatter = 4.5
			flowers.reserve(10000,bounds)
			assert(flowers.capacity == 10000 and flowers.geometry.surface_get_array_index_len(0) == 1800)
			for i in 10000:
				var key := Vector2i(i%100,i/100)
				flowers.set_cell(key,Vector3(key.x*10-500,0,key.y*10-500),i%4)
		for frame in 8:
			await RenderingServer.frame_post_draw
		var calls := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		var primitives := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
		print("indirect=",flowers.indirect," plants=",flowers.cells.size()*flowers.plants_per_cell," draws=",calls," primitives=",primitives)
		root.get_texture().get_image().save_png("user://meadow.png")
		var count := flowers.cells.size()*flowers.plants_per_cell
		if flowers.indirect:
			RenderingServer.call_on_render_thread(_read_command.bind(flowers.multimesh.get_rid(),flowers.cells.size(),flowers.plants_per_cell))
			await RenderingServer.frame_post_draw
		if calls != 1 or primitives != count*6:
			quit(1)
			return
	flowers.queue_free()
	await process_frame
	await process_frame
	print("MEADOW PASSED")
	quit()

func _read_command(batch: RID, cell_count: int, density: int) -> void:
	var command := RenderingServer.multimesh_get_command_buffer_rd_rid(batch)
	var words := RenderingServer.get_rendering_device().buffer_get_data(command).to_int32_array()
	print("Indexed indirect command ",words)
	assert(words[0] == 18 * density and words[1] == cell_count)
