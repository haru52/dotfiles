#!/bin/bash

cd "$(dirname "$0")" || exit 1

# Everything is installed under $HOME, so fail early if it is unset or empty
: "${HOME:?HOME is not set}"

repo_root_path=$(pwd)

# dotfiles
dotfiles_path=${repo_root_path}/dotfiles

os=$("${repo_root_path}"/get-os.sh)

if [[ ! -d "${dotfiles_path}" ]]; then
  echo "Error: ${dotfiles_path} is not a directory" >&2
  exit 1
fi

# Symlink every regular file in dotfiles/ (dotfiles included, .DS_Store excluded) into $HOME.
# dotglob: match names starting with '.'; nullglob: an empty directory yields no iterations.
shopt -s dotglob nullglob
for file_path in "${dotfiles_path}"/*; do
  if [[ -f "${file_path}" && "${file_path##*/}" != .DS_Store ]]; then
    ln -sfv "${file_path}" "${HOME}"
  fi
done
shopt -u dotglob nullglob

# Zsh
cp -fv "${dotfiles_path}"/zprezto/runcoms/* "${HOME}/.zprezto/runcoms"
cp -fv "${dotfiles_path}"/zprezto/modules/git/* "${HOME}/.zprezto/modules/git"

# ~/.config
# Recursively symlink every regular file under src_dir into dest_dir, keeping its relative path.
# .DS_Store files are skipped.
# Recurses by hand instead of using globstar because /bin/bash on macOS is 3.2.
link_files_recursively() {
  local src_dir=$1 dest_dir=$2 path
  for path in "${src_dir}"/*; do
    if [[ "${path##*/}" == .DS_Store ]]; then
      continue
    elif [[ -d "${path}" ]]; then
      link_files_recursively "${path}" "${dest_dir}/${path##*/}"
    elif [[ -f "${path}" ]]; then
      mkdir -p "${dest_dir}"
      ln -sfv "${path}" "${dest_dir}"
    fi
  done
}

shopt -s dotglob nullglob
link_files_recursively "${dotfiles_path}/.config" "${HOME}/.config"
shopt -u dotglob nullglob

# OS specific installation

# WSL2 Linux
wsl_dotfiles_path=${dotfiles_path}/wsl

# WSL specific config
# TODO: Add some conditions to determine that the environment is WSL2
if [[ "${os}" = linux ]]; then
  sudo ln -sfv "${wsl_dotfiles_path}"/wsl.conf /etc/wsl.conf
  sudo ln -sfv "${wsl_dotfiles_path}"/resolv_template.conf /etc/resolv_template.conf
fi

# Custom commands
mkdir -p "${HOME}/bin"

# Install scripts from bin directory (excluding linux subdirectory)
bin_path=${repo_root_path}/bin
if [[ -d "${bin_path}" ]]; then
  for script in "${bin_path}"/*.sh; do
    if [[ -f "${script}" ]]; then
      script_name=$(basename "${script}" .sh)
      ln -sfv "${script}" "${HOME}/bin/${script_name}"
    fi
  done
fi

# Install scripts from private_bin directory
private_bin_path=${repo_root_path}/private_bin
if [[ -d "${private_bin_path}" ]]; then
  for script in "${private_bin_path}"/*.sh; do
    if [[ -f "${script}" ]]; then
      script_name=$(basename "${script}" .sh)
      ln -sfv "${script}" "${HOME}/bin/${script_name}"
    fi
  done
fi

if [[ "${os}" = linux ]]; then
  ln -sfv "${bin_path}"/linux/apt-update.sh "${HOME}/bin/apt-update"
fi
