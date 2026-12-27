// Watches the nine skills' XP and shows it. It only reads: how much XP you get, and when, is the game's own.

function xpbar_rt() {
    if (global[$ "__xpbar"] == undefined) {
        global.__xpbar = {
            registered: false,
            hotkeys: false,
            cfg: undefined,
            tick: 0,
            known: undefined,      // skill -> XP at the last look
            pops: [],              // bars on screen, see XpBarPop
            strip: undefined,      // the levels overlay, see XpBarStrip
        };
    }
    return global.__xpbar;
}
function xpbar_reset(_ctx) {
    var _rt = xpbar_rt();
    _rt.known = undefined;
    _rt.pops = [];
    _rt.strip = undefined;
}

// Settings live in mod_data/xpbar/xpbar.json
function xpbar_cfg() {
    var _rt = xpbar_rt();
    if (_rt.cfg != undefined) { return _rt.cfg; }
    var _src = mmapi_config_read_valid(XPBAR_NAME, 1), _k = _src[$ "key"];
    _rt.cfg = {
        key: (is_string(_k) && mmapi_hotkey_binding_from_name(_k) != undefined) ? _k : "F8",
        show_levels: mmapi_config_bool(_src, "show_levels", false),
        show_bar: mmapi_config_bool(_src, "show_bar", true),
    };
    mmapi_config_write(XPBAR_NAME, 1, _rt.cfg);
    return _rt.cfg;
}

// ---- skills ----
// In the order of the journal's own skill list, with its three colours.
function xpbar_skills() {
    static _l = [
        { id: Skill.Farming, col: 0 }, { id: Skill.Fishing, col: 0 }, { id: Skill.Ranching, col: 0 },
        { id: Skill.Mining, col: 1 }, { id: Skill.Combat, col: 1 }, { id: Skill.Archaeology, col: 1 },
        { id: Skill.Cooking, col: 2 }, { id: Skill.Blacksmithing, col: 2 }, { id: Skill.Woodcrafting, col: 2 },
    ];
    return _l;
}
function xpbar_col(_skill) {
    var _l = xpbar_skills();
    for (var _i = 0; _i < array_length(_l); _i++) { if (_l[_i].id == _skill) { return _l[_i].col; } }
    return 0;
}
function xpbar_icon(_skill) { return string_to_asset(fiddle_get("skills/" + skill_to_string(_skill) + "/sprite")); }
function xpbar_name(_skill) {
    var _s = skill_to_string(_skill);
    return string_upper(string_copy(_s, 1, 1)) + string_copy(_s, 2, string_length(_s) - 1);
}
// Where an amount of XP stands: { level, part (0 to 1), left (XP to the next level) }
function xpbar_at(_skill, _xp) {
    var _level = skill_xp_to_level(_skill, _xp);
    if (_level >= MAX_SKILL_LEVEL) { return { level: MAX_SKILL_LEVEL, part: 1, left: 0 }; }
    var _from = skill_level_cost(_skill, _level), _to = skill_level_cost(_skill, _level + 1);
    return { level: _level, part: clamp((_xp - _from) / (_to - _from), 0, 1), left: max(1, ceil(_to - _xp)) };
}

// ---- every frame ----
function xpbar_in_world() {
    return instance_exists(Game) && instance_exists(obj_ari) && is_world_room(room()) && ARI != undefined && ARI.skill_xp != undefined;
}
function xpbar_tick() {
    var _rt = xpbar_rt();
    _rt.tick++;
    if (!_rt.hotkeys) {
        _rt.hotkeys = true;
        var _b = mmapi_hotkey_binding_from_name(xpbar_cfg().key);
        if (_b != undefined) { mmapi_hotkey_register_binding(_b, xpbar_key); }
    }
    if (!xpbar_in_world()) { return; }
    xpbar_watch();
    xpbar_strip_step();
    xpbar_pops_step();
}
function xpbar_watch() {
    var _rt = xpbar_rt(), _xp = ARI.skill_xp;
    if (_rt.known == undefined) {
        _rt.known = array_create(Skill.LEN, 0);
        for (var _i = 0; _i < Skill.LEN; _i++) { _rt.known[_i] = _xp[_i]; }
        return;
    }
    for (var _i = 0; _i < Skill.LEN; _i++) {
        var _d = _xp[_i] - _rt.known[_i];
        if (_d == 0) { continue; }
        if (_d > 0 && xpbar_cfg().show_bar) { xpbar_pop_add(_i, _rt.known[_i], _d); }
        _rt.known[_i] = _xp[_i];
    }
}
function xpbar_key() {
    if (!xpbar_in_world() || game_paused()) { return; }
    var _c = xpbar_cfg();
    _c.show_levels = !_c.show_levels;
    mmapi_config_write(XPBAR_NAME, 1, _c);
    TANGO.play("SoundEffects/UI/UIClick");
}

// ---- the free space at the top ----
// Between the health bar on the left and the clock on the right, and below the Time Pause mod's sign when that's in the way.
function xpbar_space() {
    var _w = ANCHOR.screen_canvas_size.x, _v = ANCHOR.get_menu(Menu.Vitals), _l = 74;
    if (_v != undefined && _v[$ "stamina_bar_backplate"] != undefined) { _l = 18 + max(_v.health_bar_backplate.get_width(), _v.stamina_bar_backplate.get_width()); }
    return { l: _l, r: _w - 110, w: _w };
}
function xpbar_top(_right) {
    var _tp = global[$ "__timepause"], _s = _tp == undefined ? undefined : _tp[$ "sign"];
    if (_s != undefined && !_s.box.freed && _right > ANCHOR.screen_canvas_size.x - 114 - _s.box.get_width()) { return 30; }
    return 4;
}
// 1, or less when you or a speech bubble are behind it.
function xpbar_clear(_l, _t, _r, _b) {
    if (xpbar_behind(obj_ari.x, obj_ari.y - 14, _l, _t, _r, _b, 12)) { return 0.25; }
    for (var _i = 0, _n = ACTIVE_BARKS.count(); _i < _n; _i++) {
        var _s = ACTIVE_BARKS.get(_i);
        if (_s.is_barking() && instance_exists(_s.owner) && xpbar_behind(_s.owner.x, _s.owner.y - 40, _l, _t, _r, _b, 18)) { return 0; }
    }
    return 1;
}
function xpbar_behind(_wx, _wy, _l, _t, _r, _b, _pad) {
    var _x = _wx - CAMERA.left(), _y = _wy - CAMERA.top();
    return _x > _l - _pad && _x < _r + _pad && _y > _t - _pad && _y < _b + _pad;
}
function xpbar_towards(_a, _goal) { return _goal > _a ? min(_goal, _a + 0.1) : max(_goal, _a - 0.1); }
