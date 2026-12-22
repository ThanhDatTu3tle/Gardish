## Cho bot chơi một năm (84 ngày) và in nhịp tiến trình để cân bằng:
##   godot --headless --path . --script res://scripts/dev/sim_year.gd -- --seed=7 --days=84 --line=vn_banhmi
extends SceneTree

const Content := preload("res://scripts/core/content.gd")
const State := preload("res://scripts/sim/state.gd")
const Game := preload("res://scripts/sim/game.gd")
const Bot := preload("res://scripts/sim/bot.gd")
const Economy := preload("res://scripts/sim/economy.gd")


func _initialize() -> void:
	var args := {"seed": "7", "days": "84", "line": "vn_banhmi"}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			args[a.substr(2).get_slice("=", 0)] = a.get_slice("=", 1)
	var content := Content.new()
	var errors := content.load_from()
	if not errors.is_empty():
		printerr(errors)
		quit(1)
		return
	var g = Game.new(content, State.create(content, args.line, int(args.seed)))
	var memo := {"dishes": 30}
	var milestones: Array[String] = []
	var seen := {}
	var week := {"served": 0, "walkouts": 0, "dishes": 0, "revenue": 0, "guests": 0}
	print("ngày | cấp | tổng XP | tiền | sao (điểm) | hạng/tier | bếp | NV | khách phục vụ / bỏ về / món / doanh thu (cả tuần)")
	Bot.manage(g, memo)
	for d in int(args.days):
		while g.state.phase == "open" and not g.state.game_over:
			Bot.play(g)
			g.tick(1.0)
		var stats: Dictionary = g.state.restaurant.stats
		memo.dishes = int(stats.dishes)
		for k in week:
			week[k] += int(stats.get(k, 0))
		for key in ["rank", "tier", "kitchen"]:
			var mark := "%s %d" % [key, g.state[key]]
			if not seen.has(mark):
				seen[mark] = true
				milestones.append("ngày %d: %s (cấp %d)" % [g.state.day, mark, g.state.level])
		if g.state.day % 7 == 0 or g.state.game_over:
			print("%3d | %2d | %7d | %6d | %d (%d) | %d/%d | %d | %d | %d / %d / %d / %d" % [
				g.state.day, g.state.level, Economy.total_xp_to(content, g.state.level) + int(g.state.xp), g.state.money,
				g.state.star, g.state.star_points, g.state.rank, g.state.tier, g.state.kitchen,
				_count(g, "helper"), week.served, week.walkouts, week.dishes, week.revenue])
			for k in week:
				week[k] = 0
		if g.state.game_over:
			print("PHÁ SẢN ngày %d" % g.state.day)
			break
		g.dispatch({"type": "day/next"})
		Bot.manage(g, memo)
	print("\nMốc:")
	for m in milestones:
		print("  ", m)
	quit(0)


func _count(g, role: String) -> int:
	var n := 0
	for p in g.state.staff:
		if p.role == role:
			n += 1
	return n
