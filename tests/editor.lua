-- Run from the repository root: nvim --headless -u NONE -i NONE -l tests/editor.lua
local child = vim.fn.jobstart({ vim.v.progpath, "--embed", "--headless", "-u", "NONE", "-i", "NONE", "-n" }, { rpc = true })
local function rpc(method, ...)
  return vim.rpcrequest(child, method, ...)
end
local function keys(input)
  rpc("nvim_input", input)
end
local function check(label, predicate)
  assert(vim.wait(2000, predicate, 10), label)
end
local function current()
  return rpc("nvim_get_current_win")
end
local function panes()
  return rpc("nvim_exec_lua", "return require('panedit.tree').leaves(require('panedit.core.window').get_tree())", {})
end
local function overlay()
  return rpc("nvim_win_get_config", current()).relative ~= ""
end

local ok, err = xpcall(function()
  rpc(
    "nvim_exec_lua",
    [=[
    vim.opt.rtp:prepend(vim.fn.getcwd())
    vim.cmd("set lines=60 columns=150 splitbelow splitright hidden timeoutlen=1000")
    vim.keymap.set("n", "u", function() vim.g.original_u = true end)
    require("panedit").setup()
    vim.cmd("vnew")
    vim.keymap.set("n", "]]", function() vim.g.original_jump = true end, { buffer = 0 })
  ]=],
    {}
  )
  local right = current()
  local width = rpc("nvim_win_get_width", right)
  keys("<C-w><C-w>u]]]")
  check("every ] should resize the original pane", function()
    return overlay() and rpc("nvim_win_get_width", right) == width + 15
  end)
  keys("[[[")
  check("every [ should move the divider back", function()
    return overlay() and rpc("nvim_win_get_width", right) == width
  end)
  keys("q")
  check("q should return to the pane at its original width", function()
    return current() == right and rpc("nvim_win_get_width", right) == width
  end)
  assert(rpc("nvim_eval", "exists('g:original_jump') || exists('g:original_u')") == 0)
  keys("]]u")
  check("the original local and global maps should still run", function()
    return rpc("nvim_eval", "exists('g:original_jump') && exists('g:original_u')") == 1
  end)

  keys("<C-w><C-w>s")
  check("split should keep input in the overlay", function()
    return overlay() and #panes() == 3
  end)
  local bottom = panes()[3]
  local height = rpc("nvim_win_get_height", bottom)
  keys("u]]")
  check("two ] keys should also move a horizontal divider", function()
    return rpc("nvim_win_get_height", bottom) == height + 10
  end)
  keys("<Esc>")
  check("Esc should focus the newly split pane", function()
    return current() == bottom
  end)

  keys("<C-w><C-w>ufrt")
  check("structural actions should keep the overlay focused", overlay)
  keys("1oq")
  check("sibling selection and quit should release the overlay", function()
    return not overlay() and #rpc("nvim_tabpage_list_wins", 0) == 3
  end)
  keys("<C-w><C-w>")
  check("re-enter", overlay)
  rpc("nvim_command", "tabnew")
  check("leaving the tab should clean up its overlay", function()
    return #rpc("nvim_list_wins") == 4
  end)
  assert(rpc("nvim_eval", "v:errmsg") == "")
end, debug.traceback)
vim.fn.jobstop(child)
assert(ok, err)
print("PASS: repeated resizing, mapping isolation, selection, split, rotation and cleanup")
