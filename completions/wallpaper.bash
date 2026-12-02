#!/usr/bin/env bash
# Bash tab-completion for the wallpaper command.
# Source this file or place it in ~/.local/share/bash-completion/completions/wallpaper

_wallpaper_completions() {
  local cur prev words cword
  _init_completion || return

  local commands="set random stop current restore autostart gallery config version"
  local styles="fill fit stretch center tile"

  case "$cword" in
    1)
      COMPREPLY=( $(compgen -W "$commands --help --dry-run" -- "$cur") )
      return
      ;;
  esac

  local subcmd="${words[1]}"
  case "$subcmd" in
    set)
      case "$prev" in
        --style) COMPREPLY=( $(compgen -W "$styles" -- "$cur") ); return ;;
      esac
      if [[ "$cur" == -* ]]; then
        COMPREPLY=( $(compgen -W "--style --dry-run --help" -- "$cur") )
      else
        _filedir '@(png|jpg|jpeg|webp|PNG|JPG|JPEG|WEBP)'
      fi
      ;;
    random)
      case "$prev" in
        --style)    COMPREPLY=( $(compgen -W "$styles" -- "$cur") ); return ;;
        --interval) return ;;  # numeric, no completion
      esac
      if [[ "$cur" == -* ]]; then
        COMPREPLY=( $(compgen -W "--style --interval --dry-run --help" -- "$cur") )
      else
        _filedir -d
      fi
      ;;
    gallery)
      if [[ "$cur" == -* ]]; then
        COMPREPLY=( $(compgen -W "--help" -- "$cur") )
      else
        _filedir -d
      fi
      ;;
    stop|current|restore|autostart|config|version)
      COMPREPLY=( $(compgen -W "--help" -- "$cur") )
      ;;
  esac
}

complete -F _wallpaper_completions wallpaper
