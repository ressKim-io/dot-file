-- lua/plugins/lsp.lua
-- mason (설치 관리) + nvim-lspconfig (서버 정의) + Neovim 0.11+ 네이티브 LSP API
--
-- Rust 는 여기에 없다. rustaceanvim 이 rust-analyzer 클라이언트를 직접 관리하며,
-- 여기서 rust_analyzer 를 설정하면 클라이언트가 충돌한다. plugins/rust.lua 참고.

return {
  -- Mason: LSP/DAP/Linter/Formatter 설치 관리
  {
    "williamboman/mason.nvim",
    -- 첫 파일을 열 때 nvim-lspconfig -> mason-lspconfig 경유로 로드된다.
    -- rustaceanvim 은 codelldb 를 mason 레지스트리에서 절대경로로 찾으므로
    -- (PATH 가 아니라) 디버깅 전에 mason 이 로드돼 있어야 한다 — 파일을 연
    -- 시점에는 항상 로드돼 있으므로 안전하다.
    cmd = { "Mason", "MasonInstall", "MasonUninstall", "MasonUpdate", "MasonLog" },
    keys = {
      { "<leader>cm", "<cmd>Mason<cr>", desc = "Mason" },
    },
    config = function()
      require("mason").setup({
        ui = {
          border = "rounded",
          icons = {
            package_installed = "o",
            package_pending = ">",
            package_uninstalled = "x",
          },
        },
      })
    end,
  },

  -- Mason-LSPConfig: mason 과 lspconfig 연동 (v2.0+)
  -- v2부터 automatic_installation 제거, automatic_enable 이 서버를 자동 활성화.
  -- vim.lsp.enable() 을 명시적으로 호출하므로 automatic_enable = false 로 중복 방지.
  {
    "williamboman/mason-lspconfig.nvim",
    -- 자체 트리거 없이 lazy = true 로 두면 nvim-lspconfig 가 BufReadPre 에
    -- 로드될 때 dependency 로 끌려온다. ensure_installed 는 그때 실행된다.
    -- (이 줄이 없으면 startup 에 로드되면서 mason.nvim 까지 같이 끌고 온다)
    lazy = true,
    dependencies = { "williamboman/mason.nvim" },
    config = function()
      require("mason-lspconfig").setup({
        ensure_installed = {
          "gopls",
          "pyright",
          "terraformls",
          "yamlls",
          "bashls",
          "dockerls",
          "lua_ls",
        },
        automatic_enable = false,
      })
    end,
  },

  -- LSP Config
  {
    "neovim/nvim-lspconfig",
    event = { "BufReadPre", "BufNewFile" },
    dependencies = {
      "williamboman/mason.nvim",
      "williamboman/mason-lspconfig.nvim",
      "b0o/schemastore.nvim",
    },
    config = function()
      -- ----------------------------------------------------------------------
      -- 키맵
      --
      -- Neovim 0.11+ 가 LSP/진단 키맵을 이미 기본 제공한다. 아래는 코어에 *없는*
      -- 것만 추가한다. 재구현하면 코어 매핑을 가리게 되므로 하지 않는다.
      --
      -- 코어 기본값 (:help lsp-defaults, :help diagnostic-defaults):
      --   grn rename / gra code action / grr references / gri implementation
      --   grt type definition / grx codelens / gO document symbol
      --   i_CTRL-S signature help / K hover / <C-]> 정의 이동(tagfunc)
      --   ]d [d ]D [D 진단 이동 / <C-w>d 진단 플로트
      --   gq 포맷(formatexpr) / gc gcc 주석
      -- ----------------------------------------------------------------------
      vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup("user_lsp_attach", { clear = true }),
        callback = function(args)
          local function o(desc)
            return { buffer = args.buf, noremap = true, silent = true, desc = desc }
          end

          -- 코어에 g 계열 정의 이동 매핑은 없다 (tagfunc 로 <C-]> 만 동작).
          vim.keymap.set("n", "gd", vim.lsp.buf.definition, o("Go to definition"))
          vim.keymap.set("n", "gD", vim.lsp.buf.declaration, o("Go to declaration"))
          vim.keymap.set("n", "<leader>cf", function()
            vim.lsp.buf.format({ async = true })
          end, o("Format (LSP)"))
        end,
      })

      -- 진단 표시 설정
      vim.diagnostic.config({
        virtual_text = { spacing = 4, prefix = "~" },
        signs = true,
        underline = true,
        update_in_insert = false,
        float = { border = "rounded" },
      })

      -- 서버별 설정 (nvim 0.11+ 네이티브 API)
      vim.lsp.config("gopls", {})
      vim.lsp.config("pyright", {})
      vim.lsp.config("terraformls", {})
      vim.lsp.config("bashls", {})
      vim.lsp.config("dockerls", {})
      vim.lsp.config("lua_ls", {
        settings = {
          Lua = {
            runtime = { version = "LuaJIT" },
            diagnostics = { globals = { "vim" } },
            workspace = { library = vim.api.nvim_get_runtime_file("", true) },
            telemetry = { enable = false },
          },
        },
      })

      -- schemastore.nvim 연동 + DevOps 커스텀 스키마
      local schemas = require("schemastore").yaml.schemas()
      schemas["kubernetes"] = {
        "*.k8s.yaml", "k8s/**/*.yaml", "kubernetes/**/*.yaml",
        "deploy*.yaml", "deployment*.yaml", "service*.yaml",
        "ingress*.yaml", "configmap*.yaml", "secret*.yaml",
      }
      vim.lsp.config("yamlls", {
        settings = {
          yaml = {
            schemas = schemas,
            format = { enable = true },
            validate = true,
            completion = true,
            hover = true,
          },
        },
      })

      vim.lsp.enable({
        "gopls", "pyright", "terraformls",
        "yamlls", "bashls", "dockerls", "lua_ls",
      })
    end,
  },
}
