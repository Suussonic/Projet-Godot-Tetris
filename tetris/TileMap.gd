extends TileMap

# Poids
var weight := [0.0, 0.0, 0.0, 0.0, 0.0]
var best_weight := weight.duplicate()
var recent_scores : Array = []
const SCORE_WINDOW : int = 150
var best_avg_score : float = -1.0
var best_weights_restored : bool = false

# Hyperparamètres
var alpha = 0.1
var gamma = 0.9
var epsilon = 0.1
var prev_features
var prev_value

# Tetrominos
var i_0 := [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1)]
var i_90 := [Vector2i(2, 0), Vector2i(2, 1), Vector2i(2, 2), Vector2i(2, 3)]
var i_180 := [Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2)]
var i_270 := [Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(1, 3)]
var i := [i_0, i_90, i_180, i_270]

var t_0 := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]
var t_90 := [Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2)]
var t_180 := [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2)]
var t_270 := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 2)]
var t := [t_0, t_90, t_180, t_270]

var o_0 := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]
var o_90 := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]
var o_180 := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]
var o_270 := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]
var o := [o_0, o_90, o_180, o_270]

var z_0 := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1)]
var z_90 := [Vector2i(2, 0), Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2)]
var z_180 := [Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 2)]
var z_270 := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 2)]
var z := [z_0, z_90, z_180, z_270]

var s_0 := [Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1)]
var s_90 := [Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 2)]
var s_180 := [Vector2i(1, 1), Vector2i(2, 1), Vector2i(0, 2), Vector2i(1, 2)]
var s_270 := [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 2)]
var s := [s_0, s_90, s_180, s_270]

var l_0 := [Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]
var l_90 := [Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 2)]
var l_180 := [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(0, 2)]
var l_270 := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2)]
var l := [l_0, l_90, l_180, l_270]

var j_0 := [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]
var j_90 := [Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1), Vector2i(1, 2)]
var j_180 := [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 2)]
var j_270 := [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 2), Vector2i(1, 2)]
var j := [j_0, j_90, j_180, j_270]

var shapes := [i, t, o, z, s, l, j]
var shapes_full := shapes.duplicate()

# Variables de la grille
const COLS : int = 10
const ROWS : int = 20
var grid : Array = []

# Variables de déplacement
const directions := [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]
var steps : Array
const steps_req : int = 50
const start_pos := Vector2i(5, 1)
var cur_pos : Vector2i
var speed : float
const ACCEL : float = 0.25

# Variables de la pièce
var piece_type
var next_piece_type
var rotation_index : int = 0
var active_piece : Array

# Variables de la partie
var score : int
const REWARD : int = 100
var game_running : bool

# Variables de la TileMap
var tile_id : int = 0
var piece_atlas : Vector2i
var next_piece_atlas : Vector2i

# Variables des couches
var board_layer : int = 0
var active_layer : int = 1

# Appelée lorsque le nœud entre dans l'arbre de scène pour la première fois.
func _ready():
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	new_game()
	$HUD.get_node("StartButton").pressed.connect(new_game)

# Appuyer sur Espace bascule entre mode évaluation (epsilon = 0) et entraînement
func _input(event):
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_SPACE:
			epsilon = 0.0 if epsilon > 0.0 else 0.05
			print("Epsilon : ", epsilon)
		elif event.keycode == KEY_ENTER:
			alpha = 0.0 if alpha > 0.0 else 0.002
			epsilon = 0.0
			if alpha > 0.0:
				best_weights_restored = false
			print("Poids verrouillés (alpha = ", alpha, ", epsilon = ", epsilon, ")")

func new_game():
	# Réinitialiser les variables
	prev_features = null
	prev_value = 0.0
	score = 0
	speed = 1.0
	game_running = true
	steps = [0, 0, 0] # 0 : gauche, 1 : droite, 2 : bas
	$HUD.get_node("GameOverLabel").hide()
	# Tout effacer
	clear_piece()
	clear_board()
	clear_panel()
	piece_type = pick_piece()
	piece_atlas = Vector2i(shapes_full.find(piece_type), 0)
	next_piece_type = pick_piece()
	next_piece_atlas = Vector2i(shapes_full.find(next_piece_type), 0)
	create_piece()

# Appelée à chaque frame. « delta » est le temps écoulé depuis la frame précédente.
func _process(delta):
	for step in range(1):
		if not game_running:
			break
		var moves = get_all_possible_moves(grid, piece_type)
		if moves.is_empty():
			on_game_over()
		else:
			var chosen = choose_action(moves)
			var phi = extract_features(chosen["move"].grid, chosen["move"].lines)
			var v = 0.0
			for i in range(5):
				v += weight[i] * phi[i]
			var reward = 1.0 * chosen["move"].lines * chosen["move"].lines
			if prev_features != null:
				var td_error = (reward + gamma * v) - prev_value
				for i in range(5):
					weight[i] += alpha * clamp(td_error, -5.0, 5.0) * prev_features[i]
			prev_features = phi if chosen["greedy"] else null
			prev_value = v
			apply_move(chosen["move"])

func on_game_over():
	game_running = false
	if prev_features != null:
		var td_error = -1.0 - prev_value
		for i in range(5):
			weight[i] += alpha * clamp(td_error, -5.0, 5.0) * prev_features[i]
		print("score : ", score, " | alpha : ", snapped(alpha, 0.0001), " | poids : ", weight)

	# Suivi de la moyenne glissante sur SCORE_WINDOW parties tant que l'entraînement est actif
	if alpha > 0.0:
		recent_scores.append(score)
		if recent_scores.size() > SCORE_WINDOW:
			recent_scores.pop_front()

		if recent_scores.size() == SCORE_WINDOW:
			var sum_scores := 0.0
			for s in recent_scores:
				sum_scores += s
			var avg_score := sum_scores / recent_scores.size()
			if avg_score > best_avg_score:
				best_avg_score = avg_score
				best_weight = weight.duplicate()

	epsilon = max(0.001, epsilon * 0.98)
	alpha = max(0.0, alpha * 0.99)
	if alpha < 0.00005:
		alpha = 0.0

	# Une fois alpha tombé à 0.0, recharger les meilleurs poids enregistrés
	if alpha == 0.0 and not best_weights_restored:
		weight = best_weight.duplicate()
		best_weights_restored = true
		print("Entraînement terminé ! Meilleurs poids rechargés (moyenne max : ", snapped(best_avg_score, 0.1), ") : ", weight)

	new_game()

func pick_piece():
	var piece
	if not shapes.is_empty():
		shapes.shuffle()
		piece = shapes.pop_front()
	else:
		shapes = shapes_full.duplicate()
		shapes.shuffle()
		piece = shapes.pop_front()
	return piece

func create_piece():
	# Réinitialiser les variables
	steps = [0, 0, 0] # 0 : gauche, 1 : droite, 2 : bas
	cur_pos = start_pos
	active_piece = piece_type[rotation_index]
	draw_piece(active_piece, cur_pos, piece_atlas)
	# Afficher la pièce suivante
	draw_piece(next_piece_type[0], Vector2i(15, 6), next_piece_atlas)

func clear_piece():
	for i in active_piece:
		erase_cell(active_layer, cur_pos + i)

func draw_piece(piece, pos, atlas):
	for i in piece:
		set_cell(active_layer, pos + i, tile_id, atlas)

func rotate_piece():
	if can_rotate():
		clear_piece()
		rotation_index = (rotation_index + 1) % 4
		active_piece = piece_type[rotation_index]
		draw_piece(active_piece, cur_pos, piece_atlas)

func move_piece(dir):
	if can_move(dir):
		clear_piece()
		cur_pos += dir
		draw_piece(active_piece, cur_pos, piece_atlas)
	else:
		if dir == Vector2i.DOWN:
			land_piece()
			check_rows()
			piece_type = next_piece_type
			piece_atlas = next_piece_atlas
			next_piece_type = pick_piece()
			next_piece_atlas = Vector2i(shapes_full.find(next_piece_type), 0)
			clear_panel()
			create_piece()
			check_game_over()

func can_move(dir):
	# Vérifier si l'espace permet le déplacement
	var cm = true
	for i in active_piece:
		if not is_free(i + cur_pos + dir):
			cm = false
	return cm

func can_rotate():
	var cr = true
	var temp_rotation_index = (rotation_index + 1) % 4
	for i in piece_type[temp_rotation_index]:
		if not is_free(i + cur_pos):
			cr = false
	return cr

func is_free(pos):
	return get_cell_source_id(board_layer, pos) == -1

func land_piece():
	# Retirer chaque segment de la couche active et le placer sur la couche du plateau
	for i in active_piece:
		var pos = cur_pos + i
		erase_cell(active_layer, pos)
		set_cell(board_layer, pos, tile_id, piece_atlas)
		grid[pos.y - 1][pos.x - 1] = 1

func clear_panel():
	for i in range(14, 19):
		for j in range(5, 9):
			erase_cell(active_layer, Vector2i(i, j))

func check_rows():
	var row : int = ROWS
	while row > 0:
		var count = 0
		for i in range(COLS):
			if not is_free(Vector2i(i + 1, row)):
				count += 1
		# Si la ligne est pleine, l'effacer
		if count == COLS:
			shift_rows(row)
			score += REWARD
			$HUD.get_node("ScoreLabel").text = "POINTS : " + str(score)
			speed += ACCEL
			grid.remove_at(row - 1)
			grid.insert(0, create_empty_row())
		else:
			row -= 1

func shift_rows(row):
	var atlas
	for i in range(row, 1, -1):
		for j in range(COLS):
			atlas = get_cell_atlas_coords(board_layer, Vector2i(j + 1, i - 1))
			if atlas == Vector2i(-1, -1):
				erase_cell(board_layer, Vector2i(j + 1, i))
			else:
				set_cell(board_layer, Vector2i(j + 1, i), tile_id, atlas)

func clear_board():
	grid.clear()
	for i in range(ROWS):
		var new_row : Array = []
		for j in range(COLS):
			erase_cell(board_layer, Vector2i(j + 1, i + 1))
			new_row.append(0)
		grid.append(new_row)

func check_game_over():
	for i in active_piece:
		if not is_free(i + cur_pos):
			land_piece()
			$HUD.get_node("GameOverLabel").show()
			on_game_over()
			return

func is_valid_position(board, piece_blocks, offset_x, offset_y):
	var target_x
	var target_y
	for block in piece_blocks:
		target_x = offset_x + block.x
		target_y = offset_y + block.y
		if !(target_x >= 0 && target_x < COLS):
			return false
		if !(target_y >= 0 && target_y < ROWS):
			return false
		if board[target_y][target_x] == 1:
			return false
	return true

func simulate_drop(board, piece_type, rot_index, col):
	var blocks = piece_type[rot_index]
	var drop_y = 0

	if !is_valid_position(board, blocks, col, drop_y):
		return null

	while is_valid_position(board, blocks, col, drop_y + 1):
		drop_y += 1
	var sim_grid = board.duplicate(true)

	for block in blocks:
		sim_grid[drop_y + block.y][col + block.x] = 1

	var cleared_lines = 0

	for i in range(ROWS):
		if not sim_grid[i].has(0):
			cleared_lines += 1
			sim_grid.remove_at(i)
			sim_grid.insert(0, create_empty_row())

	return { "grid": sim_grid, "lines": cleared_lines, "rot": rot_index, "col": col }

func get_all_possible_moves(board, piece_type):
	var possible_moves = []

	for r in range(4):
		for c in range(COLS):
			var result = simulate_drop(board, piece_type, r, c)
			if result != null:
				possible_moves.append(result)

	return possible_moves

func extract_features(sim_grid, cleared_lines):
	var heights = []
	for i in range(COLS):
		heights.append(0)

	var total_heights = 0
	var holes = 0
	var bumpiness = 0

	for c in range(COLS):
		var block_founds = false
		for r in range(ROWS):
			if sim_grid[r][c] == 1 && block_founds == false:
				block_founds = true
				heights[c] = ROWS - r
			elif sim_grid[r][c] == 0 && block_founds == true:
				holes += 1
		total_heights += heights[c]

	for c in range(COLS - 1):
		bumpiness += abs(heights[c] - heights[c + 1])

	return [cleared_lines, total_heights / 100.0, holes / 40.0, bumpiness / 40.0, 1]

func choose_action(moves):
	if randf() < epsilon:
		return {"move": moves[randi_range(0, moves.size() - 1)], "greedy": false}
	else:
		var max_score = null
		var m
		for move in moves:
			var phi = extract_features(move.grid, move.lines)
			var v = 0.0
			for i in range(5):
				v += weight[i] * phi[i]
			var move_score = 1.0 * move.lines * move.lines + gamma * v
			if max_score == null or move_score > max_score:
				max_score = move_score
				m = move
		return {"move": m, "greedy": true}

func apply_move(move):
	clear_piece()
	rotation_index = move["rot"]
	active_piece = piece_type[rotation_index]

	cur_pos = Vector2i(move["col"] + 1, 1)
	while can_move(Vector2i.DOWN):
		cur_pos += Vector2i.DOWN

	land_piece()
	check_rows()

	piece_type = next_piece_type
	piece_atlas = next_piece_atlas
	next_piece_type = pick_piece()
	next_piece_atlas = Vector2i(shapes_full.find(next_piece_type), 0)
	rotation_index = 0
	clear_panel()
	create_piece()
	check_game_over()

func create_empty_row():
	var new_row : Array = []
	for j in range(COLS):
		new_row.append(0)
	return new_row

func get_board_copy():
	return grid.duplicate(true)
