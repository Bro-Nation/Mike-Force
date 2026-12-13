/*
    File: fn_veh_asset_lock_vehicle.sqf
    Author: Savage Game Design
    Public: No

    Description:
        Locks a vehicle asset

    Parameter(s):
        _vehicle - Vehicle to lock [Object]

    Returns:
        None

    Example(s):
        [cursorObject] call vn_mf_fnc_veh_asset_lock_vehicle
*/

params ["_vehicle"];

private _vehicleType = toLower (typeOf _vehicle);

// Partial classname matches (lowercase)
private _manualBypassVehicleTypes = [
    "_armor_m577_"
];

// Exact classnames, taken from the ammo category of every spawn point type.
// Built on the first call, then reused.
private _ammoVehicles = missionNamespace getVariable "vn_mf_veh_asset_skipped_ammo_vehicles";

if (isNil "_ammoVehicles") then {
    private _root = missionConfigFile >> "gamemode" >> "vehicle_respawn_info" >> "spawn_point_types";
    _ammoVehicles = [];

    {
        private _vehicles = getArray (_x >> "categories" >> "ammo" >> "vehicles");
        { _ammoVehicles pushBackUnique (toLower _x) } forEach _vehicles;
    } forEach ("true" configClasses _root);

    missionNamespace setVariable ["vn_mf_veh_asset_skipped_ammo_vehicles", _ammoVehicles];
};

// M577 command/medical bypass (so the tent shows properly) and ammo vehicles
if (
    _vehicleType in _ammoVehicles
    || { _manualBypassVehicleTypes findIf { _x in _vehicleType } != -1 }
) exitWith {
    diag_log format ["vn_mf_fnc_veh_asset_lock_vehicle: Vehicle %1 is a bypass type, lock skipped", _vehicleType];
};

//Prevent locking if a player is within 10 (?) metres
if (allPlayers inAreaArray [getPos _vehicle, 10, 10] isNotEqualTo [] || _vehicle getVariable ["vn_mf_g_veh_asset_locked", false]) exitWith {};

// Is safe because ASL stores it's variables on the vic directly, if ASL isn't in use/not loaded then returns [] and we can lock
private _ropes = _vehicle getVariable ["ASL_Ropes", []];
private _hasRopesDeployed = (_ropes findIf { count _x > 0 }) != -1;
if(_hasRopesDeployed) exitWith {
    diag_log format ["vn_mf_fnc_veh_asset_lock_vehicle: Vehicle %1 has ropes deployed, lock skipped", _vehicle];
};

[_vehicle, true] remoteExec ["lockInventory", 0];
[_vehicle, "LOCKED"] remoteExec ["setVehicleLock", _vehicle];
_vehicle enableSimulationGlobal false;
// Fix for simulation disabled objects being deadly when walked into.
[_vehicle, [0,0,0]] remoteExec ["setVelocity", _vehicle];
_vehicle setVelocity [0,0,0];
_vehicle setVariable ["vn_mf_g_veh_asset_locked", true, true];
_vehicle setVariable ["vn_mf_g_veh_asset_lock_last_toggled", serverTime];