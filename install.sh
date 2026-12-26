#!/usr/bin/env bash
# 把本项目链接为 mpv 的配置目录（默认 ~/.config/mpv）
#
# 安装:
#   curl -fsSL https://raw.githubusercontent.com/ziyht/mpv-glass/main/install.sh | bash
#
# 用法:
#   ./install.sh                    使用默认目标（~/.config/mpv）
#   ./install.sh --target <路径>    指定目标位置
#   ./install.sh --force            目标是软链接但指向别处时，替换为指向本项目的软链接
#   ./install.sh --backup           目标是真实目录/文件时，先改名为 <目标>.bak.<时间戳> 再链接
#   ./install.sh --uninstall        仅当目标是指向本项目的软链接时，删除该软链接
#   ./install.sh -h | --help        显示本帮助
#
# 说明:
#   · 脚本用 pwd -P 解析自身所在目录的绝对路径，与运行时当前目录无关。
#   · 默认不改动已有软链接或真实目录/文件；任何情况下都不清空、不删除已有内容。
#   · 只依赖 bash 与系统自带命令。

set -euo pipefail

# 判断运行方式：stdin 管道（$BASH_SOURCE 为空）或脚本所在目录没有 mpv.conf
# 时进入管道模式：先获取/更新项目，再把流程交给仓库内的 install.sh 正常模式。
script_source="${BASH_SOURCE[0]:-}"
script_dir=""
if [[ -n "$script_source" ]]; then
	script_dir="$(cd -P "$(dirname "$script_source")" 2>/dev/null && pwd -P || true)"
fi

if [[ -z "$script_source" || -z "$script_dir" || ! -f "$script_dir/mpv.conf" ]]; then
	# a. 检查 git 命令
	if ! command -v git >/dev/null 2>&1; then
		echo "错误: 未找到 git 命令，请先安装 git 后重试。" >&2
		exit 1
	fi

	# b. 项目目录与仓库地址（环境变量仅供测试覆盖）
	repo_dir="${MPV_GLASS_REPO_DIR:-$HOME/.config/mpv-glass}"
	repo_url="${MPV_GLASS_REPO_URL:-https://github.com/ziyht/mpv-glass.git}"

	case "$repo_dir" in
		"~") repo_dir="$HOME" ;;
		"~/"*) repo_dir="$HOME/${repo_dir#\~/}" ;;
	esac
	while [[ "$repo_dir" != "/" && "$repo_dir" == */ ]]; do
		repo_dir="${repo_dir%/}"
	done
	if [[ -z "$repo_dir" || "$repo_dir" == "/" ]]; then
		echo "错误: 项目目录无效: $repo_dir" >&2
		exit 1
	fi

	if [[ -e "$repo_dir" || -L "$repo_dir" ]]; then
		# e. 已存在但不是 git 仓库：提示并退出，不改动它
		repo_is_git=0
		if [[ -d "$repo_dir" ]]; then
			repo_toplevel="$(git -C "$repo_dir" rev-parse --show-toplevel 2>/dev/null || true)"
			if [[ -n "$repo_toplevel" ]]; then
				repo_phys="$(cd -P "$repo_dir" 2>/dev/null && pwd -P || true)"
				top_phys="$(cd -P "$repo_toplevel" 2>/dev/null && pwd -P || true)"
				if [[ -n "$repo_phys" && "$repo_phys" == "$top_phys" ]]; then
					repo_is_git=1
				fi
			fi
		fi
		if ((repo_is_git == 0)); then
			echo "错误: $repo_dir 已存在但不是 git 仓库，未做改动。" >&2
			exit 1
		fi
		# d. 是 git 仓库：尝试快速更新；失败不中止，继续使用现有文件
		if ! git -C "$repo_dir" pull --ff-only; then
			echo "提示: 更新项目失败（可能有本地改动或没有网络），继续使用现有文件。"
		fi
	else
		# c. 目录不存在：克隆项目
		echo "正在获取项目: $repo_url -> $repo_dir"
		if ! git clone "$repo_url" "$repo_dir"; then
			echo "错误: 克隆项目失败: $repo_url" >&2
			exit 1
		fi
	fi

	if [[ ! -f "$repo_dir/install.sh" ]]; then
		echo "错误: $repo_dir 中缺少 install.sh，无法完成安装。" >&2
		exit 1
	fi

	# f. 交给仓库内 install.sh 的正常模式（目标默认仍是 ~/.config/mpv）
	exec bash "$repo_dir/install.sh" "$@"
fi

usage() {
	cat <<'EOF'
用法: install.sh [选项]

安装:
  curl -fsSL https://raw.githubusercontent.com/ziyht/mpv-glass/main/install.sh | bash

把本项目链接为 mpv 的配置目录（默认 ~/.config/mpv）。

选项:
  --target <路径>   指定目标位置（默认 ~/.config/mpv）
  --force           目标是指向别处的软链接时，替换为指向本项目
  --backup          目标是真实目录或文件时，先改名为 <目标>.bak.<时间戳> 再链接
  --uninstall       仅当目标是指向本项目的软链接时，删除该软链接
  -h, --help        显示本帮助
EOF
}

# 文件模式：解析脚本所在目录的绝对物理路径（不依赖运行时当前目录）
project_dir="$script_dir"

target="$HOME/.config/mpv"
force=0
backup=0
uninstall=0

while (($# > 0)); do
	case "$1" in
		--target)
			if (($# < 2)); then
				echo "错误: --target 需要一个路径参数。" >&2
				exit 2
			fi
			target="$2"
			shift 2
			;;
		--target=*)
			target="${1#*=}"
			shift
			;;
		--force)
			force=1
			shift
			;;
		--backup)
			backup=1
			shift
			;;
		--uninstall)
			uninstall=1
			shift
			;;
		-h|--help)
			usage
			exit 0
			;;
		*)
			echo "错误: 未知参数: $1" >&2
			usage >&2
			exit 2
			;;
	esac
done

# 展开开头的 ~ 并去掉末尾多余的 /（"/" 除外）
case "$target" in
	"~") target="$HOME" ;;
	"~/"*) target="$HOME/${target#\~/}" ;;
esac
if [[ -z "$target" ]]; then
	echo "错误: 目标路径为空。" >&2
	exit 1
fi
while [[ "$target" != "/" && "$target" == */ ]]; do
	target="${target%/}"
done
if [[ "$target" == "/" ]]; then
	echo "错误: 目标不能是根目录 /。" >&2
	exit 1
fi

# 目标不能是项目目录本身（防止 --backup 把项目目录改名）
if [[ ! -L "$target" && -d "$target" ]]; then
	target_phys="$(cd -P "$target" 2>/dev/null && pwd -P || true)"
	if [[ -n "$target_phys" && "$target_phys" == "$project_dir" ]]; then
		echo "错误: 目标不能是项目目录本身: $target" >&2
		exit 1
	fi
fi

# 读取软链接的指向（相对链接按目标所在目录转成绝对路径，不解析符号链接）
link_destination() {
	local link="$1" dest
	dest="$(readlink "$link")"
	if [[ "$dest" != /* ]]; then
		dest="$(dirname "$link")/$dest"
	fi
	printf '%s\n' "$dest"
}

# 软链接当前实际指向的位置（目录则再解析为物理路径，用于提示）
show_link_destination() {
	local dest
	dest="$(link_destination "$1")"
	if [[ -d "$dest" ]]; then
		(cd -P "$dest" 2>/dev/null && pwd -P) || printf '%s\n' "$dest"
	else
		printf '%s\n' "$dest"
	fi
}

# 软链接是否指向本项目（按物理路径比较，兼容相对链接与 /tmp -> /private/tmp）
link_points_to_project() {
	local link="$1" dest
	dest="$(link_destination "$link")" || return 1
	if [[ -d "$dest" ]]; then
		dest="$(cd -P "$dest" 2>/dev/null && pwd -P)" || return 1
	fi
	[[ "$dest" == "$project_dir" ]]
}

print_done() {
	echo "目标位置: $target"
	echo "项目目录: $project_dir"
	echo "完成。请启动 mpv 验证界面是否正常加载。"
}

# --uninstall：只在目标是指向本项目的软链接时删除它
if ((uninstall)); then
	if [[ ! -L "$target" ]]; then
		if [[ -e "$target" ]]; then
			echo "错误: $target 不是软链接（是真实的目录或文件），未做改动。" >&2
		else
			echo "错误: $target 不存在，无可卸载的软链接。" >&2
		fi
		exit 1
	fi
	if ! link_points_to_project "$target"; then
		echo "错误: $target 是指向别处的软链接（当前指向 $(show_link_destination "$target")），未做改动。" >&2
		exit 1
	fi
	rm "$target"
	echo "已卸载: 已删除软链接 $target"
	echo "项目目录: $project_dir"
	echo "完成。已恢复原状，可启动 mpv 确认。"
	exit 0
fi

# 目标是软链接
if [[ -L "$target" ]]; then
	if link_points_to_project "$target"; then
		echo "已经链接好: $target -> ${project_dir}，无需改动。"
		print_done
		exit 0
	fi
	if ((force)); then
		rm "$target"
		ln -s "$project_dir" "$target"
		echo "已替换软链接: $target -> $project_dir"
		print_done
		exit 0
	fi
	echo "错误: $target 已是指向别处的软链接（当前指向 $(show_link_destination "$target")），未做改动；如需替换请加 --force。" >&2
	exit 1
fi

# 目标是已存在的真实目录或文件
if [[ -e "$target" ]]; then
	if ((backup)); then
		backup_path="${target}.bak.$(date +%Y%m%d-%H%M%S)"
		if [[ -e "$backup_path" || -L "$backup_path" ]]; then
			echo "错误: 备份路径 $backup_path 已存在，未做改动；请稍后重试。" >&2
			exit 1
		fi
		mv "$target" "$backup_path"
		ln -s "$project_dir" "$target"
		echo "已备份原目标: $target -> $backup_path"
		echo "已创建软链接: $target -> $project_dir"
		print_done
		exit 0
	fi
	if [[ -d "$target" ]]; then
		kind="目录"
	else
		kind="文件"
	fi
	echo "错误: $target 是已存在的真实${kind}，未做改动；如需先备份再安装请加 --backup。" >&2
	exit 1
fi

# 目标不存在：创建父目录后建立软链接
mkdir -p "$(dirname "$target")"
ln -s "$project_dir" "$target"
echo "已创建软链接: $target -> $project_dir"
print_done
