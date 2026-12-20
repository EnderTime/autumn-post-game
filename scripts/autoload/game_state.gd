extends Node

signal state_changed
signal settings_changed
signal dialogue_requested(speaker: String, species: String, lines: Array, on_done: Callable)
signal letter_requested(title: String, sender: String, body: String, stamp: String, on_done: Callable)
signal toast_requested(message: String)
signal bubble_requested(target_id: String, text: String, duration: float)
signal ending_requested

enum Phase {
	INTRO,
	MORNING_START,
	DELIVERING,
	RETURN_HOME,
	COMPLETE,
}

var phase: int = Phase.INTRO
var is_ui_blocking: bool = true
var free_roam_after_end: bool = false

# User settings (live applied!)
var mouse_sensitivity: float = 1.0 # multiplier 0.3..2.5
var gamma_brightness: float = 1.0  # multiplier 0.7..1.4
var touch_mode: int = 0            # 0 = Auto, 1 = Force On, 2 = Force Off

# Quest flags
var got_morning_bag: bool = false
var got_chestnut_cake: bool = false
var gave_chestnut_cake: bool = false

var dog_paper_delivered: bool = false
var dog_hat_requested: bool = false
var found_straw_hat: bool = false
var dog_hat_returned: bool = false

var squirrel_letter_delivered: bool = false
var got_squirrel_reply: bool = false

var fox_postcard_delivered: bool = false
var got_fox_reply: bool = false

var mailbox_posted: bool = false

# Stats
var distance_m: float = 0.0
var deliveries_done: int = 0
var replies_mailed: int = 0
var errands_done: int = 0
var letters_read: int = 0
var bells_rung: int = 0

# Time progress (0.0 = 08:00 Morning, 0.35 = Noon, 0.7 = Afternoon, 1.0 = Dusk)
var time_progress: float = 0.0
var target_time_progress: float = 0.0

var bag_items: Array[Dictionary] = []

# World landmark positions (synced with world_builder & terrain_height!)
const POS_POST_OFFICE := Vector3(0.0, 1.60, 38.5)
const POS_MAILBOX := Vector3(4.6, 1.60, 39.2)
const POS_BAKERY := Vector3(-8.8, 1.60, 33.8)
const POS_DOG := Vector3(21.5, 2.55, -11.5)
const POS_HAT := Vector3(13.8, 1.60, 1.8)
const POS_SQUIRREL := Vector3(25.2, 2.55, -22.8)
const POS_HILL := Vector3(-27.5, 5.9, -17.5)
const POS_FOX := Vector3(-42.5, 3.95, -34.0)

func reset_game() -> void:
	phase = Phase.MORNING_START
	is_ui_blocking = false
	free_roam_after_end = false
	got_morning_bag = false
	got_chestnut_cake = false
	gave_chestnut_cake = false
	dog_paper_delivered = false
	dog_hat_requested = false
	found_straw_hat = false
	dog_hat_returned = false
	squirrel_letter_delivered = false
	got_squirrel_reply = false
	fox_postcard_delivered = false
	got_fox_reply = false
	mailbox_posted = false
	distance_m = 0.0
	deliveries_done = 0
	replies_mailed = 0
	errands_done = 0
	letters_read = 0
	bells_rung = 0
	time_progress = 0.0
	target_time_progress = 0.0
	bag_items.clear()
	state_changed.emit()

func emit_bubble(target_id: String, text: String, duration: float = 2.8) -> void:
	bubble_requested.emit(target_id, text, duration)

func add_item(id: String, item_name: String, desc: String, tag: String = "信件") -> void:
	if has_item(id):
		return
	bag_items.append({"id": id, "name": item_name, "desc": desc, "tag": tag})
	state_changed.emit()

func remove_item(id: String) -> void:
	for i in range(bag_items.size() - 1, -1, -1):
		if bag_items[i]["id"] == id:
			bag_items.remove_at(i)
	state_changed.emit()

func has_item(id: String) -> bool:
	for it in bag_items:
		if it["id"] == id:
			return true
	return false

func _recalc_time() -> void:
	var steps := 0.0
	if got_morning_bag:
		steps += 0.12
	if dog_paper_delivered:
		steps += 0.22
	if squirrel_letter_delivered:
		steps += 0.24
	if fox_postcard_delivered:
		steps += 0.28
	if dog_hat_returned:
		steps += 0.06
	if mailbox_posted or phase == Phase.COMPLETE:
		steps = 1.0
	target_time_progress = clampf(steps, 0.0, 1.0)
	if got_squirrel_reply and got_fox_reply and dog_paper_delivered and not mailbox_posted:
		phase = Phase.RETURN_HOME
	state_changed.emit()

func get_clock_text() -> String:
	var total_mins := int(lerpf(8.0 * 60.0, 18.5 * 60.0, time_progress))
	return "%02d:%02d" % [total_mins / 60, total_mins % 60]

func get_period_label() -> String:
	if time_progress < 0.25:
		return "清晨"
	elif time_progress < 0.55:
		return "正午"
	elif time_progress < 0.82:
		return "午后"
	return "暮色"

func get_region_name(pos: Vector3) -> String:
	if pos.z > 19.0:
		return "红叶镇"
	elif absf(pos.z - TerrainHeight.stream_center_z(pos.x)) < 6.8:
		return "秋溪木桥"
	elif pos.x >= 4.0:
		return "金穗谷"
	elif Vector2(pos.x + 26.5, pos.z + 20.5).length() < 12.5:
		return "望谷山坡"
	return "雾松林"

func get_objective_title() -> String:
	if not got_morning_bag:
		return "前往邮局找 熊局长 领取早班邮袋"
	if not dog_paper_delivered:
		return "前往 金穗谷 给 柴犬阿木 送《秋日早报》"
	if dog_hat_requested and not dog_hat_returned:
		if not found_straw_hat:
			return "帮忙在东木桥北岸找回 阿木的草帽"
		return "把草帽归还给 金穗谷 的 柴犬阿木"
	if not squirrel_letter_delivered:
		return "前往 金穗谷 给 松鼠奶奶 送家书"
	if not fox_postcard_delivered:
		return "翻越望谷山坡去 雾松林 给 猎户阿松 送明信片"
	if not mailbox_posted:
		return "暮色已至，回红叶镇找 熊局长 / 红邮箱 寄出回信"
	return "今日邮路已完成！自由骑行赏秋吧"

func get_primary_target_pos() -> Vector3:
	if not got_morning_bag:
		return POS_POST_OFFICE
	if not dog_paper_delivered:
		return POS_DOG
	if dog_hat_requested and not dog_hat_returned:
		return POS_DOG if found_straw_hat else POS_HAT
	if not squirrel_letter_delivered:
		return POS_SQUIRREL
	if not fox_postcard_delivered:
		return POS_FOX
	if not mailbox_posted:
		return POS_POST_OFFICE if not (got_squirrel_reply and got_fox_reply) else POS_MAILBOX
	return Vector3.ZERO

func interact_bear() -> void:
	if not got_morning_bag:
		dialogue_requested.emit("熊局长", "bear", [
			"早安呀，小黑猫！今天秋风真舒服，邮袋都给你理好啦。",
			"一共三件要送：【金穗谷】的柴犬阿木订了《秋日早报》，松鼠奶奶等一封孙子的家书，还有【雾松林】深处的猎户阿松有张明信片。",
			"去阿松家要翻过一道【望谷山坡】，骑累了可以在山坡上歇歇看风景。",
			"听说镇口面包房的兔婶婶一早就烤好了桂花板栗，顺路可以去打个招呼哦！傍晚带着回信平安回来就好。"
		], func():
			got_morning_bag = true
			phase = Phase.DELIVERING
			add_item("morning_paper", "《秋日早报》", "送往金穗谷 · 柴犬阿木", "报纸")
			add_item("grandma_letter", "孙子的家书", "送往金穗谷 · 松鼠奶奶（可帮忙朗读）", "信件")
			add_item("hunter_postcard", "旧友明信片", "送往雾松林 · 狐狸猎户阿松", "明信片")
			AudioManager.play_sfx("pickup", -4.0)
			toast_requested.emit("获得早班邮袋：报纸×1、家书×1、明信片×1")
			emit_bubble("bear", "(^◡^)ﾉ 路上小心!", 3.2)
			_recalc_time()
		)
	elif got_squirrel_reply and got_fox_reply and not mailbox_posted:
		dialogue_requested.emit("熊局长", "bear", [
			"哎呀，天色都染成橘紫色啦，辛苦你跑这一大圈！",
			"松鼠奶奶和阿松的回信都顺利带回来了吗？快放到我旁边的【红色邮箱】里寄出吧，今晚就能盖上秋日邮戳。",
			"等寄完信，今天的邮路就圆满收工啦！邮局给你留了热红茶。"
		], func():
			toast_requested.emit("去邮局旁的红色邮箱按 [E] 寄出回信吧！")
			emit_bubble("bear", "(•‿•) 辛苦啦~", 2.8)
		)
	elif mailbox_posted:
		dialogue_requested.emit("熊局长", "bear", [
			"盖好邮戳啦！听，风里都是烤栗子和桂花的香味。",
			"谢谢你把大家的心意都好好送到了，小黑猫。明天也一起骑车吧！"
		], func():
			emit_bubble("bear", "(つ˘◡˘)つ 晚安~", 3.0)
		)
	else:
		dialogue_requested.emit("熊局长", "bear", [
			"路上小心哦！过东边的木桥往东北就是金穗谷，再往西北翻过小山坡就能到雾松林。",
			"按 [M] 可以打开手绘秋日地图，按 [T] 还可以边骑边喊话呢。"
		], func():
			emit_bubble("bear", "(｡•̀ᴗ-)✧ 加油!", 2.5)
		)

func interact_rabbit() -> void:
	if not got_chestnut_cake:
		dialogue_requested.emit("兔婶婶", "rabbit", [
			"喵呀，是小黑猫邮差！来来，刚出炉的桂花烤板栗，还烫手呢。",
			"听说你待会儿要去金穗谷，能不能帮我把这包板栗带给松鼠奶奶？",
			"她牙口不如从前，我就炖得特别软糯。路上要是香得受不了，偷吃一颗也没关系呀，嘻嘻。"
		], func():
			got_chestnut_cake = true
			add_item("chestnut_cake", "桂花烤板栗", "兔婶婶托带给金穗谷 · 松鼠奶奶", "捎带")
			AudioManager.play_sfx("pickup", -4.0)
			toast_requested.emit("获得：桂花烤板栗（兔婶婶的委托）")
			emit_bubble("rabbit", "(｡･ω･｡)♡ 拜托啦~", 3.0)
			state_changed.emit()
		)
	elif not gave_chestnut_cake:
		dialogue_requested.emit("兔婶婶", "rabbit", [
			"桂花板栗还暖乎乎的吧？松鼠奶奶住在金穗谷靠北的小屋前，可别送错啦。"
		], func():
			emit_bubble("rabbit", "(✿╹◡╹) 慢点骑~", 2.6)
		)
	else:
		dialogue_requested.emit("兔婶婶", "rabbit", [
			"松鼠奶奶喜欢吗？哎呀太好啦！下次我多烤一炉红豆面包，给你塞满车筐！"
		], func():
			emit_bubble("rabbit", "(*^▽^*) 谢谢小猫!", 2.8)
		)

func interact_dog() -> void:
	if not got_morning_bag:
		dialogue_requested.emit("柴犬阿木", "dog", [
			"汪呜！小黑猫这么早出来兜风呀？今天的《秋日早报》还没到呢，先去镇里邮局找熊局长拿邮袋吧！"
		], func():
			emit_bubble("dog", "U・ᴥ・U 汪~", 2.4)
		)
	elif not dog_paper_delivered:
		dialogue_requested.emit("柴犬阿木", "dog", [
			"太好了！是今天的《秋日早报》！我正等着看南瓜比赛的天气预报呢。",
			"对了……刚才一阵大风刮过，把我的草帽吹到【东木桥北岸】去了。你要是有空，能顺路帮我捡回来吗？"
		], func():
			dog_paper_delivered = true
			dog_hat_requested = true
			deliveries_done += 1
			remove_item("morning_paper")
			AudioManager.play_sfx("deliver", -3.0)
			toast_requested.emit("已送达：《秋日早报》！新支线：帮阿木找回草帽")
			emit_bubble("dog", "(＞人＜;) 拜托了!", 3.6)
			_recalc_time()
		)
	elif found_straw_hat and not dog_hat_returned:
		dialogue_requested.emit("柴犬阿木", "dog", [
			"哇！！我的草帽！连红丝带都干干净净的，真是太谢谢你了小黑猫！",
			"送你一枚我压制的【红枫书签】，夹在日记本里可好看了。",
			"松鼠奶奶就在我北面那座青瓦小屋前，她今天一早就在门口张望啦。"
		], func():
			dog_hat_returned = true
			errands_done += 1
			remove_item("straw_hat")
			add_item("maple_bookmark", "红枫书签", "柴犬阿木送的小纪念", "纪念")
			AudioManager.play_sfx("deliver", -3.0)
			toast_requested.emit("帮忙完成！获得纪念：红枫书签")
			emit_bubble("dog", "ヽ(°▽°)ノ 太谢啦!", 3.2)
			_recalc_time()
		)
	elif not dog_hat_returned:
		dialogue_requested.emit("柴犬阿木", "dog", [
			"草帽应该就落在【东木桥北边】那片沙滩草丛旁，金黄色的很显眼。麻烦你啦汪！"
		], func():
			emit_bubble("dog", "(＞人＜;) 拜托啦~", 3.2)
		)
	else:
		dialogue_requested.emit("柴犬阿木", "dog", [
			"戴回草帽感觉整个秋天都踏实啦！骑车小心坡道哦，汪！"
		], func():
			emit_bubble("dog", "(ᵔᴥᵔ)♪ 汪呜!", 2.5)
		)

func interact_straw_hat() -> void:
	if found_straw_hat:
		return
	found_straw_hat = true
	add_item("straw_hat", "阿木的草帽", "还给金穗谷 · 柴犬阿木", "拾物")
	AudioManager.play_sfx("pickup", -3.0)
	emit_bubble("player", "捡到草帽啦~", 2.4)
	if not dog_hat_requested:
		toast_requested.emit("捡到一顶金黄草帽！好像是柴犬阿木的")
	else:
		toast_requested.emit("找回阿木的草帽了！送回金穗谷吧")
	state_changed.emit()

func interact_squirrel() -> void:
	if not got_morning_bag:
		dialogue_requested.emit("松鼠奶奶", "squirrel", [
			"哎呀是小黑猫呀。秋风起得真快，你今天也来帮忙送信吗？记得先去熊局长那儿领邮袋哦。"
		], func():
			emit_bubble("squirrel", "(´•ᴗ•`) 慢慢骑~", 2.6)
		)
	elif not squirrel_letter_delivered:
		var lines := [
			"噢——是我孙子从大城市寄来的家书！",
			"老眼昏花，小黑猫能帮奶奶拆开念一念吗？"
		]
		if has_item("chestnut_cake"):
			lines.append("哎呀，还有兔婶婶托带的桂花烤板栗？香得我尾巴都要摇起来啦！")
		dialogue_requested.emit("松鼠奶奶", "squirrel", lines, func():
			squirrel_letter_delivered = true
			deliveries_done += 1
			remove_item("grandma_letter")
			if has_item("chestnut_cake"):
				gave_chestnut_cake = true
				errands_done += 1
				remove_item("chestnut_cake")
			AudioManager.play_sfx("paper", -2.5)
			letter_requested.emit(
				"给金穗谷奶奶的信",
				"落款：在南城念书的小栗",
				"奶奶：\n　　这几天南城也终于凉下来了，街角开了一家卖糖炒栗子的小摊，可是怎么闻也没有您和兔婶婶烤的桂花板栗香。\n　　听说山谷里的银杏又全黄啦，等下个月放假，我就坐早班小火车回来陪您晒太阳、扫门口的红叶。\n　　晚上风大，记得早点进屋戴上紫色披肩哦。",
				"秋",
				func():
					letters_read += 1
					got_squirrel_reply = true
					add_item("reply_squirrel", "松鼠奶奶的回信", "带回红叶镇邮局寄出", "回信")
					AudioManager.play_sfx("deliver", -3.0)
					dialogue_requested.emit("松鼠奶奶", "squirrel", [
						"这孩子，总是惦记着我这把老骨头……谢谢你念给我听，心里暖烘烘的。",
						"我刚写好了【回信】，劳烦你回小镇时顺便替我寄出去好吗？",
						"从北边的山岭小路一直向西，翻过【望谷山坡】就能滑到【雾松林】的阿松家啦！"
					], func():
						toast_requested.emit("获得：松鼠奶奶的回信（待寄出）")
						emit_bubble("squirrel", "(´ω｀*) 真暖和♡", 3.2)
						_recalc_time()
					)
			)
		)
	else:
		dialogue_requested.emit("松鼠奶奶", "squirrel", [
			"有了桂花板栗和孙子的信，今年秋天真是圆满啦。翻山坡注意慢点哦，小邮差。"
		], func():
			emit_bubble("squirrel", "(˘ᴗ˘)♡ 谢谢小猫", 2.8)
		)

func interact_fox() -> void:
	if not got_morning_bag:
		dialogue_requested.emit("猎户阿松", "fox", [
			"雾松林山坡有点陡，慢点骑呀小黑猫。要送信的话，记得先去邮局找熊局长拿邮袋。"
		], func():
			emit_bubble("fox", "(˘‿˘) 慢点骑", 2.4)
		)
	elif not fox_postcard_delivered:
		dialogue_requested.emit("猎户阿松", "fox", [
			"咦，竟然翻过山坡送来一张明信片？我都快忘了上一回收到信是什么时候了。",
			"来，帮我念念看，是哪位老朋友还记得深林里的这间木屋。"
		], func():
			fox_postcard_delivered = true
			deliveries_done += 1
			remove_item("hunter_postcard")
			AudioManager.play_sfx("paper", -2.5)
			letter_requested.emit(
				"海边寄来的明信片",
				"落款：曾经的邮差 · 阿白",
				"阿松老兄：\n　　我在北边的灯塔小镇找到新差事啦，每天听海浪声醒来。可不知怎的，一到十月还是会想起雾松林木屋前的那盏暖灯。\n　　你总说一个人守着林子不孤单，其实每年等枫叶红的时候，我也一直在数着日子寄明信片给你。\n　　替我问红叶镇的熊局长好。",
				"邮",
				func():
					letters_read += 1
					got_fox_reply = true
					add_item("reply_fox", "阿松的回信与松果", "带回红叶镇邮局寄出", "回信")
					AudioManager.play_sfx("deliver", -3.0)
					dialogue_requested.emit("猎户阿松", "fox", [
						"哈哈……阿白那家伙，字还是跟当年一样歪歪扭扭。",
						"这封【回信】连着一颗挑好的松果，拜托你带回镇里的邮箱寄出吧。天快暗了，顺着西边的林荫道翻过山坡下坡就能回到红叶镇。",
						"谢谢你跑这么远，小黑猫。有邮差在，山谷就一点也不寂寞。"
					], func():
						toast_requested.emit("获得：阿松的回信！暮色已至，快回小镇寄信吧")
						emit_bubble("fox", "(￣︶￣) 谢了小猫", 3.4)
						_recalc_time()
					)
			)
		)
	else:
		dialogue_requested.emit("猎户阿松", "fox", [
			"灯光我点亮啦。顺着西边的路翻过小坡下山很近，路上记得看看晚霞哦。"
		], func():
			emit_bubble("fox", "(˘‿˘)♪ 一路顺风", 2.6)
		)

func interact_mailbox() -> void:
	if got_squirrel_reply and got_fox_reply and not mailbox_posted:
		AudioManager.play_sfx("deliver", -1.5)
		mailbox_posted = true
		replies_mailed = 2
		remove_item("reply_squirrel")
		remove_item("reply_fox")
		phase = Phase.COMPLETE
		_recalc_time()
		dialogue_requested.emit("红叶镇邮箱", "bear", [
			"「咔哒——」两封装着秋日心意的回信稳稳落进了邮箱。",
			"邮局的窗户亮起了温暖的黄灯，今天早班的邮路到这里就圆满结束啦！",
			"辛苦你啦，小黑猫邮差。晚安，祝你做个有烤板栗香味的好梦。"
		], func():
			ending_requested.emit()
		)
	elif mailbox_posted:
		toast_requested.emit("邮箱里的回信已经盖好邮戳啦！")
	elif got_squirrel_reply or got_fox_reply:
		toast_requested.emit("还差一封回信没拿呢，集齐两封再来一起寄吧！")
	else:
		toast_requested.emit("这是红叶镇的红色邮箱，傍晚带着回信回来寄出吧。")
