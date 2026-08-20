-- lua/config/devops.lua
-- DevOps 유틸리티 키맵 (셸 명령 래퍼)
--
-- 네임스페이스 규칙:
--   소문자 <leader> = 편집/개발 상시 사용
--   대문자 <leader> = DevOps 도구 액션 (자주 안 누르므로 shift 한 번 더 허용)
--
-- 제거된 것:
--   <leader>gb  git blame  → gitsigns 가 제공 (git.lua)
--   <leader>yv  yamllint   → nvim-lint 가 BufWritePost 에 이미 실행
--                            (<leader>yv 는 yaml.nvim 의 path view 로 재사용)

local map = vim.keymap.set

-- ============================================================================
-- <leader>y : yank / 변환
-- ============================================================================

map('n', '<leader>yp', function()
  local path = vim.fn.expand('%:p')
  vim.fn.setreg('+', path)
  vim.notify('Copied: ' .. path)
end, { desc = 'Copy file path (absolute)' })

map('n', '<leader>yr', function()
  local path = vim.fn.expand('%:.')
  vim.fn.setreg('+', path)
  vim.notify('Copied: ' .. path)
end, { desc = 'Copy file path (relative)' })

-- Base64 (visual 선택 영역)
map('v', '<leader>ye', ":!base64<CR>", { desc = 'Base64 encode' })
map('v', '<leader>yd', ":!base64 -d<CR>", { desc = 'Base64 decode' })

-- JSON <-> YAML (yq)
map('v', '<leader>yy', ":!yq eval -P<CR>", { desc = 'JSON -> YAML' })
map('v', '<leader>yj', ":!yq eval -o=json<CR>", { desc = 'YAML -> JSON' })

-- JSON 포맷 (jq)
map('v', '<leader>yq', ":!jq .<CR>", { desc = 'JSON format (selection)' })
map('n', '<leader>yQ', ":%!jq .<CR>", { desc = 'JSON format (whole file)' })

-- ============================================================================
-- <leader>K : Kubectl
-- ============================================================================

map('n', '<leader>Ka', function()
  vim.cmd('!kubectl apply -f ' .. vim.fn.expand('%'))
end, { desc = 'kubectl apply (current file)' })

map('n', '<leader>Kd', function()
  vim.cmd('!kubectl delete -f ' .. vim.fn.expand('%'))
end, { desc = 'kubectl delete (current file)' })

map('n', '<leader>KD', function()
  vim.cmd('!kubectl describe ' .. vim.fn.expand('<cword>'))
end, { desc = 'kubectl describe (word under cursor)' })

map('n', '<leader>Kg', function()
  vim.cmd('!kubectl get ' .. vim.fn.expand('<cword>'))
end, { desc = 'kubectl get (word under cursor)' })

-- ============================================================================
-- <leader>H : Helm
-- ============================================================================

map('n', '<leader>Ht', function()
  vim.cmd('!helm template ' .. vim.fn.getcwd())
end, { desc = 'helm template' })

map('n', '<leader>Hl', function()
  vim.cmd('!helm lint ' .. vim.fn.getcwd())
end, { desc = 'helm lint' })

-- ============================================================================
-- <leader>T : Terraform
-- ============================================================================

map('n', '<leader>Tf', function()
  vim.cmd('!terraform fmt ' .. vim.fn.expand('%'))
  vim.cmd('e!')
end, { desc = 'terraform fmt' })

map('n', '<leader>Tv', function()
  vim.cmd('!terraform validate')
end, { desc = 'terraform validate' })

map('n', '<leader>Tp', function()
  vim.cmd('!terraform plan')
end, { desc = 'terraform plan' })

-- ============================================================================
-- <leader>D : Docker
-- ============================================================================

map('n', '<leader>Db', function()
  local name = vim.fn.input('Image name: ')
  if name ~= '' then
    vim.cmd('!docker build -t ' .. name .. ' .')
  end
end, { desc = 'docker build' })

map('n', '<leader>Dc', function()
  vim.cmd('!docker compose up -d')
end, { desc = 'docker compose up -d' })

map('n', '<leader>DC', function()
  vim.cmd('!docker compose down')
end, { desc = 'docker compose down' })

-- ============================================================================
-- <leader>x : 빠른 실행
-- ============================================================================

map('n', '<leader>x', function()
  local file = vim.fn.expand('%')
  local ext = vim.fn.expand('%:e')

  if ext == 'sh' then
    vim.cmd('!bash ' .. file)
  elseif ext == 'py' then
    vim.cmd('!python3 ' .. file)
  elseif ext == 'go' then
    vim.cmd('!go run ' .. file)
  elseif ext == 'rs' then
    -- Cargo 프로젝트면 rustaceanvim 의 <leader>rr (runnables) 가 낫다.
    -- 여기는 단일 파일 스크립트용.
    vim.cmd('!rustc -o /tmp/nvim-rs-run ' .. file .. ' && /tmp/nvim-rs-run')
  else
    vim.notify('Unsupported file type: ' .. ext, vim.log.levels.WARN)
  end
end, { desc = 'Quick run current file' })
