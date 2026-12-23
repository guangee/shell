#!/usr/bin/env bash
# 构建阶段校验：依次切换各 Go 与 Node，打印版本；任一步失败则退出非 0。
set -eo pipefail

: "${NVM_DIR:=/root/.nvm}"
: "${GO_126_VERSION:?GO_126_VERSION not set}"
: "${GO_127_VERSION:?GO_127_VERSION not set}"
: "${NODE_DEFAULT:=22}"
: "${NODE_MAJOR_VERSIONS:=18 19 20 21 22}"

# shellcheck source=/dev/null
source /root/.bashrc

echo "========== Python =========="
python3 --version
python --version
pip3 --version

echo "========== 运维工具（对齐 java-node 1.2）=========="
command -v envsubst
command -v ifconfig
command -v tree
command -v mc
command -v yq
command -v gcc
envsubst --version | head -n 1
tree --version | head -n 1
mc --version
yq --version
gcc --version | head -n 1

echo "========== Go（use-go 1.26|1.27）=========="
echo "---------- use-go 1.26 ----------"
use-go 1.26
go version
go version | grep -F "go${GO_126_VERSION}" >/dev/null

echo "---------- use-go 1.27 ----------"
use-go 1.27
go version
go version | grep -F "go${GO_127_VERSION}" >/dev/null

echo "========== Node（use-node <major>）=========="
for major in ${NODE_MAJOR_VERSIONS}; do
	echo "---------- use-node ${major} ----------"
	use-node "${major}"
	node -v
	node -v | grep -E "^v${major}\\." >/dev/null
done

echo "---------- 恢复默认：Go 1.27 + Node ${NODE_DEFAULT} ----------"
use-go 1.27 --default
use-node "${NODE_DEFAULT}" --default

echo "---------- 默认 Go ----------"
go version
go version | grep -F "go${GO_127_VERSION}" >/dev/null
test "$(readlink -f /opt/go/current)" = "/opt/go/${GO_127_VERSION}"

echo "---------- 默认 Node ----------"
node -v
node -v | grep -E "^v${NODE_DEFAULT}\\." >/dev/null
nvm current

echo "========== 冒烟：CGO 关闭下可编译 =========="
tmpdir="$(mktemp -d)"
cat >"${tmpdir}/go.mod" <<'MOD'
module smoke

go 1.26
MOD
cat >"${tmpdir}/main.go" <<'GO'
package main
import "fmt"
func main() { fmt.Println("ok") }
GO
for ver in 1.26 1.27; do
	echo "---------- 编译校验 use-go ${ver} ----------"
	use-go "${ver}"
	( cd "${tmpdir}" && CGO_ENABLED=0 go run . | grep -qx ok )
done
use-go 1.27 --default >/dev/null
rm -rf "${tmpdir}"

echo "========== test.sh 通过 =========="
