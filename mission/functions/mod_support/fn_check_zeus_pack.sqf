private _hasPack = isClass (configFile >> "CfgPatches" >> "zen_main") && {isClass (configFile >> "CfgPatches" >> "cba_main")};
private _isLocalHost = isServer && {hasInterface} && {!isDedicated};

if (hasInterface && {!isNull player}) then {
    player setVariable ["hasZeusPack", _hasPack, false];
};

if (!_hasPack && {hasInterface} && {!_isLocalHost}) then {
    // Client initialization can wait for replication; respawn event handlers cannot suspend.
    if (isNil "curatorUIDs" && {canSuspend}) then {
        private _timeout = diag_tickTime + 15;
        waitUntil {
            uiSleep 0.1;
            !isNil "curatorUIDs" || {diag_tickTime > _timeout}
        };
    };

    if (isNil "curatorUIDs") then {
        diag_log "[CURATOR] WARNING: Curator whitelist unavailable when checking Zeus mods.";
    } else {
        if ([player] call para_g_fnc_db_check_curator) then {
            private _img = "<img size='6' image='custom\patches\duty_officer.paa' align='center'/>";
            private _text = "<br/><t color='#ff0000' size='3' shadow='1' shadowColor='#000000' align='center'>Warning!</t><br/>You must have the Bro-Nation Zeus Pack and CBA_A3 enabled to have curation access.<br/>";
            hint parseText (_img + _text);
        };
    };
};

// The return value permits local hosts without changing the recorded mod status.
_hasPack || {_isLocalHost}