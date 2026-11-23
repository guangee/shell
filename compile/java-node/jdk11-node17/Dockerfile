# syntax=docker/dockerfile:1
# compile/java-node:jdk11-node17
# 单版本瘦镜像：工具对齐 1.2（gettext/net-tools/tree/mc/yq/Python/Maven）；
# 仅 Temurin JDK 11 + Node 17；无 SDKMAN/NVM/版本切换命令。
FROM ubuntu:26.04
USER root

ENV LANG=C.UTF-8
ENV DEBIAN_FRONTEND=noninteractive
ENV PIP_BREAK_SYSTEM_PACKAGES=1

ENV JAVA_VERSION=11
ENV NODE_MAJOR=17
ENV JAVA_HOME=/opt/java
ENV MAVEN_VERSION=3.9.16
ENV MAVEN_HOME=/opt/maven/apache-maven-${MAVEN_VERSION}
ENV PATH="/opt/java/bin:/opt/node/bin:${MAVEN_HOME}/bin:${PATH}"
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
        xz-utils \
    && ln -sf "$(command -v python3)" /usr/local/bin/python \
    && ln -sf "$(command -v pip3)" /usr/local/bin/pip \
    && ln -snf /usr/share/zoneinfo/Asia/Shanghai /etc/localtime \
    && echo "Asia/Shanghai" > /etc/timezone \
    && dpkg-reconfigure -f noninteractive tzdata \
    && rm -rf /var/lib/apt/lists/*

# MinIO Client + yq（与 1.2 / tools 镜像同用途）
RUN set -eux; \
    wget -q "https://dl.min.io/aistor/mc/release/linux-amd64/mc" -O /usr/local/bin/mc; \
    chmod +x /usr/local/bin/mc; \
    wget -q "https://github.com/mikefarah/yq/releases/download/${YQ_VERSION}/yq_linux_amd64" -O /usr/local/bin/yq; \
    chmod +x /usr/local/bin/yq

# Temurin JDK（Adoptium 当前 GA，按主版本拉取）
RUN set -eux; \
    mkdir -p /opt/java /tmp/jdk; \
    curl -fsSL "https://api.adoptium.net/v3/binary/latest/${JAVA_VERSION}/ga/linux/x64/jdk/hotspot/normal/eclipse?project=jdk" \
      -o /tmp/jdk.tar.gz; \
    tar -xzf /tmp/jdk.tar.gz -C /tmp/jdk --strip-components=1; \
    rm -f /tmp/jdk.tar.gz; \
    cp -a /tmp/jdk/. /opt/java/; \
    rm -rf /tmp/jdk; \
    java -version; \
    javac -version

# Maven
RUN set -eux; \
    mkdir -p /opt/maven; \
    wget -q "https://repo.maven.apache.org/maven2/org/apache/maven/apache-maven/${MAVEN_VERSION}/apache-maven-${MAVEN_VERSION}-bin.tar.gz" -O /tmp/maven.tar.gz; \
    tar -xzf /tmp/maven.tar.gz -C /opt/maven; \
    rm -f /tmp/maven.tar.gz

# Node 官方二进制（该主版本最新）+ yarn
RUN set -eux; \
    NODE_FULL=$(curl -fsSL https://nodejs.org/dist/index.json \
      | jq -r --arg m "v${NODE_MAJOR}." '[.[] | select(.version | startswith($m))][0].version'); \
    test -n "${NODE_FULL}" && test "${NODE_FULL}" != "null"; \
    mkdir -p /opt/node; \
    curl -fsSL "https://nodejs.org/dist/${NODE_FULL}/node-${NODE_FULL}-linux-x64.tar.xz" \
      | tar -xJ -C /opt/node --strip-components=1; \
    ln -sfn /opt/node/bin/node /usr/local/bin/node; \
    ln -sfn /opt/node/bin/npm /usr/local/bin/npm; \
    ln -sfn /opt/node/bin/npx /usr/local/bin/npx; \
    npm install -g yarn; \
    ln -sfn /opt/node/bin/yarn /usr/local/bin/yarn; \
    rm -rf /root/.npm/_cacache; \
    node -v; \
    npm -v; \
    yarn -v

COPY test.sh /root/test.sh
RUN chmod +x /root/test.sh
RUN /root/test.sh

WORKDIR /root
