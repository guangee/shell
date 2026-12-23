# syntax=docker/dockerfile:1
# compile/go-node:1.0
# 同时编译 Go 与 Node：工具对齐 java-node 1.2（gettext/net-tools/tree/mc/yq/Python）。
# Go：官方当前稳定 1.27.5 + 上一受支持系列 1.26.12；切换：use-go
# Node：18–22；切换：use-node
FROM ubuntu:26.04
USER root

ENV LANG=C.UTF-8
ENV DEBIAN_FRONTEND=noninteractive
# CI/工具镜像允许系统级 pip 安装（绕过 PEP 668）
ENV PIP_BREAK_SYSTEM_PACKAGES=1

# 2026-12-23 go.dev 稳定版：最新 1.27.5，上一系列 1.26.12
ARG GO_126_VERSION=1.26.12
ARG GO_127_VERSION=1.27.5
ARG GO_126_SHA256=625e6b3f7170876645a980a9c5813c1bba8b3182ba2d06f002b8dcbb599b9f1f
ARG GO_127_SHA256=174b28eaedab04ef98bf14ee72d24122d14f66fcde618c76028b61d9f88fff91
ENV GO_126_VERSION=${GO_126_VERSION}
ENV GO_127_VERSION=${GO_127_VERSION}

ENV NVM_DIR=/root/.nvm
ENV GOPATH=/root/go
ENV GO_DEFAULT=1.27
ENV NODE_MAJOR_VERSIONS="18 19 20 21 22"
ENV NODE_DEFAULT=22
ARG YQ_VERSION=v4.43.1
ENV YQ_VERSION=${YQ_VERSION}

COPY .bashrc /root/.bashrc

RUN set -eux; \
    apt-get update && apt-get upgrade -y \
    && apt-get install -y --no-install-recommends \
        wget \
        unzip \
        zip \
        curl \
        jq \
        tzdata \
        ca-certificates \
        git \
        figlet \
        gettext \
        net-tools \
        tree \
        python3 \
        python3-pip \
        python3-venv \
        gcc \
        g++ \
        make \
        libc6-dev \
    && ln -sf "$(command -v python3)" /usr/local/bin/python \
    && ln -sf "$(command -v pip3)" /usr/local/bin/pip \
    && ln -snf /usr/share/zoneinfo/Asia/Shanghai /etc/localtime \
    && echo "Asia/Shanghai" > /etc/timezone \
    && dpkg-reconfigure -f noninteractive tzdata \
    && rm -rf /var/lib/apt/lists/*

# MinIO Client + yq（与 java-node 1.2 / tools 镜像同用途）
RUN set -eux; \
    wget -q "https://dl.min.io/aistor/mc/release/linux-amd64/mc" -O /usr/local/bin/mc; \
    chmod +x /usr/local/bin/mc; \
    wget -q "https://github.com/mikefarah/yq/releases/download/${YQ_VERSION}/yq_linux_amd64" -O /usr/local/bin/yq; \
    chmod +x /usr/local/bin/yq

# 官方 Go 二进制：1.26 / 1.27 并存，默认 1.27
RUN set -eux; \
    mkdir -p /opt/go; \
    install_go() { \
        ver="$1"; sha="$2"; \
        curl -fsSL "https://go.dev/dl/go${ver}.linux-amd64.tar.gz" -o /tmp/go.tgz; \
        echo "${sha}  /tmp/go.tgz" | sha256sum -c -; \
        tar -C /opt/go -xzf /tmp/go.tgz; \
        mv /opt/go/go "/opt/go/${ver}"; \
        rm -f /tmp/go.tgz; \
    }; \
    install_go "${GO_126_VERSION}" "${GO_126_SHA256}"; \
    install_go "${GO_127_VERSION}" "${GO_127_SHA256}"; \
    ln -sfn "/opt/go/${GO_127_VERSION}" /opt/go/current; \
    mkdir -p "${GOPATH}/bin"

ENV GOROOT=/opt/go/current
ENV PATH="/opt/go/current/bin:${GOPATH}/bin:${PATH}"
ENV GO_VERSION=1.27

ARG NVM_VERSION=v0.40.4
RUN set -eux; \
    curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/${NVM_VERSION}/install.sh" | bash; \
    bash -c 'set -e; source "$NVM_DIR/nvm.sh"; \
        for major in ${NODE_MAJOR_VERSIONS}; do nvm install "${major}"; done; \
        nvm alias default ${NODE_DEFAULT}; \
        nvm use default; \
        npm install -g yarn' \
    && rm -rf /root/.npm/_cacache

RUN bash <<'NODEBIN'
set -eo pipefail
. "${NVM_DIR}/nvm.sh"
nvm use default >/dev/null
for x in node npm npx yarn; do
    ln -sfn "$(command -v "${x}")" "/usr/local/bin/${x}"
done
NODEBIN

COPY test.sh /root/test.sh
RUN chmod +x /root/test.sh

# 构建结束前：切换各 Go / Node 并校验运维工具与模块编译，失败则镜像构建失败
RUN /root/test.sh

WORKDIR /root
