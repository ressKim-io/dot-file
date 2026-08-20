-- lua/config/keymaps.lua
-- 일반 키맵 (플러그인 무관)
--
-- Neovim 0.11+ 코어 기본 매핑은 절대 덮지 않는다:
--   grn grr gra gri grt grx gO  (LSP)
--   ]d [d ]D [D <C-w>d          (진단)
--   gc gcc                      (주석)
--   K <C-]> gq                  (LSP 버퍼 로컬)
-- 자세한 목록은 :help lsp-defaults / :help diagnostic-defaults

local map = vim.keymap.set

-- 검색 하이라이트 제거
map('n', '<Esc>', ':noh<CR>', {silent = true})

-- 버퍼 이동
map('n', '<leader>bn', ':bnext<CR>', {desc = 'Next buffer'})
map('n', '<leader>bp', ':bprevious<CR>', {desc = 'Previous buffer'})
map('n', '<leader>bd', ':bdelete<CR>', {desc = 'Delete buffer'})
map('n', '<Tab>', ':bnext<CR>', {silent = true})
map('n', '<S-Tab>', ':bprevious<CR>', {silent = true})

-- 창 이동
map('n', '<C-h>', '<C-w>h')
map('n', '<C-j>', '<C-w>j')
map('n', '<C-k>', '<C-w>k')
map('n', '<C-l>', '<C-w>l')

-- 저장/종료
-- <leader>w 뒤에 wq/wa 를 두면 <leader>w 단독이 timeoutlen(500ms) 만큼 지연된다.
-- 가장 자주 누르는 저장/종료는 한 글자로 두고, 변형은 대문자로 분리한다.
map('n', '<leader>w', ':w<CR>', {desc = 'Save'})
map('n', '<leader>W', ':wa<CR>', {desc = 'Save all'})
map('n', '<leader>q', ':q<CR>', {desc = 'Quit'})
map('n', '<leader>Q', ':qa!<CR>', {desc = 'Force quit all'})

-- Visual 모드에서 들여쓰기 유지
map('v', '<', '<gv')
map('v', '>', '>gv')

-- 라인 이동
map('n', '<A-j>', ':m .+1<CR>==')
map('n', '<A-k>', ':m .-2<CR>==')
map('v', '<A-j>', ":m '>+1<CR>gv=gv")
map('v', '<A-k>', ":m '<-2<CR>gv=gv")

-- 더 나은 paste
map('v', 'p', '"_dP')

-- 전체 선택
map('n', '<leader>a', 'ggVG', {desc = 'Select all'})

-- 빠른 replace (현재 버퍼).
-- <leader>sr (grug-far, 프로젝트 전체) 과 같은 prefix 를 쓰므로
-- <leader>s 단독이 아니라 <leader>ss 로 둔다. 단독이면 timeoutlen 만큼 지연된다.
map('n', '<leader>ss', ':%s/<C-r><C-w>/<C-r><C-w>/gI<Left><Left><Left>', {desc = 'Replace word (buffer)'})
