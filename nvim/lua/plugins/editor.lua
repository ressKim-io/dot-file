-- lua/plugins/editor.lua
-- surround, autopairs, flash, grug-far, persistence, toggleterm(+lazygit)
--
-- 제거된 것:
--   vim-commentary      → Neovim 0.10+ 코어 내장 (gc / gcc / v_gc / o_gc)
--   refactoring.nvim    → rust-analyzer / gopls 의 extract code action (gra) 으로 대체.
--                          <leader>r 네임스페이스를 Rust 에 양보한다.

return {
  -- Surround
  {
    "kylechui/nvim-surround",
    event = "VeryLazy",
    opts = {},
  },

  -- Autopairs
  {
    "windwp/nvim-autopairs",
    event = "InsertEnter",
    opts = {},
  },

  -- Flash (빠른 점프 + treesitter 노드 선택)
  {
    "folke/flash.nvim",
    event = "VeryLazy",
    opts = {},
    keys = {
      { "s", mode = { "n", "x", "o" }, function() require("flash").jump() end, desc = "Flash" },
      { "S", mode = { "n", "x", "o" }, function() require("flash").treesitter() end, desc = "Flash Treesitter" },
    },
  },

  -- Grug-far (프로젝트 전체 검색/치환)
  {
    "MagicDuck/grug-far.nvim",
    cmd = { "GrugFar" },
    keys = {
      { "<leader>sr", function() require("grug-far").open() end, desc = "Search and replace (project)" },
    },
    opts = {},
  },

  -- Persistence (세션 저장/복원)
  {
    "folke/persistence.nvim",
    event = "BufReadPre",
    opts = {},
    keys = {
      { "<leader>ps", function() require("persistence").load() end, desc = "Restore session" },
      { "<leader>pS", function() require("persistence").select() end, desc = "Select session" },
      { "<leader>pl", function() require("persistence").load({ last = true }) end, desc = "Restore last session" },
      { "<leader>pd", function() require("persistence").stop() end, desc = "Don't save session" },
    },
  },

  -- 터미널 + lazygit (별도 플러그인 없이 toggleterm 으로)
  {
    "akinsho/toggleterm.nvim",
    cmd = { "ToggleTerm" },
    keys = {
      { [[<c-\>]], desc = "Toggle terminal" },
      { "<leader>gg", desc = "LazyGit" },
    },
    config = function()
      require("toggleterm").setup({
        direction = "float",
        open_mapping = [[<c-\>]],
        float_opts = { border = "rounded" },
      })

      local Terminal = require("toggleterm.terminal").Terminal
      local lazygit = Terminal:new({
        cmd = "lazygit",
        direction = "float",
        float_opts = { border = "rounded" },
        hidden = true,
        -- lazygit 이 브랜치/파일을 바꾼 뒤 버퍼가 stale 해지는 것 방지
        on_close = function()
          vim.cmd("checktime")
        end,
      })

      vim.keymap.set("n", "<leader>gg", function()
        lazygit:toggle()
      end, { desc = "LazyGit" })
    end,
  },
}
