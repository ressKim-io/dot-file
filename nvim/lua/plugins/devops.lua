-- lua/plugins/devops.lua
-- DevOps 특화 플러그인: helm, kubectl, yaml, todo, trouble, which-key
--
-- 제거된 것:
--   vim-terraform         → terraformls + conform 의 terraform_fmt 와 중복
--   markdown-preview.nvim → npm 빌드 의존, 미사용
--   schemastore.nvim      → lsp.lua 의 dependency 로만 선언 (여기 중복 선언 제거)

return {
  -- YAML path 표시
  {
    "cuducos/yaml.nvim",
    ft = { "yaml" },
    dependencies = {
      "nvim-treesitter/nvim-treesitter",
      "nvim-telescope/telescope.nvim",
    },
    config = function()
      vim.keymap.set("n", "<leader>yv", function()
        require("yaml_nvim").view()
      end, { desc = "YAML path (view)" })
    end,
  },

  -- Helm 템플릿 문법
  {
    "towolf/vim-helm",
    ft = "helm",
  },

  -- Kubectl UI (native binary 는 :KubectlBuild 로 빌드)
  {
    "ramilito/kubectl.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    cmd = { "Kubectl", "KubectlBuild" },
    keys = {
      { "<leader>Kk", function() require("kubectl").open() end, desc = "kubectl UI" },
    },
    config = function()
      require("kubectl").setup()
    end,
  },

  -- TODO/FIXME/NOTE 하이라이트
  {
    "folke/todo-comments.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    event = { "BufReadPost", "BufNewFile" },
    keys = {
      { "<leader>ft", "<cmd>TodoTelescope<cr>", desc = "Find TODOs" },
    },
    config = function()
      require("todo-comments").setup({
        keywords = {
          FIX = { icon = "!!", color = "error", alt = { "FIXME", "BUG", "FIXIT", "ISSUE" } },
          TODO = { icon = ">>", color = "info" },
          HACK = { icon = "##", color = "warning" },
          WARN = { icon = "!!", color = "warning", alt = { "WARNING", "XXX" } },
          PERF = { icon = "~~", alt = { "OPTIM", "PERFORMANCE", "OPTIMIZE" } },
          NOTE = { icon = "ii", color = "hint", alt = { "INFO" } },
        },
      })
    end,
  },

  -- Trouble (진단 목록) — Rust 의 다중 위치 진단에 특히 유용
  {
    "folke/trouble.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    cmd = "Trouble",
    keys = {
      { "<leader>cd", "<cmd>Trouble diagnostics toggle<cr>", desc = "Diagnostics (workspace)" },
      { "<leader>cD", "<cmd>Trouble diagnostics toggle filter.buf=0<cr>", desc = "Diagnostics (buffer)" },
      { "<leader>cq", "<cmd>Trouble qflist toggle<cr>", desc = "Quickfix list" },
    },
    opts = {},
  },

  -- Which-key (키맵 가이드) — 네임스페이스 재설계 후 탐색성의 핵심
  {
    "folke/which-key.nvim",
    event = "VeryLazy",
    config = function()
      local wk = require("which-key")
      wk.setup()
      wk.add({
        -- 소문자 = 편집/개발 상시 사용
        { "<leader>b", group = "buffer" },
        { "<leader>c", group = "code" },
        { "<leader>d", group = "debug" },
        { "<leader>f", group = "find" },
        { "<leader>g", group = "git" },
        { "<leader>p", group = "session" },
        { "<leader>r", group = "rust (rust 버퍼 전용)" },
        { "<leader>s", group = "search/replace" },
        { "<leader>t", group = "test" },
        { "<leader>y", group = "yank/convert" },
        -- 대문자 = DevOps 도구 액션
        { "<leader>D", group = "Docker" },
        { "<leader>H", group = "Helm" },
        { "<leader>K", group = "Kubectl" },
        { "<leader>T", group = "Terraform" },
      })
    end,
  },
}
