return {
    "sindrets/diffview.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    cmd = {
        "DiffviewOpen",
        "DiffviewClose",
        "DiffviewToggleFiles",
        "DiffviewFocusFiles",
        "DiffviewRefresh",
        "DiffviewFileHistory",
    },
    opts = {},
    keys = {
        { "<leader>vo", "<cmd>DiffviewOpen<CR>", desc = "Diffview: open (working tree)" },
        { "<leader>vc", "<cmd>DiffviewClose<CR>", desc = "Diffview: close" },
        { "<leader>vh", "<cmd>DiffviewFileHistory %<CR>", desc = "Diffview: current file history" },
        { "<leader>vH", "<cmd>DiffviewFileHistory<CR>", desc = "Diffview: repo history" },
        { "<leader>vh", ":DiffviewFileHistory<CR>", mode = "v", desc = "Diffview: selection history" },
    },
}
