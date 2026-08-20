-- lua/plugins/formatting.lua
-- conform.nvim (포매터) + nvim-lint (린터)

return {
  -- Conform (포매터)
  {
    "stevearc/conform.nvim",
    event = { "BufWritePre" },
    cmd = { "ConformInfo" },
    config = function()
      require("conform").setup({
        formatters_by_ft = {
          go = { "goimports", "gofumpt" },
          python = { "black", "isort" },
          json = { "prettier" },
          yaml = { "prettier" },
          markdown = { "prettier" },
          terraform = { "terraform_fmt" },
          tf = { "terraform_fmt" },
          hcl = { "terraform_fmt" },
          bash = { "shfmt" },
          sh = { "shfmt" },
          lua = { "stylua" },
          -- rust 는 여기 없다: rust-analyzer 가 rustfmt 를 직접 물고 있어
          -- lsp_format = "fallback" 경로로 처리된다.
        },
        format_on_save = {
          timeout_ms = 3000,
          lsp_format = "fallback",
        },
      })
    end,
  },

  -- Nvim-lint (린터)
  {
    "mfussenegger/nvim-lint",
    event = { "BufReadPre", "BufNewFile" },
    config = function()
      local lint = require("lint")

      lint.linters_by_ft = {
        go = { "golangcilint" },
        python = { "ruff" },
        bash = { "shellcheck" },
        sh = { "shellcheck" },
        dockerfile = { "hadolint" },
        yaml = { "yamllint" },
        terraform = { "tflint" },
      }

      -- 설치 안 된 린터를 try_lint 에 넘기면 저장할 때마다
      -- "Error running <linter>: ENOENT" 가 뜬다. 실행 파일이 있는 것만 넘기고,
      -- 빠진 것은 파일종류당 한 번만 알려준다 (조용히 넘기지 않는다).
      local warned = {}
      local function available_linters(ft)
        local names = lint.linters_by_ft[ft]
        if not names then return nil end
        local ok_list, missing = {}, {}
        for _, name in ipairs(names) do
          local linter = lint.linters[name]
          local cmd = type(linter) == "table" and linter.cmd or name
          if type(cmd) == "function" then cmd = cmd() end
          if vim.fn.executable(cmd) == 1 then
            table.insert(ok_list, name)
          else
            table.insert(missing, name)
          end
        end
        if #missing > 0 and not warned[ft] then
          warned[ft] = true
          vim.notify(
            ("nvim-lint: %s 린터 미설치 (%s). :MasonInstall %s")
              :format(ft, table.concat(missing, ", "), table.concat(missing, " ")),
            vim.log.levels.WARN)
        end
        return ok_list
      end

      -- 자동 lint. augroup 으로 묶어 재source 시 중복 등록을 막고,
      -- 일반 파일 버퍼가 아니면(터미널, oil, dapui 등) 건너뛴다.
      vim.api.nvim_create_autocmd({ "BufWritePost", "BufReadPost", "InsertLeave" }, {
        group = vim.api.nvim_create_augroup("user_lint", { clear = true }),
        callback = function(args)
          if vim.bo[args.buf].buftype ~= "" then
            return
          end
          local runnable = available_linters(vim.bo[args.buf].filetype)
          if not runnable or #runnable == 0 then
            return
          end
          lint.try_lint(runnable)
        end,
      })
    end,
  },
}
