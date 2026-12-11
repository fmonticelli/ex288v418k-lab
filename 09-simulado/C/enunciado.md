# Simulado C — 3 horas

Cenários autorais. Consulte URLs e credenciais com bash scripts/credenciais.sh --show. Prepare com bash scripts/simulado-preparar.sh C NUMERO. Use nomes exatos.

## Task 1 — Git
Namespace **amber**.
1. Publique webapp privado, branch dev, como atlas, builder openshift/nodejs:20-ubi9, Secret git-creds.
2. Configure APP_MESSAGE=atlas-c em runtime e npm_config_registry para npm-public do Nexus no build.
3. Crie Route atlas HTTP e atlas-tls edge Redirect. Ambas devem responder branch dev e atlas-c (HTTPS na segunda).

## Task 2 — Dockerfile
Namespace **basalt**.
1. BuildConfig forge Docker a partir de webapp-docker main, git-creds, saída forge:1.0 e ARG NPM_REGISTRY apontando ao npm-public.
2. Publique forge da imagem construída com DATA_DIR=/tmp.
3. Route forge edge Allow: HTTP e HTTPS devem responder webapp-docker e dataDir /tmp.

## Task 3 — S2I
Namespace **jade**.
1. Publique webapp-s2i como mosaic, estratégia Source, builder openshift/nodejs:20-ubi9, git-creds.
2. Configure npm_config_registry para npm-public no build e APP_MESSAGE=mosaic-c em runtime.
3. Route mosaic HTTP. /build-info mostra Nexus e / retorna mosaic-c.

## Task 4 — Probes
Namespace **sequoia**.
1. Deployment beacon existente demora 35 segundos para iniciar.
2. Configure startup HTTP /healthz:8080, período 5, timeout 2, failureThreshold 12.
3. Configure readiness HTTP /ready:8080, período 4, timeout 2, failureThreshold 3.
4. Configure liveness HTTP /healthz:8080, período 10, timeout 2, failureThreshold 3.
5. Escale para 2 réplicas Ready sem reinícios. Route beacon edge Allow, ambos protocolos.

## Task 5 — Configuração
Namespace **pearl**.
1. Crie ConfigMap settings por literal GREETING=HelloC e LANG_CODE=pt-BR.
2. Crie ConfigMap endpoint-config a partir de arquivo API_HOST contendo http://backend:8080 sem quebra de linha.
3. Injete todas as chaves dos dois ConfigMaps no Deployment cfgapp.
4. Injete DB_USER e DB_PASSWORD do Secret db-access existente.
5. Configure POD_NAME via fieldRef metadata.name.
6. Route cfgapp HTTP deve retornar HelloC, pt-BR, backend, svc-c, hasPassword true e nome real do pod.

## Task 6 — Templates
Namespace **topaz**.
1. Clone repo privado templates-c. Corrija parâmetro ausente no build.yaml.
2. Cadastre Templates build-c e deploy-c no OpenShift.
3. Processe os Templates registrados, não os arquivos locais: aplicação prism, Git privado webapp branch dev, git-creds, builder Node.js 20 e npm-public Nexus. Aguarde build Complete antes do deploy.
4. Configure MESSAGE=prism-c no processamento do Template de deploy. Route prism HTTP deve responder branch dev e prism-c. Preserve Templates cadastrados.

## Task 7 — Helm
Namespaces **lotus-dev** e **lotus-prod**.
1. Use chart customer-c do helm-hosted autenticado. Release customer-dev versão 0.1.0, uma réplica, customLabels.stage=dev, message=lotus-dev.
2. Release customer-prod versão 0.1.0, uma réplica, customLabels.stage=prod, message=lotus-prod.
3. Upgrade prod para 0.2.0 e duas réplicas; preserve mensagem e label. Aguarde Ready.
4. Rollback prod para revisão 1: versão 0.1.0 e uma réplica. Preserve histórico.
5. Valide Routes customer-dev e customer-prod e labels nos Deployments e pods.

## Task 8 — Tekton
Namespace **phoenix**.
1. Clone repo privado tekton-reforco. Aplique manifests pipeline no namespace phoenix e investigue a falha.
2. Declare parâmetro string maven-url na Pipeline java-pipeline e informe no PipelineRun java-build http://nexus.ex288-v3-infra.svc:8081/repository/maven-public/. Configure task inline maven-build para usar o parâmetro.
3. Não altere pom.xml nem código Java. Recrie java-build e obtenha Succeeded com ARTIFACT_OK.
4. Ajuste quatro manifests triggers para extrair repository.clone_url e revision, preencher parâmetros Git e Maven e workspace source.
5. Exponha el-java-listener na Route java-listener. Envie POST JSON com repository.clone_url=http://gitea.ex288-v3-infra.svc:3000/ex288/tekton-reforco.git e revision=main. Run java-trigger-* deve terminar Succeeded com ARTIFACT_OK.
