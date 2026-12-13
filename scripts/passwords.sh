#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
source .env
printf 'Jenkins (admin): %s\nNexus (admin): %s\nSonarQube (admin): %s\n' "$JENKINS_ADMIN_PASSWORD" "$NEXUS_PASSWORD" "$SONAR_PASSWORD"
