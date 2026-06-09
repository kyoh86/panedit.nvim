local M = {}

---@alias panedit.winlayout.leaf vim.fn.winlayout.leaf
---@alias panedit.winlayout.branch vim.fn.winlayout.branch
---@alias panedit.winlayout.Layout panedit.winlayout.leaf|panedit.winlayout.branch

local function layout_type(layout)
  return layout and layout[1]
end

local function is_leaf(layout)
  return layout_type(layout) == "leaf"
end

local function children_of(layout)
  return layout[2]
end

local function axis_of(layout)
  return layout[1]
end

local function win_of(layout)
  return layout[2]
end

---vim.fn.winlayout() の結果をバイナリツリーに正規化
---@param layout panedit.winlayout.Layout
---@return panedit.winlayout.Layout
local function normalize_to_binary(layout)
  if is_leaf(layout) then
    return layout
  end

  local children = children_of(layout)

  if #children == 0 then
    return layout
  end
  if #children == 1 then
    return normalize_to_binary(children[1])
  end
  if #children == 2 then
    return { axis_of(layout), {
      normalize_to_binary(children[1]),
      normalize_to_binary(children[2]),
    } }
  end

  -- 3つ以上の場合は左結合で畳み込む
  local result = normalize_to_binary(children[1])
  for i = 2, #children do
    result = {
      axis_of(layout),
      {
        result,
        normalize_to_binary(children[i] --[[@as panedit.winlayout.Layout]]),
      },
    }
  end
  return result
end

---現在のタブのWindowLayoutをバイナリツリーに正規化して取得する
---@return panedit.winlayout.Layout
function M.get_layout()
  ---NOTE:「現在のタブ」が存在しないことはないため、emptyを否定できる
  return normalize_to_binary(vim.fn.winlayout() --[[@as panedit.winlayout.Layout]])
end

---@param layout panedit.winlayout.Layout
---@return panedit.LiveNode
local function to_tree(layout)
  if is_leaf(layout) then
    local winid = win_of(layout)
    local valid = vim.api.nvim_win_is_valid(winid)
    return {
      kind = "pane",
      win = winid,
      buffer = valid and vim.api.nvim_win_get_buf(winid) or nil,
      width = valid and vim.api.nvim_win_get_width(winid) or nil,
      height = valid and vim.api.nvim_win_get_height(winid) or nil,
    }
  end

  local children = children_of(layout)
  return {
    kind = axis_of(layout),
    first = to_tree(children[1]),
    second = to_tree(children[2]),
  }
end

---現在のタブのWindowLayoutをライブツリーに変換して取得する
---@param layout? panedit.winlayout.Layout
---@return panedit.LiveNode
function M.get_tree(layout)
  return to_tree(layout or M.get_layout())
end

---@param layout panedit.winlayout.Layout
---@param win integer
---@param path panedit.Path
---@return panedit.Path
local function get_path(layout, win, path)
  if is_leaf(layout) then
    if win_of(layout) == win then
      return path
    else
      return {}
    end
  end
  local children = children_of(layout)
  if #children == 0 then
    if win_of(layout) == win then
      return path
    else
      return {}
    end
  end
  if #children == 1 then
    return get_path(children[1], win, require("panedit.core.path").child(path, 1))
  end
  if #children == 2 then
    local first = get_path(children[1], win, require("panedit.core.path").child(path, 1))
    if #first > 0 then
      return first
    end
    local second = get_path(children[2], win, require("panedit.core.path").child(path, 2))
    if #second > 0 then
      return second
    end
    return {}
  end
  return {}
end

---@param layout panedit.winlayout.Layout
---@param win integer
---@return panedit.Path
function M.get_path(layout, win)
  return get_path(layout, win, {})
end

---@param layout panedit.winlayout.Layout
---@param path panedit.Path
---@return integer
function M.at(layout, path)
  if layout[1] == "leaf" then
    return layout[2] --[[@as integer]]
  end
  if #path == 0 then
    return -1
  end

  local children = layout[2]
  local pathlib = require("panedit.core.path")
  local root, next = pathlib.digg(path)
  if root == 1 then
    return M.at(children[1], next)
  end
  if root == 2 then
    return M.at(children[2], next)
  end
  return -1
end

return M
