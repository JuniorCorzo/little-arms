# Rex GUI client feature inventory (from the official docs)

Source: `~/Work/little-arms-research/web/llms-full.txt` (the docs as one file). Lines read in full: 28–2949 (Customize + Automate + Build pages) and 9286–11083 (Mac/iOS reference, Lua API, Events, Privacy). A few facts were also pulled from the Server API reference (`/reference/api`, lines ~7726–8225: `client.action`, `client.key`, `client.keymap`, `client.perform`, `client.reply`, `client.set_label`, `client.set_script`), because sections 4, 5 and 7 can't be answered without them. Those facts are marked **[api-ref]**. Everything else in 2950–9285 was skipped, since someone else is covering it.

Page sources (each section below links its own):

- Config: <https://www.superlogical.com/rex/docs/customize/config>
- Keyboard Shortcuts: <https://www.superlogical.com/rex/docs/customize/keyboard-shortcuts>
- Key Sequences: <https://www.superlogical.com/rex/docs/customize/key-sequences>
- Key Modes: <https://www.superlogical.com/rex/docs/customize/key-modes>
- Custom Actions: <https://www.superlogical.com/rex/docs/customize/actions>
- Custom UI: <https://www.superlogical.com/rex/docs/customize/custom-ui>
- The CLI: <https://www.superlogical.com/rex/docs/automate/cli>
- Agents: <https://www.superlogical.com/rex/docs/automate/agent-skill>
- Lua Scripts: <https://www.superlogical.com/rex/docs/automate/lua-scripts>
- Lua Events: <https://www.superlogical.com/rex/docs/automate/lua-events>
- Shell Scripting: <https://www.superlogical.com/rex/docs/automate/shell-scripting>
- Server API (guide): <https://www.superlogical.com/rex/docs/automate/server-api>
- Program Status Protocol: <https://www.superlogical.com/rex/docs/build/program-status>
- Mac Actions: <https://www.superlogical.com/rex/docs/reference/mac-actions>
- Mac Settings: <https://www.superlogical.com/rex/docs/reference/mac-settings>
- iOS Actions: <https://www.superlogical.com/rex/docs/reference/ios-actions>
- iOS Settings: <https://www.superlogical.com/rex/docs/reference/ios-settings>
- Lua API: <https://www.superlogical.com/rex/docs/reference/lua>
- Events: <https://www.superlogical.com/rex/docs/reference/events>
- Privacy & Telemetry: <https://www.superlogical.com/rex/docs/reference/privacy>
- Server API methods **[api-ref]**: <https://www.superlogical.com/rex/docs/reference/api>

---

## 1. Mac actions (command palette)

Source: <https://www.superlogical.com/rex/docs/reference/mac-actions>

"This page lists every action in the Rex for Mac command palette. Use the name to bind a key or to run it with `rex do`."

- **224 actions** in 10 categories: Window 4, App 20, Session 13, Host 6, Tab 13, Pane 61, Keys 3, Find 3, View 16, Settings 85.
- **Tags:** the page says "Anything tagged Bleeding Edge … is on that update channel and not yet in Preview". **In this snapshot, none of the 224 entries has a Bleeding Edge tag, or any other tag.** The only tag markup in the reference pages is the `Developer Mode` tag on the Mac Settings › Developer section (and "Needs Developer Mode" on its settings).
- The "Description" column is the short text the docs print after the title (most actions have none). "Search keywords" is the hidden keyword text the palette search matches. Copy it to get the same palette search behavior.
- "iOS" means the same name appears in the iOS command palette.
- Shortcuts are written exactly as in the docs (`cmd` = Command; `[DigitN]` = a physical key, see §4).

### Window (4)

| # | Action | Name | Description | Default shortcut(s) | iOS | Search keywords |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | New Window | `client.window.new` | - | `shift+cmd+n` | yes | create workspace window |
| 2 | Close Window | `client.window.close` | - | `shift+cmd+w` | yes | close workspace window |
| 3 | Toggle Full Screen | `client.window.fullscreen.toggle` | - | `ctrl+cmd+f` | - | full screen fullscreen enter exit window |
| 4 | Close | `client.close` | Closes the focused pane, else the selected tab, else the window. | `cmd+w` | yes | close pane tab window focused |

### App (20)

| # | Action | Name | Description | Default shortcut(s) | iOS | Search keywords |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Command Palette… | `client.palette.toggle` | - | `shift+cmd+p` | yes | command palette search commands actions |
| 2 | Settings… | `client.settings` | - | `cmd+,` | yes | preferences settings options configure |
| 3 | Rex Diagnostics | `client.diagnostics` | - | `shift+cmd+,` | yes | diagnostics logs debug troubleshoot server report |
| 4 | Open Onboarding Session… | `client.onboarding` | - | - | - | onboarding welcome setup get started tour walkthrough migrate import keybindings theme appearance ghostty tmux zellij agent |
| 5 | Grant System Permissions… | `client.permissions` | - | - | - | permissions privacy security full disk access screen recording system audio grant allow system settings tcc |
| 6 | Toggle Visibility | `client.visibility.toggle` | Shows Rex from any app, or hides it when it's in front. | - | - | show hide rex global hotkey summon bring to front focus toggle_visibility |
| 7 | Copy Version Info | `client.version.copy` | Copies the app and server versions to the clipboard. | - | yes | version build number copy clipboard about app server release |
| 8 | Copy Debug Info | `client.debug.copy` | Copies a report of the app, system, server, and host state to the clipboard. | - | yes | debug debugging info report copy clipboard diagnostics troubleshoot support bug commit build environment |
| 9 | Pair Device with QR Code… | `client.pair_device` | - | - | - | pair device qr code scan iphone ipad ios mobile tailscale connect link |
| 10 | Install Update | `client.update.accept` | The menu shows the current update's own title; this is the static fallback. | `shift+cmd+u` | - | update install retry app application version upgrade sparkle |
| 11 | Relaunch when Idle | `client.update.accept_when_idle` | Relaunches into a downloaded update once Rex's windows are out of sight. | `alt+shift+cmd+u` | - | update install relaunch restart idle later automatic |
| 12 | Check for Updates in Background | `client.update.check` | Checks for a Rex update without showing anything, and returns what it found. | - | - | update check background quiet silent app application version sparkle |
| 13 | Report Update Status | `client.update.status` | Returns the running version, the update settings, and the updater's state. | - | - | update status version build channel feed state report sparkle |
| 14 | Install Update and Relaunch | `client.update.install` | Downloads the available Rex update if needed, installs it, and relaunches without asking. | - | - | update install download relaunch restart upgrade app application sparkle unattended |
| 15 | Set Update Automation | `client.update.set_automation` | Chooses whether Rex only offers updates, downloads them, or installs them. | - | - | update automatic automation download install notify setting preference |
| 16 | Set Update Channel | `client.update.set_channel` | Chooses the release channel Rex updates from. | - | - | update channel feed preview snapshot bleeding edge release setting preference |
| 17 | Dismiss Notice | `client.notice.dismiss` | - | `shift+cmd+.` | - | dismiss notice banner alert hide |
| 18 | Change Shortcut… | `client.shortcuts.edit` | - | - | - | keyboard key binding bindings keybinding keybindings rebind record hotkey shortcut |
| 19 | Install Rex for Agents | `client.agents.setup` | Installs the Rex skill and hooks for Claude Code, Codex, and other agents. | - | yes | `rex skill` install agent agents coding ai claude code codex cursor copilot gemini hook hooks setup |
| 20 | Restart Server… | `client.server.restart` | Stops the local Rex server and starts it again. | - | - | restart reload relaunch reboot stop start server rex daemon process local |

### Session (13)

| # | Action | Name | Description | Default shortcut(s) | iOS | Search keywords |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | New Session | `session.new` | - | `cmd+n` | yes | create session add |
| 2 | New Session on Host… | `session.new.on_host` | - | `alt+cmd+n` | - | create session add host remote server machine choose |
| 3 | Change Session… | `session.switch` | - | `cmd+k` | yes | session switch jump go |
| 4 | Go to Session | `session.select` | - | - | yes | session select show jump go identifier id |
| 5 | Next Session | `session.next` | - | - | yes | cycle session forward |
| 6 | Previous Session | `session.previous` | - | - | yes | cycle session back |
| 7 | Rename Session | `session.rename` | - | - | yes | rename session name title |
| 8 | Close Session | `session.close` | - | - | yes | close kill destroy delete session |
| 9 | Undo Close | `session.undo_close` | Reopens the pane you closed most recently. Repeat to reopen the one before. | `shift+cmd+t` | - | undo close reopen restore closed pane split tab |
| 10 | Refresh Sessions | `session.refresh` | - | `cmd+r` | yes | reload sync sessions |
| 11 | Collapse Session | `session.collapse` | - | - | - | collapse fold hide session sidebar tabs |
| 12 | Expand Session | `session.expand` | - | - | - | expand unfold show open session sidebar tabs |
| 13 | Collapse Other Sessions | `session.collapse_others` | - | - | - | collapse fold hide other all sessions sidebar focus |

### Host (6)

| # | Action | Name | Description | Default shortcut(s) | iOS | Search keywords |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Switch Host | `client.host.switch` | - | - | - | host remote machine server switch go |
| 2 | Add Remote Host… | `client.host.add` | - | - | yes | host remote add server machine url http https connect |
| 3 | Remove Host… | `client.host.remove` | - | - | yes | remove forget delete disconnect host remote server machine |
| 4 | Disconnect Host… | `client.host.disconnect` | - | - | - | disconnect pause stop offline turn off sleep host remote server machine |
| 5 | Connect Host… | `client.host.connect` | - | - | - | connect resume start online turn on wake host remote server machine |
| 6 | Forward Port… | `client.host.forward_port` | - | - | yes | port forward forwarding tunnel localhost open browser ssh `-L` local remote host |

### Tab (13)

| # | Action | Name | Description | Default shortcut(s) | iOS | Search keywords |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | New Tab | `client.tab.new` | - | `cmd+t` | yes | create tab window add |
| 2 | Close Tab | `client.tab.close` | - | `alt+cmd+w` | yes | close tab window |
| 3 | Close Other Tabs | `client.tab.close_others` | - | - | yes | close other tabs windows kill only keep |
| 4 | Rename Tab | `client.tab.rename` | - | - | yes | rename tab window name title |
| 5 | Show Next Tab | `client.tab.next` | - | `ctrl+tab`, `shift+cmd+]` | yes | cycle tab window forward |
| 6 | Show Previous Tab | `client.tab.previous` | - | `ctrl+shift+tab`, `shift+cmd+[` | yes | cycle tab window back |
| 7 | Go to Tab | `client.tab.goto` | - | `cmd+[Digit1]`, `cmd+[Digit2]`, `cmd+[Digit3]`, `cmd+[Digit4]`, `cmd+[Digit5]`, `cmd+[Digit6]`, `cmd+[Digit7]`, `cmd+[Digit8]`, `cmd+[Digit9]` | yes | tab window select number index jump go |
| 8 | Move Tab | `client.tab.move` | - | - | yes | move tab window reorder |
| 9 | Move Tab Backward | `client.tab.move.backward` | - | `ctrl+shift+pageup` | yes | move tab window reorder left up earlier |
| 10 | Move Tab Forward | `client.tab.move.forward` | - | `ctrl+shift+pagedown` | yes | move tab window reorder right down later |
| 11 | Move Tab to New Window | `client.tab.move_to_new_window` | - | - | yes | move tab new window tear off detach separate pop out own |
| 12 | Mute Tab | `client.tab.mute` | - | - | - | mute unmute silence quiet tab sound notification alert badge |
| 13 | Mark as Unread | `client.tab.unread` | - | `alt+cmd+u` | - | mark unread read tab pane later remind come back dot flag inbox |

### Pane (61)

| # | Action | Name | Description | Default shortcut(s) | iOS | Search keywords |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Split Pane | `pane.split` | - | - | yes | pane split terminal divide new |
| 2 | Split Pane Left | `pane.split.left` | - | `shift+cmd+left` | yes | pane split terminal divide new left |
| 3 | Split Pane Right | `pane.split.right` | - | `cmd+d`, `shift+cmd+right` | yes | pane split terminal divide new right |
| 4 | Split Pane Up | `pane.split.up` | - | `shift+cmd+up` | yes | pane split terminal divide new above up |
| 5 | Split Pane Down | `pane.split.down` | - | `shift+cmd+d`, `shift+cmd+down` | yes | pane split terminal divide new below down |
| 6 | Split Pane Best Fit | `pane.split.auto` | - | `cmd+enter` | yes | pane split terminal divide new automatic best fit |
| 7 | Focus Pane | `pane.focus` | - | - | - | pane focus navigate |
| 8 | Focus Pane Left | `pane.focus.left` | - | `alt+cmd+left` | yes | pane focus navigate left |
| 9 | Focus Pane Right | `pane.focus.right` | - | `alt+cmd+right` | yes | pane focus navigate right |
| 10 | Focus Pane Up | `pane.focus.up` | - | `alt+cmd+up` | yes | pane focus navigate up above |
| 11 | Focus Pane Down | `pane.focus.down` | - | `alt+cmd+down` | yes | pane focus navigate down below |
| 12 | Focus Next Pane | `pane.focus_next` | - | `cmd+]` | yes | pane focus next forward |
| 13 | Focus Previous Pane | `pane.focus_previous` | - | `cmd+[` | yes | pane focus previous back |
| 14 | Navigate Back | `client.navigate.back` | Goes back to the pane you were in before this one, in any tab or session. Repeat to keep going back. | `alt+cmd+[` | - | navigate back history browser previous next pane tab session |
| 15 | Navigate Forward | `client.navigate.forward` | Returns to the pane that Navigate Back left. Repeat to go forward again. | `alt+cmd+]` | - | navigate forward history browser previous next pane tab session |
| 16 | Move Pane | `pane.move` | - | - | - | pane move swap rearrange |
| 17 | Move Pane Left | `pane.move.left` | - | `alt+shift+cmd+left` | yes | pane move swap rearrange left |
| 18 | Move Pane Right | `pane.move.right` | - | `alt+shift+cmd+right` | yes | pane move swap rearrange right |
| 19 | Move Pane Up | `pane.move.up` | - | `alt+shift+cmd+up` | yes | pane move swap rearrange up above |
| 20 | Move Pane Down | `pane.move.down` | - | `alt+shift+cmd+down` | yes | pane move swap rearrange down below |
| 21 | Float Pane | `pane.float` | - | `alt+cmd+enter` | yes | pane float floating window dock undock detach overlay pop out tile |
| 22 | New Floating Pane | `pane.new_floating` | - | - | yes | pane new create open float floating window terminal overlay popup scratchpad |
| 23 | Minimize Floating Window | `pane.minimize_floating` | - | `alt+cmd+m` | yes | pane floating window hide show toggle minimize minimise restore taskbar capsule stash scratchpad |
| 24 | Minimize All Floating Windows | `pane.minimize_all_floating` | - | `alt+shift+cmd+enter` | yes | pane floating windows all hide show toggle minimize minimise restore taskbar capsule stash scratchpad |
| 25 | Zoom Pane | `pane.zoom` | - | `shift+cmd+enter` | yes | pane zoom maximize restore terminal |
| 26 | Close Pane | `pane.close` | - | `cmd+w` | yes | pane close remove terminal |
| 27 | Close Other Panes | `pane.close_others` | - | - | yes | close other panes kill only keep focused |
| 28 | Balance Splits | `pane.balance` | - | - | yes | pane split balance equalize equalise evenly distribute resize layout |
| 29 | Resize Pane | `pane.resize` | - | - | yes | pane resize grow shrink divider wider narrower taller shorter |
| 30 | Move Pane to New Tab | `pane.move_to_new_tab` | - | - | yes | pane block move new window tab detach split |
| 31 | Move Pane to Tab… | `pane.move_to_tab` | - | - | yes | pane block move tab window send other existing join |
| 32 | Go to Directory… | `pane.go_to_directory` | - | `shift+cmd+g` | yes | go to directory folder path cd new tab open navigate |
| 33 | Go to Anything… | `pane.go_to` | - | `cmd+p` | yes | go to anything pane block tab session agent jump switch navigate find search tree overview |
| 34 | View Activity… | `pane.view_activity` | - | - | yes | view activity active working blocked failed done agents programs status priority |
| 35 | Insert Path… | `pane.insert_path` | - | `ctrl+cmd+i` | yes | insert path file folder directory cursor type paste complete browse |
| 36 | Insert Photo… | `pane.insert_photo` | Sends photos from your library to the terminal and types their paths. | - | yes | insert photo image picture library screenshot upload attach send path |
| 37 | Insert File… | `pane.insert_file` | Sends files from this device to the terminal and types their paths. | - | yes | insert file document files finder upload attach send path |
| 38 | Copy Block ID | `pane.copy_id` | Copies the focused block's ID to the clipboard. | - | yes | pane block id identifier copy clipboard target agent capture |
| 39 | Rename Pane | `pane.rename` | - | - | yes | rename pane block name title label |
| 40 | Paste into Pane | `pane.paste` | Pastes the clipboard into the focused terminal. | - | yes | paste clipboard insert text terminal |
| 41 | Copy from Pane | `pane.copy` | Copies the focused terminal's selection to the clipboard. | - | yes | copy selection clipboard text terminal |
| 42 | Select All in Pane | `pane.select_all` | Selects everything in the focused terminal, including its scrollback. | - | yes | select all selection text terminal scrollback |
| 43 | Enter Copy Mode | `pane.copy_mode.enter` | Moves through the focused terminal's scrollback and selects text with the keyboard. | `shift+cmd+c` | - | copy mode vim vi tmux keyboard select scrollback visual yank cursor |
| 44 | Exit Copy Mode | `pane.copy_mode.exit` | Leaves copy mode and scrolls the terminal back to where it was. | `esc`, `q` | - | copy mode leave cancel quit escape |
| 45 | Move Copy Mode Cursor | `pane.copy_mode.move` | Moves copy mode's cursor by a character, word, line, screen, or paragraph, or scrolls the view a row. | `h`, `left`, `l`, `right`, `k`, `up`, `j`, `down`, `w`, `b`, `e`, `shift+w`, `shift+b`, `shift+e`, `0`, `home`, `shift+6`, `shift+4`, `end`, `shift+h`, `shift+m`, `shift+l`, `ctrl+u`, `ctrl+d`, `ctrl+b`, `pageup`, `ctrl+f`, `pagedown`, `ctrl+y`, `ctrl+e`, `g`, `shift+g`, `shift+[`, `shift+]` | - | copy mode cursor motion word line page scroll history paragraph |
| 46 | Select in Copy Mode | `pane.copy_mode.select` | Starts or ends a character, line, or block selection at copy mode's cursor. | `v`, `shift+v`, `ctrl+v` | - | copy mode visual selection character line block rectangle |
| 47 | Swap Copy Mode Selection Ends | `pane.copy_mode.swap_ends` | Moves copy mode's cursor to the other end of the selection. | `o` | - | copy mode selection other end anchor swap |
| 48 | Yank Copy Mode Selection | `pane.copy_mode.yank` | Copies copy mode's selection to the clipboard and leaves copy mode. | `y`, `enter` | - | copy mode yank selection clipboard |
| 49 | Yank to End of Line in Copy Mode | `pane.copy_mode.copy_to_line_end` | Copies from copy mode's cursor to the end of its line and leaves copy mode. | `shift+d` | - | copy mode yank end of line clipboard |
| 50 | Search in Copy Mode | `pane.copy_mode.search` | Searches the scrollback from copy mode's cursor. | `/`, `shift+/` | - | copy mode search find forward backward |
| 51 | Repeat Copy Mode Search | `pane.copy_mode.search_again` | Moves copy mode's cursor to the next or previous match of the last search. | `n`, `shift+n` | - | copy mode search next previous match repeat |
| 52 | Find Character in Copy Mode | `pane.copy_mode.find` | Moves copy mode's cursor to the character typed next, in the cursor's line. | `f`, `shift+f`, `t`, `shift+t` | - | copy mode find character line till jump |
| 53 | Repeat Copy Mode Character Find | `pane.copy_mode.find_again` | Repeats the last character search in the cursor's line. | `;`, `,` | - | copy mode find character repeat reverse |
| 54 | Type Copy Mode Count | `pane.copy_mode.count` | Adds a digit to the count that repeats copy mode's next motion. | `0`, `1`, `2`, `3`, `4`, `5`, `6`, `7`, `8`, `9` | - | copy mode count repeat number prefix |
| 55 | Send Key | `pane.send_key` | Sends one key to the focused terminal, as if it had been pressed there. | `cmd+backspace`, `cmd+left`, `cmd+right`, `alt+left`, `alt+right` | yes | send key terminal press chord binding |
| 56 | Send Key to Server | `client.key.forward` | Sends the key that performed it to the focused terminal, for a script to answer. | - | - | send key forward server script lua binding |
| 57 | Jump to Previous Prompt | `client.prompt.previous` | - | `cmd+up` | yes | jump scroll previous prompt command mark shell integration up back history |
| 58 | Jump to Next Prompt | `client.prompt.next` | - | `cmd+down` | yes | jump scroll next prompt command mark shell integration down forward |
| 59 | Scroll Page Up | `client.scroll.page_up` | - | - | yes | scroll page up back scrollback history |
| 60 | Scroll Page Down | `client.scroll.page_down` | - | - | yes | scroll page down forward scrollback history |
| 61 | Quick Look | `client.quick_look` | Previews the files and web links on screen in Quick Look. | `cmd+y` | - | quick look preview file image link path url web pointer hover |

### Keys (3)

| # | Action | Name | Description | Default shortcut(s) | iOS | Search keywords |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Enter Mode | `client.mode.enter` | Makes the keys a mode binds perform, until the mode is left. | - | - | mode enter key table prefix resize modal |
| 2 | Exit Mode | `client.mode.exit` | - | - | - | mode exit leave quit key table escape |
| 3 | Exit All Modes | `client.mode.exit_all` | - | - | - | mode exit leave quit all key table escape |

### Find (3)

| # | Action | Name | Description | Default shortcut(s) | iOS | Search keywords |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Find… | `client.find.open` | - | `cmd+f` | - | find search text scrollback highlight |
| 2 | Find Next | `client.find.next` | - | `cmd+g` | - | find search next forward match |
| 3 | Find Previous | `client.find.previous` | - | `shift+cmd+g` | - | find search previous back match |

### View (16)

| # | Action | Name | Description | Default shortcut(s) | iOS | Search keywords |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Increase Font Size | `client.font.increase` | - | `shift+cmd+=`, `cmd+=` | yes | terminal font size larger bigger increase zoom text typography |
| 2 | Decrease Font Size | `client.font.decrease` | - | `cmd+-` | yes | terminal font size smaller decrease zoom text typography |
| 3 | Reset Font Size | `client.font.reset` | - | `cmd+[Digit0]` | yes | terminal font size reset default original text typography |
| 4 | Toggle Sidebar | `client.sidebar.toggle` | - | `cmd+/` | yes | sidebar collapse expand fold hide show tabs |
| 5 | Toggle Activity | `client.sidebar.activity.toggle` | - | `cmd+.` | yes | activity mode view filter working waiting attention programs status sidebar tabs |
| 6 | Show Activity by Session | `client.sidebar.activity.by_session` | - | - | - | activity mode view filter group grouping by session sessions sidebar tabs |
| 7 | Show Activity by Priority | `client.sidebar.activity.by_priority` | - | - | - | activity mode view filter group grouping by priority blocked failed done working idle sidebar tabs |
| 8 | Focus Tab Filter | `client.sidebar.filter.focus` | - | `alt+cmd+f` | yes | filter search find type query focus keyboard sidebar activity tabs sessions hosts |
| 9 | Toggle Toolbar Layout | `client.tab_style.toggle` | - | `shift+cmd+s` | - | toolbar layout tab style orientation sidebar horizontal vertical view |
| 10 | Reveal Toolbar | `client.toolbar.reveal` | - | `alt+cmd+t` | - | show reveal peek toolbar tab bar title row hover auto-hide hidden view |
| 11 | Reveal Pane Header | `client.pane_header.reveal` | - | `alt+shift+cmd+t` | - | show reveal peek pane header title hover hidden focused pane view |
| 12 | Change Theme… | `client.theme.change` | - | - | yes | theme colour color scheme palette appearance |
| 13 | Import Theme File | `client.theme.import` | Imports a Ghostty theme or iTerm color file and selects it. | - | - | theme import ghostty iterm file colour color scheme palette |
| 14 | Switch Appearance Mode | `client.appearance.switch_mode` | - | - | yes | appearance mode light dark toggle color scheme |
| 15 | Copy Config File Path | `client.config.copy_path` | - | - | yes | config configuration file path copy clipboard init.lua lua keybindings shortcuts settings location where |
| 16 | Reload Config | `client.config.reload` | - | - | - | config configuration reload reread apply init.lua lua keybindings shortcuts settings |

### Settings (85)

| # | Action | Name | Description | Default shortcut(s) | iOS | Search keywords |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Notification Position | `client.setting.notifications.overview.position` | Chooses where floating notifications appear in the window. | - | - | in-app notifications placement banner location anchor top bottom left center right setting preference |
| 2 | Show Activity in Tabs | `client.setting.notifications.activity.tab_activity` | Shows or hides program activity on tabs. | - | - | program status tab indicators working dots progress pie needs attention badge agent setting preference |
| 3 | Include Idle Processes in Activity | `client.setting.notifications.activity.idle_in_activity` | Keeps tabs whose programs are idle in the Activity filter and popup. | - | - | idle processes agents ready activity filter popup keep show setting preference |
| 4 | Show System Notifications | `client.setting.notifications.activity.system_notifications` | Sends a system notification when a program reports a status in the background. | - | - | program agent background notifications notify when done blocked macos setting preference |
| 5 | Badge Dock Icon | `client.setting.notifications.activity.dock_badge` | Shows on the Dock icon how many tabs need attention. | - | - | dock badge count app icon unread red badge program activity setting preference |
| 6 | Play Activity Sounds | `client.setting.notifications.activity.sounds` | Plays a sound when a program is blocked, fails, or finishes. | - | - | sound audio chime alert beep bell mute silence program finished blocked error setting preference |
| 7 | Activity Sound Volume | `client.setting.notifications.activity.sound_volume` | Sets how loud the activity sounds play. | - | - | volume loudness louder quieter sound level alert gain boost setting preference |
| 8 | Working Status Activity | `client.setting.notifications.activity.status_working` | Changes what Rex does for programs that are working. | - | - | working status busy progress running spinner program activity enable disable setting preference |
| 9 | Blocked Status Activity | `client.setting.notifications.activity.status_blocked` | Changes what Rex does for programs waiting for an answer. | - | - | blocked status waiting question permission approval program activity enable disable setting preference |
| 10 | Error Status Activity | `client.setting.notifications.activity.status_error` | Changes what Rex does for programs reporting an error. | - | - | error status failed failure program activity enable disable setting preference |
| 11 | Done Status Activity | `client.setting.notifications.activity.status_done` | Changes what Rex does for programs that finish. | - | - | done status finished complete success program activity enable disable setting preference |
| 12 | Terminal Notifications | `client.setting.notifications.macos.terminal_notifications` | Lets terminal programs send native notifications. | - | - | osc 9 osc 777 desktop notification notify-send native programs escape sequence setting preference |
| 13 | Color Scheme | `client.setting.interface.appearance.scheme` | Follows the system appearance or always uses light or dark colors. | - | yes | appearance light dark auto automatic system night mode colour setting preference |
| 14 | Interface Style | `client.setting.interface.appearance.style` | Chooses Glass or Classic interface materials. | - | - | glass classic liquid glass material native modern opaque translucent setting preference |
| 15 | Tint with Theme | `client.setting.interface.appearance.tint` | Applies the selected theme's colors to interface surfaces. | - | yes | tint theme colors colours palette themed blend use theme interface surfaces setting preference |
| 16 | Use Glass for Panes | `client.setting.interface.appearance.glass` | Adds glass to panes while the Glass interface style is chosen. | - | - | pane glass liquid glass material transparency no glass remove setting preference |
| 17 | Toolbar Layout | `client.setting.interface.toolbar.layout` | Places the toolbar and its tabs above the panes or down either side. | - | - | tab style placement horizontal vertical tabs sidebar position above left right side setting preference |
| 18 | Toolbar Behavior | `client.setting.interface.toolbar.auto_hide_toolbar` | Always shows the toolbar, shows it on hover, or hides it. | - | - | always show on hover hidden auto-hide autohide toolbar tab bar title row reveal minimal setting preference |
| 19 | Tabs Fill Available Space | `client.setting.interface.tab_behavior.fill` | Expands horizontal tabs equally to fill the tab bar. | - | - | tab width stretch expand full equal width horizontal tabs bar setting preference |
| 20 | Use Color for Tab Icons | `client.setting.interface.tabs.color` | Chooses when tab icons draw in color. | - | - | colour monochrome grayscale tab icons always never active panes tabs setting preference |
| 21 | Shell Icon Theme | `client.setting.interface.tabs.shell_icon_theme` | Chooses how shell icons are colored. | - | - | shell colors colours terminal icon palette default use theme accent glyph setting preference |
| 22 | Tab Icon Count | `client.setting.interface.tabs.count` | Sets how many pane icons a tab shows. | - | - | show tab icons count number how many pane icons stack none hide setting preference |
| 23 | Pane Style | `client.setting.interface.panes.density` | Chooses Comfortable or Compact pane surfaces and spacing. | - | - | compact comfortable pane density padding gaps spacing setting preference |
| 24 | Pane Header Behavior | `client.setting.interface.panes.headers` | Always shows pane headers, shows them on hover, or hides them. | - | - | pane headers titles show hide always on hover hidden never floating setting preference |
| 25 | Sidebar Text Size | `client.setting.interface.window.sidebar_text_size` | Sets the size of session and tab titles in the sidebar. | - | - | sidebar text size tab session title larger bigger row height follow system setting preference |
| 26 | Preserve Width When Resizing Sidebar | `client.setting.interface.window.window_width` | Keeps the window's width when the sidebar shows or hides. | - | - | keep preserve window width fixed size show hide toggle collapse sidebar resize panes setting preference |
| 27 | Sidebar Swipe Gesture | `client.setting.interface.window.sidebar_swipe` | Chooses which swipe shows or hides the sidebar. | - | - | gesture swipe option-swipe trackpad magic mouse two finger toggle sidebar off setting preference |
| 28 | Padding X | `client.setting.interface.pane_padding.horizontal` | Sets the space to the left and right of terminal text. | - | - | horizontal padding x left right side inset margin gutter terminal pane setting preference |
| 29 | Padding Y | `client.setting.interface.pane_padding.vertical` | Sets the space below terminal text, and above it when pane headers are hidden. | - | - | vertical padding y top bottom inset margin terminal pane setting preference |
| 30 | Fill Padding with Program Colors | `client.setting.interface.pane_padding.color` | Lets a full-screen program color the padding. | - | - | padding color colour extend background edge cells window-padding-color full screen tui editor setting preference |
| 31 | Include Pane Header in Program Colors | `client.setting.interface.pane_padding.program_background` | Colors the pane header to match the program while the padding fills. | - | - | match program backgrounds tint pane header color editor neovim vim blend setting preference |
| 32 | Highlight Active Pane Edges | `client.setting.interface.active_panes.active_border` | Highlights the edges of the focused pane. | - | yes | border outline focus ring active focused pane highlight edge indicator setting preference |
| 33 | Active Pane Highlight Color | `client.setting.interface.active_panes.active_border_color` | Chooses the color of the active pane highlight. | - | yes | accent theme terminal text foreground border color focus ring swatch palette red blue green yellow cyan magenta setting preference |
| 34 | Active Pane Highlight Opacity | `client.setting.interface.active_panes.active_border_opacity` | Sets how strongly the active pane highlight draws. | - | yes | opacity transparency alpha faint subtle strength border focus ring highlight setting preference |
| 35 | Animate Active Pane Highlight | `client.setting.interface.active_panes.active_border_animation` | Fades or moves the highlight to the newly focused pane, or switches it at once. | - | yes | fade move crossfade glide slide animation transition border focus instant off setting preference |
| 36 | Fade Inactive Panes | `client.setting.interface.active_panes.fade` | Fades unfocused panes' surfaces, content, both, or neither. | - | - | dim opacity unfocused inactive surface content both neither off setting preference |
| 37 | Fade Panes for Inactive Windows | `client.setting.interface.active_panes.inactive_window` | Fades panes in windows that aren't in front. | - | - | window inactive focus background window switch apps deactivation dim content setting preference |
| 38 | Autobalance Splits | `client.setting.interface.splits_focus.autobalance` | Evenly resizes a tab's panes when one opens or closes. | - | yes | balance panes equalize even equal size new close split resize divider setting preference |
| 39 | Focus Follows Mouse | `client.setting.interface.splits_focus.focus_follows_mouse` | Focuses a pane when the pointer moves over it. | - | - | hover pointer cursor sloppy focus mouse active pane without clicking setting preference |
| 40 | Use Trackpad Gestures | `client.setting.interface.gestures.use_gestures` | Turns trackpad gestures for panes and the sidebar on or off. | - | - | gestures pinch zoom magnify spread swipe sidebar trackpad two finger disable setting preference |
| 41 | Animation Style | `client.setting.interface.animation.style` | Chooses how panes move, open, and close. | - | yes | snappy natural off spring bounce motion disable animations instant speed pane split sidebar setting preference |
| 42 | App Icon | `client.setting.interface.app_icon.selection` | Chooses the artwork of Rex's app icon. | - | - | application dock icon custom alternate bright twilight vibe shell spook terminal prompt ghost default dynamic artwork setting preference |
| 43 | Show App Icon | `client.setting.interface.app_icon.show_app_icon` | Shows Rex's icon in the Dock, the menu bar, or both. | - | - | dock menu bar menubar status item tray icon hide show visibility app switcher setting preference |
| 44 | Show Window on Launch | `client.setting.interface.launch.show_window` | Opens workspace windows when Rex launches. | - | - | open window startup launch in background hide restore windows start minimized setting preference |
| 45 | Light Theme | `client.setting.themes.light.palette` | Selects the theme used in light appearance. | - | yes | light mode theme day bright colors colour scheme palette setting preference |
| 46 | Use Extended Light Theme Palette | `client.setting.themes.light.extended_palette` | Uses the light theme's colors 16-255 instead of xterm's standard palette. | - | - | extended palette colors colours 16 255 xterm standard color cube grayscale light mode setting preference |
| 47 | Dark Theme | `client.setting.themes.dark.palette` | Selects the theme used in dark appearance. | - | yes | dark mode theme night dim colors colour scheme palette setting preference |
| 48 | Use Extended Dark Theme Palette | `client.setting.themes.dark.extended_palette` | Uses the dark theme's colors 16-255 instead of xterm's standard palette. | - | - | extended palette colors colours 16 255 xterm standard color cube grayscale dark mode setting preference |
| 49 | Terminal Font | `client.setting.terminal.typography.font` | Chooses the terminal typeface. | - | yes | font family typeface monospace menlo typography setting preference |
| 50 | Terminal Font Size | `client.setting.terminal.typography.size` | Sets the size terminal text starts at. | - | yes | font size text size larger smaller points pt typography default setting preference |
| 51 | Terminal Font Style | `client.setting.terminal.typography.style` | Chooses an installed face of the terminal font. | - | - | font style face variant italic regular light medium semibold book setting preference |
| 52 | Line Height | `client.setting.terminal.typography.line_height` | Adds or removes space between terminal lines. | - | - | line height cell height spacing leading adjust-cell-height taller compact setting preference |
| 53 | Character Spacing | `client.setting.terminal.advanced_fonts.character_spacing` | Tightens or widens terminal character spacing. | - | - | letter spacing kerning tracking cell width adjust-cell-width tighter wider pixels percent setting preference |
| 54 | Ligatures | `client.setting.terminal.advanced_fonts.ligatures` | Joins characters like -> and != into single symbols. | - | - | font features calt liga arrows operators fira code jetbrains mono setting preference |
| 55 | Render Bold and Italic | `client.setting.terminal.advanced_fonts.bold_italic` | Draws bold and italic text, only one of them, or neither. | - | - | font-style-bold font-style-italic disable bold italic upright both neither setting preference |
| 56 | Force Bold and Italic Styles | `client.setting.terminal.advanced_fonts.synthesize` | Draws faux bold and italic for fonts without their own. | - | - | font-synthetic-style synthesize faux fake pseudo bold italic oblique slant missing pixel font setting preference |
| 57 | Font Smoothing | `client.setting.terminal.advanced_fonts.smoothing` | Smooths the edges of terminal text. | - | - | antialiasing anti aliasing text rendering sharp font-thicken thicken setting preference |
| 58 | Fallback Fonts | `client.setting.terminal.advanced_fonts.fallback_fonts` | Chooses the fonts used for characters the terminal font lacks. | - | - | fallback font-family missing glyphs characters symbols icons nerd font cjk emoji order setting preference |
| 59 | Improve Text Contrast | `client.setting.terminal.colors.contrast` | Adjusts low-contrast text against its background. | - | yes | minimum contrast legibility accessibility unreadable faint pale ansi truecolor setting preference |
| 60 | Force Theme Palette for Text | `client.setting.terminal.colors.palette` | Maps RGB and extended text colors to the nearest theme color. | - | yes | force theme colors colours remap match palette ansi rgb truecolor 256 extended setting preference |
| 61 | Use Display P3 Color Space | `client.setting.terminal.colors.display_p3` | Reads theme and program colors as Display P3. | - | - | p3 wide gamut colour color space colorspace window-colorspace srgb saturated vivid setting preference |
| 62 | Cursor Blink Speed | `client.setting.terminal.cursor.blink` | Chooses how fast the cursor blinks. | - | yes | blink flashing steady slow fast normal off custom cursor caret setting preference |
| 63 | Cursor Blink Interval | `client.setting.terminal.cursor.interval` | Sets the time between cursor blinks. | - | - | blink interval speed duration frequency milliseconds ms custom cursor setting preference |
| 64 | Cursor Style | `client.setting.terminal.cursor.style` | Chooses a block, bar, or underline cursor. | - | yes | cursor shape beam caret block bar underline setting preference |
| 65 | Force Cursor Style | `client.setting.terminal.cursor.force` | Ignores programs' requests to change the cursor's shape. | - | yes | override application ignore cursor shape requests setting preference |
| 66 | Cursor Shaders | `client.setting.terminal.cursor.shaders` | Draws a trail shader behind terminal cursors. | - | yes | cursor trail effect animation smear glow ghostty shader custom-shader shadertoy setting preference |
| 67 | Cursor Shader | `client.setting.terminal.cursor.shader` | Chooses the effect cursor shaders draw. | - | yes | cursor shader trail style effect warp sweep comet blaze tapered rainbow gradient frozen setting preference |
| 68 | Show Key Sequence Hints | `client.setting.terminal.keyboard.sequence_hints` | Shows the keys that can follow the first key of a sequence. | - | - | which-key which key prefix leader chord key sequence popup overlay pill setting preference |
| 69 | Option Key | `client.setting.terminal.keyboard.option` | Chooses whether the Option key sends Alt or types special characters. | - | - | option alt meta esc escape emacs readline compose accents special characters left right setting preference |
| 70 | Smooth Scrolling | `client.setting.terminal.scrolling.smooth` | Scrolls terminal history by pixels instead of whole lines. | - | yes | smooth pixel precise fluid momentum inertia trackpad line by line scroll history setting preference |
| 71 | Smooth Terminal Resizing | `client.setting.terminal.resizing.smooth` | Reflows terminal text on the frame a pane changes size. | - | yes | smooth resize reflow jitter glitch jump flicker live resize rewrap setting preference |
| 72 | Copy on Selection | `client.setting.terminal.selection.copy_on_select` | Copies selected terminal text to the clipboard automatically. | - | - | automatic copy clipboard selection mouse setting preference |
| 73 | Play Animation on Copy | `client.setting.terminal.selection.play_animation_on_copy` | Shines across the selection to confirm each copy. | - | - | shine highlight sheen glint pulse effect feedback motion copy selection setting preference |
| 74 | Selection Foreground | `client.setting.terminal.selection.foreground` | Chooses the text color inside a selection. | - | - | selection foreground text color colour contrast setting preference |
| 75 | Selection Background | `client.setting.terminal.selection.background` | Chooses the fill color behind selected text. | - | - | selection background highlight color colour fill setting preference |
| 76 | Rounded Selection Corners | `client.setting.terminal.selection.corners` | Rounds the corners of terminal text selections. | - | - | selection radius rounding square corners setting preference |
| 77 | Links That Open Apps | `client.setting.terminal.links.custom_schemes` | Asks before, always, or never opens links that launch another app. | - | - | ask first before opening always never open confirm prompt allow block custom scheme ssh vscode setting preference |
| 78 | Show Recently Used Paths | `client.setting.terminal.path_browser.recent_paths` | Lists recently chosen paths first in Insert Path. | - | - | recents recent files history mru frequent insert path browser setting preference |
| 79 | Prefer Generated Titles | `client.setting.terminal.titles.prefer_generated` | Names tabs after the running program instead of the title a shell sets. | - | yes | shell title generated program process name directory ignore shell titles tab pane setting preference |
| 80 | Startup Command | `client.setting.terminal.shell.command` | Sets the command a new local terminal runs. | - | - | shell zsh bash fish executable arguments launch startup login command setting preference |
| 81 | SSH Agent | `client.setting.remote_hosts.ssh.agent` | Chooses the agent ssh asks for keys when reaching ssh:// hosts. | - | - | ssh agent keys SSH_AUTH_SOCK IdentityAgent system macOS Secretive 1Password Bitwarden yubikey gpg custom setting preference |
| 82 | SSH Agent Socket | `client.setting.remote_hosts.ssh.custom_path` | Sets the socket path of a custom SSH agent. | - | - | socket path SSH_AUTH_SOCK custom agent agent.sock setting preference |
| 83 | Developer Mode | `client.setting.developer.mode.enabled` | Reveals settings for development and debugging. | - | yes | developer advanced development debugging enable tools setting preference |
| 84 | Terminal Anchoring | `client.setting.developer.experimental.terminal_anchor` | Pins terminal text to the top or the bottom of each pane. | - | - | anchor terminal alignment grid gravity leftover row top bottom experimental setting preference |
| 85 | New Quick Switcher | `client.setting.developer.experimental.new_quick_switcher` | Opens one list of every session, block, and process from Go to Anything. | - | - | go to anything session view activity switcher jump navigate experimental setting preference |

### Default-shortcut observations

- **Duplicate defaults:** `cmd+w` → both `client.close` and `pane.close`. `shift+cmd+g` → both `pane.go_to_directory` and `client.find.previous`. Some context (focus or find bar) must decide between them. The docs don't say how.
- **Several keys per action:** `pane.split.right` = `cmd+d`, `shift+cmd+right`. `pane.split.down` = `shift+cmd+d`, `shift+cmd+down`. `client.tab.next` = `ctrl+tab`, `shift+cmd+]`. `client.tab.previous` = `ctrl+shift+tab`, `shift+cmd+[`. `client.font.increase` = `shift+cmd+=`, `cmd+=`.
- **Physical-key defaults:** `client.tab.goto` = `cmd+[Digit1]`…`cmd+[Digit9]`, and `client.font.reset` = `cmd+[Digit0]`, so these work on any keyboard layout.
- **Copy mode keys** (`h j k l w b e 0 $ ^ g G v V ctrl+v y o / n f t ; , q esc`, digits for counts) are unmodified keys. They can only apply while copy mode is active, so they behave like a built-in key mode. Copy mode (`pane.copy_mode.*`) is implemented by the client.
- **`pane.send_key` defaults** (`cmd+backspace`, `cmd+left`, `cmd+right`, `alt+left`, `alt+right`) turn macOS text-editing keys into terminal key sends. The `key` argument for each default isn't documented.
- **Defaults used again in doc examples:** `cmd+k` (default `session.switch`), `cmd+r` (default `session.refresh`, but the Key Modes example binds it to enter resize mode), and `cmd+d` (default `pane.split.right`, but the config example binds `pane.split {direction="right"}`).
- **Actions that take arguments** (from `rex -C my-mac actions` on the Keyboard Shortcuts page): `client.tab.goto` `index`; `pane.split` `direction`; `pane.resize` `direction, amount?`; `pane.send_key` `key`; `client.mode.enter` `name`, `once` (Key Modes page). Other argument shapes aren't documented. The client publishes them as JSON schemas in `client.keymap` `actions` **[api-ref]**.

---

## 2. Mac settings

Source: <https://www.superlogical.com/rex/docs/reference/mac-settings>

- **113 setting rows** in 46 groups. 44 groups have setting tables. "Import Theme" and "Remote hosts" have only a description, shown below. The groups sit under 9 top-level panes: Integrations, Notifications, Server, Interface, General, Themes, Terminal, Remote Hosts, Developer.
- **Defaults: the docs don't state default values for Mac settings.** The Default column shows only what the docs say or clearly imply. Everything else is "not stated".
- "Palette action" is the matching `client.setting.*` command-palette action from §1, where one exists. A "related" entry is a non-setting action that does the same job. Every one of the 85 `client.setting.*` actions maps to a row below.

### Integrations


**Coding Agents**
Teach Claude Code, Codex, OpenCode and Pi how to use Rex. In Settings > Integrations > Coding Agents.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Integrate with available agents | Settings > Integrations > Coding Agents | Not stated | Installs a Rex skill and session hooks for supported agents. | related: `client.agents.setup` |

**Agent Behavior**
Choose what Rex tells coding agents running in its terminals. In Settings > Integrations > Agent Behavior.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Let agents name sessions | Settings > Integrations > Agent Behavior | Not stated (`rex skill setup` keeps the existing choice unless `--session-naming` is passed) | Let agents label the session after the task they're working on. Shown while Integrate with available agents is on. | - |

### Notifications


**In-App Notifications**
Choose where floating notifications appear in the window. In Settings > Notifications > In-App Notifications.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Notification position | Settings > Notifications > In-App Notifications | Not stated | Click a position in the window diagram to place notifications at the top or bottom, aligned left, center, or right. | `client.setting.notifications.overview.position` |

**Program Activity**
Independently configure tab indicators, system notifications, Dock badges, and sounds for program activity. In Settings > Notifications > Program Activity.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Show activity in tabs | Settings > Notifications > Program Activity | Not stated | Show working dots, progress pies, and needs-attention dots and messages on tabs when a program in them reports its status. | `client.setting.notifications.activity.tab_activity` |
| Include idle processes in activity | Settings > Notifications > Program Activity | Not stated | Keep tabs whose programs report that they're idle in the Activity filter and popup, even after you've seen them. | `client.setting.notifications.activity.idle_in_activity` |
| Animate blocked tabs | Settings > Notifications > Program Activity | Not stated | Bounce the icon and scroll the message on tabs whose program is blocked or failed. Turn it off to keep only the badge. | - |
| Show system notifications | Settings > Notifications > Program Activity | Not stated | Send a macOS notification when a program reports a status while Rex is in the background, independently of tab indicators. Clicking it opens the program's tab. | `client.setting.notifications.activity.system_notifications` |
| Badge Dock icon | Settings > Notifications > Program Activity | Not stated | Show on Rex's Dock icon how many tabs have a program that's blocked, failed, or finished that you haven't seen. | `client.setting.notifications.activity.dock_badge` |
| Play sounds | Settings > Notifications > Program Activity | Not stated | Play a sound when a program in a tab is blocked, reports an error, or finishes. | `client.setting.notifications.activity.sounds` |
| Sound volume | Settings > Notifications > Program Activity | Not stated | Set how loud the blocked, error, and done sounds play, from quieter to louder than the default. | `client.setting.notifications.activity.sound_volume` |
| Working | Settings > Notifications > Program Activity | Not stated | Enable or disable all activity for working programs, or configure their tab indicators, notifications, Dock badges, and sounds individually. | `client.setting.notifications.activity.status_working` |
| Blocked | Settings > Notifications > Program Activity | Not stated | Enable or disable all activity for programs waiting for you, or configure their tab indicators, notifications, Dock badges, and sounds individually. | `client.setting.notifications.activity.status_blocked` |
| Error | Settings > Notifications > Program Activity | Not stated | Enable or disable all activity for programs reporting errors, or configure their tab indicators, notifications, Dock badges, and sounds individually. | `client.setting.notifications.activity.status_error` |
| Done | Settings > Notifications > Program Activity | Not stated | Enable or disable all activity for finished programs, or configure their tab indicators, notifications, Dock badges, and sounds individually. | `client.setting.notifications.activity.status_done` |

**System Notifications**
Choose whether terminal programs can send native macOS notifications, and see the ones Rex sends for Tailscale. In Settings > Notifications > System Notifications.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Terminal notifications | Settings > Notifications > System Notifications | Not stated | Let programs send native notifications with OSC 9 or OSC 777. | `client.setting.notifications.macos.terminal_notifications` |
| Tailscale sign-in | Settings > Notifications > System Notifications | Not stated | A native notification when Rex needs you to sign in to Tailscale. | - |
| Tailscale device approval | Settings > Notifications > System Notifications | Not stated | A native notification when a tailnet administrator must approve this Mac. | - |
| Tailscale failures | Settings > Notifications > System Notifications | Not stated | A native notification when Tailscale stops or reports an error. | - |

### Server


**Rex Server**
Manage the local server, compatibility, and diagnostics. In Settings > Server > Rex Server.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Server status | Settings > Server > Rex Server | Not stated | See whether the local server is running and for how long, with version and API details in its info popover. | related: `client.server.restart` |
| Compatibility | Settings > Server > Rex Server | Not stated | When an update, compatibility issue, or pending settings change is detected, see the discrepancy and update or restart the server when appropriate. | related: `client.server.restart` |

**Remote Address**
Check serving progress, copy the address, or pair another device. In Settings > Server > Remote Address.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Remote Address | Settings > Server > Remote Address | Not stated | Check serving progress and certificate readiness, retry, copy the address, or pair a device using its QR code. | related: `client.pair_device` |

**Server Version**
See the server's version and whether it works with this app, and install another. In Settings > Server > Server Version.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Installed | Settings > Server > Server Version | Not stated | See which Rex Server is running and whether this app can use all of it. Its info button chooses the server channel. | - |

**Tailscale**
Connect Rex to your tailnet and control who can access it. In Settings > Server > Tailscale.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Serve over Tailscale | Settings > Server > Tailscale | Off ("Built-in Tailscale is off until you turn it on"; the Mac app starts its server "without any network listeners or Tailscale", Privacy page) | Enable or disable access to Rex over your tailnet. | - |
| Preferred Hostname | Settings > Server > Tailscale | Not stated | Choose this Mac’s Tailscale hostname while serving. The assigned address may differ. | - |
| Limit access to your Tailscale account | Settings > Server > Tailscale | Not stated | Restrict callers to your account or allow tailnet members. | - |
| Tags | Settings > Server > Tailscale | Not stated | See this device’s Tailscale tags. Sign out and back in to change them. | - |
| Control Server | Settings > Server > Tailscale | Not stated | See which control server this device signs in with. Sign out and back in to change it. | - |
| Sign in to Tailscale | Settings > Server > Tailscale | Not stated | Check your account and sign-out progress, configure a hostname and sign in, reopen or cancel enrollment, turn off serving while signed out, or sign out. | - |

### Interface


**Appearance**
Choose the color scheme, interface materials, and theme tint. In Settings > Interface > Appearance.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Color scheme | Settings > Interface > Appearance | Not stated | Select a live Auto, Light, or Dark material preview. Auto follows the system appearance. | `client.setting.interface.appearance.scheme` |
| Interface style | Settings > Interface > Appearance | Not stated | Preview Glass or Classic materials with the current theme tint and select a surface style. | `client.setting.interface.appearance.style` |
| Tint with theme | Settings > Interface > Appearance | Not stated | Apply the selected theme's colors to interface surfaces. | `client.setting.interface.appearance.tint` |
| Use glass for panes | Settings > Interface > Appearance | Not stated | Available with the Glass interface style: add glass to panes alongside window and tab materials. | `client.setting.interface.appearance.glass` |

**Toolbar**
Choose the toolbar layout and whether the toolbar always shows or shows on hover. In Settings > Interface > Toolbar.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Toolbar layout | Settings > Interface > Toolbar | Not stated | Place the toolbar and its tabs Above or Below the panes, or on the Left or Right of the window. | `client.setting.interface.toolbar.layout`; related: `client.tab_style.toggle` |
| Toolbar behavior | Settings > Interface > Toolbar | Not stated | Always show the toolbar, Show on hover: hide the tab bar, or the sidebar's title row, until the pointer reaches the top of the window, or keep it Hidden until Reveal Toolbar. | `client.setting.interface.toolbar.auto_hide_toolbar`; related: `client.toolbar.reveal` |

**Tab behavior**
Choose whether tabs above the panes fill the tab bar. Opens from Customize tabs under Toolbar. In Settings > Interface > Tab behavior.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Tabs fill available space | Settings > Interface > Tab behavior | Not stated | Available with horizontal tabs: expand tabs equally to fill the bar, showing backgrounds only for two or more tabs. | `client.setting.interface.tab_behavior.fill` |

**Tab icons**
Choose how many pane icons tabs show, and how tab and shell icons are colored. Opens from Customize tabs under Toolbar. In Settings > Interface > Tab icons.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Use color for tab icons | Settings > Interface > Tab icons | Not stated | Show colored icons Always, For active panes, For active tabs, or Never. | `client.setting.interface.tabs.color` |
| Shell icon theme | Settings > Interface > Tab icons | Not stated | Choose Default artwork, Use theme for background and foreground colors, or Use theme accent for accents. | `client.setting.interface.tabs.shell_icon_theme` |
| Show tab icons | Settings > Interface > Tab icons | Not stated (range 0–3 vertical, ≤5 horizontal) | Show zero to three pane icons in vertical tabs, or up to five in horizontal tabs. | `client.setting.interface.tabs.count` |

**Panes**
Adjust pane spacing and headers. In Settings > Interface > Panes.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Pane style | Settings > Interface > Panes | Not stated | Choose Comfortable or Compact pane surfaces and spacing. | `client.setting.interface.panes.density` |
| Pane header behavior | Settings > Interface > Panes | Not stated | Show the title and controls above each pane: Always show, Show on hover, or Hidden. | `client.setting.interface.panes.headers`; related: `client.pane_header.reveal` |

**Window**
Available with sidebar toolbar layouts: choose whether the sidebar resizes the window, which swipe shows or hides it, and the size of its text. In Settings > Interface > Window.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Sidebar text size | Settings > Interface > Window | Not stated | Available with vertical tabs: set the size of session and tab titles in the sidebar, or follow the Sidebar icon size in System Settings. | `client.setting.interface.window.sidebar_text_size` |
| Preserve width when resizing sidebar | Settings > Interface > Window | Not stated | Available with vertical tabs: resize panes when showing or hiding the sidebar, keeping the window width unchanged. | `client.setting.interface.window.window_width` |
| Show Back and Forward buttons | Settings > Interface > Window | Not stated | Add Back and Forward arrows to step through the panes you've focused: before the session picker in the tab bar, or beside Activity in the sidebar's title row. | related: `client.navigate.back` / `client.navigate.forward` |
| Use a gesture to toggle the sidebar | Settings > Interface > Window | Not stated | Available with vertical tabs: choose whether a swipe or an Option-swipe shows or hides the sidebar, or turn the gesture off. Hold the ⌥ key to scroll content sideways instead. | `client.setting.interface.window.sidebar_swipe` |

**Padding**
Set the space between a pane's edges and its terminal text, and whether a program's colors fill it. Opens from Customize panes under Interface › Panes. In Settings > Interface > Padding.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Padding X | Settings > Interface > Padding | Not stated | Set the space to the left and right of the terminal text. | `client.setting.interface.pane_padding.horizontal` |
| Padding Y | Settings > Interface > Padding | Not stated | Set the space below the terminal text, and above it when pane headers are hidden. | `client.setting.interface.pane_padding.vertical` |
| Fill with program colors | Settings > Interface > Padding | Not stated | Let a full-screen program color the padding Off, Automatic, or Always. | `client.setting.interface.pane_padding.color` |
| Include pane header | Settings > Interface > Padding | Not stated | Color the pane header to match the program too, while the padding fills. | `client.setting.interface.pane_padding.program_background` |

**Active Pane**
Highlight the edges of the active pane and fade inactive ones. Opens from Customize panes under Interface › Panes. In Settings > Interface > Active Pane.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Highlight active pane edges | Settings > Interface > Active Pane | Not stated | Highlight the edges of the focused pane, following focus. | `client.setting.interface.active_panes.active_border` |
| Highlight color | Settings > Interface > Active Pane | Not stated | Draw the highlight in the accent, a terminal palette color, or the terminal text color. | `client.setting.interface.active_panes.active_border_color` |
| Highlight opacity | Settings > Interface > Active Pane | Not stated | Set how strongly the highlight draws. | `client.setting.interface.active_panes.active_border_opacity` |
| Animate active pane highlight | Settings > Interface > Active Pane | Not stated | Fade the highlight to the newly focused pane, move it there, or switch it at once. | `client.setting.interface.active_panes.active_border_animation` |
| Fade inactive panes | Settings > Interface > Active Pane | Not stated | Fade unfocused pane surfaces, content, both, or neither. | `client.setting.interface.active_panes.fade` |
| Fade panes for inactive windows | Settings > Interface > Active Pane | Not stated | Fade inactive windows while respecting the pane fade choice. Glass content fades equally in every pane. | `client.setting.interface.active_panes.inactive_window` |

**Splits & Focus**
Balance a tab's splits and let focus follow the pointer. Opens from Customize panes under Interface › Panes. In Settings > Interface > Splits & Focus.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Autobalance splits | Settings > Interface > Splits &amp; Focus | Not stated | Evenly resize a tab's panes when one opens or closes, keeping dividers you drag. | `client.setting.interface.splits_focus.autobalance` |
| Focus follows mouse | Settings > Interface > Splits &amp; Focus | Not stated | Focus a pane by moving the pointer over it, without clicking. | `client.setting.interface.splits_focus.focus_follows_mouse` |

**Floating Windows**
Choose where a tab keeps its minimized floating windows. Opens from Customize panes under Interface › Panes. In Settings > Interface > Floating Windows.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Minimized floating windows | Settings > Interface > Floating Windows | Not stated | Pick the corner of a tab where minimized floating windows line up, or drag them there. | - |

**Gestures**
Turn trackpad gestures for panes and the sidebar on or off. In Settings > Interface > Gestures.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Use trackpad gestures | Settings > Interface > Gestures | Not stated | Spread two fingers over a pane to zoom it and pinch them to restore it, and swipe to show or hide the sidebar. | `client.setting.interface.gestures.use_gestures` |

**Animation**
Choose how panes move, open, and close. In Settings > Interface > Animation.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Animation style | Settings > Interface > Animation | Not stated; forced Off while Reduce Motion is on | Choose Snappy, Natural, or Off for pane motion, the active border, and showing or hiding the sidebar. Off while Reduce Motion is on. | `client.setting.interface.animation.style` |

### General


**App Version**
Check for, download, and install Rex.app updates, and choose how they arrive. In Settings > General > App Version.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Software Update | Settings > General > App Version | Not stated | See whether Rex is up to date, check for updates, and download or install one. | related: `client.update.check`, `client.update.status`, `client.update.accept`, `client.update.accept_when_idle`, `client.update.install` |
| Update Channel | Settings > General > App Version | Not stated | Choose Preview or Snapshot updates. Its info button sets whether updates download and install on their own. | related: `client.update.set_channel`, `client.update.set_automation` |

**Client Info**
Choose how this Mac appears to Rex Servers and the command line. In Settings > General > Client Info.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Label | Settings > General > Client Info | Not stated | Name this Mac in client lists and for targeting it from rex commands. | - |
| Remote Control | Settings > General > Client Info | Not stated | Let Rex and other clients perform actions in this app. | - |

**App Icon**
Customize Rex's app icon and Dock and menu bar icon visibility. In Settings > General > App Icon.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| App Icon | Settings > General > App Icon | "Dynamic" (described as "the Dynamic default icon") | Choose Rexie, the Dynamic default icon, or one of the Alternates: Bright, Twilight, Vibe, Shell, or Spookie. | `client.setting.interface.app_icon.selection` |
| Show app icon | Settings > General > App Icon | Not stated | Show Rex's icon in the Dock and menu bar, the Dock only, or the menu bar only while no window is open. | `client.setting.interface.app_icon.show_app_icon` |

**Launch**
Choose whether Rex opens workspace windows at startup. In Settings > General > Launch.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Show window on launch | Settings > General > Launch | Not stated | Automatically open workspace windows when Rex launches. | `client.setting.interface.launch.show_window` |

### Themes


**Light Mode**
Select the theme palette used in light appearance. In Settings > Themes > Light Mode.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Light theme | Settings > Themes > Light Mode | Not stated | Choose a custom, default, or built-in palette used in light mode. | `client.setting.themes.light.palette` |
| Use extended theme palette | Settings > Themes > Light Mode | Not stated | Use the theme’s colors 16–255 in light mode, or xterm’s standard palette when off. | `client.setting.themes.light.extended_palette` |

**Dark Mode**
Select the theme palette used in dark appearance. In Settings > Themes > Dark Mode.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Dark theme | Settings > Themes > Dark Mode | Not stated | Choose a custom, default, or built-in palette used in dark mode. | `client.setting.themes.dark.palette` |
| Use extended theme palette | Settings > Themes > Dark Mode | Not stated | Use the theme’s colors 16–255 in dark mode, or xterm’s standard palette when off. | `client.setting.themes.dark.extended_palette` |

**Import Theme**
Add a Ghostty or iTerm palette to your custom themes. In Settings > Themes > Import Theme.

No setting rows. Related action: `client.theme.import` ("Imports a Ghostty theme or iTerm color file and selects it").


### Terminal


**Typography**
Preview and choose the terminal font, style, size, weight, and line height. In Settings > Terminal > Typography.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Terminal font | Settings > Terminal > Typography | Not stated | Browse monospaced or all installed fonts to choose the terminal typeface. | `client.setting.terminal.typography.font` |
| Font size | Settings > Terminal > Typography | Not stated | Adjust terminal text size in points. | `client.setting.terminal.typography.size`; related: `client.font.increase` / `decrease` / `reset` |
| Font style | Settings > Terminal > Typography | Not stated | Choose an installed face of the terminal font, such as Light or Book. | `client.setting.terminal.typography.style` |
| Font weight | Settings > Terminal > Typography | Not stated | Adjust the stroke weight of a variable terminal font. | - |
| Line height | Settings > Terminal > Typography | Not stated | Add or remove space between terminal lines. | `client.setting.terminal.typography.line_height` |

**Advanced Font Settings**
Adjust character spacing, ligatures, bold and italic, synthesized styles, smoothing, and fallback fonts. Opens from Advanced font settings under Typography. In Settings > Terminal > Advanced Font Settings.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Character spacing | Settings > Terminal > Advanced Font Settings | Not stated | Tighten or widen terminal character spacing in pixels or percent. | `client.setting.terminal.advanced_fonts.character_spacing` |
| Ligatures | Settings > Terminal > Advanced Font Settings | Not stated | Join characters like -> and != into single symbols. | `client.setting.terminal.advanced_fonts.ligatures` |
| Render bold and italic | Settings > Terminal > Advanced Font Settings | Not stated | Draw bold and italic text, only one of them, or neither. | `client.setting.terminal.advanced_fonts.bold_italic` |
| Force bold and italic styles | Settings > Terminal > Advanced Font Settings | Not stated | Use faux bold and italic rendering for fonts without native styles. Shown only for such fonts. | `client.setting.terminal.advanced_fonts.synthesize` |
| Font smoothing | Settings > Terminal > Advanced Font Settings | Not stated | Smooth the edges of terminal text. | `client.setting.terminal.advanced_fonts.smoothing` |
| Fallback fonts | Settings > Terminal > Advanced Font Settings | Not stated | Choose fonts, in order, for characters the terminal font doesn't have. | `client.setting.terminal.advanced_fonts.fallback_fonts` |

**Colors**
Control terminal text colors and readability. In Settings > Terminal > Colors.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Improve text contrast | Settings > Terminal > Colors | Not stated | Adjust low-contrast text against its background; included when using the theme palette. | `client.setting.terminal.colors.contrast` |
| Force theme palette for text | Settings > Terminal > Colors | Not stated | Map RGB and extended text colors to the nearest theme color, then correct contrast. | `client.setting.terminal.colors.palette` |
| Use Display P3 color space | Settings > Terminal > Colors | Not stated | Read theme and program colors as Display P3, like Ghostty's window-colorspace. | `client.setting.terminal.colors.display_p3` |

**Cursor**
Preview and adjust the terminal cursor shape, blinking, and shader effect. In Settings > Terminal > Cursor.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Blink speed | Settings > Terminal > Cursor | Not stated | Choose Off, Slow, Normal, Fast, or Custom to edit the blink interval. | `client.setting.terminal.cursor.blink` |
| Blink interval | Settings > Terminal > Cursor | Not stated (only used when Blink speed = Custom) | Set the time between cursor blinks in milliseconds when Blink speed is Custom. | `client.setting.terminal.cursor.interval` |
| Cursor style | Settings > Terminal > Cursor | Not stated | Choose a block, bar, or underline cursor. | `client.setting.terminal.cursor.style` |
| Force style | Settings > Terminal > Cursor | Not stated | Ignore application requests to change cursor shape. | `client.setting.terminal.cursor.force` |
| Cursor shaders | Settings > Terminal > Cursor | Not stated | Draw a trail shader, such as Warp, Comet, or Blaze, behind terminal cursors. | `client.setting.terminal.cursor.shaders` |
| Shader | Settings > Terminal > Cursor | Not stated | With Cursor shaders on, choose the effect they draw, such as Warp, Comet, or Blaze. | `client.setting.terminal.cursor.shader` |

**Keyboard**
Show key sequence hints and choose how modifier keys behave in terminal input. In Settings > Terminal > Keyboard.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Show key sequence hints | Settings > Terminal > Keyboard | Not stated | Show the keys that can come next after the first key of a sequence, such as a tmux-style prefix. | `client.setting.terminal.keyboard.sequence_hints` |
| Option key | Settings > Terminal > Keyboard | Not stated | Choose whether the Option key sends Alt or types special characters. | `client.setting.terminal.keyboard.option` |

**Scrolling**
Choose how trackpad and Magic Mouse scrolling move through terminal history. In Settings > Terminal > Scrolling.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Smooth scrolling | Settings > Terminal > Scrolling | Not stated | Move through terminal history by pixels instead of whole lines. | `client.setting.terminal.scrolling.smooth` |

**Resizing**
Choose how terminal text follows a pane as it changes size. In Settings > Terminal > Resizing.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Smooth terminal resizing | Settings > Terminal > Resizing | Not stated | Reflow terminal text on the frame a pane changes size, without waiting for the server. | `client.setting.terminal.resizing.smooth` |

**Selection**
Preview selection colors and corners, and customize copying with its animation. In Settings > Terminal > Selection.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Copy on selection | Settings > Terminal > Selection | Not stated | Automatically copy selected terminal text to the clipboard. | `client.setting.terminal.selection.copy_on_select` |
| Play animation on copy | Settings > Terminal > Selection | Not stated | Shine across the selection to confirm each copy. | `client.setting.terminal.selection.play_animation_on_copy` |
| Selection foreground | Settings > Terminal > Selection | Not stated | Choose the text color inside a selection. | `client.setting.terminal.selection.foreground` |
| Selection background | Settings > Terminal > Selection | Not stated | Choose the fill color behind selected text. | `client.setting.terminal.selection.background` |
| Rounded corners | Settings > Terminal > Selection | Not stated | Round the corners of terminal text selections. | `client.setting.terminal.selection.corners` |

**Links**
Choose whether terminal links that launch other apps ask first. In Settings > Terminal > Links.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Links that open apps | Settings > Terminal > Links | Not stated | Ask before, always, or never open links such as ssh:// that launch another app. | `client.setting.terminal.links.custom_schemes` |
| Trusted links | Settings > Terminal > Links | Empty until "Always Open" adds one | Review and remove the links you chose to always open, once Always Open adds one. | - |

**Integrated Path Browser**
Choose what Insert Path lists when it types a path at the cursor. In Settings > Terminal > Integrated Path Browser.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Show recently used paths | Settings > Terminal > Integrated Path Browser | Not stated | List the paths you chose most recently first, shared by every session on a host. | `client.setting.terminal.path_browser.recent_paths` |

**Titles**
Choose how terminal tabs and pane headers are named. In Settings > Terminal > Titles.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Prefer generated titles | Settings > Terminal > Titles | Not stated | Show the running program and its directory instead of titles that shells set. | `client.setting.terminal.titles.prefer_generated` |

**Shell**
Choose the command run when a new local terminal opens. In Settings > Terminal > Shell.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Startup command | Settings > Terminal > Shell | Empty = default login shell | Set the executable and arguments, or leave empty for the default login shell. | `client.setting.terminal.shell.command` |

### Remote Hosts


**Remote hosts**
Add, reorder, and manage remote Rex hosts, view connection status, disconnect hosts you aren’t using, answer SSH questions, retry connection failures, and forward ports. In Settings > Remote Hosts > Remote hosts.

No setting rows. Related actions: `client.host.switch`, `client.host.add`, `client.host.remove`, `client.host.connect`, `client.host.disconnect`, `client.host.forward_port`.


**SSH**
Choose how ssh reaches ssh:// hosts, including the SSH agent it asks for keys, such as Secretive or 1Password. In Settings > Remote Hosts > SSH.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| SSH agent | Settings > Remote Hosts > SSH | Not stated | Where ssh finds keys for ssh:// hosts: the macOS agent, an agent on this Mac, or a custom socket. | `client.setting.remote_hosts.ssh.agent` |
| SSH agent socket | Settings > Remote Hosts > SSH | Not stated | The path of a custom agent's socket. | `client.setting.remote_hosts.ssh.custom_path` |
| SSH agent status | Settings > Remote Hosts > SSH | Not stated | Whether the chosen agent answers, and how many keys it holds. | - |

### Developer

*(Section tagged `Developer Mode`.)*
Reveal settings for development and debugging. In Settings > Developer.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Developer Mode | Settings > Developer | Not stated (implied off: it "reveals" hidden settings) | Show experiment, local API, and web-client origin settings. | `client.setting.developer.mode.enabled` |

**Experimental Features**
Try features that aren't finished when Developer Mode is enabled. In Settings > Developer > Experimental Features.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Terminal anchoring | Settings > Developer > Experimental Features. Needs Developer Mode | Not stated | Pin terminal text to the top or the bottom of each pane. | `client.setting.developer.experimental.terminal_anchor` |
| New quick switcher | Settings > Developer > Experimental Features. Needs Developer Mode | Not stated | Open one list of every session, block, and reporting process from Go to Anything. | `client.setting.developer.experimental.new_quick_switcher` |

**Local API**
Inspect the local server's API endpoint when Developer Mode is enabled. In Settings > Developer > Local API.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Local API URL | Settings > Developer > Local API. Needs Developer Mode | Not stated | View and copy the local server endpoint when Developer Mode is enabled. | - |

**Web Client Origins**
Manage browser origins allowed to open Rex WebSocket streams. In Settings > Developer > Web Client Origins.

| Setting | Where | Default | What it does | Palette action |
| --- | --- | --- | --- | --- |
| Allowed origins | Settings > Developer > Web Client Origins. Needs Developer Mode | Not stated | Review the permitted origins and remove custom entries. | - |
| Origin pattern | Settings > Developer > Web Client Origins. Needs Developer Mode | Not stated | Enter a browser origin or wildcard subdomain to allow after restarting Rex. | - |

---

## 3. iOS: differences from Mac

Sources: <https://www.superlogical.com/rex/docs/reference/ios-actions>, <https://www.superlogical.com/rex/docs/reference/ios-settings>

**Actions.** iOS has 109 actions. The page says to "run it with `rex do`" and lists **no default shortcuts**.

- **Only on iOS:** `client.keyboard.show` (Show Keyboard), `client.keyboard.hide` (Hide Keyboard), `client.composer.open` (Compose Input…).
- **On Mac but not iOS (118):** `client.window.fullscreen.toggle`, `client.onboarding`, `client.permissions`, `client.visibility.toggle`, `client.pair_device`, `client.update.accept`, `client.update.accept_when_idle`, `client.update.check`, `client.update.status`, `client.update.install`, `client.update.set_automation`, `client.update.set_channel`, `client.notice.dismiss`, `client.shortcuts.edit`, `client.server.restart`, `session.new.on_host`, `session.undo_close`, `session.collapse`, `session.expand`, `session.collapse_others`, `client.host.switch`, `client.host.disconnect`, `client.host.connect`, `client.tab.mute`, `client.tab.unread`, `pane.focus`, `client.navigate.back`, `client.navigate.forward`, `pane.move`, `pane.copy_mode.enter`, `pane.copy_mode.exit`, `pane.copy_mode.move`, `pane.copy_mode.select`, `pane.copy_mode.swap_ends`, `pane.copy_mode.yank`, `pane.copy_mode.copy_to_line_end`, `pane.copy_mode.search`, `pane.copy_mode.search_again`, `pane.copy_mode.find`, `pane.copy_mode.find_again`, `pane.copy_mode.count`, `client.key.forward`, `client.quick_look`, `client.mode.enter`, `client.mode.exit`, `client.mode.exit_all`, `client.find.open`, `client.find.next`, `client.find.previous`, `client.sidebar.activity.by_session`, `client.sidebar.activity.by_priority`, `client.tab_style.toggle`, `client.toolbar.reveal`, `client.pane_header.reveal`, `client.theme.import`, `client.config.reload`, `client.setting.notifications.overview.position`, `client.setting.notifications.activity.tab_activity`, `client.setting.notifications.activity.idle_in_activity`, `client.setting.notifications.activity.system_notifications`, `client.setting.notifications.activity.dock_badge`, `client.setting.notifications.activity.sounds`, `client.setting.notifications.activity.sound_volume`, `client.setting.notifications.activity.status_working`, `client.setting.notifications.activity.status_blocked`, `client.setting.notifications.activity.status_error`, `client.setting.notifications.activity.status_done`, `client.setting.notifications.macos.terminal_notifications`, `client.setting.interface.appearance.style`, `client.setting.interface.appearance.glass`, `client.setting.interface.toolbar.layout`, `client.setting.interface.toolbar.auto_hide_toolbar`, `client.setting.interface.tab_behavior.fill`, `client.setting.interface.tabs.color`, `client.setting.interface.tabs.shell_icon_theme`, `client.setting.interface.tabs.count`, `client.setting.interface.panes.density`, `client.setting.interface.panes.headers`, `client.setting.interface.window.sidebar_text_size`, `client.setting.interface.window.window_width`, `client.setting.interface.window.sidebar_swipe`, `client.setting.interface.pane_padding.horizontal`, `client.setting.interface.pane_padding.vertical`, `client.setting.interface.pane_padding.color`, `client.setting.interface.pane_padding.program_background`, `client.setting.interface.active_panes.fade`, `client.setting.interface.active_panes.inactive_window`, `client.setting.interface.splits_focus.focus_follows_mouse`, `client.setting.interface.gestures.use_gestures`, `client.setting.interface.app_icon.selection`, `client.setting.interface.app_icon.show_app_icon`, `client.setting.interface.launch.show_window`, `client.setting.themes.light.extended_palette`, `client.setting.themes.dark.extended_palette`, `client.setting.terminal.typography.style`, `client.setting.terminal.typography.line_height`, `client.setting.terminal.advanced_fonts.character_spacing`, `client.setting.terminal.advanced_fonts.ligatures`, `client.setting.terminal.advanced_fonts.bold_italic`, `client.setting.terminal.advanced_fonts.synthesize`, `client.setting.terminal.advanced_fonts.smoothing`, `client.setting.terminal.advanced_fonts.fallback_fonts`, `client.setting.terminal.colors.display_p3`, `client.setting.terminal.cursor.interval`, `client.setting.terminal.keyboard.sequence_hints`, `client.setting.terminal.keyboard.option`, `client.setting.terminal.selection.copy_on_select`, `client.setting.terminal.selection.play_animation_on_copy`, `client.setting.terminal.selection.foreground`, `client.setting.terminal.selection.background`, `client.setting.terminal.selection.corners`, `client.setting.terminal.links.custom_schemes`, `client.setting.terminal.path_browser.recent_paths`, `client.setting.terminal.shell.command`, `client.setting.remote_hosts.ssh.agent`, `client.setting.remote_hosts.ssh.custom_path`, `client.setting.developer.experimental.terminal_anchor`, `client.setting.developer.experimental.new_quick_switcher`.
- So on iOS: there are no key mode actions (`client.mode.*`), no copy mode, no find, no `client.key.forward`, no update/onboarding/permissions/pair-device actions, no `session.undo_close`, and no host connect/disconnect/switch. Only 23 `client.setting.*` actions exist (Mac has 85).

**Settings.** iOS settings are flat panes: General, Interface, Themes, Terminal, Keyboard, Remote Hosts, Developer Mode, About, Debug. Settings found only on iOS, or different there:

- General: `Label`, `Remote Control` (same as Mac Client Info), `App Icon` (Home Screen: Rexie, Bright, Twilight, Vibe, Shell, Spookie. No "Dynamic").
- Interface: `Color Scheme`, `Tint with Theme` ("Match terminal colors or use standard iOS colors"), **`Match Program Backgrounds`** (one toggle standing in for Mac's padding fill + pane header settings).
- Themes: `Light Theme`, `Dark Theme`, **`Custom Themes`** (add, duplicate, import from Ghostty or iTerm, edit, delete).
- Terminal: `Terminal Font`, `Font Size`, `Improve Text Contrast`, `Force Theme Palette for Text`, `Cursor Style`, `Blink Speed`, `Force Style`, `Smooth Scrolling`, `Smooth Terminal Resizing`, `Prefer Generated Titles`.
- **Keyboard (iOS only):** `Autocorrect`, `Keep Keyboard Open`, `Open Keyboard Manually`, `Key Repeat`, `Delay Until Repeat`, `Key Repeat Interval`, `Repeat Held Letters` (hardware keyboard), and the key bar: `Key Bar Layout`, `Shortcut Groups` (Control shortcuts, function keys, custom), `Characters`, `Use Symbols`, `Haptic Feedback`, `Command Palette` (help text).
- **Remote Hosts:** `SSH Key`, where Rex creates or imports the key it logs in to ssh:// hosts with, plus trusted host keys. Mac uses an SSH agent setting instead.
- **Developer Mode:** `Network Diagnostics` (overlay), `Cursor Shaders` (on Mac this is a normal Cursor setting).
- **About** (version and device info for bug reports). **Debug:** `Activity Row Layout`, `Hub` (each server's connection, and counts of the hub's sessions and "demands"), `Export Log`.
- **Missing on iOS:** program-activity notifications, sounds and badges; toolbar, tab and pane-chrome settings; advanced fonts; selection; links; path browser; startup command; Tailscale and server settings; update settings.

---

## 4. Configuration model (server vs. client) and keymaps

Sources: <https://www.superlogical.com/rex/docs/customize/config>, <https://www.superlogical.com/rex/docs/customize/keyboard-shortcuts>, <https://www.superlogical.com/rex/docs/customize/key-sequences>, <https://www.superlogical.com/rex/docs/customize/key-modes>, <https://www.superlogical.com/rex/docs/customize/actions>, <https://www.superlogical.com/rex/docs/reference/lua>, plus **[api-ref]** <https://www.superlogical.com/rex/docs/reference/api>

### What lives on the server

- **One Lua file, `init.lua`, read by the server**, on the server's machine. Location: `$XDG_CONFIG_HOME/rex/init.lua`, else `~/.config/rex/init.lua` (macOS and Linux). `%AppData%\rex\init.lua` on Windows. `REX_CONFIG` overrides it, and must be set in the **server process's** environment. It can `require` sibling files.
- It holds: key bindings (`rex.bind`/`rex.unbind`), key sequences (`a>b`), key modes (`mode/key`, `rex.mode(name,{exclusive=})`), custom actions (`rex.action{}`), and **hosts** (`rex.host{label, endpoints|endpoint, id, icon}`, "Declares another Rex server you connect to. Configuration file only.").
- **No hot reload.** "Rex does not currently watch for file changes; you must use the CLI": `rex config reload`. It "must also be run on that machine; it is refused over a remote connection." `rex config check [path]` validates without changing anything. On reload, "Connected clients will be notified of the new configuration and it will take effect immediately": the server sends `keymap_changed` with `generation` and `hash` (Events reference).
- Bad calls are skipped and the rest loads. A Lua syntax error fails the whole load, and the server keeps the last good bindings and actions.
- **Load time has no client**, so API calls such as `rex.session.*` fail at load time with a warning. Callbacks run later.
- **Actions belong to clients.** "Whether `pane.split` is a real action depends on the client, because clients provide those actions." A misspelled action name "is not an error in `rex config check` … The client reports it as a warning when it loads the keymap." So the client has to **show keymap diagnostics**.
- **Naming rule:** custom actions have no dot (`[a-z0-9_]`). "Dotted names such as `pane.split` belong to clients and blocks."
- Custom action fields the palette uses: `title` ("The text shown in the command palette and in menus"), `description` ("A longer explanation for the command palette"), `category` (palette group, default `Actions`), `keywords` (extra search words), `args` (types, or a JSON Schema), and `repeats` ("run the action again while its key is held down").
- `ctx.origin` for an action is one of `key`, `palette`, `cli`, `api`, `script`. The client sets `key` or `palette` when it runs a server action **[api-ref `client.action` `origin`]**.
- Server actions time out after 30 s. A `rex.ui` prompt's wait doesn't count toward that.

### What lives in the client

- **The default shortcuts.** "The default shortcuts the client ships with" are the lowest layer. The Linux client has to ship its own default layer, since the Mac table above is Mac-only.
- **Shortcuts recorded in the app** (Mac `client.shortcuts.edit`, "Change Shortcut…") are the highest layer and beat the config file.
- **Mode state, sequence waiting, and key repeat for `repeats`.** "The server keeps no mode state." "The server keeps no state between keys, so waiting is the client's job." **[api-ref]**
- **All the UI settings in §2** (fonts, themes, chrome, notifications, SSH agent, and so on). None of them are in `init.lua`.
- **Client-managed remote hosts** (Mac Settings > Remote Hosts, `client.host.add` etc., including `ssh://` hosts and port forwards), alongside the server-declared `rex.host` list (`hosts_changed` event).

### Resolution order

From the Keyboard Shortcuts page, lowest to highest: 1) client defaults, 2) config file, 3) shortcuts set in the client. **[api-ref]** adds one more: `defaults` layers → config file → **this client's scripts loaded with `client.set_script`** → `overrides` layers.

"Binding a key that already has a binding replaces it. The newest binding for a key always wins."

### How a client gets its keymap **[api-ref `client.keymap`]**

- The client calls `client.keymap` with `actions` (the actions the client performs itself, which turns on unknown-action and argument checks; the server stores them for `client.inspect` and `client.perform`), `server_actions` (`all` (the default), `configured`, or `none`), `defaults` (its built-in layers), and `overrides` (layers the user recorded). The result is the merged bindings, the modes (with `exclusive` and `blocked`), the server's actions, diagnostics, and `config` (`generation`, `hash`, `instance_id`).
- Sequences arrive as key lists (`["ctrl+b","c"]`), not `ctrl+b>c`. Keys come back in standard spelling. A spelling the server can't read is kept as written.
- A key bound to a **Lua function** comes back as a binding to **`client.key.forward`**. To perform it, the client sends the key to `client.key` (with `prefix` for the earlier keys of a sequence). Treat it as always available.
- The `actions` result: config actions in definition order, then each creator's block methods and block actions. "A block method … has no `title` … Bind it, but don't show it in a menu. A block action has a `title`."
- **Cache rule:** reuse a stored result while the request is unchanged and `config.instance_id` and `config.hash` both match. Call again after every `client.set_script`, and after every `keymap_changed` whose `hash` differs. (`set_script` doesn't send `keymap_changed`.)
- To show a diagnostic next to the binding it's about, match its `action`, `key` and `mode`.
- To run a server action: `client.action` (`action`, `args`, `origin`, `session_id`, `block_id`, `servers`, `server`). The client's own actions "run in the client and can't be sent here".

### Key syntax and modifier conventions

- `modifiers+key`, joined with `+`. Case and modifier order don't matter.
- | Modifier | Also written |
  | --- | --- |
  | `cmd` | `command`, `super`, `meta`, `win` |
  | `ctrl` | `control` |
  | `alt` | `opt`, `option` |
  | `shift` | - |
- **For Linux:** the docs don't describe Linux or Windows client defaults. The only rule they give is that **`super`, `meta` and `win` are aliases of `cmd`**. So a user's shared server `init.lua` with `cmd+d` means **Super+D** on a Linux client, which usually collides with the window manager (Hyprland, GNOME). Little Arms has to decide whether its default layer uses `super`, or Ctrl/Ctrl+Shift with `cmd`-bound user keys passed through. Document whichever we choose. (Inference. The docs say nothing about Linux keys.)
- Named keys: `enter`, `escape`, `tab`, `space`, `backspace`, `delete`, `left`, `right`, `up`, `down`, `home`, `end`, `pageup`, `pagedown`, `f1`–`f12` (the Mac table also uses `esc`).
- **Layout-aware matching:** "`ctrl+a` is whichever key types 'a'." **Physical keys** are written as `[Code]` using W3C `KeyboardEvent.code` names (`[KeyA]`, `[Digit1]`, `[Slash]`, `[ArrowLeft]`). The Linux client must map evdev/XKB keycodes to `KeyboardEvent.code` names as well as keysyms.
- **Unshifted matching:** "Write the key without shift applied … plus is `cmd+shift+=` … Bindings are always matched on unshifted keys." The client must find the level-0 keysym for a shifted press (in GTK, translate with the shift level cleared).
- **Unbound keys go to the focused terminal.** "An unbound key isn't handled by Rex at all, so it is sent to the focused terminal."

### Key sequences

- `ctrl+b>c`, of any length (`ctrl+x>ctrl+k>s`). Modes can contain sequences (`resize/g>g`).
- **Escape cancels** a sequence partway through.
- **A key either runs an action or starts a sequence, never both.** The newer binding wins. The client gets a warning that names both bindings and their sources. This applies across layers too: a config sequence hides a client default for its first key.
- Once a key starts a sequence, it no longer reaches the terminal on its own (hence `ctrl+b>ctrl+b` → `pane.send_key {key="ctrl+b"}` in the tmux example).
- A function bound to a sequence gets `ev.prefix` and `ev.keybinding`. If it returns false, "only the last key is sent to the focused terminal. The earlier keys were already consumed by the client."
- **Display:** Mac setting **"Show key sequence hints"** (`client.setting.terminal.keyboard.sequence_hints`): "Show the keys that can come next after the first key of a sequence, such as a tmux-style prefix". The keywords describe a which-key popup, overlay or pill. The Linux client needs a pending-prefix indicator that lists the possible next keys.

### Key modes

- Bind with `mode/key`. Mode names use `[a-z0-9_-]` (`root` is reserved **[api-ref]**). A mode exists once a key is bound in it. A binding inside a mode must name an action, not a function.
- Client actions: `client.mode.enter` (`name`, optional `once` = leave after one shortcut), `client.mode.exit` (the newest mode), `client.mode.exit_all`.
- **Escape leaves the current mode** unless the mode binds Escape. Modes stack: "The most recently entered mode is checked first."
- Non-exclusive (default): unbound keys behave as outside the mode. **`exclusive = true`**: "only its own bindings do anything". `rex.unbind("mode/key")` **blocks** the key in the mode, so it does nothing even if it's bound outside.
- **Mode indicator:** the docs don't mention one, but the client owns mode state and a user can't otherwise tell when an exclusive mode is swallowing keys. Show the active mode stack, for example in the status or pane header (recommended, not documented).
- The server warns about a `client.mode.enter` whose `name` isn't a known mode **[api-ref]**.

### Lua function bindings and client scripts

- `rex.bind(key, function(ctx, ev) … return true end)`. If the function returns false or nothing, Rex tries the next-newest function, then the terminal. Function bindings have no name, so they aren't in the palette and can't be run from the CLI.
- Client-specific Lua: **`client.set_script{scripts=[…]}`** **[api-ref]** loads Lua sources that belong to this client in every session it's attached to. They replace any earlier set. A load must take under 5 s. They sit above the config file in the keymap. Their function bindings show up as `client.key.forward` bindings. The docs don't say what clients put in these scripts (Mac's use isn't documented).

---

## 5. Custom UI: `rex.ui.input` / `rex.ui.pick`

Source: <https://www.superlogical.com/rex/docs/customize/custom-ui> (+ **[api-ref `client.reply`]**)

The client shows these **in the command palette**. The action pauses until it gets an answer. Keys, other actions and events keep working meanwhile.

**`rex.ui.input{}`: a text field**

| Field | Client must… |
| --- | --- |
| `title` (required) | Show it as the prompt's heading ("Names the question"). |
| `placeholder` | Show it as a hint while the field is empty. |
| `value` | Fill the field with it, editable. |
| `confirm` | Label the submit row with it. **If absent, the row reads `Use "…"` with the typed text.** |
| `timeout` | Server side: default 300 s, max 3600. The client sees the prompt end. |

Return the text exactly as typed, spaces included. Empty is allowed.

**`rex.ui.pick{}`: a list picker.** Same fields, but `placeholder` and `value` apply to the **filter field**. Plus:

- `items`: up to **2,000**, shown in the given order, and **may be empty**. Each item has `id` (required, unique, and what's returned), `title` (defaults to `id`), `subtitle` ("a second, quieter line"), `icon`, `detail` ("short text at the far end of the row, such as a file's status"), and `selected` (starts ticked, only with `multiple`). A plain string is short for `{id=s, title=s}`.
- **Icons** (each app draws its own): `document`, `folder`, `branch`, `terminal`, `code`, `server`, `database`, `package`, `globe`, `link`, `person`, `tag`, `clock`, `star`, `gear`, `plus`. Unknown names are ignored with a warning (server side), so the item has no icon.
- **`multiple = true`:** tickable rows. The result is the ids in **`items` order**. Confirming with nothing ticked gives an empty list. "The palette shows how many are ticked next to the `confirm` label, and **Cmd+Return** confirms." Linux needs its own equivalent, probably Ctrl+Return (not documented).
- **`allow_other = true`:** the user can submit the typed filter text. The result is `{ text = "..." }`. Can't be combined with `multiple`.

**Wire protocol and cancel semantics**

- The client receives **`client_prompt_requested`** and answers with **`client.reply`** (`call_id`, `result` or `error`). Results: `{"text": "..."}`, `{"ids": ["..."]}`, or **`{"cancelled": true}`** when the user closes the prompt **[api-ref]**. If the client can't show it: `error.code = "not_supported"`. A result the prompt doesn't accept (such as an unknown id) fails with `bad_request` **and the prompt stays open**.
- **Every connected app that's new enough and not already showing a prompt is asked**, on all devices. "The first answer wins, and the prompt closes on the other apps. **Cancelling on any one of them cancels it everywhere.**" The other apps get **`client_prompt_ended`**: close the prompt whatever its `reason`. A reply after that fails with `not_found`.
- Reasons the Lua code sees: `cancelled`, `timeout`, `no_client`, `unsupported` ("usually because they're older than the server"), `busy` ("Every app that could show the prompt is already showing another one"), and `failed`.
- **Prompts need control API revision 17.** The client must speak at least that revision to be asked.
- `rex do` actions also prompt in the connected apps and wait.

---

## 6. Program Status Protocol (OSC 7501)

Source: <https://www.superlogical.com/rex/docs/build/program-status> (revision 0.4, 2026-10-10)

**Wire format.** `OSC 7501 ; k=v:k=v… ST` (ST = `ESC \` or `BEL`). Feature query: `OSC 7501 ; ? ST`. Keys are `[a-z]+`. Values are `[A-Za-z0-9_.,+/=-]*`. A malformed pair is skipped. Unknown keys are ignored. If a key repeats, the last one wins. `msg` and `title` are base64 UTF-8 (padding optional) and must contain **no control characters** (C0, DEL, C1, including newline and tab). Otherwise the whole report is discarded.

**States** (`state` is required, and an unknown state means the report is ignored):

| state | Meaning | Lifetime |
| --- | --- | --- |
| `idle` | At rest, waiting for the user's next instruction | Until replaced or cleared |
| `working` | Running. May carry `progress` | Until replaced, cleared, process exit, or next shell prompt (OSC 133 `A`) |
| `done` | Finished. The result is ready and the user hasn't seen it yet | Until replaced or cleared. Survives exit and prompt |
| `blocked` | Can't continue until the user acts. `kind` says what, `msg` says why. May carry `progress` | Same as `working` |
| `error` | Failed and stopped | Same as `done` |
| `clear` | Removes the addressed record and all its children. With no `id`, removes every record | - |

**Keys:** `state`, `id` (path of `/`-separated segments `[A-Za-z0-9_.+-]{1,32}`; absent = root record; an invalid id means the report is ignored), `kind` (`permission` | `question` | `auth`, only with `blocked`), `progress` (integer 0–100, with `working` or `blocked`; absent = indeterminate), `app` (`[A-Za-z0-9_.+-]{1,32}`, a stable program id for grouping, filtering and icons; "not a label"; inherited from the nearest ancestor), `title` (base64 short label; "The root record's label is normally the window title"), and `msg` (base64, one line; "Terminals MAY shorten it and MUST NOT read meaning into it").

**Records:** one per id per terminal. **Each report replaces its record completely.** Root and child records exist side by side (the root can be `idle` while a child is `blocked`). Records belong to the terminal, not the screen. Switching to the alternate screen keeps them. `RIS` removes them all. `DECSTR` doesn't.

**Limits:** sequence 4096 B; key 16 B; `msg` 2732 B encoded / 2048 decoded; `title` 256 / 192; `app` 32; `id` 128 total, 32 per segment, 8 levels; **256 records per terminal** (minimum 64), with the least recently updated removed past the cap.

**Feature reply:** `OSC 7501 ; ? : states=idle,working,done,blocked,error : kinds=permission,question,auth ST`.

**Relationship to other sequences:** a terminal MAY map OSC 9;4 progress to the root record, but SHOULD stop once it has seen OSC 7501, until the next RIS. OSC 9, 99 and 777 notifications are separate. A terminal MAY notify when a record changes.

**Security rules the GUI must follow:** never treat `msg` or `title` as markup. **Disarm bidi overrides and invisible formatting characters** when showing them outside the grid. **Say which terminal a record came from** (so a program can't pose as another one). **Rate-limit side effects** such as desktop notifications and sounds.

**Who parses it:** the terminal emulation runs on the server. The client receives **`terminal.program_status_changed`** (`id`, `record`, `reason`) and **`terminal.program_status_removed`** (`ids`, `reason`), and can read current records with the terminal block method **`program_status`** (Events and Lua API references).

**What Rex shows today** (the client's job):

- "Sessions with completed or blocked tasks show up with an indicator in the **session picker**."
- "**Tab headers for unfocused tabs** show an in-progress **spinner** and a variety of symbols for blocked states."
- Mac settings (§2, Notifications › Program Activity): working dots, **progress pies**, needs-attention dots **and messages** on tabs. An **Activity filter and popup** (`client.sidebar.activity.toggle`, `…by_session`, `…by_priority`, `pane.view_activity`, the "Include idle processes" option). **Animate blocked tabs** (the icon bounces and the message scrolls on blocked or failed tabs). **System notifications** while Rex is in the background, where clicking one opens the program's tab. A **Dock badge** counting tabs that are blocked, failed or finished and unseen. **Sounds** for blocked, error and done, with a volume setting. **Per-state switches** (Working, Blocked, Error, Done), each with its own tab indicator, notification, badge and sound. Plus `client.tab.mute` and `client.tab.unread` ("Mark as Unread").
- Planned: mobile push notifications, and "a unified priority inbox view".
- **The "seen" state is the client's job.** `done` and `error` survive, and "The terminal decides when to stop showing them, for example when the user returns to the terminal and presses a key." The docs don't say whether "seen" is synced between clients.

---

## 7. Events and Lua facts that matter to a client UI

Sources: <https://www.superlogical.com/rex/docs/reference/events>, <https://www.superlogical.com/rex/docs/automate/lua-events>, <https://www.superlogical.com/rex/docs/reference/lua>, <https://www.superlogical.com/rex/docs/customize/actions>, **[api-ref]**

**Session events** (per attached session): `window_created` (`window_id`, `label`), `window_closed`, `window_label_changed` (`window_id`, `label`), `active_window_changed` (`window_id`), `block_created`, `block_closed` (`block_id`), `session_label_changed` (`label`), **`session_view_changed` (`revision`)**, which "follows almost every other event … call `rex.session.view` to get the new layout". Also `client_connected` (`client_id`, `principal`, `connected_at`), `client_disconnected`, `client_connection_changed` (`connection_state`), and `creator_changed` (the block kinds that can be created changed, so refresh any "new pane of kind X" UI).

**Terminal events** (on the wire they're wrapped as `session_event` → `block_event` {`block_id`, `creator_name`, `name`, `payload`}):

| Event | Fields | Client use |
| --- | --- | --- |
| `terminal.title_changed` | `title`, `owner` {pid,name} | Tab and pane titles (unless "Prefer generated titles") |
| `terminal.pwd_changed` | `pwd` (a `file://host/path` URL), `owner` | cwd for new tabs and splits, Go to Directory, generated titles |
| `terminal.process_changed` | `generation`, `foreground` {name,cwd,pid,…} or nil, `ancestors` | Generated titles ("running program and its directory"), tab and shell icons |
| `terminal.bell` | - | Bell indicator or sound |
| `terminal.desktop_notification` | `title`, `body` | Native notification (OSC 9/777), gated by the "Terminal notifications" setting |
| `terminal.progress_report` | `state`, `progress` | OSC 9;4 progress |
| `terminal.clipboard_written` | `text` | Write the system clipboard (OSC 52) |
| `terminal.program_status_changed` | `id`, `record`, `reason` | §6 |
| `terminal.program_status_removed` | `ids`, `reason` | §6 |
| `terminal.child_exited` | `exit_code`, `error` | Pane exit state |

**Server events** (with an `--all` / `event_scope=all` attach): `session_created` (`session` {session_id,label}), `session_destroyed`, `client_joined` (`client` = {client_id, info{kind,name,platform,version}, principal, connected_at}), `client_left`, `client_changed`, **`keymap_changed` (`generation`, `hash`)**, **`hosts_changed` (`hash`)**, and `tailscale_status_changed`.

**Client-addressed events [api-ref]:** `client_prompt_requested` and `client_prompt_ended` (§5). **`client_perform_requested`**: another client (CLI, agent, script) asks this client to perform one of its own actions. Answer with `client.reply`, and refuse with `error.code` `refused` (for example when Remote Control is off) or `not_supported`. **`client_call_requested`**: while a `client.action` the client sent is running, a config action called `rex.server(name)`, so the **client must relay that call to the named other server** and reply within 10 s. `client_performed` is sent to `all`-scope watchers.

"New versions of Rex add events and fields … Ignore fields you don't recognize rather than failing on them."

**Actions a client offers to the server**

- The client lists its own actions in `client.keymap` `actions` **[api-ref]**. That list is what `rex -C <label> actions`, `client.inspect` and `client.perform` use, and what `rex do pane.split direction=right` runs (it needs "the app running, with Remote Control turned on").
- `rex.client.queue(name, args)` from a server action queues client actions that "run in order after `run` returns, and are discarded if `run` fails". The example uses `pane.zoom` and `client.sidebar.toggle`. From a script, each one is performed immediately. "The app also only accepts actions from the CLI when Remote Control is turned on."
- The client answers prompts, performs queued and remote actions, and relays cross-server calls.
- With no `-C`/`REX_CLIENT`, "the app client is used when exactly one is connected" (CLI ref, line ~6001). So Little Arms must report `kind` = `app` in `hello` to be targetable, and two connected apps (Mac + Linux) make it ambiguous.

**Other Lua facts with UI effects**

- `rex.on` handlers don't work in the config file (warning). They only work in `rex do` scripts. So there's no server-side automation the client needs to host, apart from `client.set_script` scripts.
- Config callbacks (`rex.bind` functions) may run 5 s **[api-ref]**. Actions may run 30 s. A slow `rex.exec` in an action doesn't block other keys.
- Block (terminal) methods a client might use: `format`, `process`, `pwd`, `title`, `size`, `write`, `reset`, `resize`, `set_theme` ("Replace the terminal's default colors", probably how a client's theme reaches the server-side emulator), `program_status`, `list_dir` (lists directories under a path, which fits Insert Path and Go to Directory on remote hosts).
- Layout model for the "sessions → windows → layout + floating layers" UI: `session.view`, `new_window`, `new_split`, `new_block`, `new_layer`, `close_window`, `close_layer`, `move_block`, `swap_blocks`, `detach_block`, `float_block`, `zoom_block`, `resize_pane`, `resize_layer`, `raise_layer`/`lower_layer`, `move_window`, `focus_block`, `focus_window`, `focus_direction`, `focus_next_pane`/`focus_previous_pane`, `focus_next_window`/`focus_previous_window`, `set_label`, `set_window_label`, `set_block_label`. Terminal flavor: `com.superlogical.terminal.shell`, with options `command`, `shell`, `cwd`, `initial_input`, `exit{on_completion}`.
- Labels: sessions, windows, blocks and clients each have a label. The client's label comes from `client.set_label` or `hello` (≤64 B), and is the Mac "Label" setting.

---

## 8. Agents and CLI features a GUI client should integrate with

Sources: <https://www.superlogical.com/rex/docs/automate/agent-skill>, <https://www.superlogical.com/rex/docs/automate/cli>, <https://www.superlogical.com/rex/docs/automate/shell-scripting>, <https://www.superlogical.com/rex/docs/automate/lua-scripts>

- **"Install Rex for Agents"** (`client.agents.setup`, Mac and iOS) = `rex skill setup`. It installs the skill and a session-start hook for Claude Code (`~/.claude/skills/rex`, `~/.claude/settings.json`), Codex (`~/.agents/skills/rex`, `~/.codex/hooks.json`), OpenCode and Pi (skill only). It follows `CLAUDE_CONFIG_DIR` and `CODEX_HOME`. Options: `--agent`, `--dry-run`, `--project`, `--force`, `--session-naming`, `--json`. Related: `rex skill status` (states `current`, `outdated`, `missing`, `foreign`, `unreadable`, `unsupported`) and `rex skill remove`. Mac settings: **Integrate with available agents** (install or remove) and **Let agents name sessions** (= `--session-naming`). A Linux client can run `rex skill setup|status|remove` and show the status table.
- The skill controls **"connected Rex apps"**. Example: "Switch my Mac to this session and make the text bigger" → it "Asks the app on that Mac to show the session and increase its font size". That's `client.perform` of `session.select` / `client.font.increase`. It needs **Remote Control** on. So Little Arms must expose its actions with the **same names** (`session.select`, `client.font.increase`, `pane.split`, `client.sidebar.toggle`, …), or agents that learned the Mac names won't work.
- **Focus matters to agents:** "The focused pane or the current tab" = "The pane or tab that has focus in the session you're viewing". The client must keep the server's idea of focus and active window current (the `focus_*` methods, `active_window_changed`).
- **`rex do <action> k=v`** runs app actions (dotted) and config actions. `rex -C <label> actions` lists a client's actions. `rex client ls` shows LABEL, CLIENT (e.g. `Rex Beta 0.1.0 (996)`), KIND (`app`), PRINCIPAL, AGE and ID. So the client must send a sensible name, version, kind and label in `hello`.
- **`pane.copy_id`** ("Copy Block ID") supports agent and CLI targeting (`rex capture -b <id>`).
- Terminals get `REX_BLOCK`, `REX_SERVER`, `REX_BIN_DIR` and `PATH` from the **server**, not the client.
- `rex events` / `rex events --json` show what the client will receive. They're useful for debugging the Linux client.
- Mac `client.server.restart`, "Server status", "Server Version" and "Compatibility" UI: the Mac app manages a **local bundled server** over a Unix socket. On Linux the server comes from the package manager (Privacy page), so a Linux client probably connects to a system or user server rather than bundling one (inference).

---

## 9. Privacy and telemetry (match this)

Source: <https://www.superlogical.com/rex/docs/reference/privacy>

- "**Rex doesn't collect telemetry.** It has no usage analytics, no crash reporting of its own, and no account or license checks."
- The page lists every outbound connection: Mac update check (at launch and daily; sends only IP + UA such as `Rex Beta/0.1.0 Sparkle/2.9.6`; can't be turned off; downloads only when the user installs); remote servers (only ones the user adds); iOS crash reports via Apple, opt-in, or TestFlight; Linux and WinGet package updates through the package manager; Tailscale only if turned on.
- Mac: the local server runs over a Unix socket, "without any network listeners or Tailscale". The app "connects only to the servers you add. It stays connected to them, and reconnects at launch, until you remove them. **It doesn't look for servers on your network.**"
- Server and CLI: no outbound connections by default, and no self-update. Built-in Tailscale is off until turned on.
- **For Little Arms:** no telemetry or analytics, no crash uploader, no license or account checks, no LAN discovery, connections only to user-added hosts (and reconnect at launch), and updates through the distro package manager. If we ever add an update check, it should send only IP + UA, and the page's list of connections needs to say so.

---

## 10. Client-responsibility checklist (Linux parity)

Base URL: `https://www.superlogical.com/rex/docs`

**Connection and identity**

- [ ] Connect to a local server (Unix socket) and to user-added remote hosts, and reconnect at launch. No network discovery.; /reference/privacy
- [ ] Send `hello` with name, version, platform, `kind=app` and label. Offer a "Label" setting (`client.set_label`) so `rex client ls` and `-C` work.; /reference/mac-settings (Client Info), /automate/cli
- [ ] Speak control API revision ≥17 (needed for prompts).; /customize/custom-ui
- [ ] Host management: switch, add, remove, connect and disconnect hosts, port forwarding, `ssh://` hosts with an SSH agent choice (system agent or custom socket) and agent status, plus server-declared `rex.host` hosts with `hosts_changed`.; /reference/mac-actions (Host), /reference/mac-settings (Remote Hosts, SSH), /reference/lua (`rex.host`)
- [ ] Pair a device by QR code and show the remote address (Mac `client.pair_device`, Remote Address). Optional on Linux.; /reference/mac-actions, /reference/mac-settings

**Workspace UI**

- [ ] Sessions → windows (tabs) → split layouts of blocks + floating layers. Re-render on `session_view_changed`.; /automate/cli (Taxonomy), /reference/events, /reference/lua
- [ ] Session actions: new, new on host, switch picker (`cmd+k`), select, next/previous, rename, close, undo close (`shift+cmd+t`), refresh, collapse/expand/collapse others.; /reference/mac-actions (Session)
- [ ] Tab actions: new, close, close others, rename, next/previous, go to 1–9, move, move backward/forward, move to a new window, mute, mark unread.; /reference/mac-actions (Tab)
- [ ] Pane actions: split L/R/U/D/best fit, focus by direction and next/previous, navigate back/forward history (across tabs and sessions), move and swap, float / new floating / minimize floating / minimize all, zoom, close / close others, balance, resize, move to new tab / to tab, rename, copy block ID.; /reference/mac-actions (Pane)
- [ ] Toolbar and sidebar: horizontal tabs above or below, or a vertical sidebar left or right. Toggle the sidebar. Tab filter. Toolbar and pane-header show-on-hover or hidden, with Reveal actions. Tab icons (0–3 vertical, up to 5 horizontal) and their color modes.; /reference/mac-settings (Toolbar, Tab icons, Panes, Window)
- [ ] Pane chrome: Comfortable or Compact style, padding X/Y, program-color padding fill (Off/Automatic/Always) + header tint, active-pane edge highlight (color, opacity, animation), fade inactive panes and inactive windows, autobalance, focus follows mouse, animation style (Snappy/Natural/Off, with Reduce Motion honored).; /reference/mac-settings (Padding, Active Pane, Splits & Focus, Animation)
- [ ] Go to Anything (`cmd+p`), Go to Directory, View Activity.; /reference/mac-actions

**Keyboard and keymap**

- [ ] Ship a default keymap layer for Linux and send it as `defaults` in `client.keymap`. Send user-recorded shortcuts as `overrides` ("Change Shortcut…").; /customize/keyboard-shortcuts, /reference/api
- [ ] Declare every client action (name, title, args) in `client.keymap` `actions`, using the **Mac action names** so configs, `rex do` and agents are portable.; /customize/keyboard-shortcuts (Finding Actions), /reference/mac-actions
- [ ] Re-fetch the keymap on `keymap_changed` (a different hash) and after `client.set_script`. Cache on `instance_id` + `hash`.; /reference/events, /reference/api
- [ ] Parse key syntax: modifier aliases (`cmd`=`super`/`meta`/`win`), named keys, physical `[Code]` keys, layout-following logical keys, unshifted matching.; /customize/keyboard-shortcuts
- [ ] Unbound keys go to the focused terminal. Function-bound keys go to the server via `client.key` (`client.key.forward`).; /customize/keyboard-shortcuts, /reference/api
- [ ] Key sequences: client-side prefix state, Escape cancels, sequence-vs-key conflicts (show the warning), and the **key sequence hints** popup.; /customize/key-sequences, /reference/mac-settings (Keyboard)
- [ ] Key modes: `client.mode.enter{name,once}`, `exit`, `exit_all`. A mode stack, Escape exits, exclusive modes, blocked keys. Show a mode indicator.; /customize/key-modes
- [ ] `repeats` actions run again while their key is held.; /customize/actions
- [ ] Show keymap and config diagnostics (unknown actions, bad args, conflicts) next to the bindings they concern. Offer Reload Config and Copy Config File Path.; /customize/config, /reference/mac-actions (View)
- [ ] Option/Alt key behavior: send Alt (ESC prefix) or type special characters.; /reference/mac-settings (Keyboard)

**Command palette and Custom UI**

- [ ] A command palette (`shift+cmd+p`) listing client actions + config actions (`title`, `description`, `category` defaulting to "Actions", `keywords`) + titled block actions. Untitled block methods stay hidden. Search matches keywords.; /customize/actions, /reference/mac-actions, /reference/api
- [ ] Run server actions with `client.action` (`origin` = `key`/`palette`). Relay `client_call_requested` to other servers and reply within 10 s.; /reference/api
- [ ] `rex.ui.input` text prompt and `rex.ui.pick` list (filter, ≤2000 items, the 16 icons, subtitle, detail, multiple with tick count + confirm shortcut, allow_other), answered with `client.reply`. Cancel → `{"cancelled":true}`. Close on `client_prompt_ended`.; /customize/custom-ui

**Terminal rendering (client side)**

- [ ] Font family, size, style and weight; line height; character spacing; ligatures; bold/italic rendering and synthesis; smoothing; fallback font list.; /reference/mac-settings (Typography, Advanced Font Settings)
- [ ] Themes: light and dark palettes that follow the system scheme, extended 16–255 palette or xterm standard, Ghostty and iTerm theme import, a theme editor, improve contrast, force the theme palette, Display P3 (macOS only).; /reference/mac-settings (Themes, Colors), /reference/mac-actions (`client.theme.*`)
- [ ] Cursor: style, blink speed and interval, force style, cursor trail shaders (Warp, Comet, Blaze…).; /reference/mac-settings (Cursor)
- [ ] Smooth pixel scrolling. Local reflow on resize ("without waiting for the server"). Experimental terminal anchoring.; /reference/mac-settings (Scrolling, Resizing, Experimental)
- [ ] Selection: copy on select, copy animation, foreground and background colors, rounded corners. Copy, paste and select all.; /reference/mac-settings (Selection), /reference/mac-actions (Pane)
- [ ] Copy mode (vi keys, char/line/block select, search, find char, counts, yank). Find bar (find, next, previous). Jump to previous/next prompt (OSC 133). Scroll page up/down. Font increase/decrease/reset.; /reference/mac-actions
- [ ] Links: open OSC 8 and URL links. For links that launch other apps (e.g. `ssh://`), ask / always / never, with a trusted list. Quick Look equivalent (preview files and links on screen).; /reference/mac-settings (Links), /reference/mac-actions (`client.quick_look`)
- [ ] Titles: shell-set titles vs. generated "program + directory" titles.; /reference/mac-settings (Titles), /reference/events
- [ ] Startup command for new local terminals (empty = login shell).; /reference/mac-settings (Shell)
- [ ] Insert Path (path browser, recent paths shared per host), Insert File / Insert Photo (send local files to the host and type their paths).; /reference/mac-actions, /reference/mac-settings (Integrated Path Browser)
- [ ] OSC 52 clipboard writes (`terminal.clipboard_written`). Bell (`terminal.bell`). Desktop notifications from OSC 9/777 (`terminal.desktop_notification`), gated by a setting.; /reference/events, /reference/mac-settings (System Notifications)

**Program activity (OSC 7501)**

- [ ] Track records per block from `terminal.program_status_changed` / `…_removed` and the `program_status` method. Root and child records, `app` inheritance.; /build/program-status, /reference/events
- [ ] Indicators: session picker badge (done/blocked), unfocused-tab spinner, progress pie, blocked symbols by `kind`, needs-attention dot + message. Optional animation for blocked tabs.; /build/program-status, /reference/mac-settings (Program Activity)
- [ ] Activity view: toggle, group by session or priority, include-idle option, View Activity.; /reference/mac-actions (View, Pane)
- [ ] Background notifications that open the tab when clicked, a launcher badge count (blocked, failed or done and unseen), sounds with volume, and per-state (Working/Blocked/Error/Done) enable switches. Mute tab, mark unread. Track the "seen" state.; /reference/mac-settings (Program Activity), /reference/mac-actions (Tab)
- [ ] Security: no markup, strip bidi and invisible characters, attribute the source terminal, rate-limit notifications and sounds.; /build/program-status

**Remote control, agents, CLI**

- [ ] A **Remote Control** setting. When it's off, refuse `client_perform_requested` and queued CLI actions (`refused`). When it's on, perform them and reply.; /reference/mac-settings (Client Info), /customize/actions, /automate/agent-skill
- [ ] Run `rex.client.queue` actions in order after a server action's `run` returns.; /customize/actions, /reference/lua
- [ ] "Install Rex for Agents" (`rex skill setup`), agent status, and the "Let agents name sessions" option.; /automate/agent-skill, /reference/mac-settings (Integrations)
- [ ] Keep the server's view of focus and active window accurate, so "the focused pane" works for agents and `rex` with no target.; /automate/agent-skill

**App-level**

- [ ] Settings window (`cmd+,`), diagnostics (`shift+cmd+,`), Copy Version Info, Copy Debug Info, dismiss notice. New, close and fullscreen windows. Global show/hide (`client.visibility.toggle`; on Wayland, use the GlobalShortcuts portal). Tray icon (≈ "Show app icon" in the menu bar). Show a window on launch.; /reference/mac-actions (Window, App), /reference/mac-settings (General)
- [ ] Server status and compatibility UI (version and API revision mismatch, restart server).; /reference/mac-settings (Server)
- [ ] Optional: Tailscale serving settings, if the Linux client manages the server's built-in Tailscale.; /reference/mac-settings (Tailscale), /reference/privacy
- [ ] Developer mode: experimental features (terminal anchoring, new quick switcher), local API URL, web client origins.; /reference/mac-settings (Developer)
- [ ] Privacy: no telemetry, updates through the package manager, no discovery.; /reference/privacy
