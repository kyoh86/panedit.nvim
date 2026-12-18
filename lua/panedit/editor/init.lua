local Actions = require("panedit.editor.actions")
local window = require("panedit.core.window")
local tree = require("panedit.tree")
local view = require("panedit.editor.view")

-- panedit editor mode
--
-- Usage:
--   require("panedit.editor").setup()
--
-- Keys in the mode:
--   h/j/k/l     focus/select neighbor leaf
--   u           select parent subtree
--   1 / 2       select child[1] / child[2]
--   o           select sibling subtree
--   .           select focused leaf
--   f           flip selected subtree children
--   r           rotate selected subtree axis
--   t           toggle selected subtree axis
--   [ / ]       grow child[1] / child[2]
--   v           split selected/focused leaf vertically
--   s           split selected/focused leaf horizontally
--   <Esc>       leave mode
--   q / <C-c>   leave mode

local state = {
  active = false,
  selected_path = {},
  floats = {},
  buffer = nil,
  focus = nil,
  drawing = false,
  draw_pending = false,
}

local config = {
  enter_key = "<C-w><C-w>",
  resize_step = 5,
}

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = "panedit" })
end

---@return panedit.LiveNode
local function selected_node()
  return tree.node_at(window.get_tree(), state.selected_path)
end

---@return string
local function selected_text()
  local node = selected_node()
  if not node then
    return "<none>"
  end
  return tree.compact(node) .. " path=[" .. table.concat(state.selected_path, ",") .. "]"
end

local function draw()
  if not state.active or state.drawing then
    return
  end
  state.drawing = true
  view.ensure_highlights()
  local layout = window.get_tree()
  local node = tree.node_at(layout, state.selected_path)
  view.open_selection(state, node)

  vim.api.nvim_echo({ { "panedit: " .. selected_text(), "ModeMsg" } }, false, {})
  state.drawing = false
end

local function schedule_draw()
  if not state.active or state.draw_pending then
    return
  end
  state.draw_pending = true
  vim.schedule(function()
    state.draw_pending = false
    if vim.api.nvim_get_current_buf() == state.buffer then
      draw()
    end
  end)
end

local actions = Actions.new({
  state = state,
  config = config,
  draw = draw,
  notify = notify,
})

local function leave(restore_focus)
  state.active = false
  if restore_focus and vim.api.nvim_win_is_valid(state.focus) then
    vim.api.nvim_set_current_win(state.focus)
  end
  view.close_floats(state)
  if vim.api.nvim_buf_is_valid(state.buffer) then
    vim.api.nvim_buf_delete(state.buffer, { force = true })
  end
  state.buffer, state.focus = nil, nil
  vim.api.nvim_echo({ { "panedit: leave", "ModeMsg" } }, false, {})
end

local function quit()
  leave(true)
end

local mode_maps = {
  { "u", actions.select_parent },
  {
    "1",
    function()
      actions.select_child(1)
    end,
  },
  {
    "2",
    function()
      actions.select_child(2)
    end,
  },
  { "o", actions.select_sibling },
  { ".", actions.select_focus },
  { "f", actions.flip_selected },
  { "r", actions.rotate_selected },
  { "t", actions.toggle_selected },
  {
    "[",
    function()
      actions.grow_child(1)
    end,
  },
  {
    "]",
    function()
      actions.grow_child(2)
    end,
  },
  {
    "v",
    function()
      actions.split_selected("v")
    end,
  },
  {
    "s",
    function()
      actions.split_selected("s")
    end,
  },
  { "<Esc>", quit },
  { "q", quit },
  { "<C-c>", quit },
}

local function enter()
  if state.active then
    return
  end
  state.focus = vim.api.nvim_get_current_win()
  state.selected_path = tree.path_of_win(window.get_tree(), state.focus)
  state.buffer = vim.api.nvim_create_buf(false, true)
  vim.bo[state.buffer].modifiable = false
  for _, item in ipairs(mode_maps) do
    vim.keymap.set("n", item[1], item[2], {
      buffer = state.buffer,
      nowait = true,
      silent = true,
      desc = "panedit " .. item[1],
    })
  end
  -- Structural edits can briefly focus a real pane before draw() refocuses the overlay.
  vim.api.nvim_create_autocmd("BufLeave", {
    buffer = state.buffer,
    callback = vim.schedule_wrap(function(ev)
      if state.buffer == ev.buf and vim.api.nvim_get_current_buf() ~= ev.buf then
        leave(false)
      end
    end),
  })
  state.active = true
  draw()
end

local M = {}

function M.setup(cfg)
  if cfg then
    config = vim.tbl_deep_extend("force", config, cfg)
  end

  view.ensure_highlights()

  vim.keymap.set("n", config.enter_key, function()
    enter()
  end, { desc = "enter panedit mode" })

  local group = vim.api.nvim_create_augroup("panedit", { clear = true })
  vim.api.nvim_create_autocmd("WinResized", {
    group = group,
    callback = function()
      schedule_draw()
    end,
  })
end

return M
