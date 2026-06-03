# Resolve cmake for Xcode Run Script phases (no interactive shell / mise PATH).
# Usage: source BuildSupport/find_cmake.sh  → sets CMAKE to an executable path.

_find_cmake_candidate() {
  local p="$1"
  [ -n "${p}" ] && [ -x "${p}" ] && echo "${p}"
}

find_cmake() {
  if [ -n "${CMAKE:-}" ]; then
    _find_cmake_candidate "${CMAKE}" && return 0
  fi

  local dir p
  for dir in \
    "${HOME}/.local/share/mise/shims" \
    "${HOME}/.local/bin" \
    "/opt/homebrew/bin" \
    "/usr/local/bin"; do
    p="$(_find_cmake_candidate "${dir}/cmake")"
    if [ -n "${p}" ]; then
      echo "${p}"
      return 0
    fi
  done

  if command -v mise >/dev/null 2>&1; then
    p="$(mise which cmake 2>/dev/null || true)"
    p="$(_find_cmake_candidate "${p}")"
    if [ -n "${p}" ]; then
      echo "${p}"
      return 0
    fi
  fi

  for mise in /opt/homebrew/bin/mise "${HOME}/.local/bin/mise"; do
    if [ -x "${mise}" ]; then
      p="$("${mise}" which cmake 2>/dev/null || true)"
      p="$(_find_cmake_candidate "${p}")"
      if [ -n "${p}" ]; then
        echo "${p}"
        return 0
      fi
    fi
  done

  p="$(command -v cmake 2>/dev/null || true)"
  p="$(_find_cmake_candidate "${p}")"
  if [ -n "${p}" ]; then
    echo "${p}"
    return 0
  fi

  return 1
}

if CMAKE="$(find_cmake)"; then
  export CMAKE
  export PATH="$(dirname "${CMAKE}"):${HOME}/.local/share/mise/shims:${HOME}/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:${PATH:-}"
else
  echo "error: cmake not found."
  echo "  mise: ensure cmake is installed (mise install cmake) and shims exist at ~/.local/share/mise/shims/cmake"
  echo "  or:  brew install cmake"
  echo "  then rebuild in Xcode, or run in Terminal: cd \"${SRCROOT:-.}\" && make libs-ios"
  return 1 2>/dev/null || exit 1
fi
