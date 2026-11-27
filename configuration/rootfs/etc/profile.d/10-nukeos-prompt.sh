# Nuke OS interactive shell defaults
if [ -n "$BASH_VERSION" ] && [ -n "$PS1" ]; then
  if [ "$(id -u)" -eq 0 ]; then
    PS1='\[\e[1;31m\]\u@\h\[\e[0m\]:\[\e[1;36m\]\w\[\e[0m\]# '
  else
    PS1='\[\e[1;36m\]\u@\h\[\e[0m\]:\[\e[0;37m\]\w\[\e[0m\]\$ '
  fi
  alias ls='ls --color=auto' grep='grep --color=auto' ll='ls -lh'
  export EDITOR=nano
fi
