/*
	File: fn_get_reload_sprint_penalty.sqf
	Author: Tylervip
	Public: No

	Description:
		Calculates the stamina penalty for sprinting during a reload. Five
		stamina points is the legacy cost for four seconds at base load.

	Parameter(s):
		_unit - Unit whose normalized load is used [OBJECT]
		_sprintTime - Time spent sprinting, in seconds [NUMBER]

	Returns:
		Applied penalty and load factor [[NUMBER, NUMBER]]
*/

params ["_unit", "_sprintTime"];

private _basePenaltyPerSprintSecond = 5 / 4;
private _normalizedLoad = 0 max (load _unit) min 1;
private _loadFactor = 1 + (_normalizedLoad * 0.5);
private _penalty = _sprintTime * _basePenaltyPerSprintSecond * _loadFactor;

[_penalty, _loadFactor]
