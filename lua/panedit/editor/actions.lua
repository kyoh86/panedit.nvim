local path = require("panedit.core.path")
local window = require("panedit.core.window")
local tree = require("panedit.tree")

local M = {}

---@param ctx panedit.EditorContext
---@return table
function M.new(ctx)
  local state = ctx.state
  local config = ctx.config

  ---@return panedit.LiveNode
  local function selected_node()
    return tree.node_at(window.get_tree(), state.selected_path)
  end

  local function rebuild_layout(node, cur_path)
    local core = require("panedit.core")
    local layout = tree.to_layout_node(node)
    local cur = cur_path or {}
    vim.api.nvim_set_current_win(state.focus)
    core.apply({ root = layout, cur = cur })
    state.focus = vim.api.nvim_get_current_win()
  end

  local actions = {}

  function actions.select_parent()
    if #state.selected_path > 0 then
      state.selected_path = path.parent(state.selected_path)
    end
    ctx.draw()
  end

  function actions.select_child(index)
    local n = selected_node()
    if n and not tree.is_leaf(n) then
      local child
      if index == 1 then
        child = n.first
      elseif index == 2 then
        child = n.second
      end
      if child then
        table.insert(state.selected_path, index)
        local win = tree.first_win(tree.node_at(window.get_tree(), state.selected_path))
        if vim.api.nvim_win_is_valid(win) then
          state.focus = win
        end
      end
    end
    ctx.draw()
  end

  function actions.select_sibling()
    if #state.selected_path > 0 then
      state.selected_path = path.sibling(state.selected_path)
      local win = tree.first_win(selected_node())
      if vim.api.nvim_win_is_valid(win) then
        state.focus = win
      end
    end
    ctx.draw()
  end

  function actions.select_focus()
    state.selected_path = tree.path_of_win(window.get_tree(), state.focus)
    ctx.draw()
  end

  function actions.flip_selected()
    local n = selected_node()
    if not n or tree.is_leaf(n) then
      ctx.draw()
      return
    end

    local layout = window.get_tree()
    local swapped_node = { kind = n.kind, first = n.second, second = n.first }
    local new_layout = tree.replace_node_at_path(layout, state.selected_path, swapped_node)
    local cur_path = tree.path_of_win(layout, state.focus)
    rebuild_layout(new_layout, cur_path)

    ctx.draw()
  end

  function actions.rotate_selected()
    local n = selected_node()
    if not n or tree.is_leaf(n) then
      ctx.draw()
      return
    end

    local layout = window.get_tree()
    local new_axis = n.kind == "row" and "col" or "row"
    local rotated_node = {
      kind = new_axis,
      first = n.first,
      second = n.second,
    }
    local new_layout = tree.replace_node_at_path(layout, state.selected_path, rotated_node)
    local cur_path = tree.path_of_win(layout, state.focus)
    rebuild_layout(new_layout, cur_path)

    state.selected_path = tree.path_of_win(window.get_tree(), state.focus)
    actions.select_parent()
  end

  function actions.toggle_selected()
    local n = selected_node()
    if not n or tree.is_leaf(n) then
      ctx.draw()
      return
    end

    local layout = window.get_tree()
    local new_axis = n.kind == "row" and "col" or "row"
    local toggled_node = { kind = new_axis, first = n.first, second = n.second }
    local new_layout = tree.replace_node_at_path(layout, state.selected_path, toggled_node)
    local cur_path = tree.path_of_win(layout, state.focus)
    rebuild_layout(new_layout, cur_path)

    ctx.draw()
  end

  function actions.grow_child(index)
    local layout = window.get_tree()
    local n = tree.node_at(layout, state.selected_path)
    if not n or tree.is_leaf(n) then
      ctx.draw()
      return
    end

    -- The bottom-right leaf of the first child touches the shared divider.
    local edge = n.first
    while not tree.is_leaf(edge) do
      edge = edge.second
    end
    local step = index == 1 and config.resize_step or -config.resize_step
    if n.kind == "row" then
      vim.fn.win_move_separator(edge.win, step)
    else
      vim.fn.win_move_statusline(edge.win, step)
    end
    ctx.draw()
  end

  ---@param kind "v"|"s"
  function actions.split_selected(kind)
    local node = selected_node()
    if not tree.is_leaf(node) then
      ctx.notify("split ignored: only leaves (panes) can be split", vim.log.levels.WARN)
      ctx.draw()
      return
    end

    local target = node.win
    if not vim.api.nvim_win_is_valid(target) then
      return
    end

    vim.api.nvim_set_current_win(target)
    if kind == "v" then
      vim.cmd("vnew")
    else
      vim.cmd("new")
    end
    state.focus = vim.api.nvim_get_current_win()
    state.selected_path = tree.path_of_win(window.get_tree(), state.focus)
    ctx.draw()
  end

  return actions
end

return M
