#!/usr/bin/env bash
# 把本项目链接为 mpv 的配置目录（默认 ~/.config/mpv）
#
# 安装（两步）:
#   1. git clone git@github.com:ziyht/mpv-glass.git ~/.config/mpv-glass
#      （SSH 不可用时改用 HTTPS: git clone https://github.com/ziyht/mpv-glass.git ~/.config/mpv-glass）
#   2. ~/.config/mpv-glass/install.sh
#
# 用法:
#   ./install.sh                    链接到默认目标 ~/.config/mpv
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

usage() {
	cat <<'EOF'
用法: install.sh [选项]

安装步骤:
  1. git clone git@github.com:ziyht/mpv-glass.git ~/.config/mpv-glass
     （SSH 不可用时改用 HTTPS: git clone https://github.com/ziyht/mpv-glass.git ~/.config/mpv-glass）
  2. ~/.config/mpv-glass/install.sh

把本项目链接为 mpv 的配置目录（默认 ~/.config/mpv）。

选项:
  --target <路径>   指定目标位置（默认 ~/.config/mpv）
  --force           目标是指向别处的软链接时，替换为指向本项目
  --backup          目标是真实目录或文件时，先改名为 <目标>.bak.<时间戳> 再链接
  --uninstall       仅当目标是指向本项目的软链接时，删除该软链接
  -h, --help        显示本帮助
EOF
}

# 解析脚本所在目录的绝对物理路径（不依赖运行时当前目录）
project_dir="$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"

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
