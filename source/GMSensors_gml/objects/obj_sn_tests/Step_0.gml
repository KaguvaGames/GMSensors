if (done) exit;
if (step_index >= array_length(steps))
{
    done = true;
    log("RESULT " + string(passed) + " passed, " + string(failed) + " failed, " + string(skipped) + " skipped in "
        + string_format((current_time - started_at) / 1000, 1, 1) + " s");
    if (GMSN_AUTOTEST && (os_type == os_windows || os_type == os_macosx || os_type == os_linux) && os_browser == browser_not_a_browser)
        game_end();
    exit;
}
var _finished = steps[step_index]();
step_frames++;
if (_finished)
{
    step_index++;
    step_frames = 0;
    step_state = {};
}
