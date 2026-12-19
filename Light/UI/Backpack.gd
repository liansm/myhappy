extends RefCounted

const Icon = preload("res://UI/CropIcon.gd")
const MINT = "abead2"
const SOFT = "cadbea"
const WIDTH = 600
const MARGIN = 38
var plots = []
var feedback = ""

func card(ui, id, plant, count, x, y, active, sowing):
	var b = ui.button(id, "", x, y, 166, 188)
	b.name = id
	b.disabled = sowing and count == 0
	for mode in ["normal", "pressed", "hover", "disabled"]:
		var focus = active or mode in ["pressed", "hover"]
		var st = ui.style("294e62" if focus else "1b3554", ui.GOLD if focus else "6b8ba474", 21)
		st.set_border_width_all(2 if focus else 1)
		b.add_theme_stylebox_override(mode, st)
	var icon = Icon.new()
	icon.model = plant.model
	ui.place(icon, x+35, y+12, 96, 96)
	if count == 0 and not active: icon.modulate.a = .54
	ui.text(ui.t(plant.name), x, y+107, 166, 38, 21, ui.WHITE, true)
	ui.text("×  " + str(count), x, y+143, 166, 35, 19, ui.GOLD if count else SOFT, true)

func items(ui, trip, x, y, sowing):
	var village = trip.village
	var plants = village.catalog.plants
	var first = trip.seed_page * 3
	var amount = mini(plants.size()-first, 3)
	for j in amount:
		var i = first+j
		var plant = plants[i]
		var id = ("seed" if sowing else "item") + str(i)
		var n = village.state.count(plant.item_id if trip.previewing() else plant.seed_id)
		card(ui, id, plant, n, x + (j-(amount-1)*.5)*181-83, y, not sowing and i == trip.selected, sowing)
	if first > 0: ui.button("prev_seeds", "<", x-265, y+194, 61, 41)
	if first+amount < plants.size(): ui.button("next_seeds", ">", x+204, y+194, 61, 41)

func picker(ui, trip):
	var cx = ui.width*.5
	var y = ui.height*.5-209
	ui.panel(cx-305, y, 610, 418, "102641fa", "e6c591ac", 32)
	ui.sparkle(cx-259, y+49, 13)
	ui.text(ui.t("花圃 %d   ·   选择种子")%trip.near, cx-231, y+18, 365, 60, 26, ui.GOLD)
	ui.button("close", ui.t("返回"), cx+146, y+23, 118, 50, false, 18)
	items(ui, trip, cx, y+97, true)
	ui.text(ui.t("点选消耗 1 粒种子，离开小院也会继续生长。"), cx-249, y+326, 498, 52, 19, SOFT, true)

func render(ui, trip):
	plots.clear()
	var village = trip.village
	var garden = village.state
	var harvest = trip.previewing()
	var plant = village.catalog.plants[trip.selected]
	var x = ui.width - WIDTH - MARGIN
	var y = ui.height*.5 - 330
	var cx = x+WIDTH*.5
	ui.panel(x, y, WIDTH, 660, "102642fa", "ffe6b5a3", 34)
	ui.sparkle(x+50, y+51, 15)
	ui.text(ui.t("我的背包"), x+79, y+17, 280, 64, 30, ui.GOLD)
	ui.button("close", ui.t("返回"), x+442, y+25, 118, 51, false, 19)
	ui.button("bag_seeds", ui.t("种 子"), x+36, y+100, 255, 54, not harvest, 21)
	ui.button("bag_harvest", ui.t("收 获"), x+309, y+100, 255, 54, harvest, 21)
	items(ui, trip, cx, y+177, false)
	var title = ui.t(plant.name) if harvest else ui.t("%s种子") % ui.t(plant.name)
	var detail = ui.t(plant.description) if harvest else ui.t("约 %d 秒成熟，浇水可提前 %d 秒。") % [plant.growth_seconds, village.catalog.crops.water_seconds]
	ui.text(title, x+38, y+405, 510, 49, 25, ui.GOLD)
	ui.text(detail, x+38, y+455, 535, 39, 19, ui.WHITE)
	var hint
	var label
	var enabled = true
	if harvest:
		var placed = garden.data.window_item == plant.item_id
		var owned = garden.count(plant.item_id) > 0
		enabled = placed or owned
		label = ui.t("取回背包") if placed else (ui.t("摆到窗边") if owned else ui.t("还未收获"))
		hint = ui.t("从花圃收获后，可以摆到窗边。") if not enabled else ui.t("换上新装饰时，原来的会放回背包。")
		var current = garden.displayed().get("name", "空花瓶")
		ui.panel(x*.5-175, ui.height-117, 350, 62, "112a46eb", "ffecc686", 31)
		ui.text(ui.t("书店窗边    ·    %s")%ui.t(current), x*.5-175, ui.height-117, 350, 62, 22, ui.GOLD, true)
	else:
		var here = trip.free_bed()
		var empty = village.plant_ids.has(-1)
		enabled = empty and garden.count(plant.seed_id) > 0
		label = ui.t("种在这里") if here else ui.t("前往空花圃")
		hint = ui.t("收获可得到 1 份作物和 %d 粒种子。") % village.catalog.crops.seeds_per_harvest
		if not empty:
			label = ui.t("花圃已种满")
			hint = ui.t("点左侧的花圃去看看，成熟后就能收获。")
		elif not enabled:
			label = ui.t("种子已用完")
			hint = ui.t("收获同种作物可以得到新种子。")
		var left = x*.5-312
		ui.panel(left-10, ui.height-159, 644, 108, "112943ea", "84b1b89b", 26)
		for i in village.catalog.plots.size():
			plots.append(ui.button("plot"+str(i), "", left+4+i*208, ui.height-143, 200, 76, false, 17))
		update_plots(ui, village)
	ui.text(feedback if feedback else hint, x+38, y+499, 529, 39, 18, MINT)
	if harvest:
		ui.button("choose_neighbor", ui.t("送给邻居") if garden.count(plant.item_id) else ui.t("邻里来信"), x+310, y+562, 253, 63, false, 21)
	var use = ui.button("use_item", label, x+37, y+562, 253 if harvest else 526, 63, enabled, 22)
	use.disabled = not enabled

func update_plots(ui, village):
	var now = Time.get_unix_time_from_system()
	for i in plots.size():
		var plot = village.catalog.plots[i]
		var kind = village.plant_ids[i]
		var status = ui.t("空地")
		if kind >= 0:
			var left = ceili(village.state.remaining(plot, now))
			status = ui.t(village.TYPES[kind]) + (ui.t("  ·  可收获") if left == 0 else ui.t("  ·  %d 秒") % left)
		plots[i].text = ui.t("前往花圃 %d") % (i+1) + "\n" + status
