// The bar that drops in at the top when you gain XP. More XP for the same skill joins the bar that's already there.
// It hangs off the game's own HUD, so it hides with it and waits: nothing is missed while a window is open.

// Narrowest box; long skill names make it wider.
#macro XPBAR_W 112
#macro XPBAR_H 42

function xpbar_pop_add(_skill, _from, _gain) {
    var _rt = xpbar_rt(), _l = _rt.pops;
    for (var _i = 0; _i < array_length(_l); _i++) {
        if (_l[_i].skill == _skill && _l[_i].left > 0) {
            _l[_i].gain += _gain;
            _l[_i].left = XPBAR_STAY;
            var _w = xpbar_pop_w(_skill, _l[_i].gain);
            if (_w > _l[_i].w) { _l[_i].w = _w; xpbar_pop_free(_l[_i]); }      // a longer number: make it anew, a bit wider
            return;
        }
    }
    // two at a time, one below the levels overlay: the oldest makes room
    while (array_length(_l) >= (xpbar_cfg().show_levels ? 1 : 2)) { xpbar_pop_free(_l[0]); array_delete(_l, 0, 1); }
    array_push(_l, { skill: _skill, w: xpbar_pop_w(_skill, _gain), shown: _from, gain: _gain, left: XPBAR_STAY, alpha: 0, y: undefined, hud: undefined, n: undefined, sig: "" });
}
function xpbar_pop_free(_p) {
    if (_p.n != undefined && !_p.n.box.freed) { ANCHOR.free_node(_p.n.box); }
    _p.n = undefined;
}
function xpbar_pops_step() {
    var _rt = xpbar_rt(), _hud = ANCHOR.get_menu(Menu.InfoHud), _l = _rt.pops;
    if (array_length(_l) == 0 || _hud == undefined || _hud.canvas == undefined || game_paused() || !HUD_TARGET) { return; }
    var _y = xpbar_top(xpbar_pop_x(0, _l[0].w) + _l[0].w), _x;
    if (array_length(_l) > 1) { _y = max(_y, xpbar_top(xpbar_pop_x(0, _l[1].w) + _l[1].w)); }
    if (_rt.strip != undefined) { _y = _rt.strip.y + _rt.strip.h + 2; }
    for (var _i = 0; _i < array_length(_l); _i++) {
        var _p = _l[_i];
        if (_i > 0 && !xpbar_pop_fits(_y + XPBAR_H, _p.w)) {         // no room for a second one: it comes when the first has gone
            xpbar_pop_free(_p);
            _p.alpha = 0;
            _p.y = undefined;
            continue;
        }
        if (_p.n != undefined && (_p.hud != _hud || _p.n.box.freed || _p.n.box.marked_for_death)) { _p.n = undefined; }
        if (_p.n == undefined) { _p.hud = _hud; _p.n = xpbar_pop_make(_hud, _p); _p.sig = ""; }
        _p.y ??= _y - 12;
        _p.y += clamp(_y - _p.y, -2, 2);
        _x = xpbar_pop_x(_y + XPBAR_H, _p.w);
        _p.n.box.set_xy(_x, round(_p.y));

        // the bar fills up in about half a second, over the end of a level if need be
        var _to = ARI.skill_xp[_p.skill];
        if (_p.shown != _to) { _p.shown = abs(_to - _p.shown) < 0.5 ? _to : lerp(_p.shown, _to, 0.12); }
        xpbar_pop_text(_p, xpbar_at(_p.skill, _p.shown), _to);

        _p.left--;
        var _goal = _p.left <= 0 ? 0 : (_rt.tick % 6 == 0 || _p[$ "goal"] == undefined ? xpbar_clear(_x, _y, _x + _p.w, _y + XPBAR_H) : _p.goal);
        _p.goal = _goal;
        _p.alpha = xpbar_towards(_p.alpha, _goal);
        _p.n.box.set_alpha(_p.alpha);
        _y += XPBAR_H + 2;
    }
    for (var _i = array_length(_l) - 1; _i >= 0; _i--) { if (_l[_i].left <= 0 && _l[_i].alpha <= 0) { xpbar_pop_free(_l[_i]); array_delete(_l, _i, 1); } }
}
// In the middle, but clear of my other mods: the guide's panel on the right, and the Spotter's list on the left.
function xpbar_pop_x(_bottom, _width) {
    var _w = ANCHOR.screen_canvas_size.x, _x = floor((_w - _width) / 2), _s = global[$ "__spotter"], _p = _s == undefined ? undefined : _s[$ "panel"];
    if (_p != undefined && _bottom > 70) { _x = max(_x, _p.w + 2); }
    return max(0, min(_x, xpbar_guide_left(_bottom) - _width));
}
// Where the guide's panel starts. It's wider when its text is long, and only counts for what reaches down to it.
function xpbar_guide_left(_bottom) {
    var _w = ANCHOR.screen_canvas_size.x, _g = global[$ "__mag"], _p = _g == undefined ? undefined : _g[$ "panel"];
    return _w - (_p != undefined && _bottom > 68 ? max(148, _p.w + 2) : 148);
}
function xpbar_pop_fits(_bottom, _width) {
    var _s = global[$ "__spotter"], _p = _s == undefined ? undefined : _s[$ "panel"];
    return _bottom <= 72 || xpbar_guide_left(_bottom) - (_p == undefined ? 0 : _p.w + 2) >= _width;
}
// Icon, name, level and room for "+999", or more when you get that much at once.
function xpbar_pop_w(_skill, _gain) {
    draw_set_font(ANCHOR.get_text_font());
    return max(XPBAR_W, 15 + sprite_get_width(xpbar_icon(_skill)) + string_width(xpbar_name(_skill)) + sprite_font_width("60", "player_level") + 4 + sprite_font_width("+" + (_gain < 999.5 ? "999" : string(int64(round(_gain)))), "player_level") + 8);
}
function xpbar_pop_make(_hud, _p) {
    static _bars = [spr_ui_journal_skill_progress_bar_green, spr_ui_journal_skill_progress_bar_blue, spr_ui_journal_skill_progress_bar_pink];
    var _box = ANCHOR.nine_slice(_hud.canvas)
        .set_align(Align.LeftIn, Align.TopIn)
        .set_sprite(spr_ui_generic_box_main)
        .set_size(_p.w, XPBAR_H)
        .set_alpha(0)
        .set_label("mistria_xp_bar");
    var _spr = xpbar_icon(_p.skill), _iw = sprite_get_width(_spr), _name = xpbar_name(_p.skill);
    ANCHOR.sprite(_box).set_align(Align.LeftIn, Align.TopIn).set_xy(8, 10 - floor(sprite_get_height(_spr) / 2)).set_sprite(_spr);
    ANCHOR.text(_box).set_align(Align.LeftIn, Align.TopIn).set_xy(11 + _iw, 3).set_text(_name).set_lut(COMMON_LUT, CommonLutIndex.Blue);
    draw_set_font(ANCHOR.get_text_font());
    return {
        box: _box,
        level: ANCHOR.text(_box).set_align(Align.LeftIn, Align.TopIn).set_xy(15 + _iw + string_width(_name), 6).set_sprite_font("player_level").set_lut(COMMON_LUT, CommonLutIndex.Green),
        gain: ANCHOR.text(_box).set_align(Align.RightIn, Align.TopIn).set_xy(-8, 6).set_sprite_font("player_level").set_lut(COMMON_LUT, CommonLutIndex.Green),
        bar: ANCHOR.sprite(_box).set_align(Align.LeftIn, Align.TopIn).set_xy(floor((_p.w - 96) / 2), 18).set_sprite(_bars[xpbar_col(_p.skill)]).set_speed(0),
        rest: ANCHOR.text(_box).set_align(Align.Center, Align.TopIn).set_y(26).set_lut(COMMON_LUT, CommonLutIndex.Standard),
    };
}
function xpbar_pop_text(_p, _at, _to) {
    var _now = xpbar_at(_p.skill, _to), _frame = min(94, floor(_at.part * 95)), _s = string(_frame) + "|" + string(_at.level) + "|" + string(_p.gain) + "|" + string(_now.left);
    if (_s == _p.sig) { return; }
    _p.sig = _s;
    _p.n.bar.set_index(_frame);
    _p.n.level.set_text(string(int64(_at.level)));
    _p.n.gain.set_text("+" + string(int64(round(_p.gain))));
    _p.n.rest.set_text(_now.left == 0 ? "Highest level" : string(int64(_now.left)) + " XP to level " + string(int64(_now.level + 1)));
}
