/*
    File: fn_sites_create_site_underwater_wreck.sqf
    Author: Tylervip
    Public: yes

    Description:
        Creates an underwater wreck site objective using a submerged wreck,
        debris, and radio object. Attempts to spawn a crewed PAVN boat in
        nearby deep water.

    Parameter(s):
        _pos - Position where the underwater wreck site is created

    Returns:
        Function reached the end [BOOL]

    Example:
        [markerPos "wreck_site_1"] call vn_mf_fnc_sites_create_site_underwater_wreck;
*/
params ["_pos"];

[
    "underwater_wreck",
    _pos,
    "hq",
    // Setup Code
    {
        params ["_siteStore"];
        private _siteId = _siteStore getVariable "site_id";
        private _sitePos = getPos _siteStore;

        // --- SEABED POSITION (ASL) ---
        private _spawnPos = [_sitePos # 0,_sitePos # 1,getTerrainHeightASL _sitePos];

        // --- SPAWN WRECK ---
        private _boat = createVehicle [
            "land_vn_boat_06_wreck",
            _spawnPos,
            [],
            0,
            "CAN_COLLIDE"
        ];
        //this is a specific value to setup the start composition design
        _boat setDir -92.423;

        // --- PUSH UP UNTIL CLEAR OF TERRAIN ---
        private _bb = boundingBoxReal _boat;
        private _minZ = (_bb # 0) # 2;

        private _z = _spawnPos # 2;
        for "_i" from 0 to 40 do {
            _boat setPosASL [_spawnPos # 0, _spawnPos # 1, _z];
            if ((_z + _minZ) > (getTerrainHeightASL _sitePos)) exitWith {};
            _z = _z + 0.1;
        };

        // --- ALIGN TO SLOPE ---
        private _normal = surfaceNormal [_sitePos # 0, _sitePos # 1];
        _boat setVectorUp _normal;

        // --- PLANE DEBRIS ---
        private _wall = createVehicle [
            "Land_HistoricalPlaneDebris_04_F",
            getPos _boat,
            [],
            0,
            "CAN_COLLIDE"
        ];
        _wall enableSimulation false;
        _wall allowDamage false;
        _wall attachTo [_boat, [-2.7, -3.3, 1.8]];
        [_wall, 112, 0, 0] call BIS_fnc_setPitchBank;

        // --- RADIO ---
        private _blackbox = createVehicle [
            "Land_vn_mutt_vysilacka",
            getPos _boat,
            [],
            0,
            "CAN_COLLIDE"
        ];
        _blackbox enableSimulation false;
        _blackbox allowDamage false;
        _blackbox attachTo [_boat, [1.7, -4, 2.4]];

        // --- MARKERS ---
        private _markerPos = _spawnPos getPos [10 + random 20, random 360];
        private _marker = createMarker [format ["UnderwaterWreck_%1", _siteId], _markerPos];
        _marker setMarkerType "o_installation";
        _marker setMarkerText "Boat Wreck";
        _marker setMarkerAlpha 0;

        [[_marker], {
            params ["_markerName"];

            if (hasInterface && {side group player isEqualTo east}) then {
                _markerName setMarkerAlphaLocal 1;
            };
        }] remoteExecCall ["BIS_fnc_call", 0];

        private _partialPos = _spawnPos getPos [10 + random 40, random 360];
        private _partialMarker = createMarker [format ["PartialUnderwaterWreck_%1", _siteId], _partialPos];
        _partialMarker setMarkerType "o_unknown";
        _partialMarker setMarkerAlpha 0;

        // --- HIDE GRASS AND VEGETATION ---
        private _nearbyVegetation = nearestTerrainObjects [ getPos _wall, ["TREE", "SMALL TREE", "BUSH"], 10, false, true];
        {
            _x hideObjectGlobal true;
        } forEach _nearbyVegetation;

        // --- COLLECT PERSISTENT OBJECTS ---
        private _persistentObjects = [_boat, _blackbox];

        // Find a clear surface position over water more than seven metres deep.
        private _boatPositions = [[_sitePos # 0, _sitePos # 1, 0]];
        for "_distance" from 10 to 50 step 10 do {
            for "_direction" from 0 to 330 step 30 do {
                _boatPositions pushBack (_sitePos getPos [_distance, _direction]);
            };
        };
        _boatPositions = _boatPositions call BIS_fnc_arrayShuffle;
        private _positionIndex = _boatPositions findIf {
            surfaceIsWater _x
            && {getTerrainHeightASL _x < -7}
            && {nearestObjects [_x, ["Ship", "LandVehicle", "Air", "Man", "House", "Static"], 15] isEqualTo []}
        };

        if (_positionIndex >= 0) then {
            private _boatClass = selectRandom [
                "vn_o_boat_03_01",
                "vn_o_boat_03_02",
                "vn_o_boat_04_01",
                "vn_o_boat_04_02"
            ];
            private _patrolPos = _boatPositions # _positionIndex;
            private _patrolBoat = createVehicle [_boatClass, _patrolPos, [], 0, "CAN_COLLIDE"];
            if (isNull _patrolBoat) then {
                diag_log format ["Underwater wreck %1: failed to create patrol boat %2", _siteId, _boatClass];
            } else {
                _patrolBoat setPosASL [_patrolPos # 0, _patrolPos # 1, 0.5];
                _patrolBoat setDir (random 360);
                private _crewGroup = createVehicleCrew _patrolBoat;
                if (isNull _crewGroup || {units _crewGroup isEqualTo []}) then {
                    diag_log format ["Underwater wreck %1: failed to create crew for %2", _siteId, _boatClass];
                    deleteVehicle _patrolBoat;
                    if (!isNull _crewGroup) then {deleteGroup _crewGroup};
                } else {
                    _crewGroup deleteGroupWhenEmpty true;
                    vn_site_objects append (units _crewGroup);
                    _persistentObjects pushBack _patrolBoat;
                };
            };
        } else {
            diag_log format ["Underwater wreck %1: no suitable patrol boat position within 50m", _siteId];
        };

        vn_site_objects append _persistentObjects;

        // --- STORE SITE DATA ---
        _siteStore setVariable ["markers", [_marker]];
        _siteStore setVariable ["partialMarkers", [_partialMarker]];
        _siteStore setVariable ["objectsToDestroy", [_wall]];
        _siteStore setVariable ["vehicles", _persistentObjects];
    },
    // Periodic teardown check
    {
        15 call _fnc_periodicallyAttemptTeardown;
    },
    // Teardown condition
    {
        params ["_siteStore"];
        [_siteStore] call vn_mf_fnc_sites_utils_std_check_teardown;
    },
    // Teardown code
    {
        params ["_siteStore"];
        [_siteStore] call vn_mf_fnc_sites_utils_std_teardown;
    }
] call vn_mf_fnc_sites_create_site;

true;
