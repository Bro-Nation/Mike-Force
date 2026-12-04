/*
    Adds a hold action to remove an unmanaged static weapon wreck.
*/

private _actionText = "<t color='#FF4444'>Remove Static Wreck</t>";
private _actionIcon = "a3\3den\data\controlsgroups\tutorial\close_ca.paa";
private _conditionToShow = "alive player && {!isNull cursorObject} && {!alive cursorObject} && {cursorObject isKindOf 'StaticWeapon'} && {player distance cursorObject < 5} && {isNil {cursorObject getVariable 'veh_asset_spawnPointId'}}";
private _conditionToProgress = _conditionToShow + " && {cursorObject isEqualTo (player getVariable ['vn_mf_static_wreck_target', objNull])}";

private _codeOnStart = {
    params ["_target", "_caller"];
    _caller setVariable ["vn_mf_static_wreck_target", cursorObject];
};

private _codeOnComplete = {
    params ["_target", "_caller"];
    private _wreck = _caller getVariable ["vn_mf_static_wreck_target", objNull];
    _caller setVariable ["vn_mf_static_wreck_target", nil];

    if (
        !alive _caller
        || {isNull _wreck}
        || {alive _wreck}
        || {!(_wreck isKindOf "StaticWeapon")}
        || {_caller distance _wreck >= 5}
        || {!isNil {_wreck getVariable "veh_asset_spawnPointId"}}
        || {cursorObject isNotEqualTo _wreck}
    ) exitWith {
        systemChat "Static weapon wreck is no longer available for removal.";
    };

    deleteVehicle _wreck;
};

private _codeOnInterrupted = {
    params ["_target", "_caller"];
    _caller setVariable ["vn_mf_static_wreck_target", nil];
};

[
    player,
    "vn_mf_action_remove_static_wreck",
    _actionText,
    _actionIcon,
    _actionIcon,
    _conditionToShow,
    _conditionToProgress,
    _codeOnStart,
    {},
    _codeOnComplete,
    _codeOnInterrupted,
    [],
    3,
    100,
    false,
    false
] call vn_mf_fnc_action_holdActionAdd;
