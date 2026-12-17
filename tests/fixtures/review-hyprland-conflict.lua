-- Deliberately model a user-owned bind with no Lua handle in the project.
dofile(os.getenv("AH_REVIEW_REPO") .. "/tests/fixtures/review-hyprland.lua")
local marker = os.getenv("AH_REVIEW_RUNTIME") .. "/external-super-tab-ran"
assert(marker:match("^/tmp/ah%-review%.[%w]+/[a-z%-]+$"), "Unsafe negative-test marker path")
hl.bind("SUPER + TAB", hl.dsp.exec_cmd("touch " .. marker),
    { description = "External legacy Super+Tab" })
