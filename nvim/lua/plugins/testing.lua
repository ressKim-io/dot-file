-- lua/plugins/testing.lua
-- neotest + Go / Rust 어댑터
--
-- Rust 어댑터는 rustaceanvim 이 자체 제공한다 (require("rustaceanvim.neotest")).
-- neotest-rust 를 같이 깔면 안 된다 — 자체 어댑터는 테스트 탐색/커맨드 구성을
-- rust-analyzer(LSP)로 하고, neotest-rust 는 tree-sitter 로 해서 서로 충돌한다.
--
-- init.lua 의 vim.g.rustaceanvim.tools.test_executor = "neotest" 와 짝이다.

return {
  {
    "nvim-neotest/neotest",
    dependencies = {
      "nvim-neotest/nvim-nio",
      "nvim-lua/plenary.nvim",
      "nvim-treesitter/nvim-treesitter",
      "fredrikaverpil/neotest-golang",
      "mrcjkb/rustaceanvim",
    },
    keys = {
      { "<leader>tn", function() require("neotest").run.run() end, desc = "Run nearest test" },
      { "<leader>tf", function() require("neotest").run.run(vim.fn.expand("%")) end, desc = "Run file tests" },
      { "<leader>ta", function() require("neotest").run.run(vim.uv.cwd()) end, desc = "Run all tests" },
      { "<leader>tl", function() require("neotest").run.run_last() end, desc = "Run last test" },
      { "<leader>ts", function() require("neotest").summary.toggle() end, desc = "Toggle test summary" },
      { "<leader>to", function() require("neotest").output.open({ enter_on_open = true }) end, desc = "Test output" },
      { "<leader>tP", function() require("neotest").output_panel.toggle() end, desc = "Toggle output panel" },
      { "<leader>td", function() require("neotest").run.run({ strategy = "dap" }) end, desc = "Debug nearest test" },
      { "<leader>tS", function() require("neotest").run.stop() end, desc = "Stop test" },
    },
    config = function()
      require("neotest").setup({
        adapters = {
          require("neotest-golang"),
          require("rustaceanvim.neotest"),
        },
        status = {
          virtual_text = true,
        },
        output = {
          open_on_run = true,
        },
      })
    end,
  },
}
