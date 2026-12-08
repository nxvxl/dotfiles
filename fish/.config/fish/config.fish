set -U fish_greeting

if status is-interactive
    # Commands to run in interactive sessions can go here
end

set __fish_git_prompt_show_informative_status 1
set __fish_git_prompt_showdirtystate 1
set __fish_git_prompt_showuntrackedfiles 1

bind ctrl-space workspace
bind ctrl-shift-space 'vt list'

if test -f ~/.asdf/asdf.fish
  source ~/.asdf/asdf.fish
end

# starship init fish | source
if test -f /usr/bin/mise
  /usr/bin/mise activate fish | source
end

# The next line updates PATH for the Google Cloud SDK.
if [ -f '/home/noval/.local/share/google-cloud-sdk/path.fish.inc' ]; . '/home/noval/.local/share/google-cloud-sdk/path.fish.inc'; end
