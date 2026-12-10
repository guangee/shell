#!/usr/bin/env bash
# 查询线上 gitlab/gitlab-ee 版本，可选批量调用 add-gitlab-ee.sh 落目录。
#
# 用法:
#   ./script/query-gitlab-ee.sh                 # 列出线上有哪些大版本
#   ./script/query-gitlab-ee.sh 19.x            # 列出 19 下有哪些中间版本（minor）
#   ./script/query-gitlab-ee.sh 19.5.x          # 列出 19.5 下有哪些小版本（patch）
#   ./script/query-gitlab-ee.sh 19.5.x --add    # 查出后逐个调用 add-gitlab-ee.sh
#   ./script/query-gitlab-ee.sh 19.x --add --skip-check
#
# 数据源: 经镜像代理 registry tags/list（与 add-gitlab-ee.sh 同一代理）

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
GITLAB_EE_DIR="${REPO_ROOT}/gitlab-ee"
ADD_SCRIPT="${SCRIPT_DIR}/add-gitlab-ee.sh"
IMAGE_REPO="gitlab/gitlab-ee"
IMAGE_PROXY="hub.coding-space.cn"

usage() {
  cat <<'EOF'
用法: query-gitlab-ee.sh [版本模式] [--add] [--skip-check]

从线上查询 gitlab/gitlab-ee 版本（经镜像代理），按粒度展示：

  （无参数）     列出大版本，如 18、19
  N.x            列出该大版本下的中间版本，如 19.0、19.1、19.5
  N.M.x          列出该系列的小版本，如 19.5.0、19.5.6、19.5.10

选项:
  --add          将本次范围内的具体版本 X.Y.Z 逐个交给 add-gitlab-ee.sh
                 （仅支持配合 N.x / N.M.x；无参数查大版本时不能 --add）
  --skip-check   传给 add-gitlab-ee.sh，跳过镜像存在性检查
  -h, --help     显示帮助

示例:
  ./script/query-gitlab-ee.sh
  ./script/query-gitlab-ee.sh 19.x
  ./script/query-gitlab-ee.sh 19.5.x
  ./script/query-gitlab-ee.sh 19.5.x --add
  ./script/query-gitlab-ee.sh 19.x --add --skip-check
EOF
}

# 拉取全部 tag；失败退出
fetch_tags() {
  local url="https://${IMAGE_PROXY}/v2/${IMAGE_REPO}/tags/list"
  local tmp
  tmp="$(mktemp)"
  echo "拉取标签: ${IMAGE_PROXY}/v2/${IMAGE_REPO}/tags/list" >&2
  if ! curl -sS --connect-timeout 10 --max-time 120 "$url" -o "$tmp"; then
    rm -f "$tmp"
    echo "错误: 无法从镜像代理拉取 tags/list" >&2
    return 1
  fi
  if ! python3 - "$tmp" <<'PY'
import json, sys
path = sys.argv[1]
with open(path, encoding="utf-8") as f:
    data = json.load(f)
tags = data.get("tags") or []
if not isinstance(tags, list) or not tags:
    print("错误: tags/list 返回为空或格式异常", file=sys.stderr)
    sys.exit(1)
for t in tags:
    print(t)
PY
  then
    rm -f "$tmp"
    return 1
  fi
  rm -f "$tmp"
}

# 从 tag 列表筛出 X.Y.Z-ee.N，输出 X.Y.Z（去重、sort -V）
ee_base_versions_from_tags() {
  local tags_file="$1"
  # shellcheck disable=SC2016
  grep -E '^[0-9]+\.[0-9]+\.[0-9]+-ee\.[0-9]+$' "$tags_file" \
    | sed -E 's/-ee\.[0-9]+$//' \
    | sort -uV
}

parse_mode() {
  # 输出: MODE MAJOR [MINOR]
  # MODE: majors | minor | patch
  local raw="${1:-}"
  if [[ -z "$raw" ]]; then
    echo "majors"
    return 0
  fi
  if [[ "$raw" =~ ^([0-9]+)\.x$ ]]; then
    echo "minor ${BASH_REMATCH[1]}"
    return 0
  fi
  if [[ "$raw" =~ ^([0-9]+)\.([0-9]+)\.x$ ]]; then
    echo "patch ${BASH_REMATCH[1]} ${BASH_REMATCH[2]}"
    return 0
  fi
  echo "错误: 版本模式无效: $raw（期望省略 / N.x / N.M.x）" >&2
  return 1
}

local_ee_exists() {
  local base="$1"
  [[ -d "${GITLAB_EE_DIR}/${base}-ee.0" ]]
}

main() {
  local pattern=""
  local do_add=0
  local skip_check=0
  local arg

  for arg in "$@"; do
    case "$arg" in
      -h|--help)
        usage
        exit 0
        ;;
      --add)
        do_add=1
        ;;
      --skip-check)
        skip_check=1
        ;;
      -*)
        echo "错误: 未知参数: $arg" >&2
        usage
        exit 1
        ;;
      *)
        if [[ -n "$pattern" ]]; then
          echo "错误: 只能指定一个版本模式" >&2
          exit 1
        fi
        pattern="$arg"
        ;;
    esac
  done

  local mode_line mode major minor=""
  mode_line="$(parse_mode "$pattern")"
  # shellcheck disable=SC2086
  set -- $mode_line
  mode="$1"
  major="${2:-}"
  minor="${3:-}"

  if [[ "$do_add" -eq 1 && "$mode" == "majors" ]]; then
    echo "错误: 查大版本时不能使用 --add（范围过大）。请指定例如 19.x 或 19.5.x" >&2
    exit 1
  fi

  if [[ "$do_add" -eq 1 && ! -x "$ADD_SCRIPT" && ! -f "$ADD_SCRIPT" ]]; then
    echo "错误: 找不到 add-gitlab-ee.sh: $ADD_SCRIPT" >&2
    exit 1
  fi

  local tags_file versions_file
  tags_file="$(mktemp)"
  versions_file="$(mktemp)"
  # 立即展开路径写入 trap：EXIT 时 main 的 local 已失效，配合 set -u 会报 unbound variable
  trap 'rm -f "'"${tags_file}"'" "'"${versions_file}"'"' EXIT

  fetch_tags >"$tags_file"
  ee_base_versions_from_tags "$tags_file" >"$versions_file"

  local total
  total="$(wc -l <"$versions_file" | tr -d ' ')"
  echo "线上 ee 基础版本数: ${total}" >&2
  echo >&2

  local -a display_list=()
  local -a add_list=()
  local v

  case "$mode" in
    majors)
      echo "======== 大版本 ========"
      local m
      while IFS= read -r m; do
        [[ -n "$m" ]] || continue
        display_list+=("$m")
        # 该大版本下最新 patch
        local latest_in_major
        latest_in_major="$(grep -E "^${m}\\.[0-9]+\\.[0-9]+$" "$versions_file" | sort -V | tail -n 1 || true)"
        printf '%s\t(最新 %s)\n' "$m" "${latest_in_major:-?}"
      done < <(sed -E 's/^([0-9]+)\..*/\1/' "$versions_file" | sort -nu)
      ;;
    minor)
      echo "======== ${major}.x 中间版本 ========"
      local series
      while IFS= read -r series; do
        [[ -n "$series" ]] || continue
        display_list+=("$series")
        local latest_in_minor
        latest_in_minor="$(grep -E "^${series}\\.[0-9]+$" "$versions_file" | sort -V | tail -n 1 || true)"
        local mark=""
        if [[ -n "$latest_in_minor" ]] && local_ee_exists "$latest_in_minor"; then
          mark=" [本地已有最新]"
        fi
        printf '%s\t(最新 %s)%s\n' "$series" "${latest_in_minor:-?}" "$mark"
      done < <(grep -E "^${major}\\.[0-9]+\\.[0-9]+$" "$versions_file" | sed -E 's/^([0-9]+\.[0-9]+)\.[0-9]+$/\1/' | sort -uV)

      while IFS= read -r v; do
        [[ -n "$v" ]] || continue
        add_list+=("$v")
      done < <(grep -E "^${major}\\.[0-9]+\\.[0-9]+$" "$versions_file")
      ;;
    patch)
      echo "======== ${major}.${minor}.x 小版本 ========"
      while IFS= read -r v; do
        [[ -n "$v" ]] || continue
        display_list+=("$v")
        add_list+=("$v")
        if local_ee_exists "$v"; then
          printf '%s\t[本地已有]\n' "$v"
        else
          printf '%s\n' "$v"
        fi
      done < <(grep -E "^${major}\\.${minor}\\.[0-9]+$" "$versions_file")
      ;;
    *)
      echo "错误: 内部模式异常: $mode" >&2
      exit 1
      ;;
  esac

  if [[ ${#display_list[@]} -eq 0 ]]; then
    echo "（无匹配版本）" >&2
    exit 1
  fi

  echo >&2
  echo "合计 ${#display_list[@]} 项" >&2

  if [[ "$do_add" -eq 0 ]]; then
    exit 0
  fi

  if [[ ${#add_list[@]} -eq 0 ]]; then
    echo "错误: 没有可添加的具体版本" >&2
    exit 1
  fi

  echo >&2
  echo "======== --add：将调用 add-gitlab-ee.sh（共 ${#add_list[@]} 个）========" >&2
  local ver add_args=()
  if [[ "$skip_check" -eq 1 ]]; then
    add_args+=(--skip-check)
  fi

  local ok=0 fail=0 skip=0
  for ver in "${add_list[@]}"; do
    if local_ee_exists "$ver"; then
      echo "跳过（本地已有）: ${ver}-ee.0" >&2
      skip=$((skip + 1))
      continue
    fi
    echo >&2
    echo ">>>> add-gitlab-ee.sh ${ver} ${add_args[*]:-}" >&2
    if bash "$ADD_SCRIPT" "$ver" ${add_args[@]+"${add_args[@]}"}; then
      ok=$((ok + 1))
    else
      echo "失败: $ver" >&2
      fail=$((fail + 1))
    fi
  done

  echo >&2
  echo "完成: 成功 ${ok}，跳过 ${skip}，失败 ${fail}" >&2
  [[ "$fail" -eq 0 ]]
}

main "$@"
