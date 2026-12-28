extends RefCounted

## Pencatat pencapaian: diteruskan ke AchievementManager.

const Kit = preload("res://src/game/engine/kit.gd")


static func start_achievement_session(mode, stage = 1.0):
	AchievementManager.start_session("campaign" if mode == "campaign" else "survival", int(Kit.nn(stage, 1.0)))


static func record_achievement_robot_kill(): AchievementManager.record_robot_kill()
static func record_achievement_loot_box(): AchievementManager.record_loot_box()
static func record_boss_achievement(id): AchievementManager.record_boss(str(id))
static func record_achievement_hit(): AchievementManager.record_hit()
static func record_achievement_death(): AchievementManager.record_death()
static func invalidate_achievement_run(): AchievementManager.invalidate_run()
static func complete_achievement_stage(stage): AchievementManager.complete_stage(int(stage))
static func complete_achievement_campaign(): AchievementManager.complete_campaign()
static func visit_achievement_stage(stage): AchievementManager.visit_stage(int(stage))
