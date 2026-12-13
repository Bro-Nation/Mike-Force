/*
	File: fn_restore_stamina_state.sqf
	Author: Tylervip
	Public: No

	Description:
		Restores and clears a saved stamina state on a local unit.

	Parameter(s):
		_unit - Unit that owns the saved state [OBJECT]
		_enabledVariable - Variable containing whether stamina was enabled [STRING]
		_staminaVariable - Variable containing the saved stamina value [STRING]

	Returns:
		Whether a saved state was restored [BOOLEAN]
*/

params ["_unit", "_enabledVariable", "_staminaVariable"];

if (!local _unit) exitWith {false};

private _staminaWasEnabled = _unit getVariable _enabledVariable;
if (isNil "_staminaWasEnabled") exitWith {false};

_unit enableStamina _staminaWasEnabled;

private _savedStamina = _unit getVariable _staminaVariable;
if (!isNil "_savedStamina") then {
	_unit setStamina _savedStamina;
};

_unit setVariable [_enabledVariable, nil];
_unit setVariable [_staminaVariable, nil];

true
