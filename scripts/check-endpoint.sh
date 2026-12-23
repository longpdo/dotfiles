#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=../lib/common.sh
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/lib/common.sh"

usage() {
  echo "Usage:"
  echo "  $(basename "$0") <url> [expected-http-status]"
}

print_timing() {
  local label="$1"
  local end="$2"
  local start="${3:-0}"
  local duration

  duration="$(LC_ALL=C awk -v end="$end" -v start="$start" '
    BEGIN {
      if (end == "" || end <= 0 || end < start)
        print "n/a"
      else
        printf "%.1f ms", (end - start) * 1000
    }
  ')"

  printf '%-24s %s\n' "$label" "$duration"
}

check_certificate() {
  local result="$1"
  local leaf

  leaf="$(awk '
    /-----BEGIN CERTIFICATE-----/ && !done {
      sub(/^.*-----BEGIN CERTIFICATE-----/, "-----BEGIN CERTIFICATE-----")
      capture=1
    }
    capture { print }
    /-----END CERTIFICATE-----/ && capture {
      capture=0
      done=1
    }
  ' <<< "$result")"

  if [[ -z "$leaf" ]]; then
    warn "Certificate details unavailable"
    return 1
  fi

  if ! openssl x509 -noout -subject -issuer -dates <<< "$leaf"; then
    warn "Could not read certificate"
    return 1
  fi

  if openssl x509 -noout -checkend 2592000 \
    <<< "$leaf" >/dev/null 2>&1; then

    ok "Certificate valid for at least 30 more days"
  else
    warn "Certificate expires within 30 days or has expired"
    return 1
  fi
}

main() {
  if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
    usage
    return 0
  fi

  if [[ $# -lt 1 || $# -gt 2 ]]; then
    usage
    return 1
  fi

  local curl_bin="${CURL_BIN:-curl}"
  require_cmd "$curl_bin"

  local url="$1"
  local expected="${2:-}"
  local protocol

  case "$url" in
    https://*)
      protocol="https"
      require_cmd openssl
      ;;
    http://*)
      protocol="http"
      ;;
    *)
      fail "URL must start with http:// or https://"
      ;;
  esac

  if [[ -n "$expected" && ! "$expected" =~ ^[1-5][0-9][0-9]$ ]]; then
    fail "Invalid expected HTTP status"
  fi

  local format='%{http_code}|%{remote_ip}|%{time_namelookup}|%{time_connect}|%{time_appconnect}|%{time_starttransfer}|%{time_total}|%{ssl_verify_result}'

  if [[ "$protocol" == "https" ]]; then
    format+=$'\n%{certs}'
  fi

  local result
  local curl_status=0
  local issues=0

  log "Checking endpoint"

  result="$(
    "$curl_bin" --disable \
      --silent \
      --show-error \
      --connect-timeout 10 \
      --max-time 30 \
      --globoff \
      --proto '=http,https' \
      --output /dev/null \
      --write-out "$format" \
      -- "$url"
  )" || curl_status=$?

  local http_status
  local remote_ip
  local dns
  local tcp
  local tls
  local ttfb
  local total
  local verify

  IFS='|' read -r http_status remote_ip dns tcp tls ttfb total verify \
    <<< "${result%%$'\n'*}"

  # --- Connection ---
  log "Connection diagnostics"

  printf '%-24s %s\n' "Protocol:" "$protocol"
  printf '%-24s %s\n' "Connected IP:" "${remote_ip:-n/a}"
  printf '%-24s %s\n' "HTTP status:" "${http_status:-000}"

  # --- Performance ---
  log "Response timings"

  print_timing "DNS lookup:" "$dns"
  print_timing "TCP connection:" "$tcp" "$dns"

  if [[ "$protocol" == "https" ]]; then
    print_timing "TLS setup:" "$tls" "$tcp"
  fi

  print_timing "Time to first byte:" "$ttfb"
  print_timing "Total time:" "$total"

  # --- TLS ---
  if [[ "$protocol" == "https" ]]; then
    log "TLS certificate diagnostics"

    if (( curl_status == 0 )) && [[ "$verify" == "0" ]]; then
      ok "TLS certificate verification passed"
    elif [[ -n "$verify" && "$verify" != "0" ]]; then
      warn "TLS verification failed (result $verify)"
      issues=1
    else
      warn "TLS verification could not be confirmed"
      issues=1
    fi

    if ! check_certificate "$result"; then
      issues=1
    fi
  fi

  # --- Connection errors ---
  if (( curl_status != 0 )); then
    log "Connection error"

    case "$curl_status" in
      5)  warn "Proxy DNS resolution failed" ;;
      6)  warn "Host DNS resolution failed" ;;
      7)  warn "Connection failed" ;;
      28) warn "Request timed out" ;;
      35) warn "TLS handshake failed" ;;
      60) warn "TLS certificate verification failed" ;;
      *)  warn "Request failed" ;;
    esac

    warn "curl exit code: $curl_status"
    return 2
  fi

  # --- HTTP status ---
  log "HTTP status check"

  if [[ -n "$expected" ]]; then
    if [[ "$http_status" == "$expected" ]]; then
      ok "Expected HTTP status received: $http_status"
    else
      warn "Expected HTTP $expected, received $http_status"
      issues=1
    fi
  elif [[ "$http_status" =~ ^2[0-9][0-9]$ ]]; then
    ok "HTTP request successful: $http_status"
  else
    warn "Unexpected HTTP status: $http_status"
    issues=1
  fi

  if (( issues > 0 )); then
    warn "Endpoint diagnostics completed with warnings"
    return 1
  fi

  ok "Endpoint diagnostics passed"
}

main "$@"
