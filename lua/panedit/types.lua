---@alias panedit.PathSegment 1|2
---@alias panedit.Path panedit.PathSegment[]

---@class panedit.LeafNode
---@field kind "pane" リーフ（ペイン）
---@field buffer number bufnr (省略時は空バッファ)
---@field width number paneの幅
---@field height number paneの高さ

---@class panedit.SplitNode
---@field kind "row"|"col" 分割方向 (row=左右, col=上下)
---@field first panedit.Node 左/上の子
---@field second panedit.Node 右/下の子

---@alias panedit.Node panedit.LeafNode|panedit.SplitNode

---@class panedit.Layout
---@field root panedit.Node
---@field cur panedit.Path

---@class panedit.LiveLeafNode
---@field kind "pane"
---@field win integer
---@field buffer integer?
---@field width integer?
---@field height integer?

---@class panedit.LiveSplitNode
---@field kind "row"|"col"
---@field first panedit.LiveNode
---@field second panedit.LiveNode

---@alias panedit.LiveNode panedit.LiveLeafNode|panedit.LiveSplitNode

---@class panedit.ApplyWindows
---@field node panedit.Node
---@field win number
---@field first? panedit.ApplyWindows
---@field second? panedit.ApplyWindows

---@class panedit.EditorContext
---@field state table
---@field config table
---@field draw fun()
---@field notify fun(msg: string, level?: integer)

---@class panedit.Rect
---@field row integer
---@field col integer
---@field width integer
---@field height integer
