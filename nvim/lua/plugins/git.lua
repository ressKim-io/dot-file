-- lua/plugins/git.lua
-- gitsigns (버퍼 내 헝크/blame) + diffview (리뷰/머지)
--
-- lazygit 은 별도 플러그인 대신 toggleterm 의 커스텀 터미널로 띄운다
-- (editor.lua 의 <leader>gg). fugitive 와 git-conflict 는 위 셋으로 대체됨.
--
-- git 관련은 전부 <leader>g 하나로 모은다.

return {
  {
    "lewis6991/gitsigns.nvim",
    event = { "BufReadPre", "BufNewFile" },
    config = function()
      require("gitsigns").setup({
        current_line_blame = true,
        current_line_blame_opts = {
          delay = 500,
        },
        on_attach = function(bufnr)
          local gs = require("gitsigns")
          local function map(mode, l, r, desc)
            vim.keymap.set(mode, l, r, { buffer = bufnr, desc = desc })
          end

          map("n", "]c", function() gs.nav_hunk("next") end, "Next hunk")
          map("n", "[c", function() gs.nav_hunk("prev") end, "Previous hunk")

          map("n", "<leader>gs", gs.stage_hunk, "Stage hunk")
          map("n", "<leader>gr", gs.reset_hunk, "Reset hunk")
          map("n", "<leader>gp", gs.preview_hunk, "Preview hunk")
          map("n", "<leader>gS", gs.stage_buffer, "Stage buffer")
          map("n", "<leader>gR", gs.reset_buffer, "Reset buffer")
          map("n", "<leader>gb", function() gs.blame_line({ full = true }) end, "Blame line")
          map("n", "<leader>gB", gs.toggle_current_line_blame, "Toggle inline blame")
        end,
      })
    end,
  },

  -- Diffview: 리뷰, 파일 히스토리, 머지 충돌 해결
  {
    "sindrets/diffview.nvim",
    dependencies = "nvim-lua/plenary.nvim",
    cmd = { "DiffviewOpen", "DiffviewClose", "DiffviewFileHistory" },
    keys = {
      { "<leader>gd", "<cmd>DiffviewOpen<cr>", desc = "Git diff" },
      { "<leader>gh", "<cmd>DiffviewFileHistory %<cr>", desc = "File history" },
      { "<leader>gH", "<cmd>DiffviewFileHistory<cr>", desc = "Branch history" },
      { "<leader>gq", "<cmd>DiffviewClose<cr>", desc = "Close diffview" },
    },
    opts = {},
  },
}
