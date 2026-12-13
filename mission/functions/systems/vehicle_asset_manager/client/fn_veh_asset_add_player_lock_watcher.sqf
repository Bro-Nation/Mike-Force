params [["_unit", objNull, [objNull]]];

if (!hasInterface) exitWith {};
if (isNull _unit) exitWith {
	diag_log "[vehicle_asset_manager] vn_mf_fnc_add_player_lock_watcher: no unit provided";
};

[_unit] spawn {
	params ["_unit"];

	while { alive _unit } do {
		private _vehicle = vehicle _unit;
		private _canUnlock = _vehicle isKindOf "CAManBase" || {
			_vehicle isKindOf "LandVehicle"
		};

		if (_canUnlock) then {
			private _allLocked = (_unit nearEntities [["LandVehicle", "Air", "Ship"], 50]) select {
				_x getVariable ["vn_mf_g_veh_asset_locked", false]
			};

			private _locked = _allLocked select {
				diag_tickTime >= _x getVariable ["veh_asset_unlock_retry_at", 0]
			};

			{
				_x setVariable ["veh_asset_unlock_retry_at", diag_tickTime + 10];
				[_x] remoteExec ["vn_mf_fnc_veh_asset_unlock_vehicle", 2];
			} forEach _locked;
		};

		sleep 3;
	};
};