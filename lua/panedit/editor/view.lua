local tree = require("panedit.tree")

local M = {}

---@param state {floats: table<integer, integer>}
function M.close_floats(state)
  for _, win in pairs(state.floats) do
    if vim.api.nvim_win_is_valid(win) then
      pcall(vim.api.nvim_win_close, win, true)
    end
  end
  state.floats = {}
end

function M.ensure_highlights()
  vim.api.nvim_set_hl(0, "PaneditFirstFill", { bg = "#c2c2f2" })
  vim.api.nvim_set_hl(0, "PaneditSecondFill", { bg = "#dadaf7" })
end

---@param a? panedit.Rect
---@param b? panedit.Rect
---@return panedit.Rect|nil
local function union_rect(a, b)
  if not a then
    return b
  end
  if not b then
    return a
  end
  local row = math.min(a.row, b.row)
  local col = math.min(a.col, b.col)
  local bottom = math.max(a.row + a.height, b.row + b.height)
  local right = math.max(a.col + a.width, b.col + b.width)
  return {
    row = row,
    col = col,
    width = right - col,
    height = bottom - row,
  }
end

---@param win integer
---@return panedit.Rect|nil
local function win_rect(win)
  if not vim.api.nvim_win_is_valid(win) then
    return nil
  end
  local pos = vim.api.nvim_win_get_position(win)
  local width = vim.api.nvim_win_get_width(win)
  local height = vim.api.nvim_win_get_height(win)
  return {
    row = pos[1],
    col = pos[2],
    width = width,
    height = height,
  }
end

---@param node panedit.LiveNode
---@return panedit.Rect|nil
function M.node_rect(node)
  local rect = nil
  for _, win in ipairs(tree.leaves(node)) do
    rect = union_rect(rect, win_rect(win))
  end
  return rect
end

local function show_pane(state, pane, hl)
  local rect = assert(win_rect(pane))
  local cfg = {
    relative = "editor",
    row = rect.row,
    col = rect.col,
    width = rect.width,
    height = rect.height,
    focusable = pane == state.focus,
    zindex = 190,
  }
  local win = state.floats[pane]
  if win and vim.api.nvim_win_is_valid(win) then
    vim.api.nvim_win_set_config(win, cfg)
  else
    cfg.style = "minimal"
    cfg.noautocmd = true
    win = vim.api.nvim_open_win(state.buffer, false, cfg)
    state.floats[pane] = win
    vim.wo[win].winblend = 50
    vim.wo[win].fillchars = "eob: "
  end
  vim.wo[win].winhighlight = "Normal:" .. hl .. ",NormalNC:" .. hl .. ",EndOfBuffer:" .. hl
end

---@param node panedit.LiveNode
function M.open_selection(state, node)
  local highlights = {}
  if tree.is_leaf(node) then
    highlights[node.win] = "PaneditFirstFill"
  else
    for _, win in ipairs(tree.leaves(node.first)) do
      highlights[win] = "PaneditFirstFill"
    end
    for _, win in ipairs(tree.leaves(node.second)) do
      highlights[win] = "PaneditSecondFill"
    end
  end
  if not highlights[state.focus] then
    state.focus = tree.first_win(node)
  end
  for pane, hl in pairs(highlights) do
    show_pane(state, pane, hl)
  end
  vim.api.nvim_set_current_win(state.floats[state.focus])
  for pane, win in pairs(state.floats) do
    if not highlights[pane] then
      if vim.api.nvim_win_is_valid(win) then
        vim.api.nvim_win_close(win, true)
      end
      state.floats[pane] = nil
    end
  end
end

return M
