local M = {}

-- Core API (layout get/apply)
M.core = require("panedit.core")

-- Editor mode (interactive editing)
M.editor = require("panedit.editor")

-- Setup function (alias for editor.setup)
function M.setup(cfg)
  return M.editor.setup(cfg)
end

return M
