return {
    -- Maintained fork of sindrets/diffview.nvim, which has no unified layout
    "dlyongemallo/diffview-plus.nvim",
    main = "diffview",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    cmd = {
        "DiffviewOpen",
        "DiffviewClose",
        "DiffviewToggleFiles",
        "DiffviewFocusFiles",
        "DiffviewRefresh",
        "DiffviewFileHistory",
    },
    opts = {
        view = {
            default = { layout = "diff1_inline" },
            file_history = { layout = "diff1_inline" },
            inline = { style = "unified" },
        },
    },
    keys = {
        { "<leader>vo", "<cmd>DiffviewOpen<CR>", desc = "Diffview: open (working tree)" },
        { "<leader>vc", "<cmd>DiffviewClose<CR>", desc = "Diffview: close" },
        {
            "<leader>vd",
            function() require("daniel.inline-diff").toggle() end,
            desc = "Diffview: toggle diff in current buffer",
        },
        { "<leader>vh", "<cmd>DiffviewFileHistory %<CR>", desc = "Diffview: current file history" },
        { "<leader>vH", "<cmd>DiffviewFileHistory<CR>", desc = "Diffview: repo history" },
        { "<leader>vh", ":DiffviewFileHistory<CR>", mode = "v", desc = "Diffview: selection history" },
    },
}
