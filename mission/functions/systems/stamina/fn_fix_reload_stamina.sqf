/*
	File: fn_fix_reload_stamina.sqf
	Author: TernaryOperator
	modified: Tylervip
	Public: No

	Description:
		Installs stamina event handlers on a local unit.
		Non-primary muzzle shots and final rounds briefly suspend stamina and
		restore the value captured by the firing handler. Reloading suspends
		stamina drain and applies a penalty proportional to the time spent
		sprinting and the unit's current normalized load.

		Safe to call repeatedly for the same unit. Existing handlers and an active
		reload monitor are cleaned up before the new handlers are installed.

	Parameter(s):
		_unit - Unit to install the handlers on, must be local [OBJECT]

	Returns: nothing

	Example(s):
		[player] call vn_mf_fnc_fix_reload_stamina;
*/

params ["_unit"];

if (isNull _unit || {
	!local _unit
}) exitWith {};

[_unit, "BN_staminaWasEnabled", "BN_reloadSavedStamina"] call vn_mf_fnc_restore_stamina_state;
[_unit, "BN_firedStaminaWasEnabled", "BN_firedSavedStamina"] call vn_mf_fnc_restore_stamina_state;

private _installToken = (_unit getVariable ["BN_reloadToken", 0]) + 1;
_unit setVariable ["BN_reloadToken", _installToken];
_unit setVariable ["BN_firedToken", (_unit getVariable ["BN_firedToken", 0]) + 1];

private _oldFiredEH = _unit getVariable ["BN_firedEH", -1];
if (_oldFiredEH >= 0) then {
	_unit removeEventHandler ["FiredMan", _oldFiredEH];
};

private _firedEH = _unit addEventHandler ["FiredMan", {
	params ["_unit", "_weapon", "_muzzle"];

	private _firingAlreadySuspended = !isNil {
		_unit getVariable "BN_firedStaminaWasEnabled"
	};
	private _firedLastRound = (_unit ammo _muzzle) <= 0;

	if (!local _unit || {
		!isStaminaEnabled _unit && {
			!_firingAlreadySuspended
		}
	} || {
		_muzzle == _weapon && {
			!_firedLastRound
		}
	}) exitWith {};

	private _token = (_unit getVariable ["BN_firedToken", 0]) + 1;
	_unit setVariable ["BN_firedToken", _token];

	private _savedStamina = _unit getVariable ["BN_firedSavedStamina", getStamina _unit];
	_unit setVariable ["BN_firedStaminaWasEnabled", true];
	_unit setVariable ["BN_firedSavedStamina", _savedStamina];
	_unit enableStamina false;

	[_unit, _token] spawn {
		params ["_unit", "_token"];

		sleep 0.05;

		if (
			isNull _unit ||
			{!local _unit} ||
			{(_unit getVariable ["BN_firedToken", -1]) != _token} ||
			{!isNil {_unit getVariable "BN_staminaWasEnabled"}}
		) exitWith {};

		[_unit, "BN_firedStaminaWasEnabled", "BN_firedSavedStamina"] call vn_mf_fnc_restore_stamina_state;
	};
}];
_unit setVariable ["BN_firedEH", _firedEH];

private _oldReloadEH = _unit getVariable ["BN_reloadEH", -1];
if (_oldReloadEH >= 0) then {
	_unit removeEventHandler ["MagazineReloading", _oldReloadEH];
};

private _oldReloadedEH = _unit getVariable ["BN_reloadedEH", -1];
if (_oldReloadedEH >= 0) then {
	_unit removeEventHandler ["Reloaded", _oldReloadedEH];
};

private _reloadedEH = _unit addEventHandler ["Reloaded", {
	params ["_unit", "_weapon", "_muzzle"];

	_unit setVariable [
		"BN_reloadCompleted",
		[_unit getVariable ["BN_reloadToken", -1], _weapon, _muzzle]
	];
}];
_unit setVariable ["BN_reloadedEH", _reloadedEH];

private _reloadEH = _unit addEventHandler ["MagazineReloading", {
	params ["_unit", "_weapon", "_muzzle"];

	private _activeReload = !isNil {
		_unit getVariable "BN_staminaWasEnabled"
	};
	private _activeFiringSuspend = !isNil {
		_unit getVariable "BN_firedStaminaWasEnabled"
	};

	if (
		isNull _unit ||
		{!local _unit} ||
		{!alive _unit} ||
		{!isStaminaEnabled _unit && {
			!_activeReload && {
				!_activeFiringSuspend
			}
		}}
	) exitWith {};

	// A second reload event replaces an interrupted monitor and takes ownership
	// of the same stamina state.
	private _token = (_unit getVariable ["BN_reloadToken", 0]) + 1;
	_unit setVariable ["BN_reloadToken", _token];
	_unit setVariable ["BN_reloadCompleted", []];
	_unit setVariable ["BN_firedToken", (_unit getVariable ["BN_firedToken", 0]) + 1];
	_unit setVariable ["BN_firedStaminaWasEnabled", nil];
	_unit setVariable ["BN_firedSavedStamina", nil];

	private _savedStamina = getStamina _unit;
	private _staminaWasEnabled = _unit getVariable ["BN_staminaWasEnabled", true];
	_unit setVariable ["BN_staminaWasEnabled", _staminaWasEnabled];
	_unit setVariable ["BN_reloadSavedStamina", _savedStamina];

	_unit enableStamina false;

	[
		_unit,
		_weapon,
		_muzzle,
		_token,
		_savedStamina,
		_staminaWasEnabled
	] spawn {
		params [
			"_unit",
			"_weapon",
			"_muzzle",
			"_token",
			"_savedStamina",
			"_staminaWasEnabled"
		];

		private _sprintTimeAccumulated = 0;
		private _lastSampleTime = diag_tickTime;
		private _reloadStarted = false;
		private _reloadFinished = false;
		private _reloadCancelled = false;
		private _reloadClearedTime = -1;
		private _startTimeout = diag_tickTime + 10;
		private _reloadTimeout = -1;

		waitUntil {
			sleep 0.05;

			if (
				isNull _unit ||
				{!local _unit} ||
				{!alive _unit} ||
				{(_unit getVariable ["BN_reloadToken", -1]) != _token}
			) exitWith {
				true
			};

			private _sampleTime = diag_tickTime;
			private _elapsedTime = _sampleTime - _lastSampleTime;
			_lastSampleTime = _sampleTime;

			if ([_unit] call vn_mf_fnc_is_sprinting) then {
				_sprintTimeAccumulated = _sprintTimeAccumulated + _elapsedTime;
			};

			_unit setStamina _savedStamina;

			if (currentWeapon _unit != _weapon || {
				currentMuzzle _unit != _muzzle
			}) exitWith {
				_reloadCancelled = true;
				true
			};

			private _reloadCompleted = _unit getVariable ["BN_reloadCompleted", []];
			if (
				_reloadCompleted isEqualTo [_token, _weapon, _muzzle]
			) exitWith {
				_reloadFinished = true;
				_reloadStarted = true;
				true
			};

			private _state = _unit weaponState _muzzle;
			private _roundPhase = _state param [5, -1];
			private _magazinePhase = _state param [6, 0];

			if (!_reloadStarted && {
				_roundPhase > 0 || {
					_magazinePhase > 0
				}
			}) then {
				_reloadStarted = true;
				_reloadTimeout = diag_tickTime + 60;
			};

			if (_reloadStarted && {
				_roundPhase <= 0 && {
					_magazinePhase <= 0
				}
			}) then {
				if (_reloadClearedTime < 0) then {
					_reloadClearedTime = diag_tickTime;
				};

				if (diag_tickTime - _reloadClearedTime >= 0.1) exitWith {
					_reloadCancelled = true;
					true
				};
			} else {
				_reloadClearedTime = -1;
			};

			_reloadFinished || {
				_reloadCancelled
			} || {
				!_reloadStarted && {
					diag_tickTime > _startTimeout
				}
			} || {
				_reloadStarted && {
					diag_tickTime > _reloadTimeout
				}
			}
		};

		if (
			isNull _unit ||
			{!local _unit} ||
			{!alive _unit} ||
			{(_unit getVariable ["BN_reloadToken", -1]) != _token}
		) exitWith {};

		private _penaltyResult = [_unit, _sprintTimeAccumulated] call vn_mf_fnc_get_reload_sprint_penalty;
		private _appliedPenalty = _penaltyResult select 0;
		private _loadFactor = _penaltyResult select 1;
		private _targetStamina = (_savedStamina - _appliedPenalty) max 0;

		_unit enableStamina _staminaWasEnabled;
		_unit setStamina _targetStamina;
		_unit setVariable ["BN_staminaWasEnabled", nil];
		_unit setVariable ["BN_reloadSavedStamina", nil];

		private _debug = false;
		if (_debug) then {
			systemChat format [
				"[BN] Reload %1 | Sprint: %2s | Load factor: %3 | Penalty: %4 | Stamina: %5",
				["cancelled", "finished"] select _reloadFinished,
				_sprintTimeAccumulated,
				_loadFactor,
				_appliedPenalty,
				getStamina _unit
			];
		};
	};
}];
_unit setVariable ["BN_reloadEH", _reloadEH];
