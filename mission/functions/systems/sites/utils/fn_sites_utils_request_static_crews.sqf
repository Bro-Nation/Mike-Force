/*
	File: fn_sites_utils_request_static_crews.sqf
	Author: Tylervip
	Description: Requests objective-managed crews for a site's non-AA static weapons.
	Parameters: Site store [Object], composition objects [Array].
	Returns: Nothing.
*/

params ["_siteStore", "_objects"];

private _aaTypes = [
	"vn_o_nva_navy_static_zpu4",
	"vn_o_nva_65_static_zpu4",
	"vn_o_nva_static_zpu4",
	"vn_o_static_rsna75",
	"vn_sa2"
];

private _objectives = _siteStore getVariable ["aiObjectives", []];
{
	if (alive _x && {_x isKindOf "StaticWeapon"} && {!(typeOf _x in _aaTypes)}) then {
		_x enableSimulationGlobal true;
		private _objective = [_x] call para_s_fnc_ai_obj_request_crew;
		if (!isNull _objective) then {
			_objectives pushBackUnique _objective;
		};
	};
} forEach _objects;

_siteStore setVariable ["aiObjectives", _objectives];
