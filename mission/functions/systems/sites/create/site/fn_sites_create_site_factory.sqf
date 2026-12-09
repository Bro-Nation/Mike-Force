/*
    File: fn_sites_create_factory.sqf
    Author: Cerebral
    Public: No
    
    Description:
		Creates a new Factory site in the given location.
    
		TODO: @dijksterhuis: All references to factory need cleaning up at a later date
		https://github.com/Bro-Nation/Mike-Force/pull/400

    Parameter(s):
		_pos - Position to spawn the HQ site at
    
    Returns:
        Function reached the end [BOOL]
    
    Example(s):
        [markerPos "myHq"] call vn_mf_fnc_sites_create_factory
*/

params ["_pos"];

[
	"factory",
	_pos,
	"factory",
	//Setup Code
	{
		params ["_siteStore"];
		private _siteId = _siteStore getVariable "site_id";
		private _sitePos = getPos _siteStore;
		private _spawnPos = _sitePos;

		missionNamespace getVariable ["current_factory", _siteStore];

		private _factoryObjects = [_spawnPos] call vn_mf_fnc_sites_create_compositions_factory;
		private _intel = _factoryObjects select {typeOf _x == "Land_Map_unfolded_Malden_F" || typeOf _x == "vn_b_prop_cabinet_02" };
		missionNamespace setVariable ["factory_intel", _intel];
		missionNamespace setVariable ["factoryPosition", _pos];

		_intel call vn_mf_fnc_action_gather_intel;
		private _currentVehicles = vehicles;

		vn_site_objects append _factoryObjects;
		
		// --- Disable damage for sniper trees ---
		(_factoryObjects select { (typeOf _x) find "Land_vn_o_snipertree" != -1 
		}) apply {
			_x allowDamage false;
		};
		
		// --- Disable weapon disassembly for static weapons ---
		(_factoryObjects select {
			_x isKindOf "StaticWeapon" &&
			!(typeOf _x in ["vn_o_nva_65_static_zpu4", "vn_o_nva_static_zpu4"])
		}) apply {
			_x call vn_mf_fnc_sites_utils_add_disable_weapon_action;
		};

		private _objectTypesToDestroy = [
			"Land_vn_wf_vehicle_service_point_east",
			"Land_vn_pavn_launchers",
			"vn_b_ammobox_01",
			"Land_vn_pavn_weapons_wide",
			"Land_vn_pavn_weapons_cache",
			"Land_vn_pavn_ammo",
			"Land_vn_pavn_weapons_stack1",
			"Land_vn_pavn_weapons_stack2",
			"Land_vn_pavn_weapons_stack3",
			"vn_b_ammobox_full_02",
			"vn_o_ammobox_wpn_04",
			"vn_o_ammobox_full_03",
			"vn_o_ammobox_full_07",
			"vn_o_ammobox_full_06",
			"Land_vn_tank_rust_f",
			"Land_vn_ruvehicleammo"
		];
		
		private _objectTypesForDynamicSim = [
			"vn_o_prop_t102e_01",
			"vn_o_prop_radio_m252b_01",
			"Land_WoodenTable_small_F",
			"Land_WoodenTable_large_F",
			"Land_vn_lobby_table",
			"Land_Map_unfolded_Malden_F",
			"vn_b_prop_cabinet_02",
			"Land_vn_us_common_table_01",
			"Land_vn_wf_vehicle_service_point_east",
			"Land_vn_fuel_tank_stairs",
			"Land_Net_Fence_Gate_F"
		];

		private _fnc_dynSimKindOfChecker = {
			params ["_object"];
			(_x isKindOf "StaticWeapon" || _x isKindOf "Building" || _x isKindOf "House" || _x isKindOf "LandVehicle" || _x isKindOf "Air")
		};

		// normalise z-coord and up vector for vehicles, static weapons, weapon creates and the intel associated objects
		_factoryObjects select {typeOf _x in _objectTypesToDestroy || _x isKindOf "StaticWeapon" || _x isKindOf "LandVehicle"} apply {
			[_x] call vn_mf_fnc_sites_utils_normalise_object_placement;
		};

		// keep an eye on anything we definitely don't want to fall under the floor
		_factoryObjects select {typeOf _x in _objectTypesToDestroy || _x isKindOf "StaticWeapon"} apply {
			[_x] call vn_mf_fnc_sites_object_zfixer_add_object;
		};

		// enable dynamic sim for a bunch of stuff
		_factoryObjects select {typeOf _x in _objectTypesToDestroy + _objectTypesForDynamicSim || [_x] call _fnc_dynSimKindOfChecker} apply {
			[_x, true] call para_s_fnc_enable_dynamic_sim;
		};
		///// Commented out to allow players access can be reverted if needed /////
		//_factoryObjects apply {
		//	if (_x in _currentVehicles) then {
		//		[_x, ["DacCong"]] call vn_mf_fnc_lock_vehicle_to_teams;
		//		vn_mf_dc_assets pushBack _x;
		//	};
		//};

		// 2x ai objectives to replace other factory / hq AI that never get freed in task system
		private _objectives = [
			[_spawnPos, 1, 1] call para_s_fnc_ai_obj_request_defend,
			[_spawnPos, 1, 1] call para_s_fnc_ai_obj_request_defend
		];
		//Create a factory marker.
		private _markerPos = _spawnPos getPos [10 + random 10, random 360];
		private _factoryMarker = createMarker [format ["factory_%1", _siteId], _markerPos];
		_factoryMarker setMarkerType "o_Ordnance";
		// NOTE: @dijskterhuis: Changed from "Factory"!
		// TODO: Clean up factory usage across all sites code -- script filenames and variables etc.
		_factoryMarker setMarkerText "Depot";
		_factoryMarker setMarkerAlpha 0;

		[[_factoryMarker], {
			params ["_marker"];

			if (hasInterface && {side group player isEqualTo east}) then {
				_marker setMarkerAlphaLocal 1;
			};
		}] remoteExecCall ["BIS_fnc_call", 0];

		private _partialMarkerPos = _spawnPos getPos [10 + random 40, random 360];
		private _markerPartial = createMarker [format ["PartialFactory_%1", _siteId], _partialMarkerPos];
		_markerPartial setMarkerType "o_unknown";
		_markerPartial setMarkerAlpha 0;

		private _dc_spawnPos = _spawnPos;
		for "_i" from 1 to 100 do {
			_dc_spawnPos = _spawnPos getPos [30 + random 100, random 360];
			if (!surfaceIsWater _dc_spawnPos) exitWith {};
		};
		private _DepotRespawnMarker = createMarker [format ["dc_respawn_adhoc_%1", _siteId],_dc_spawnPos];
		_DepotRespawnMarker setMarkerType "o_Ordnance";
		_DepotRespawnMarker setMarkerAlpha 0;

		private _respawnName = "DAC Depot";
		private _respawnID = [east, _DepotRespawnMarker, _respawnName] call BIS_fnc_addRespawnPosition;
		private _respawnObj = createVehicle ["Land_vn_o_platform_04", _dc_spawnPos, [], 5, "NONE"];
		private _platformNormal = surfaceNormal [_dc_spawnPos # 0, _dc_spawnPos # 1];
		_respawnObj setVectorUp _platformNormal;
		_respawnObj setVariable ["vn_respawn", [_DepotRespawnMarker, _respawnID]];
		
		vn_dc_adhoc_respawns pushBack [_DepotRespawnMarker, _respawnID];
		
		_siteStore setVariable ["aiObjectives", _objectives];
		_siteStore setVariable ["markers", [_factoryMarker]];
		_siteStore setVariable ["partialMarkers", [_markerPartial]];
		_siteStore setVariable ["staticGuns", _factoryObjects select {_x isKindOf "StaticWeapon"}];
		_siteStore setVariable ["vehicles", _factoryObjects]; 
		_siteStore setVariable ["objectsToDestroy", _factoryObjects select {typeOf _x in _objectTypesToDestroy}];
		[_siteStore, _factoryObjects] call vn_mf_fnc_sites_utils_request_static_crews;
	},
	//Teardown condition check code
	{
		//Check if we need to teardown every 15 seconds.
		15 call _fnc_periodicallyAttemptTeardown;
	},
	//Teardown condition
	{
		params ["_siteStore"];
		[_siteStore] call vn_mf_fnc_sites_utils_std_check_teardown;
	},
	//Teardown code
	{
		params ["_siteStore"];
		[_siteStore] call vn_mf_fnc_sites_utils_std_teardown;
	}
] call vn_mf_fnc_sites_create_site;