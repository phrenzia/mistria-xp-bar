// The levels overlay: all nine skills in a row at the top, each with its icon, its level and a small bar to the
// next one. Clicks go through it.

// Narrowest and widest place for one skill.
#macro XPBAR_CELL_MIN 25
#macro XPBAR_CELL_MAX 30

function xpbar_strip_step() {
    var _rt = xpbar_rt(), _hud = ANCHOR.get_menu(Menu.InfoHud), _s = _rt.strip;
    if (_s != undefined && (_hud == undefined || _s.hud != _hud || _s.box.freed || _s.box.marked_for_death)) { _s = undefined; _rt.strip = undefined; }
    if (_hud == undefined || _hud.canvas == undefined) { return; }
    if (!xpbar_cfg().show_levels) {
        if (_s != undefined) { ANCHOR.free_node(_s.box); _rt.strip = undefined; }
        return;
    }
    if (_s == undefined || _rt.tick % 6 == 0) {
        var _sp = xpbar_space(), _room = _sp.r - _sp.l - 8, _cols = _room >= 9 * XPBAR_CELL_MIN ? 9 : (_room >= 5 * XPBAR_CELL_MIN ? 5 : 3);      // one row, or two, or three
        var _cell = clamp(floor(_room / _cols), XPBAR_CELL_MIN, XPBAR_CELL_MAX), _sig = string(_cols) + "|" + string(_cell);
        if (_s != undefined && _s.sig != _sig) { ANCHOR.free_node(_s.box); _s = undefined; }
        if (_s == undefined) { _s = xpbar_strip_make(_hud, _sig, _cols, _cell); _rt.strip = _s; }
        // in the middle of the screen when it fits there, or else in the middle of the free space
        _s.x = clamp(floor((_sp.w - _s.w) / 2), _sp.l, max(_sp.l, _sp.r - _s.w));
        _s.y = xpbar_top(_s.x + _s.w);
        _s.box.set_xy(_s.x, _s.y);
        _s.goal = xpbar_clear(_s.x, _s.y, _s.x + _s.w, _s.y + _s.h);
        xpbar_strip_fill(_s);
    }
    if (_s.alpha != _s.goal) { _s.alpha = xpbar_towards(_s.alpha, _s.goal); _s.box.set_alpha(_s.alpha); }
}
function xpbar_strip_make(_hud, _sig, _cols, _cell) {
    var _l = xpbar_skills(), _n = array_length(_l), _rows = ceil(_n / _cols), _w = _cols * _cell + 8, _h = _rows * 17 + 6, _cells = [];
    var _box = ANCHOR.nine_slice(_hud.canvas)
        .set_align(Align.LeftIn, Align.TopIn)
        .set_sprite(spr_ui_generic_box_main)
        .set_size(_w, _h)
        .set_alpha(0)
        .set_label("mistria_xp_levels");
    for (var _i = 0; _i < _n; _i++) {
        var _x = 5 + (_i mod _cols) * _cell, _y = 4 + (_i div _cols) * 17, _spr = xpbar_icon(_l[_i].id);
        ANCHOR.sprite(_box).set_align(Align.LeftIn, Align.TopIn).set_xy(_x, _y + 4 - floor(sprite_get_height(_spr) / 2)).set_sprite(_spr);
        array_push(_cells, {
            skill: _l[_i].id,
            xp: -1,
            level: ANCHOR.text(_box).set_align(Align.LeftIn, Align.TopIn).set_xy(_x + sprite_get_width(_spr) + 1, _y).set_sprite_font("player_level").set_lut(COMMON_LUT, CommonLutIndex.Green),
            back: ANCHOR.nine_slice(_box).set_align(Align.LeftIn, Align.TopIn).set_xy(_x, _y + 10).set_sprite(spr_ui_hud_health_bar_white).set_size(_cell - 4, 4).set_color(make_color_rgb(196, 178, 196)),
            bar: ANCHOR.nine_slice(_box).set_align(Align.LeftIn, Align.TopIn).set_xy(_x, _y + 10).set_sprite(spr_ui_hud_health_bar_white).set_size(2, 4).set_color(xpbar_strip_color(_l[_i].col)),
        });
    }
    return { hud: _hud, box: _box, sig: _sig, w: _w, h: _h, x: 0, y: 4, alpha: 0, goal: 1, len: _cell - 4, cells: _cells };
}
function xpbar_strip_color(_col) {
    static _c = [make_color_rgb(84, 172, 72), make_color_rgb(64, 132, 208), make_color_rgb(224, 92, 148)];
    return _c[_col];
}
function xpbar_strip_fill(_s) {
    for (var _i = 0; _i < array_length(_s.cells); _i++) {
        var _c = _s.cells[_i], _xp = ARI.skill_xp[_c.skill];
        if (_c.xp == _xp) { continue; }
        _c.xp = _xp;
        var _at = xpbar_at(_c.skill, _xp), _w = floor(_at.part * _s.len);
        _c.level.set_text(string(int64(_at.level)));
        _c.bar.set_enabled(_w >= 1);
        if (_w >= 1) { _c.bar.set_size(max(2, _w), 4); }
    }
}
