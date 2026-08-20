-- lua/plugins/navigation.lua
-- oil (파일 관리) + aerial (심볼 아웃라인)
--
-- nvim-tree 제거: oil 단독으로 통일했다. oil 은 디렉토리를 일반 버퍼로 열어
-- vim 편집 문법 그대로 파일을 생성/삭제/이름변경한다 (저장하면 반영).

return {
  -- Oil (버퍼 기반 파일 관리)
  {
    "stevearc/oil.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    -- 디렉토리 인자로 nvim 을 열었을 때(`nvim .`) 동작하려면 즉시 로드가 필요하다
    lazy = false,
    keys = {
      { "-", "<cmd>Oil<cr>", desc = "Open parent directory" },
      { "<leader>e", "<cmd>Oil<cr>", desc = "File explorer (oil)" },
    },
    opts = {
      default_file_explorer = true,
      view_options = {
        show_hidden = true,
      },
    },
  },

  -- Aerial (심볼 아웃라인) — Rust/Go 의 큰 파일 구조 파악용
  {
    "stevearc/aerial.nvim",
    dependencies = {
      "nvim-treesitter/nvim-treesitter",
      "nvim-tree/nvim-web-devicons",
    },
    cmd = { "AerialToggle", "AerialNext", "AerialPrev" },
    keys = {
      { "<leader>co", "<cmd>AerialToggle<cr>", desc = "Symbol outline" },
      { "[a", "<cmd>AerialPrev<cr>", desc = "Previous symbol" },
      { "]a", "<cmd>AerialNext<cr>", desc = "Next symbol" },
    },
    opts = {
      backends = { "treesitter", "lsp", "markdown", "man" },
      layout = {
        min_width = 30,
        default_direction = "right",
      },
      show_guides = true,
    },
  },
}
