-- Outside tmux the plugin only moves between Vim splits. In Rex, continue to the next pane from the edge.
local function navigate_rex()
  if vim.env.TMUX or not vim.env.REX_BLOCK then
    return
  end

  -- WSL only has the Windows CLI
  local rex = vim.fn.executable("rex") == 1 and "rex" or "rex.com"
  if vim.fn.executable(rex) == 0 then
    return
  end

  local directions = { Left = "h", Down = "j", Up = "k", Right = "l" }
  for name, key in pairs(directions) do
    vim.api.nvim_create_user_command("TmuxNavigate" .. name, function()
      local window = vim.api.nvim_get_current_win()
      vim.cmd.wincmd(key)
      if window == vim.api.nvim_get_current_win() then
        vim.system({ rex, "focus", "-s", vim.env.REX_BLOCK, name:lower(), "--wrap" })
      end
    end, { force = true })
  end
end

return {
  "christoomey/vim-tmux-navigator",
  cmd = {
    "TmuxNavigateLeft",
    "TmuxNavigateDown",
    "TmuxNavigateUp",
    "TmuxNavigateRight",
    "TmuxNavigatePrevious",
    "TmuxNavigatorProcessList",
  },
  keys = {
    { "<c-h>", "<cmd><C-U>TmuxNavigateLeft<cr>" },
    { "<c-j>", "<cmd><C-U>TmuxNavigateDown<cr>" },
    { "<c-k>", "<cmd><C-U>TmuxNavigateUp<cr>" },
    { "<c-l>", "<cmd><C-U>TmuxNavigateRight<cr>" },
    { "<c-\\>", "<cmd><C-U>TmuxNavigatePrevious<cr>" },
  },
  config = navigate_rex,
}
