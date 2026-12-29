-- WezTerm 설정 — macOS·Windows·Linux 공용 (한 파일을 그대로 복사해서 씀)
-- 정본: 볼트 영역/seonuk-agent-brain/env/터미널_환경_세팅.md
--   macOS   : ~/.config/wezterm/wezterm.lua
--   Linux   : ~/.config/wezterm/wezterm.lua
--   Windows : C:\Users\<사용자>\.wezterm.lua
local wezterm = require 'wezterm'
local act = wezterm.action

local config = wezterm.config_builder()

-- ~/.config/wezterm/wezterm.lua 가 이 레포 파일을 가리키는 심볼릭 링크라서 원본 수정을 못 알아챈다.
-- 실제 파일도 감시 목록에 넣어 저장하면 바로 다시 읽게 한다.
wezterm.add_to_config_reload_watch_list(wezterm.home_dir .. '/github/seonuk-custom-wezterm/wezterm.lua')

local is_mac = wezterm.target_triple:find 'darwin' ~= nil
local is_windows = wezterm.target_triple:find 'windows' ~= nil

-- 셸: macOS 는 zsh, 그 외는 fish (Windows 는 WSL 의 기본 셸)
if is_mac then
  config.default_prog = { '/bin/zsh', '-l' }
elseif is_windows then
  config.default_prog = { 'wsl.exe', '--cd', '~' }
else
  -- 데스크톱 메뉴로 켜면 ~/.local/bin 이 PATH 에 없을 수 있어 설치 위치를 직접 찾는다
  for _, fish in ipairs { wezterm.home_dir .. '/.local/bin/fish', '/usr/bin/fish', '/usr/local/bin/fish' } do
    if #wezterm.glob(fish) > 0 then
      config.default_prog = { fish, '-l' }
      break
    end
  end
end

-- 세션 유지: 백그라운드 mux 서버에 붙어서 실행 (세 OS 모두 지원)
-- 앱을 꺼도(macOS Cmd+Q) 탭·창·실행 중인 프로그램이 그대로 남고, 다시 켜면 이어짐
-- (창을 닫는 X·빨간 버튼 / 칸 닫기는 그 탭을 실제로 끝냄)
config.unix_domains = { { name = 'unix' } }
config.default_gui_startup_args = { 'connect', 'unix' }

-- 끌 때 "Really Quit WezTerm?" 확인 창 안 띄움 (세션은 mux 에 남으므로 확인이 필요 없음)
config.window_close_confirmation = 'NeverPrompt'

-- 창: 끄기 직전 위치·크기를 기억 (snkii/wezterm 포크 빌드의 macOS 전용 옵션)
-- 공식 빌드에는 없는 키라 config_builder 가 오류를 내므로 pcall 로 감싸 조용히 건너뛴다
if is_mac then
  pcall(function()
    config.macos_remember_window_frame = true
  end)
end

config.hide_tab_bar_if_only_one_tab = true

-- 한글 입력기 사용
config.use_ime = true

-- macOS: 왼쪽 Option 은 Alt 로 (fish 의 Alt 단축키용), 오른쪽 Option 은 특수문자 입력용
config.send_composed_key_when_left_alt_is_pressed = false
config.send_composed_key_when_right_alt_is_pressed = true

-- 단축키: macOS 는 Cmd, Windows·Linux 는 같은 자리에 Ctrl+Shift
-- (Windows·Linux 에서 Ctrl 단독은 셸이 써야 해서 비워 둠. 복사/붙여넣기는 기본값 Ctrl+Shift+C/V)
local MOD = is_mac and 'SUPER' or 'CTRL|SHIFT'
local MOD_ALT = is_mac and 'SUPER|ALT' or 'CTRL|SHIFT|ALT'

config.keys = {
  -- 창 분할·이동 (iTerm2 와 같은 배치)
  { key = 'd', mods = MOD, action = act.SplitHorizontal { domain = 'CurrentPaneDomain' } },
  -- 아래로 분할: macOS Cmd+Shift+D, Windows·Linux Ctrl+Shift+E (Ctrl+Shift 에 Shift 를 더 붙일 수 없어서)
  is_mac and { key = 'd', mods = 'SUPER|SHIFT', action = act.SplitVertical { domain = 'CurrentPaneDomain' } }
    or { key = 'e', mods = 'CTRL|SHIFT', action = act.SplitVertical { domain = 'CurrentPaneDomain' } },
  { key = 'w', mods = MOD, action = act.CloseCurrentPane { confirm = true } },
  { key = '[', mods = MOD, action = act.ActivatePaneDirection 'Prev' },
  { key = ']', mods = MOD, action = act.ActivatePaneDirection 'Next' },
  { key = 'LeftArrow', mods = MOD_ALT, action = act.ActivatePaneDirection 'Left' },
  { key = 'RightArrow', mods = MOD_ALT, action = act.ActivatePaneDirection 'Right' },
  { key = 'UpArrow', mods = MOD_ALT, action = act.ActivatePaneDirection 'Up' },
  { key = 'DownArrow', mods = MOD_ALT, action = act.ActivatePaneDirection 'Down' },
  -- 화면과 스크롤 기록 지우기
  {
    key = 'k',
    mods = MOD,
    action = act.Multiple {
      act.ClearScrollback 'ScrollbackAndViewport',
      act.SendKey { key = 'l', mods = 'CTRL' },
    },
  },
}

-- 줄 편집: 셸이 이해하는 제어 코드를 보내므로 ssh·tmux 너머에서도 동작
local line_editing
if is_mac then
  line_editing = {
    { key = 'Backspace', mods = 'SUPER', action = act.SendString '\x15' }, -- Cmd+Backspace: 줄 앞 전부 (^U)
    { key = 'Backspace', mods = 'ALT', action = act.SendString '\x1b\x7f' }, -- Option+Backspace: 앞 단어
    { key = 'LeftArrow', mods = 'SUPER', action = act.SendString '\x01' }, -- Cmd+←: 줄 처음 (^A)
    { key = 'RightArrow', mods = 'SUPER', action = act.SendString '\x05' }, -- Cmd+→: 줄 끝 (^E)
    { key = 'LeftArrow', mods = 'ALT', action = act.SendString '\x1bb' }, -- Option+←: 앞 단어로
    { key = 'RightArrow', mods = 'ALT', action = act.SendString '\x1bf' }, -- Option+→: 뒤 단어로
    { key = 'z', mods = 'SUPER', action = act.SendString '\x1f' }, -- Cmd+Z: 입력 되돌리기 (fish undo)
    { key = 'z', mods = 'SUPER|SHIFT', action = act.SendString '\x1b/' }, -- Cmd+Shift+Z: 다시 (fish redo)
  }
else
  -- Windows·Linux 관례: Ctrl+Backspace 앞 단어 지우기, Ctrl+←/→ 단어 이동 (Home/End 는 그대로 동작)
  line_editing = {
    { key = 'Backspace', mods = 'CTRL', action = act.SendString '\x1b\x7f' },
    { key = 'LeftArrow', mods = 'CTRL', action = act.SendString '\x1bb' },
    { key = 'RightArrow', mods = 'CTRL', action = act.SendString '\x1bf' },
  }
end
for _, k in ipairs(line_editing) do
  table.insert(config.keys, k)
end

-- macOS 복사·붙여넣기 보정 (Claude Code 같은 TUI 용)
if is_mac then
  -- Cmd+C: 화면이 다시 그려지면 WezTerm 은 그 줄의 선택을 지워 버리는데,
  -- 기본 CopyTo 는 빈 선택이어도 클립보드를 빈 문자열로 덮어써서
  -- 드래그할 때 자동 복사된 내용까지 날아간다. 선택이 있을 때만 복사한다.
  local copy = wezterm.action_callback(function(window, pane)
    if window:get_selection_text_for_pane(pane) ~= '' then
      window:perform_action(act.CopyTo 'Clipboard', pane)
    end
  end)
  -- Cmd+V: 클립보드에 이미지만 있으면 WezTerm 은 아무것도 안 보낸다.
  -- 그때는 Ctrl+V 를 보내서 Claude Code 가 클립보드 이미지를 직접 읽게 한다.
  -- ssh 너머(예: 서버 tmux 안의 Claude Code)에서는 원격 프로그램이 맥 클립보드를 못 읽는다.
  -- 그래서 이미지를 PNG 로 저장해 같은 ssh 대상의 ~/.cache/wezterm-paste/ 로 올리고 그 경로를 붙여넣는다.
  -- (Claude Code 는 붙여넣은 이미지 파일 경로를 이미지로 첨부한다)
  local wezterm_bin = wezterm.executable_dir .. '/wezterm'
  -- GUI 안에서 부르는 cli 는 WEZTERM_UNIX_SOCKET 이 GUI 자신의 소켓이라 칸 번호가 다르다.
  -- mux 서버 소켓(unix_domains 'unix' 의 기본 위치)을 직접 지정해서 묻는다.
  local function mux_cli(...)
    return wezterm.run_child_process {
      '/usr/bin/env', 'WEZTERM_UNIX_SOCKET=' .. wezterm.home_dir .. '/.local/share/wezterm/sock',
      wezterm_bin, 'cli', ...
    }
  end

  -- 지금 포커스된 칸에서 앞단에 돌고 있는 ssh 의 인자 (호스트까지만). ssh 가 아니면 nil.
  -- GUI 가 mux 서버에 붙어 있어 pane:get_foreground_process_info() 를 못 쓰므로 tty 로 찾는다.
  local function foreground_ssh_argv()
    local ok, out = mux_cli('list-clients', '--format', 'json')
    if not ok then
      return nil
    end
    local pane_id, idle
    for _, c in ipairs(wezterm.json_parse(out)) do
      local t = c.idle_time.secs + c.idle_time.nanos / 1e9
      if c.focused_pane_id and (not idle or t < idle) then
        pane_id, idle = c.focused_pane_id, t
      end
    end
    ok, out = mux_cli('list', '--format', 'json')
    if not ok or not pane_id then
      return nil
    end
    local tty
    for _, p in ipairs(wezterm.json_parse(out)) do
      if p.pane_id == pane_id then
        tty = p.tty_name
      end
    end
    if not tty then
      return nil
    end
    ok, out = wezterm.run_child_process { '/bin/ps', '-t', (tty:gsub('^/dev/', '')), '-o', 'stat=,args=' }
    if not ok then
      return nil
    end
    for line in out:gmatch '[^\n]+' do
      local stat, args = line:match '^%s*(%S+)%s+(.*)$'
      if stat and stat:find '+' and args:match '^%S*ssh ' then
        local argv = wezterm.split_by_newlines((args:gsub('%s+', '\n')))
        -- 옵션을 건너뛰어 호스트 인자까지만 남긴다 (뒤의 원격 명령은 버림)
        local takes_arg = 'BbcDEeFIiJLlmOopQRSWw'
        local i = 2
        while i <= #argv and argv[i]:sub(1, 1) == '-' do
          if #argv[i] == 2 and takes_arg:find(argv[i]:sub(2, 2), 1, true) then
            i = i + 2
          else
            i = i + 1
          end
        end
        if i <= #argv then
          return { table.unpack(argv, 1, i) }
        end
      end
    end
    return nil
  end

  local function paste_image_over_ssh(window, pane, ssh_argv)
    local name = os.date '%Y%m%d-%H%M%S' .. '.png'
    local local_file = (os.getenv 'TMPDIR' or '/tmp/') .. 'wezterm-paste-' .. name
    local ok = wezterm.run_child_process {
      '/usr/bin/osascript',
      '-e', 'set f to open for access (POSIX file "' .. local_file .. '") with write permission',
      '-e', 'write (the clipboard as «class PNGf») to f',
      '-e', 'close access f',
    }
    if not ok then
      window:toast_notification('WezTerm', '클립보드 이미지를 PNG 로 저장하지 못했습니다', nil, 4000)
      return
    end
    local cmd = { '/bin/sh', '-c', 'f=$1; shift; "$@" < "$f"; s=$?; rm -f "$f"; exit $s', 'sh', local_file,
      '/usr/bin/ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=5' }
    for i = 2, #ssh_argv do
      table.insert(cmd, ssh_argv[i])
    end
    -- 공용 서버라 본인만 읽을 수 있는 홈 아래에 두고, 원격이 알려 준 절대 경로를 붙여넣는다
    table.insert(cmd, 'umask 077; d="$HOME/.cache/wezterm-paste"; mkdir -p "$d" && cat > "$d/' .. name .. '" && echo "$d/' .. name .. '"')
    local ok2, remote_file = wezterm.run_child_process(cmd)
    remote_file = remote_file and remote_file:gsub('%s+$', '')
    if ok2 and remote_file ~= '' then
      pane:send_paste(remote_file)
    else
      window:toast_notification('WezTerm', '이미지를 서버로 올리지 못했습니다 (ssh 키 인증 필요)', nil, 4000)
    end
  end

  local paste = wezterm.action_callback(function(window, pane)
    local _, text = wezterm.run_child_process { '/usr/bin/pbpaste' }
    if text ~= nil and text ~= '' then
      window:perform_action(act.PasteFrom 'Clipboard', pane)
      return
    end
    local _, info = wezterm.run_child_process { '/usr/bin/osascript', '-e', 'clipboard info' }
    if info and (info:find 'PNGf' or info:find 'TIFF' or info:find 'JPEG') then
      local found, ssh_argv = pcall(foreground_ssh_argv)
      if not found then
        ssh_argv = nil
      end
      if ssh_argv then
        paste_image_over_ssh(window, pane, ssh_argv)
      else
        window:perform_action(act.SendKey { key = 'v', mods = 'CTRL' }, pane)
      end
    end
  end)
  -- 한글 입력 상태에서는 Cmd+C 가 'ㅊ' 로 들어와 'c' 와 안 맞으므로 키 위치(phys:)로도 묶는다
  for _, k in ipairs {
    { key = 'c', action = copy },
    { key = 'phys:C', action = copy },
    { key = 'v', action = paste },
    { key = 'phys:V', action = paste },
  } do
    table.insert(config.keys, { key = k.key, mods = 'SUPER', action = k.action })
  end
end

-- 링크 열기: Cmd+클릭 (Windows·Linux 는 Ctrl+클릭)
-- tmux(mouse on)·Claude Code 처럼 마우스를 가져가는 프로그램 안에서는 그냥 클릭이 프로그램으로 가서
-- 링크가 안 열린다. mouse_reporting = true 로 그런 상황에서도 이 조합만은 WezTerm 이 가로챈다.
local LINK_MOD = is_mac and 'SUPER' or 'CTRL'
config.mouse_bindings = {
  { event = { Up = { streak = 1, button = 'Left' } }, mods = LINK_MOD, action = act.OpenLinkAtMouseCursor },
  { event = { Up = { streak = 1, button = 'Left' } }, mods = LINK_MOD, mouse_reporting = true, action = act.OpenLinkAtMouseCursor },
  -- 누르는 순간은 프로그램에 넘기지 않음 (tmux 가 선택·창 전환으로 오해하지 않게)
  { event = { Down = { streak = 1, button = 'Left' } }, mods = LINK_MOD, mouse_reporting = true, action = act.Nop },
}

-- 외관: Gruvbox Glass (seon.uk · 크롬 테마 snkii/seonuk-custom-chrome 와 같은 색)
local gruvbox = {
  bg0_h = '#1d2021',
  bg0 = '#282828',
  bg0_s = '#32302f',
  bg1 = '#3c3836',
  bg2 = '#504945',
  fg = '#ebdbb2',
  fg4 = '#a89984',
  gray = '#928374',
  yellow = '#fabd2f',
  orange = '#fe8019',
  blue = '#458588',
  purple = '#b16286',
}

-- 글꼴: 아이콘을 한 칸 크기로 박아 넣은 Sarasa Fixed K snkii (볼트 「글꼴」 참고)
-- Windows 는 사용자 설치 글꼴을 못 찾은 적이 있어 폴더를 직접 지정
if is_windows then
  config.font_dirs = { wezterm.home_dir .. '\\AppData\\Local\\Microsoft\\Windows\\Fonts' }
end
config.font = wezterm.font_with_fallback {
  'Sarasa Fixed K snkii',
  'Sarasa Fixed K',
  'JetBrainsMono Nerd Font Mono',
}
config.font_size = is_mac and 16 or 12.5
config.line_height = 1.08

config.color_scheme = 'GruvboxDarkHard'
config.colors = {
  foreground = gruvbox.fg,
  cursor_bg = gruvbox.yellow,
  cursor_fg = gruvbox.bg0_h,
  cursor_border = gruvbox.yellow,
  selection_bg = gruvbox.bg2,
  selection_fg = gruvbox.fg,
  split = gruvbox.bg2,
  tab_bar = {
    background = gruvbox.bg0_h,
    inactive_tab_edge = gruvbox.bg0_h,
    active_tab = { bg_color = gruvbox.bg1, fg_color = gruvbox.fg },
    inactive_tab = { bg_color = gruvbox.bg0_h, fg_color = gruvbox.gray },
    inactive_tab_hover = { bg_color = gruvbox.bg0_s, fg_color = gruvbox.fg },
    new_tab = { bg_color = gruvbox.bg0_h, fg_color = gruvbox.gray },
    new_tab_hover = { bg_color = gruvbox.bg0_s, fg_color = gruvbox.yellow },
  },
}

-- 배경: 반투명 Gruvbox 그라데이션 + 위쪽 모서리의 은은한 파랑·보라 빛.
-- macOS 는 창 뒤를 흐리게 비추고(유리 효과), Windows 는 Acrylic 으로 같은 느낌을 낸다.
config.background = {
  {
    source = { Gradient = { colors = { gruvbox.bg0_h, gruvbox.bg0 }, orientation = { Linear = { angle = -90.0 } } } },
    width = '100%',
    height = '100%',
    opacity = 0.84,
  },
  {
    source = { Gradient = { colors = { gruvbox.blue, gruvbox.bg0_h }, orientation = { Radial = { cx = 0.1, cy = 0.0, radius = 0.9 } } } },
    width = '100%',
    height = '100%',
    opacity = 0.10,
  },
  {
    source = { Gradient = { colors = { gruvbox.purple, gruvbox.bg0_h }, orientation = { Radial = { cx = 0.95, cy = 0.05, radius = 0.8 } } } },
    width = '100%',
    height = '100%',
    opacity = 0.07,
  },
}
if is_mac then
  config.macos_window_background_blur = 40
elseif is_windows then
  config.win32_system_backdrop = 'Acrylic'
end

-- 창·탭: 여백을 두고, 탭바는 창 색에 녹아들게
config.window_padding = { left = 16, right = 16, top = 12, bottom = 8 }
config.window_frame = {
  font = wezterm.font { family = 'Sarasa Fixed K snkii', weight = 'Bold' },
  font_size = is_mac and 13 or 10.5,
  active_titlebar_bg = gruvbox.bg0_h,
  inactive_titlebar_bg = gruvbox.bg0_h,
}

-- macOS 창 위쪽: 애플 Liquid Glass 지침대로 막대에 따로 색을 칠하지 않고, 터미널의 유리 배경이
-- 창 맨 위까지 이어지게 한다. 신호등 버튼은 탭바 안에 들어간다.
if is_mac then
  local clear = 'rgba(0, 0, 0, 0)'
  -- 그림자를 켜 두면 macOS 27 이 반투명 창 모서리에 어긋난 테두리를 덧그려서 끈다
  config.window_decorations = 'INTEGRATED_BUTTONS|RESIZE|MACOS_FORCE_DISABLE_SHADOW'
  -- 제목 표시줄이 따로 없으므로 탭이 하나여도 탭바를 보여야 버튼이 글자를 가리지 않는다
  config.hide_tab_bar_if_only_one_tab = false
  config.show_close_tab_button_in_tabs = false -- 닫기는 Cmd+W
  config.show_tab_index_in_tab_bar = false
  config.window_frame.active_titlebar_bg = clear
  config.window_frame.inactive_titlebar_bg = clear
  local tab_bar = config.colors.tab_bar
  tab_bar.background = clear
  tab_bar.inactive_tab_edge = clear
  -- 반투명 색을 주면 글자 뒤에서 겹쳐 얼룩지므로, 현재 탭은 글자 밝기로만 구분한다
  tab_bar.active_tab = { bg_color = clear, fg_color = gruvbox.fg }
  tab_bar.inactive_tab = { bg_color = clear, fg_color = gruvbox.gray }
  tab_bar.new_tab = { bg_color = clear, fg_color = gruvbox.gray }
  config.colors.tab_bar = tab_bar
  -- WezTerm 이 비워 두는 폭이 새 신호등 버튼 간격보다 좁아 첫 탭이 초록 버튼과 겹치므로 조금 더 민다
  wezterm.on('update-status', function(window)
    window:set_left_status(window:get_dimensions().is_full_screen and '' or '  ')
  end)
end

config.inactive_pane_hsb = { saturation = 0.85, brightness = 0.7 } -- 분할했을 때 안 쓰는 칸은 살짝 어둡게

-- 터미널 안 이미지: iTerm2·Sixel 은 기본 지원, Kitty 그래픽 프로토콜은 켜야 한다 (yazi·timg·일부 AI CLI 가 씀)
config.enable_kitty_graphics = true

-- 커서: 홈페이지 타자기처럼 노란 막대가 깜빡임
config.default_cursor_style = 'BlinkingBar'
config.cursor_blink_rate = 720
config.cursor_blink_ease_in = 'Constant'
config.cursor_blink_ease_out = 'Constant'

return config
