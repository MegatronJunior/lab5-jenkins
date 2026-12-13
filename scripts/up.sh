#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
umask 077
mkdir -p .runtime/source

if [[ ! -f .env ]]; then
    printf 'JENKINS_ADMIN_PASSWORD=%s\nNEXUS_PASSWORD=%s\nSONAR_PASSWORD=%s\nSONAR_DB_PASSWORD=%s\n' \
        "$(openssl rand -hex 18)" "$(openssl rand -hex 18)" "Aa1!$(openssl rand -hex 18)" "$(openssl rand -hex 18)" > .env
fi
source .env

if [[ ! -f .runtime/id_ed25519 ]]; then
    ssh-keygen -q -t ed25519 -N '' -f .runtime/id_ed25519
fi
touch .runtime/jenkins.env .runtime/known_hosts

if [[ ! -d .runtime/source/.git ]]; then
    git -C .runtime/source init -q -b main
    git -C .runtime/source config user.name 'Lab 5'
    git -C .runtime/source config user.email 'lab5@localhost'
    git -C .runtime/source config core.filemode false
fi
for path in app tests ansible jenkins docker scripts; do
    rm -rf ".runtime/source/$path"
    cp -R "$path" .runtime/source/
done
cp pyproject.toml requirements-dev.txt sonar-project.properties compose.yaml .gitignore .gitattributes .dockerignore README.md .runtime/source/
git -C .runtime/source add -A
if ! git -C .runtime/source diff --cached --quiet; then
    git -C .runtime/source commit -qm 'Update lab 5 source'
fi
chmod -R a+rX .runtime/source
chmod a+r .runtime/id_ed25519.pub .runtime/known_hosts

echo 'Starting Nexus, SonarQube and target host...'
docker compose up -d --build nexus sonar-db sonarqube target

http() {
    curl --noproxy '*' --connect-timeout 5 --max-time 30 --fail --silent --show-error "$@"
}

wait_for() {
    local label="$1"
    shift
    for ((attempt=1; attempt<=150; attempt++)); do
        if "$@" >/dev/null 2>&1; then
            echo "$label: ready"
            return 0
        fi
        sleep 4
    done
    echo "$label did not start. Check docker compose logs." >&2
    return 1
}

nexus='http://127.0.0.1:8081/service/rest/v1'
sonar='http://127.0.0.1:9000/api'

wait_for Nexus http "$nexus/status"
if ! http -u "admin:$NEXUS_PASSWORD" "$nexus/security/users?userId=admin" >/dev/null 2>&1; then
    initial_password="$(docker compose exec -T nexus cat /nexus-data/admin.password | tr -d '\r\n')"
    http -u "admin:$initial_password" -X PUT -H 'Content-Type: text/plain' --data-binary "$NEXUS_PASSWORD" "$nexus/security/users/admin/change-password"
fi
if ! http -u "admin:$NEXUS_PASSWORD" "$nexus/repositories/raw/hosted/lab5-releases" >/dev/null 2>&1; then
    http -u "admin:$NEXUS_PASSWORD" -X POST -H 'Content-Type: application/json' --data '{"name":"lab5-releases","online":true,"storage":{"blobStoreName":"default","strictContentTypeValidation":false,"writePolicy":"ALLOW_ONCE"},"raw":{"contentDisposition":"ATTACHMENT"}}' "$nexus/repositories/raw/hosted"
fi
echo 'Nexus repository: lab5-releases'

sonar_ready() {
    http "$sonar/system/status" | python3 -c 'import json,sys; sys.exit(json.load(sys.stdin)["status"] != "UP")'
}
sonar_valid() {
    http -u "$1" "$sonar/authentication/validate" | python3 -c 'import json,sys; sys.exit(not json.load(sys.stdin)["valid"])'
}
wait_for SonarQube sonar_ready
if ! sonar_valid "admin:$SONAR_PASSWORD"; then
    http -u admin:admin -X POST --data-urlencode 'login=admin' --data-urlencode 'previousPassword=admin' --data-urlencode "password=$SONAR_PASSWORD" "$sonar/users/change_password"
fi
if ! http -u "admin:$SONAR_PASSWORD" "$sonar/components/show?component=lab5-app" >/dev/null 2>&1; then
    http -u "admin:$SONAR_PASSWORD" -X POST --data-urlencode 'project=lab5-app' --data-urlencode 'name=Lab 5 Flask' "$sonar/projects/create" >/dev/null
fi
if [[ -f .runtime/sonar-token ]] && sonar_valid "$(cat .runtime/sonar-token):"; then
    sonar_token="$(cat .runtime/sonar-token)"
else
    http -u "admin:$SONAR_PASSWORD" -X POST --data-urlencode 'name=lab5-jenkins' "$sonar/user_tokens/revoke" >/dev/null 2>&1 || true
    sonar_token="$(http -u "admin:$SONAR_PASSWORD" -X POST --data-urlencode 'name=lab5-jenkins' --data-urlencode 'type=USER_TOKEN' "$sonar/user_tokens/generate" | python3 -c 'import json,sys; print(json.load(sys.stdin)["token"])')"
    printf '%s\n' "$sonar_token" > .runtime/sonar-token
fi
echo 'SonarQube project: lab5-app'

wait_for target docker compose exec -T target test -f /etc/ssh/ssh_host_ed25519_key.pub
printf 'target %s\n' "$(docker compose exec -T target cat /etc/ssh/ssh_host_ed25519_key.pub | tr -d '\r\n' | cut -d' ' -f1,2)" > .runtime/known_hosts
printf 'JENKINS_ADMIN_PASSWORD=%s\nNEXUS_PASSWORD=%s\nSONAR_TOKEN=%s\nDEPLOY_SSH_KEY_B64=%s\n' "$JENKINS_ADMIN_PASSWORD" "$NEXUS_PASSWORD" "$sonar_token" "$(base64 -w0 .runtime/id_ed25519)" > .runtime/jenkins.env

chmod 600 .runtime/id_ed25519

echo 'Starting Jenkins...'
docker compose up -d --build --no-deps --force-recreate jenkins
wait_for Jenkins http -u "admin:$JENKINS_ADMIN_PASSWORD" 'http://127.0.0.1:8080/job/lab5-build/api/json'
docker compose ps
echo 'Jenkins: http://localhost:8080 (admin)'
echo 'Passwords: bash scripts/passwords.sh'
