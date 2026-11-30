# Personal zsh customisations. Installed to ~/.oh-my-zsh/custom/manish.zsh
# (oh-my-zsh auto-loads every *.zsh file in custom/).
# Maintained by hand; snapshot.sh does NOT overwrite this file.

## Spaceship theme customisation
SPACESHIP_GOLANG_SHOW=false
SPACESHIP_DIR_TRUNC=0
SPACESHIP_DIR_TRUNC_REPO=false
SPACESHIP_DOCKER_SHOW=false

# Enable only necessary sections
SPACESHIP_PROMPT_ORDER=(
  time          # Time stamps section
  user          # Username section
  dir           # Current directory section
  host          # Hostname section
  git           # Git section (git_branch + git_status)
  golang        # Go section
  aws           # Amazon Web Services section
  venv          # virtualenv section
  terraform     # Terraform workspace section
  kubectl       # k8s context section
  exec_time     # Execution time
  line_sep      # Line break
  jobs          # Background jobs indicator
  exit_code     # Exit code section
  char          # Prompt character
)
# Git status disabled due to prompt load time
SPACESHIP_GIT_STATUS_SHOW=false
SPACESHIP_KUBECTL_SHOW=true

# PATH (Homebrew itself is set up in ~/.zprofile)
export GOPATH=~/go
export PATH=$HOME/bin:$GOPATH/bin:$PATH

# Docker / Podman
alias dc=docker-compose
alias d=docker
function dkrm() {
    docker rm $(docker ps -a -q -f status=exited)
}
function dkrma() {
    docker rm -f $(docker ps -a -q)
}

# Git: delete all non-master merged branches
function gitbrcleanup() {
	git br -d $(git br --merged | grep -v master)
}

# Disable pager on one screen
export LESS="-F -X $LESS"

unsetopt PROMPT_SP

# retry takes a command and retry options and runs a command until it succeeds or gives up
# Arguments in order:
# - command to retry
# - maximum retries
# - sleep interval in seconds
# Example: retry "curl -z xxx" 5 1
function retry() {
	local command=$1
	local max_retry=$2
	local sleep_interval=$3
	local counter=0
	until eval "$command"
	do
	   [[ $counter -ge $max_retry ]] && echo "Failed!" && return 1
	   sleep $sleep_interval
	   ((counter++))
	   echo "Trying again. Try #$counter"
	done
}
