local M = {}

---@param path panedit.Path
---@return string
function M.to_string(path)
  return "/" .. table.concat(path, "/")
end

---@param path string
---@return panedit.Path
function M.from_string(path)
  return vim.split(path, "/", { trimempty = true })
end

---@param path panedit.Path|string
---@return boolean
function M.is_root(path)
  return not path or #path == 0 or path == "" or path == "/"
end

---@param path panedit.Path
---@return panedit.Path
function M.parent(path)
  if #path == 0 then
    return path
  end
  local parent = vim.deepcopy(path)
  table.remove(parent)
  return parent
end

---@param path panedit.Path
---@param next panedit.PathSegment
---@return panedit.Path
function M.child(path, next)
  local child = vim.deepcopy(path)
  table.insert(child, next)
  return child
end

---@param path panedit.Path
---@return panedit.PathSegment|nil, panedit.Path
function M.digg(path)
  if #path == 0 then
    return nil, {}
  end
  local digg = vim.deepcopy(path)
  table.remove(digg, 1)
  return path[1], digg
end

---@param path panedit.Path
---@return panedit.Path
function M.sibling(path)
  if #path == 0 then
    return path
  end
  local sibling = vim.deepcopy(path)
  sibling[#sibling] = sibling[#sibling] == 1 and 2 or 1
  return sibling
end

return M
