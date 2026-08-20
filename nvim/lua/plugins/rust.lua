-- lua/plugins/rust.lua
-- Rust: rustaceanvim (rust-analyzer 래퍼) + crates.nvim (Cargo.toml)
--
-- 주의사항:
--   1. rustaceanvim 은 setup() 을 호출하지 않는다. ftplugin 이라 그냥 동작하고
--      스스로 lazy 로딩한다. lazy = false 가 저자 권장 설정이다.
--   2. lsp.lua 에서 rust_analyzer 를 절대 설정하지 말 것 (클라이언트 충돌).
--   3. rust-analyzer 는 mason 이 아니라 rustup 으로 설치한다
--      (`rustup component add rust-analyzer`). mason 버전은 프로젝트 toolchain 과
--      어긋나면서 미묘한 문제를 만든다.
--   4. rust-analyzer 설정은 vim.g.rustaceanvim 으로 init.lua 에 있다.
--   5. neotest 어댑터는 rustaceanvim 자체 제공 → neotest-rust 를 깔면 안 된다.
--   6. 키맵은 after/ftplugin/rust.lua (rust 버퍼) 와 아래 Cargo.toml 버퍼용으로 분리.

return {
  {
    "mrcjkb/rustaceanvim",
    version = "^9", -- v9 는 Neovim 0.12+ 요구. 0.11 로 내려갈 일이 있으면 ^8
    lazy = false,
  },

  -- Cargo.toml: 최신 버전 표시, 업그레이드 code action, 의존성 자동완성
  {
    "Saecki/crates.nvim",
    event = { "BufRead Cargo.toml" },
    config = function()
      local crates = require("crates")

      crates.setup({
        completion = {
          -- crates.io 에서 crate 이름/버전을 받아 완성
          crates = { enabled = true },
        },
        -- in-process LSP 로 붙으면 blink.cmp 의 'lsp' 소스로 완성이 그대로 흐른다
        -- (별도 completion 소스 등록이 필요 없음). 기본값이 false 라 명시적으로 켠다.
        lsp = {
          enabled = true,
          actions = true,
          completion = true,
          hover = true,
        },
      })

      -- Cargo.toml 버퍼 전용 키맵.
      -- .rs 버퍼의 <leader>r* 와는 버퍼가 달라 충돌하지 않는다.
      vim.api.nvim_create_autocmd("BufRead", {
        group = vim.api.nvim_create_augroup("user_crates", { clear = true }),
        pattern = "Cargo.toml",
        callback = function(args)
          local function map(lhs, rhs, desc)
            vim.keymap.set("n", lhs, rhs, { buffer = args.buf, silent = true, desc = desc })
          end
          map("<leader>rv", crates.show_versions_popup, "Crate versions")
          map("<leader>rf", crates.show_features_popup, "Crate features")
          map("<leader>rD", crates.show_dependencies_popup, "Crate dependencies")
          map("<leader>ru", crates.update_crate, "Update crate (semver 내)")
          map("<leader>rU", crates.upgrade_crate, "Upgrade crate (최신으로)")
          -- .rs 버퍼의 <leader>ra 는 code action(무해)이다. 같은 키가 여기서
          -- Cargo.toml 전체를 다시 쓰면 위험하므로 대문자로 분리한다.
          map("<leader>rA", crates.upgrade_all_crates, "Upgrade all crates")
          map("<leader>ro", crates.open_documentation, "Open docs.rs")
          map("<leader>rr", crates.reload, "Reload crate data")
        end,
      })
    end,
  },
}
