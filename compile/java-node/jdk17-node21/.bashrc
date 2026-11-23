#!/bin/bash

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
echo -e "\E[1;36mJAVA_VERSION \E[1;32m${JAVA_VERSION:-17}\e[0m"
echo -e "\E[1;36mJAVA_HOME    \E[1;32m${JAVA_HOME:-/opt/java}\e[0m"
echo -e "\E[1;36mMAVEN_VERSION\E[1;32m${MAVEN_VERSION:-unknown}\e[0m"
echo -e "\E[1;36mMAVEN_HOME   \E[1;32m${MAVEN_HOME:-unknown}\e[0m"
if command -v python3 >/dev/null 2>&1; then
	echo -e "\E[1;36mPYTHON       \E[1;32m$(python3 --version 2>&1)\e[0m"
fi
if command -v node >/dev/null 2>&1; then
	echo -e "\E[1;36mNODE_VERSION \E[1;32m$(node -v)\e[0m (fixed jdk17-node21)"
fi
echo -e "\E[1;35m──────── 本镜像为单版本 ────────\e[0m"
echo -e "\E[1;36mJDK\e[0m   固定 Java 17（无 use-java）"
echo -e "\E[1;36mNode\e[0m  固定 Node 21（无 use-node）"
echo -e "\E[1;36mTools\e[0m envsubst / ifconfig / tree / mc / yq（已内置）"
echo -e "\E[1;35m──────────────────────────────\e[0m"
echo -e -n '\E[1;34m'
echo "Base: ${PRETTY_NAME:-linux/amd64}"
echo -e '\E[0m'
