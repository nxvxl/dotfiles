# name: eclm
function _git_branch_name
  echo (command git symbolic-ref HEAD 2> /dev/null | sed -e 's|^refs/heads/||')
end

function _is_git_dirty
  echo (command git status -s --ignore-submodules=dirty 2> /dev/null)
end

function fish_prompt
  set -l last_status $status
  set -l cyan (set_color -o cyan)
  set -l yellow (set_color -o yellow)
  set -l red (set_color -o red)
  set -l blue (set_color -o blue)
  set -l green (set_color -o green)
  set -l magenta (set_color -o magenta)
  set -l normal (set_color normal)

  if test $last_status = 0
      set status_indicator "$green✔︎ "
  else
      set status_indicator "$red✗ "
  end
  # SSH indicator: show [ssh user@ip] when connected over SSH
  set -l ssh_info
  if set -q SSH_CONNECTION
    set -l user $USER
    if test -z "$user"
      set user (id -un)
    end
    set -l host (string split ' ' -- $SSH_CONNECTION)[3]
    if test -z "$host"
      set host (prompt_hostname)
    end
    set ssh_info $magenta"[ssh $user@$host]"$normal" "
  end
  # Toolbox indicator: show [toolbox name] inside a Toolbox container
  # toolbox init-container creates /run/.toolbxenv (legacy: /run/.toolboxenv);
  # podman writes the container name to /run/.containerenv as name="..."
  set -l toolbox_info
  if test -e /run/.toolbxenv; or test -e /run/.toolboxenv
    set -l toolbox_name
    if test -r /run/.containerenv
      set toolbox_name (string match -r -- 'name="([^"]+)"' (cat /run/.containerenv 2>/dev/null))[2]
    end
    if test -n "$toolbox_name"
      set toolbox_info $yellow"[toolbox $toolbox_name]"$normal" "
    else
      set toolbox_info $yellow"[toolbox]"$normal" "
    end
  end

  set -l cwd $cyan(basename (prompt_pwd))

  if [ (_git_branch_name) ]

    if test (_git_branch_name) = 'master'
      set -l git_branch (_git_branch_name)
      set git_info "$normal ($red$git_branch$normal)"
    else
      set -l git_branch (_git_branch_name)
      set git_info "$normal ($blue$git_branch$normal)"
    end

    if [ (_is_git_dirty) ]
      set -l dirty "$yellow ✗"
      set git_info "$git_info$dirty"
    end
  end

  # Notify if a command took more than 5 minutes
  if [ "$CMD_DURATION" -gt 300000 ]
    echo The last command took (math "$CMD_DURATION/1000") seconds.
  end

  echo -n -s $status_indicator $ssh_info $toolbox_info $cwd $git_info $normal ' '
end
