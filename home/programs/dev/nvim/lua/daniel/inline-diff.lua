-- Toggle a unified diff against HEAD inside the current buffer, drawn with
-- diffview-plus' inline renderer. The buffer stays editable.
--
-- `diffview.scene.inline_diff` is internal to diffview-plus, so check this file
-- after bumping the plugin.
local M = {}

local api = vim.api
local group = api.nvim_create_augroup("daniel_inline_diff", { clear = true })

-- bufnr -> { base = string[], timer = uv_timer }
local state = {}

local function notify(msg, level)
    vim.notify("Inline diff: " .. msg, level or vim.log.levels.INFO)
end

local function git(dir, ...)
    local res = vim.system({ "git", "-C", dir, ... }):wait()
    return res.code == 0, res.stdout or "", vim.trim(res.stderr or "")
end

-- Lines of the buffer's file at HEAD. Empty for files that are new since HEAD,
-- nil (plus a reason) if it can't be determined.
local function head_lines(buf)
    local path = vim.uv.fs_realpath(api.nvim_buf_get_name(buf))
    if not path then
        return nil, "file is not on disk"
    end
    local dir, name = vim.fs.dirname(path), vim.fs.basename(path)
    if not git(dir, "rev-parse", "--show-toplevel") then
        return nil, "not in a git repository"
    end

    local rev = "HEAD:./" .. name
    if not git(dir, "cat-file", "-e", rev) then
        return {}
    end
    local ok, text, err = git(dir, "cat-file", "--filters", rev)
    if not ok then
        return nil, err
    end

    local lines = vim.split(text, "\n", { plain = true })
    if lines[#lines] == "" then
        lines[#lines] = nil
    end
    if vim.bo[buf].fileformat == "dos" then
        for i, line in ipairs(lines) do
            lines[i] = line:gsub("\r$", "")
        end
    end
    return lines
end

local function in_diffview()
    return require("diffview.lib").get_current_view() ~= nil
end

local function render(buf)
    if not (state[buf] and api.nvim_buf_is_loaded(buf)) or in_diffview() then
        return
    end
    local inline = require("diffview.scene.inline_diff")
    local lines = api.nvim_buf_get_lines(buf, 0, -1, false)
    inline.render(buf, state[buf].base, lines, { style = "unified" })
    -- The renderer's namespace is scoped per window, so it has to be attached
    -- to every window that shows the buffer.
    for _, win in ipairs(vim.fn.win_findbuf(buf)) do
        inline.attach_to_window(buf, win)
    end
end

local function jump(buf, forward)
    local inline = require("diffview.scene.inline_diff")
    local row = api.nvim_win_get_cursor(0)[1] - 1
    local target
    if forward then
        target = inline.next_hunk_row(buf, row)
    else
        target = inline.prev_hunk_row(buf, row)
    end
    if target then
        vim.cmd("normal! m'")
        api.nvim_win_set_cursor(0, { target + 1, 0 })
    end
end

local function disable(buf)
    if not state[buf] then
        return
    end
    state[buf].timer:close()
    state[buf] = nil
    api.nvim_clear_autocmds({ group = group, buffer = buf })
    if api.nvim_buf_is_valid(buf) then
        pcall(vim.keymap.del, "n", "]c", { buffer = buf })
        pcall(vim.keymap.del, "n", "[c", { buffer = buf })
        require("diffview.scene.inline_diff").detach(buf)
    end
end

local function enable(buf)
    local base, err = head_lines(buf)
    if not base then
        return notify(err, vim.log.levels.WARN)
    end
    if vim.deep_equal(base, api.nvim_buf_get_lines(buf, 0, -1, false)) then
        return notify("no changes since HEAD")
    end

    require("diffview").init() -- defines the Diffview highlight groups
    state[buf] = { base = base, timer = assert(vim.uv.new_timer()) }

    local function on(events, callback)
        api.nvim_create_autocmd(events, { group = group, buffer = buf, callback = callback })
    end
    -- BufEnter also redraws after Diffview has cleared a buffer it shared.
    on({ "TextChanged", "InsertLeave", "BufEnter", "BufWinEnter" }, function()
        vim.schedule(function() render(buf) end)
    end)
    on("TextChangedI", function()
        state[buf].timer:start(150, 0, vim.schedule_wrap(function() render(buf) end))
    end)
    -- HEAD may have moved (commit, checkout) since the diff was turned on.
    on({ "BufWritePost", "FocusGained" }, function()
        local new_base = head_lines(buf)
        if new_base then
            state[buf].base = new_base
            render(buf)
        end
    end)
    on({ "BufUnload", "BufWipeout" }, function() disable(buf) end)

    vim.keymap.set("n", "]c", function() jump(buf, true) end, { buffer = buf, desc = "Inline diff: next change" })
    vim.keymap.set("n", "[c", function() jump(buf, false) end, { buffer = buf, desc = "Inline diff: previous change" })
    render(buf)
end

function M.toggle()
    local buf = api.nvim_get_current_buf()
    if in_diffview() then
        return notify("already in a Diffview tab")
    end
    if state[buf] then
        disable(buf)
    elseif vim.bo[buf].buftype ~= "" or api.nvim_buf_get_name(buf) == "" then
        notify("not a file buffer", vim.log.levels.WARN)
    else
        enable(buf)
    end
end

return M
