#!/usr/bin/env bash
# 构建阶段校验：固定 JDK 11 + Node 19 + 运维工具；失败则退出非 0。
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

echo "========== JDK 11 =========="
java -version
javac -version
java -version 2>&1 | grep -F 'version "11.' >/dev/null
test "$(readlink -f "$(command -v java)")" = "$(readlink -f /opt/java/bin/java)" \
  -o "$(command -v java)" = "/opt/java/bin/java"

echo "========== Node 19 =========="
node -v
npm -v
yarn -v
node -v | grep -E '^v19\.' >/dev/null

echo "========== Maven =========="
mvn -version | head -n 3

echo "========== test.sh 通过（jdk11-node19）=========="
