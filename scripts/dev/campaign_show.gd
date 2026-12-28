extends "res://scripts/dev/campaign_clicks.gd"
## Pictures of every screen that says where you are in the story (needs a window; a hidden one will do):
##   ... -s res://scripts/dev/campaign_show.gd -- --profile=test_story_show --looks=<folder> --port=30900 --disc-port=31100 [--family] [--size=1280x720]

func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [st.arg("looks"), n], 0.9)


func _stand(best: Dictionary, at: int, how := "story") -> void:
	pr.data["line_story"] = 1
	pr.data["line_best"] = best
	pr.data["line_done"] = best.size()
	pr.data["line_level"] = at
	pr.data["line_mode"] = how
	pr.data["line_cash"] = 2140
	await _open_start()


func _part_new() -> void:
	var five := {"1": 3, "2": 2, "3": 4, "4": 1, "5": 2}
	var all := {}
	for i in 13:
		all[str(i + 1)] = 2
	await _stand({}, 1)
	await snap("1_new")
	await _stand(five, 3)
	await snap("2_again")
	await _stand(all, 1)
	await snap("3_all")
	await _stand(five, 6)
	await snap("4_middle")
	await _press(_button("TEAM ROOM"))
	var room := await _room()
	await create_timer(1.5).timeout
	await snap("5_room")
	await _press(room.find_child("Back", true, false))
	await _press(_button("PLAY TOGETHER"))
	await _press(_button("HOST A GAME"))
	await frames(30)
	await snap("6_lobby")
	root.get_node("Net").leave(false)
	await _stand({"1": 2, "2": 2, "3": 2, "4": 2, "5": 2, "6": 2, "7": 2}, 8)
	Story.off_we_go(current_scene)            # (it takes three pictures' time before the level is built)
	await process_frame
	await snap("7_loading")
	await _in_level(8)
	await _win()
	await snap("8_results")
