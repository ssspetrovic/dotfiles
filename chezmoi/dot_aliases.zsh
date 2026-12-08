if command -v eza &>/dev/null; then
  alias ls='eza --icons --group-directories-first'
  alias ll='eza -lah --group --icons --git --time-style=long-iso --group-directories-first'
  alias la='eza -a --icons --group-directories-first'
  alias lt='eza --tree --icons --group-directories-first'
elif [[ "$OSTYPE" == darwin* ]]; then
  alias ls='ls -G'
  alias ll='ls -lahG'
  alias la='ls -aG'
else
  alias ls='ls --color=auto'
  alias ll='ls -lah --color=auto'
  alias la='ls -a --color=auto'
fi
if ! command -v eza &>/dev/null; then
  # `function` form: not subject to alias expansion if lt was aliased earlier.
  function lt { find "${1:-.}" -print; }
fi
alias l='ls'

# alias cat='bat'

alias v='vim'
alias vi='vim'

alias c='clear'
alias q='exit'

alias g='git'
alias k='kubectl'
alias tf='terraform'
