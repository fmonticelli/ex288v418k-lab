#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_login
has_tekton || die "Pipelines Operator ausente"
NS="${1:-tekton-reforco}"
case "$NS" in tekton-reforco|phoenix) ;; *) die "namespace invalido" ;; esac
GH="$(gitea_host)"; GU="$(git_user)"; GPW="$(git_pass)"
[ -n "$GH" ] && [ -n "$GU" ] && [ -n "$GPW" ] || die "rode infra-up.sh"
# Repara somente os artefatos de teste ausentes; nao recria a infra nem altera repositorios existentes.
NU="$(nexus_url)"
[ -n "$(nexus_host)" ] || die "Route Nexus ausente"
NP="$(nexus_pass)"
[ -n "$NP" ] || die "credencial Nexus ausente"
artifact=org/ex288/ex288-hello/1.0/ex288-hello-1.0
for ext in pom jar; do
  hosted="$NU/repository/maven-hosted/$artifact.$ext"
  public="$NU/repository/maven-public/$artifact.$ext"
  code="$(http_code "$hosted" -u "admin:$NP")"
  if [ "$code" = 404 ]; then
    seed="$LAB_ROOT/apps/nexus/seed/ex288-hello-1.0.$ext"
    [ -s "$seed" ] || die "arquivo seed ausente: $seed"
    code="$(curl_route "$hosted" -u "admin:$NP" --upload-file "$seed" -o /dev/null -w '%{http_code}')"
    case "$code" in 2*) echo "Maven seed $ext publicado";; *) die "upload Maven $ext HTTP $code";; esac
  elif [ "$code" != 200 ]; then
    die "maven-hosted $ext HTTP $code; verifique Nexus e credenciais"
  fi
  code="$(http_code "$public")"
  if [ "$code" != 200 ]; then
    authcode="$(http_code "$public" -u "admin:$NP")"
    die "maven-public $ext HTTP $code (autenticado: $authcode); verifique acesso anonimo, membros do grupo ou cache negativo no Nexus"
  fi
done
repo="http://$GH/api/v1/repos/ex288/tekton-reforco"
code="$(http_code "$repo" -u "$GU:$GPW")"
if [ "$code" = 404 ]; then
  [ "$(http_code "http://$GH/api/v1/user/repos" -u "$GU:$GPW" -H 'Content-Type: application/json' -d '{"name":"tekton-reforco","private":true,"default_branch":"main"}')" = 201 ] || die "falha ao criar repo"
elif [ "$code" != 200 ]; then die "Gitea HTTP $code"; fi
# Publica apenas se main ainda nao existe (permite repetir preparo sem sobrescrever trabalho).
git_resolve_env
url="$(git_url tekton-reforco)"
if ! git ls-remote --exit-code "$url" refs/heads/main >/dev/null; then
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  cp -a "$LAB_ROOT/apps/git-repos/tekton-reforco/." "$tmp/"
  (cd "$tmp"; git init -q -b main; git add .; git -c user.name=ex288 -c user.email=ex288@example.invalid commit -qm 'lab inicial'; git push "$url" main)
fi
new_project "$NS"
oc create secret generic git-creds -n "$NS" --from-literal=username="$GU" --from-literal=password="$GPW" --dry-run=client -o yaml | oc apply -f -
for i in $(seq 1 60); do exists "$NS" sa pipeline && break; sleep 2; done
exists "$NS" sa pipeline || die "SA pipeline ausente"
# EventListener requer permissoes de leitura dos triggers e criacao de PipelineRuns.
oc create role java-listener -n "$NS" --verb=get,list,watch --resource=eventlisteners,triggers,triggerbindings,triggertemplates --dry-run=client -o yaml | oc apply -f -
oc create role java-listener-runs -n "$NS" --verb=create,get,list,watch --resource=pipelineruns --dry-run=client -o yaml | oc apply -f -
for role in java-listener java-listener-runs; do
  oc create rolebinding "$role" -n "$NS" --role="$role" --serviceaccount="$NS:pipeline" --dry-run=client -o yaml | oc apply -f -
done
echo "Projeto $NS pronto. Clone $url e siga 08-cicd-pipelines/reforco-tekton.md"
