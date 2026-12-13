/*
	File: fn_is_sprinting.sqf
	Author: Tylervip
	Public: No

	Description:
		Checks whether a unit is using a standing or crouched sprint/evasive
		animation.

	Parameter(s):
		_unit - Unit to inspect [OBJECT]

	Returns:
		Whether the unit is sprinting [BOOLEAN]
*/

params ["_unit"];

private _animation = toLower animationState _unit;

("evas" in _animation || {
	"spr" in _animation
}) && {
	stance _unit in ["STAND", "CROUCH"]
}
