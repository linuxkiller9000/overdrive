class_name RivalData
extends Resource
# A career boss. The duel event points at one of these, and the race grid spawns
# this car in this colour with the rival's own aggression instead of a generic AI.

export(String) var id: String = "ash"
export(String) var display_name: String = "ASH"
export(String) var tagline: String = ""
export(String) var car_id: String = "skyline_r32"
export(String) var paint_hex: String = "#14161A"
# 0..2 skill ladder plus a separate aggression, so a rival can be fast but clean
# or slower and vicious.
export(int, 0, 2) var skill: int = 2
export(float) var aggression: float = 0.7
export(PoolStringArray) var taunts: PoolStringArray = PoolStringArray([])
export(String) var track_resource_path: String = ""
export(int) var reward_credits: int = 3000
export(int) var reward_fans: int = 800
