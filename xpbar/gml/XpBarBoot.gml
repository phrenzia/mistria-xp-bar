// Mistria XP Bar - boot. Only declarations and registrations run here; the game is still loading.

#macro XPBAR_VERSION "0.1.0"
#macro XPBAR_NAME "xpbar"
// Frames a bar stays after the last XP for that skill.
#macro XPBAR_STAY 210

function xpbar_register_callbacks() {
    var _rt = xpbar_rt();
    if (_rt.registered) { return; }
    _rt.registered = true;
    mmapi_on("save.game_loaded", xpbar_reset);
    mmapi_on("game.title_entered", xpbar_reset);
    mmapi_register(xpbar_tick);
}

mmapi_mod_declare(XPBAR_NAME, XPBAR_VERSION);
xpbar_register_callbacks();
