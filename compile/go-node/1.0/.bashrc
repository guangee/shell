#!/bin/bash

export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"

# 按次版本切换 Go（1.26 / 1.27）。--default 改写持久默认。
use-go() {
	local ver="${1:-}"
	local mode="${2:-}"
	local full=""
	case "${ver}" in
		1.26|26) full="${GO_126_VERSION}" ;;
		1.27|27) full="${GO_127_VERSION}" ;;
		*)
			echo "用法: use-go 1.26|1.27 [--default]"
			return 1
			;;
	esac
	if [[ ! -d "/opt/go/${full}" ]]; then
		echo "未安装 Go ${full}"
		return 1
	fi
	ln -sfn "/opt/go/${full}" /opt/go/current
	export GOROOT=/opt/go/current
	hash -r
	if [[ "${mode}" == "--default" ]]; then
		echo "${full}" > /opt/go/default
	fi
	go version
}

use-node() {
	local major="${1:-}"
	local mode="${2:-}"
	case "${major}" in
		18|19|20|21|22) ;;
		*)
			echo "用法: use-node 18|19|20|21|22 [--default]"
			return 1
			;;
	esac
	if [[ "${mode}" == "--default" ]]; then
		nvm alias default "${major}"
		nvm use default
	else
		nvm use "${major}"
	fi
}

if [ -t 1 ]; then
	export PS1="\e[1;34m[\e[1;33m\u@\e[1;32mdocker-\h\e[1;37m:\w\[\e[1;34m]\e[1;36m\\$ \e[0m"
fi

# Aliases
alias l='ls -lAsh --color'
alias ls='ls -C1 --color'
alias cp='cp -ip'
alias rm='rm -i'
alias mv='mv -i'
alias h='cd ~;clear;'

. /etc/os-release

echo -e -n '\E[1;34m'
figlet -w 120 "TulanTech"
if command -v go >/dev/null 2>&1; then
	echo -e "\E[1;36mGO_VERSION   \E[1;32m$(go version)\e[0m"
fi
echo -e "\E[1;36mGOROOT       \E[1;32m${GOROOT:-/opt/go/current}\e[0m"
echo -e "\E[1;36mGOPATH       \E[1;32m${GOPATH:-/root/go}\e[0m"
if command -v python3 >/dev/null 2>&1; then
	echo -e "\E[1;36mPYTHON       \E[1;32m$(python3 --version 2>&1)\e[0m"
fi
if command -v node >/dev/null 2>&1; then
	echo -e "\E[1;36mNODE_VERSION \E[1;32m$(node -v)\e[0m (nvm default)"
fi
echo -e "\E[1;35m──────── 版本切换说明 ────────\e[0m"
echo -e "\E[1;36mGo\e[0m    当前终端: \E[1;33muse-go 1.26|1.27\E[0m    持久默认: \E[1;33muse-go 1.27 --default\E[0m"
echo "       已安装: Go ${GO_126_VERSION:-1.26} / Go ${GO_127_VERSION:-1.27}"
echo -e "\E[1;36mNode\e[0m  当前终端: \E[1;33muse-node 18|19|20|21|22\E[0m"
echo "       持久默认: use-node 22 --default    已安装列表: nvm ls"
echo -e "\E[1;36mTools\e[0m envsubst / ifconfig / tree / mc / yq / gcc（已内置）"
echo -e "\E[1;35m──────────────────────────────\e[0m"
echo -e -n '\E[1;34m'
echo "Base: ${PRETTY_NAME:-linux/amd64}"
echo -e '\E[0m'
