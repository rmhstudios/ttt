#!/usr/bin/env bash
# Sign in to steamcmd with the STEAM_* secrets and run +workshop_build_item <vdf>; steamcmd's output goes
# to <log>. Used by .github/workflows/workshop.yml and workshop-create.yml.
#
# Reads STEAM_USERNAME, STEAM_PASSWORD, and for Steam Guard either STEAM_SHARED_SECRET (base64, base32
# or otpauth:// URI) or STEAM_CONFIG_VDF (base64 of steamcmd's config/config.vdf). With
# STEAM_SHARED_SECRET a rejected Steam Guard code is retried once with the next code.
# Exits non-zero when steamcmd fails (it often exits 0 on failure, so its output is checked too).
set +e -uo pipefail  # exit codes are checked by hand

vdf="$1"
log="$2"
here="$(cd "$(dirname "$0")" && pwd)"
steamcmd="${STEAMCMD:-$HOME/Steam/steamcmd.sh}"

if [ -z "${STEAM_USERNAME:-}" ]; then
  echo "::error::Secret STEAM_USERNAME is not set"; exit 1
fi

cleanup() { rm -f "$HOME/Steam/config/config.vdf"; }
trap cleanup EXIT

if [ -n "${STEAM_SHARED_SECRET:-}" ]; then auth="password + Steam Guard code from STEAM_SHARED_SECRET"
elif [ -n "${STEAM_CONFIG_VDF:-}" ]; then auth="password + saved login from STEAM_CONFIG_VDF"
else auth="password only (no Steam Guard secret set)"; fi
echo "Signing in to steamcmd with $auth"
echo "steamcmd: $steamcmd, item file: $vdf"

attempt=1
while :; do
  echo "::group::steamcmd attempt $attempt ($(date -u +%H:%M:%S) UTC)"
  code=""
  if [ -n "${STEAM_SHARED_SECRET:-}" ]; then
    if ! code="$(python3 "$here/steamguard.py" code)"; then
      echo "::error::Could not make a Steam Guard code from STEAM_SHARED_SECRET"; exit 1
    fi
    echo "::add-mask::$code"
  elif [ -n "${STEAM_CONFIG_VDF:-}" ]; then
    mkdir -p "$HOME/Steam/config"
    echo "$STEAM_CONFIG_VDF" | base64 -d > "$HOME/Steam/config/config.vdf"
  fi

  login=(+login "$STEAM_USERNAME")
  if [ -n "${STEAM_PASSWORD:-}" ]; then login+=("$STEAM_PASSWORD"); fi
  if [ -n "$code" ]; then login+=("$code"); fi

  "$steamcmd" "${login[@]}" +workshop_build_item "$vdf" +quit < /dev/null 2>&1 | tee "$log"
  status=${PIPESTATUS[0]}
  echo "::endgroup::"
  echo "steamcmd exit code: $status"

  if [ "$attempt" -eq 1 ] && [ -n "$code" ] \
      && grep -Eqi "two-factor code mismatch|TwoFactorCodeMismatch|invalid login auth code" "$log"; then
    echo "::warning::Steam rejected the Steam Guard code; retrying once with the next code"
    attempt=2
    sleep 31
    continue
  fi
  break
done

# steamcmd colours its output; match on plain text
plain="$(sed 's/\x1b\[[0-9;]*m//g' "$log")"
# steamcmd's own confirmation that the Workshop item was updated
committed=0
if printf '%s\n' "$plain" | grep -Eq "Committing update\.*[[:space:]]*Success"; then committed=1; fi
# Lines that look like errors. Left out: ILocalize::AddFile "failed to load file" (harmless, always
# printed) and "Steam Guard code provided." (steamcmd saying it received the code, not an error).
errors="$(printf '%s\n' "$plain" | grep -v "ILocalize::AddFile" | grep -Evi "steam guard code provided" \
  | grep -Ei "error|failed|invalid password|steam guard|two-factor|rate limit")"
if [ "$status" -eq 0 ] && [ "$committed" -eq 1 ]; then
  if [ -n "$errors" ]; then
    echo "::warning::steamcmd committed the update but printed lines that look like errors:"
    printf '%s\n' "$errors" | head -20 | sed 's/^/  /'
  fi
  echo "steamcmd committed the Workshop update"
  exit 0
fi
if [ "$status" -ne 0 ] || [ -n "$errors" ] || [ "$committed" -ne 1 ]; then
  [ "$committed" -ne 1 ] && echo "steamcmd never confirmed the update (no \"Committing update... Success\")"
  echo "Lines in steamcmd's output that look like errors:"
  printf '%s\n' "$errors" | head -20 | sed 's/^/  /'
  echo "::error::steamcmd failed (exit $status); see the log above"
  exit 1
fi
echo "steamcmd finished without errors"
