/*
	    File: fn_init_reload_stamina_handlers.sqf
	    Author: TernaryOperator
	    Public: No
	    
	    Description:
	        Installs the firing and reload stamina event handlers on the unit.
	        Firing - compensates for the immediate stamina loss caused by firing a weapon.
	        Reloading - suspends stamina drain and holds stamina steady for the duration of the reload.
	        
	if the unit sprinted at any point during the reload, a fixed 5s stamina penalty is applied on completion
	I picked 5s because full stamina is ~60s so 1/12th felt about right, so long as they can't cheese it by
	continuously reloading on the run.
	
	Safe to call repeatedly for the same unit as it cleans up any handlers/reload monitors on subsequent calls
	    
	    Parameter(s):
	        _unit - Unit to install the handlers on, must be local [Object]
	    
	    Returns: nothing
	    
	    Example(s):
	        [player] call vn_mf_fnc_fix_reload_stamina;
*/

params ["_unit"];

if (isNull _unit || {
	!local _unit
}) exitWith {};

private _installToken = (_unit getVariable ["BN_reloadToken", 0]) + 1;
_unit setVariable ["BN_reloadToken", _installToken];

if (!isNil {
	_unit getVariable "BN_staminaWasEnabled"
}) then {
	_unit enableStamina (_unit getVariable "BN_staminaWasEnabled");
	_unit setVariable ["BN_staminaWasEnabled", nil];
};

private _oldFiredEH = _unit getVariable ["BN_firedEH", -1];

if (_oldFiredEH >= 0) then {
	_unit removeEventHandler ["FiredMan", _oldFiredEH];
};

private _firedEH = _unit addEventHandler ["FiredMan", {
	params ["_unit", "_weapon", "_muzzle"];

	// Exit if it's primary fire mode of the weapon, no need to continue.
	if (_muzzle == _weapon) exitWith {};

	private _before = getStamina _unit;

	[_unit, _before] spawn {
		params ["_unit", "_before"];

		sleep 0.05;

		if (!alive _unit) exitWith {};

		private _after = getStamina _unit;
		private _loss = _before - _after;

		// Compensate for the immediate firing penalty
		if (_loss > 0) then {
			_unit setStamina (_after + _loss);
		};
	};
}];

_unit setVariable ["BN_firedEH", _firedEH];

private _oldEH = _unit getVariable ["BN_reloadEH", -1];

if (_oldEH >= 0) then {
	_unit removeEventHandler ["MagazineReloading", _oldEH];
};

private _eh = _unit addEventHandler ["MagazineReloading", {
	params ["_unit", "_weapon", "_muzzle"];

	if (isNull _unit || {
		!alive _unit
	}) exitWith {};

	private _token = (_unit getVariable ["BN_reloadToken", 0]) + 1;
	_unit setVariable ["BN_reloadToken", _token];

	private _savedStamina = getStamina _unit;

	private _staminaWasEnabled = _unit getVariable ["BN_staminaWasEnabled", isStaminaEnabled _unit];
	_unit setVariable ["BN_staminaWasEnabled", _staminaWasEnabled];

	private _sprintReloadStaminaCost = 5;

	// Sprint cheese check - true if evasive or sprint animation, standing or crouched only (not prone).
	// We can use the animation state to determine if evasive or sprint
	// it's a very cheap check: https// community.bohemia.net/wiki/AnimationTitles
	// Defined here (inside the handler) because event handler code does not
	// capture local variables from the outer script and then passed to the spawn below.
	private _isSprintingCheck = {
		params ["_unit"];
		private _anim = toLower animationState _unit;
		("evas" in _anim || "spr" in _anim) && {
			stance _unit in ["STAND", "CROUCH"]
		}
	};

	private _wasSprinting = [_unit] call _isSprintingCheck;

	_unit enableStamina false;

	[
		_unit,
		_muzzle,
		_token,
		_savedStamina,
		_staminaWasEnabled,
		_sprintReloadStaminaCost,
		_wasSprinting,
		_isSprintingCheck
		] spawn {
			params [
				"_unit",
				"_muzzle",
				"_token",
				"_savedStamina",
				"_staminaWasEnabled",
				"_sprintReloadStaminaCost",
				"_wasSprinting",
				"_isSprintingCheck"
			];

			// Wait for reload to begin.
			private _startTimeout = diag_tickTime + 10;
			private _reloadStarted = false;

			waitUntil {
				sleep 0.1;

				if (isNull _unit || {
					!alive _unit
				}) exitWith {
					true
				};

				if ((_unit getVariable ["BN_reloadToken", -1]) != _token) exitWith {
					true
				};

				if (!_wasSprinting && {
					[_unit] call _isSprintingCheck
				}) then {
					_wasSprinting = true;
				};

				private _state = _unit weaponState _muzzle;

				private _roundPhase = _state param [5, -1];
				private _magazinePhase = _state param [6, 0];

				if ( _roundPhase > 0 || {
					_magazinePhase > 0
				}
				) then {
					_reloadStarted = true;
				};

				_reloadStarted || {
					diag_tickTime > _startTimeout
				}
			};

			if (
			isNull _unit ||
			{
				!alive _unit
			} ||
			{
				(_unit getVariable ["BN_reloadToken", -1]) != _token
			}
			) exitWith {};

			// reload never started.
			if (!_reloadStarted) exitWith {
				_unit enableStamina _staminaWasEnabled;
				_unit setStamina _savedStamina;
				_unit setVariable ["BN_staminaWasEnabled", nil];
			};

			// Monitor reload.
			private _reloadTimeout = diag_tickTime + 60;
			private _reloadFinished = false;

			waitUntil {
				sleep 0.1;

				if (isNull _unit || {
					!alive _unit
				}) exitWith {
					true
				};

				if ((_unit getVariable ["BN_reloadToken", -1]) != _token) exitWith {
					true
				};

				private _state = _unit weaponState _muzzle;

				private _roundPhase = _state param [5, -1];
				private _magazinePhase = _state param [6, 0];

				// Maintain stamina during reload.
				_unit setStamina _savedStamina;

				// Latch: penalty applies if the unit sprinted at any point during the reload.
				if (!_wasSprinting && {
					[_unit] call _isSprintingCheck
				}) then {
					_wasSprinting = true;
				};

				if (
				_roundPhase <= 0 &&
				{
					_magazinePhase <= 0
				}
				) then {
					_reloadFinished = true;
				};

				_reloadFinished || {
					diag_tickTime > _reloadTimeout
				}
			};

			// if null, dead, or different token just exit
			if (isNull _unit || {
				!alive _unit
			} || {
				(_unit getVariable ["BN_reloadToken", -1]) != _token
			}) exitWith {};

			// Safety timeout, reset to a known good state
			if (!_reloadFinished) exitWith {
				_unit enableStamina _staminaWasEnabled;
				_unit setStamina _savedStamina;
				_unit setVariable ["BN_staminaWasEnabled", nil];
			};

			// Penalty applies if the unit sprinted at any point during the reload.
			private _appliedPenalty = [0, _sprintReloadStaminaCost] select _wasSprinting;

			private _targetStamina = (_savedStamina - _appliedPenalty) max 0;

			// Reenable the stamina, set the target, and update the unit
			_unit enableStamina _staminaWasEnabled;
			_unit setStamina _targetStamina;
			_unit setVariable ["BN_staminaWasEnabled", nil];

			private _debug = false;

			if (_debug isEqualTo true) then {
				systemChat format [
					"[BN] Reload finished | Sprinting: %1 | Penalty: %2 sec | Stamina: %3 | Sprint: %4",
					_wasSprinting,
					_appliedPenalty,
					getStamina _unit,
					isSprintAllowed _unit
				];
			};
		};
	}];

	_unit setVariable ["BN_reloadEH", _eh];