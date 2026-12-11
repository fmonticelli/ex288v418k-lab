#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_login
ONLY="${1:-${SIM_ONLY:-1 2 3 4 5 6 7 8}}"
for n in $ONLY; do case "$n" in 1|2|3|4|5|6|7|8) ;; *) die "questao invalida: $n";; esac; done
want() { case " $ONLY " in *" $1 "*) return 0;; *) return 1;; esac; }
for n in $ONLY; do new_project "$(sim_ns C "$n")"; done
if want 7; then new_project lotus-prod; fi
for n in 1 2 3 6; do
  if want "$n"; then
    ns="$(sim_ns C "$n")"
    oc create secret generic git-creds -n "$ns" --type=kubernetes.io/basic-auth --from-literal=username="$(git_user)" --from-literal=password="$(git_pass)" --dry-run=client -o yaml | oc apply -n "$ns" -f -
  fi
done
if want 4 && ! exists sequoia deployment beacon; then
  sed -e 's/probeapp/beacon/g' -e 's/value: "25"/value: "35"/' "$LAB_ROOT/apps/k8s/probeapp.yaml" | oc apply -n sequoia -f -
  oc delete route beacon -n sequoia --ignore-not-found
fi
if want 5; then
  if ! exists pearl deployment cfgapp; then
    sed 's/appHost: e.APP_HOST/podName: e.POD_NAME || null, appHost: e.APP_HOST/' "$LAB_ROOT/apps/k8s/cfgapp.yaml" | oc apply -n pearl -f -
    oc delete route cfgapp -n pearl --ignore-not-found
  fi
  exists pearl secret db-access || oc create secret generic db-access -n pearl --from-literal=DB_USER=svc-c --from-literal=DB_PASSWORD="$(openssl rand -hex 12)"
fi
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
if want 6; then
  GH="$(gitea_host)"; GU="$(git_user)"; GPW="$(git_pass)"
  code="$(http_code "http://$GH/api/v1/repos/ex288/templates-c" -u "$GU:$GPW")"
  if [ "$code" = 404 ]; then
    [ "$(http_code "http://$GH/api/v1/user/repos" -u "$GU:$GPW" -H 'Content-Type: application/json' -d '{"name":"templates-c","private":true,"default_branch":"main"}')" = 201 ] || die "falha ao criar repo templates-c"
  elif [ "$code" != 200 ]; then die "Gitea HTTP $code"; fi
  git_resolve_env
  url="$(git_url templates-c)"
  if ! git ls-remote --exit-code "$url" refs/heads/main >/dev/null; then
    mkdir -p "$tmp/templates"
    cp "$LAB_ROOT/09-simulado/C/"{build,deploy}.yaml "$tmp/templates/"
    (cd "$tmp/templates"; git init -q -b main; git add .; git -c user.name=ex288 -c user.email=ex288@example.invalid commit -qm 'templates iniciais'; git push "$url" main)
  fi
fi
if want 7; then
  cp -a "$LAB_ROOT/11-reforco-final/customer" "$tmp/customer"
  sed -i 's/^name: customer$/name: customer-c/' "$tmp/customer/Chart.yaml"
  for version in 0.1.0 0.2.0; do
    helm package "$tmp/customer" --version "$version" -d "$tmp"
    file="customer-c-$version.tgz"
    url="$(nexus_url)/repository/helm-hosted/$file"
    code="$(http_code "$url" -u "admin:$(nexus_pass)")"
    if [ "$code" != 200 ]; then
      code="$(curl_route "$url" -u "admin:$(nexus_pass)" --upload-file "$tmp/$file" -o /dev/null -w '%{http_code}')"
      case "$code" in 2*) ;; *) die "upload Helm HTTP $code";; esac
    fi
  done
fi
if want 8; then bash "$LAB_ROOT/scripts/preparar-tekton-reforco.sh" phoenix; fi
if want 1 && ! exists amber configmap sim-start; then
  oc create configmap sim-start -n amber --from-literal=epoch="$(date +%s)"
fi
echo "Simulado C preparado: $ONLY. Tempo: 180 minutos."
