/*
    File: eh_Respawn.sqf
    Author: Savage Game Design
    Public: No

    Description:
	    Respawn Event Handler.

    Parameter(s):
        _unit - Alive Player [OBJECT, defaults to DEFAULTVALUE]
        _corpse - Dead Player [OBJECT, defaults to DEFAULTVALUE]

    Returns: nothing

    Example(s):
	    Not called directly.
*/

params
[
	"_unit",
	"_corpse"
];

[_unit] call vn_mf_fnc_fix_reload_stamina;

// restart master loop
0 spawn para_c_fnc_compiled_loop_init;

// TODO Remove Medical Conditions (attributes)
["eatdrink", [0,0,"remove_attributes"]] call para_c_fnc_call_on_server;

_unit setVariable ["vn_mf_side", side player, true];

// update UI
["vn_mf_db_thirst",1] call vn_mf_fnc_ui_update;
["vn_mf_db_hunger",1] call vn_mf_fnc_ui_update;

// re-add hold/add actions onto the newly respawned player
call vn_mf_fnc_action_init;

// Check required mods on the client; the server remains authoritative for curator access.
if (hasInterface && {[] call vn_mf_fnc_check_zeus_pack}) then {
	diag_log format ["[CLIENT] Player %1 (%2) passed the Zeus mod check", name player, getPlayerUID player];

	[player] remoteExec ["vn_mf_fnc_curator_init", 2];
};

// reset the emotes menu setup because player object has now changed!
[player] call vn_mf_fnc_emotes_init;


//freefall height reset
private _isTunnelRespawn = _unit getVariable ["vn_mf_respawned_in_tunnel", false];
if (_isTunnelRespawn) then {
    _unit setVariable ["vn_mf_respawned_in_tunnel", false, true];
} else {
    player setUnitFreefallHeight 100;
    player setVariable ["inTunnel", false, true];
};

// Re add the watcher on respawn, old one expires when _unit dead
[player] call vn_mf_fnc_veh_asset_add_player_lock_watcher;
