-- https://github.com/nickjvandyke/opencode.nvim
-- Sends editor context to OpenCode. It finds the running OpenCode service on its
-- own (e.g. the opencode floating pane in zellij), so no server config is needed.
return {
  "nickjvandyke/opencode.nvim",
  -- "main" supports OpenCode v2; pinning version = "*" would pull the v1 release.
  init = function()
    ---@type opencode.Opts
    vim.g.opencode_opts = {}
  end,
  keys = {
    {
      "<leader>oa",
      function() require("opencode").ask("@this: ") end,
      mode = { "n", "x" },
      desc = "Ask OpenCode",
    },
    {
      "<leader>os",
      function() require("opencode").select() end,
      mode = { "n", "x" },
      desc = "Select OpenCode action",
    },
    {
      "go",
      function() return require("opencode").operator("@this") end,
      mode = { "n", "x" },
      expr = true,
      desc = "Send range to OpenCode",
    },
    {
      "goo",
      function() return require("opencode").operator("@this") .. "_" end,
      mode = "n",
      expr = true,
      desc = "Send line to OpenCode",
    },
  },
}
