#!/usr/bin/env bash
# 生成 compile/java-node/jdk{8|11|17}-node{14..22} 单版本瘦镜像目录。
# 工具对齐 1.2；仅一套 Temurin JDK + 一套 Node；无 SDKMAN/NVM/use-java/use-node。
# 用法（仓库根目录）：
#   ./script/gen-java-node-slim.sh
#   ./script/gen-java-node-slim.sh 17 22          # 只生成一个组合
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BASE="${ROOT}/compile/java-node"

JAVA_LIST=(8 11 17)
NODE_LIST=(14 15 16 17 18 19 20 21 22)

if [[ $# -eq 2 ]]; then
	JAVA_LIST=("$1")
	NODE_LIST=("$2")
elif [[ $# -ne 0 ]]; then
	echo "用法: $0 [JAVA_MAJOR NODE_MAJOR]" >&2
	exit 1
fi

write_dockerfile() {
	local dest="$1" java="$2" node="$3"
	cat >"${dest}/Dockerfile" <<EOF
# syntax=docker/dockerfile:1
# compile/java-node:jdk${java}-node${node}
# 单版本瘦镜像：工具对齐 1.2（gettext/net-tools/tree/mc/yq/Python/Maven）；
# 仅 Temurin JDK ${java} + Node ${node}；无 SDKMAN/NVM/版本切换命令。
FROM ubuntu:26.04
USER root

ENV LANG=C.UTF-8
ENV DEBIAN_FRONTEND=noninteractive
ENV PIP_BREAK_SYSTEM_PACKAGES=1

ENV JAVA_VERSION=${java}
ENV NODE_MAJOR=${node}
ENV JAVA_HOME=/opt/java
ENV MAVEN_VERSION=3.9.16
ENV MAVEN_HOME=/opt/maven/apache-maven-\${MAVEN_VERSION}
ENV PATH="/opt/java/bin:/opt/node/bin:\${MAVEN_HOME}/bin:\${PATH}"
ARG YQ_VERSION=v4.43.1
ENV YQ_VERSION=\${YQ_VERSION}

COPY .bashrc /root/.bashrc

RUN set -eux; \\
    apt-get update && apt-get upgrade -y \\
    && apt-get install -y --no-install-recommends \\
        wget \\
        unzip \\
        zip \\
        curl \\
        jq \\
        tzdata \\
        ca-certificates \\
        git \\
        figlet \\
        gettext \\
        net-tools \\
        tree \\
        python3 \\
        python3-pip \\
        python3-venv \\
        xz-utils \\
    && ln -sf "\$(command -v python3)" /usr/local/bin/python \\
    && ln -sf "\$(command -v pip3)" /usr/local/bin/pip \\
    && ln -snf /usr/share/zoneinfo/Asia/Shanghai /etc/localtime \\
    && echo "Asia/Shanghai" > /etc/timezone \\
    && dpkg-reconfigure -f noninteractive tzdata \\
    && rm -rf /var/lib/apt/lists/*

# MinIO Client + yq（与 1.2 / tools 镜像同用途）
RUN set -eux; \\
    wget -q "https://dl.min.io/aistor/mc/release/linux-amd64/mc" -O /usr/local/bin/mc; \\
    chmod +x /usr/local/bin/mc; \\
    wget -q "https://github.com/mikefarah/yq/releases/download/\${YQ_VERSION}/yq_linux_amd64" -O /usr/local/bin/yq; \\
    chmod +x /usr/local/bin/yq

# Temurin JDK（Adoptium 当前 GA，按主版本拉取）
RUN set -eux; \\
    mkdir -p /opt/java /tmp/jdk; \\
    curl -fsSL "https://api.adoptium.net/v3/binary/latest/\${JAVA_VERSION}/ga/linux/x64/jdk/hotspot/normal/eclipse?project=jdk" \\
      -o /tmp/jdk.tar.gz; \\
    tar -xzf /tmp/jdk.tar.gz -C /tmp/jdk --strip-components=1; \\
    rm -f /tmp/jdk.tar.gz; \\
    cp -a /tmp/jdk/. /opt/java/; \\
    rm -rf /tmp/jdk; \\
    java -version; \\
    javac -version

# Maven
RUN set -eux; \\
    mkdir -p /opt/maven; \\
    wget -q "https://repo.maven.apache.org/maven2/org/apache/maven/apache-maven/\${MAVEN_VERSION}/apache-maven-\${MAVEN_VERSION}-bin.tar.gz" -O /tmp/maven.tar.gz; \\
    tar -xzf /tmp/maven.tar.gz -C /opt/maven; \\
    rm -f /tmp/maven.tar.gz

# Node 官方二进制（该主版本最新）+ yarn
RUN set -eux; \\
    NODE_FULL=\$(curl -fsSL https://nodejs.org/dist/index.json \\
      | jq -r --arg m "v\${NODE_MAJOR}." '[.[] | select(.version | startswith(\$m))][0].version'); \\
    test -n "\${NODE_FULL}" && test "\${NODE_FULL}" != "null"; \\
    mkdir -p /opt/node; \\
    curl -fsSL "https://nodejs.org/dist/\${NODE_FULL}/node-\${NODE_FULL}-linux-x64.tar.xz" \\
      | tar -xJ -C /opt/node --strip-components=1; \\
    ln -sfn /opt/node/bin/node /usr/local/bin/node; \\
    ln -sfn /opt/node/bin/npm /usr/local/bin/npm; \\
    ln -sfn /opt/node/bin/npx /usr/local/bin/npx; \\
    npm install -g yarn; \\
    ln -sfn /opt/node/bin/yarn /usr/local/bin/yarn; \\
    rm -rf /root/.npm/_cacache; \\
    node -v; \\
    npm -v; \\
    yarn -v

COPY test.sh /root/test.sh
RUN chmod +x /root/test.sh
RUN /root/test.sh

WORKDIR /root
EOF
}

write_bashrc() {
	local dest="$1" java="$2" node="$3"
	cat >"${dest}/.bashrc" <<EOF
#!/bin/bash

if [ -t 1 ]; then
	export PS1="\e[1;34m[\e[1;33m\u@\e[1;32mdocker-\h\e[1;37m:\w\[\e[1;34m]\e[1;36m\\\\$ \e[0m"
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
echo -e "\E[1;36mJAVA_VERSION \E[1;32m\${JAVA_VERSION:-${java}}\e[0m"
echo -e "\E[1;36mJAVA_HOME    \E[1;32m\${JAVA_HOME:-/opt/java}\e[0m"
echo -e "\E[1;36mMAVEN_VERSION\E[1;32m\${MAVEN_VERSION:-unknown}\e[0m"
echo -e "\E[1;36mMAVEN_HOME   \E[1;32m\${MAVEN_HOME:-unknown}\e[0m"
if command -v python3 >/dev/null 2>&1; then
	echo -e "\E[1;36mPYTHON       \E[1;32m\$(python3 --version 2>&1)\e[0m"
fi
if command -v node >/dev/null 2>&1; then
	echo -e "\E[1;36mNODE_VERSION \E[1;32m\$(node -v)\e[0m (fixed jdk${java}-node${node})"
fi
echo -e "\E[1;35m──────── 本镜像为单版本 ────────\e[0m"
echo -e "\E[1;36mJDK\e[0m   固定 Java ${java}（无 use-java）"
echo -e "\E[1;36mNode\e[0m  固定 Node ${node}（无 use-node）"
echo -e "\E[1;36mTools\e[0m envsubst / ifconfig / tree / mc / yq（已内置）"
echo -e "\E[1;35m──────────────────────────────\e[0m"
echo -e -n '\E[1;34m'
echo "Base: \${PRETTY_NAME:-linux/amd64}"
echo -e '\E[0m'
EOF
}

write_test() {
	local dest="$1" java="$2" node="$3"
	local java_expected
	if [[ "${java}" == "8" ]]; then
		java_expected='1.8.'
	else
		java_expected="version \"${java}."
	fi
	cat >"${dest}/test.sh" <<EOF
#!/usr/bin/env bash
# 构建阶段校验：固定 JDK ${java} + Node ${node} + 运维工具；失败则退出非 0。
set -eo pipefail

echo "========== Python =========="
python3 --version
python --version
pip3 --version

echo "========== 运维工具（对齐 1.2）=========="
command -v envsubst
command -v ifconfig
command -v tree
command -v mc
command -v yq
envsubst --version | head -n 1
tree --version | head -n 1
mc --version
yq --version

echo "========== JDK ${java} =========="
java -version
javac -version
java -version 2>&1 | grep -F '${java_expected}' >/dev/null
test "\$(readlink -f "\$(command -v java)")" = "\$(readlink -f /opt/java/bin/java)" \\
  -o "\$(command -v java)" = "/opt/java/bin/java"

echo "========== Node ${node} =========="
node -v
npm -v
yarn -v
node -v | grep -E '^v${node}\\.' >/dev/null

echo "========== Maven =========="
mvn -version | head -n 3

echo "========== test.sh 通过（jdk${java}-node${node}）=========="
EOF
	chmod +x "${dest}/test.sh"
}

count=0
for java in "${JAVA_LIST[@]}"; do
	for node in "${NODE_LIST[@]}"; do
		name="jdk${java}-node${node}"
		dest="${BASE}/${name}"
		mkdir -p "${dest}"
		write_dockerfile "${dest}" "${java}" "${node}"
		write_bashrc "${dest}" "${java}" "${node}"
		write_test "${dest}" "${java}" "${node}"
		echo "ok  ${name}"
		count=$((count + 1))
	done
done

echo "generated ${count} combo(s) under compile/java-node/"
