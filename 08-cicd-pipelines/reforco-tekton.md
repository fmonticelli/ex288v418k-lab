# T8 — Reforço Tekton (40 minutos)

**Status: NÃO VALIDADO NO CLUSTER.** Exercício autoral; requer Pipelines Operator, Gitea e Nexus do lab. Use `bash scripts/preparar-tekton-reforco.sh`. Namespace: `tekton-reforco`. Os manifests estão em `apps/git-repos/tekton-reforco/` e no Git interno, repo privado `ex288/tekton-reforco`. Clone o repo para uma área de trabalho antes de editar. O preparo publica o repo inicial ou migra a versão original anterior sem sobrescrever soluções personalizadas; a limpeza não apaga o repo. O arquivo `app/settings.xml` já está preparado e o build espera receber a URL do Nexus pela variável de ambiente `MAVEN_URL`.

**E1 — Corrigir o build manual.**

- Aplique pipeline/pvc.yaml, pipeline/pipeline.yaml e pipeline/pipelinerun.yaml; investigue a falha inicial.
- Declare o parâmetro string `maven-url` na Pipeline java-pipeline e forneça o valor no PipelineRun java-build.
- Faça a task inline maven-build utilizar o parâmetro para resolver plugins e dependências no Nexus: `http://nexus.ex288-v3-infra.svc:8081/repository/maven-public/`.
- Não altere pom.xml, settings.xml nem o código Java. Recrie o PipelineRun com o mesmo nome após corrigir os manifests.
- Obtenha Succeeded e um JAR válido no workspace. O log deve mostrar a resolução da dependência org.ex288:ex288-hello:1.0 pelo Nexus e a mensagem ARTIFACT_OK.

**E2 — Automatizar com Triggers.**

- Aplique os quatro manifests de triggers/; ajuste o TriggerBinding para extrair repository.clone_url e revision do JSON do evento.
- Ajuste o TriggerTemplate para criar um PipelineRun com os parâmetros de Git e Maven corretos e workspace source.
- Exponha o serviço el-java-listener em uma Route java-listener.
- Execute o comando abaixo após configurar a Route:

```bash
HOST=$(oc get route java-listener -n tekton-reforco -o jsonpath='{.spec.host}')
curl -i --resolve "$HOST:80:${ROUTE_IP:-127.0.0.1}" \
  -X POST "http://$HOST" \
  -H 'Content-Type: application/json' \
  -d '{"repository":{"clone_url":"http://gitea.ex288-v3-infra.svc:3000/ex288/tekton-reforco.git"},"revision":"main"}'
```

Retorno esperado: HTTP 202 (evento aceito). O teste usa o IP do roteador CRC em `ROUTE_IP` (padrão `127.0.0.1`); com DNS funcional, pode remover `--resolve`.

- O PipelineRun gerado (prefixo java-trigger-) deve terminar Succeeded e produzir ARTIFACT_OK. Use somente o endpoint local de laboratório; não exponha a Route à internet.

Valide com `bash scripts/validar-tekton-reforco.sh`. Limpe com `bash scripts/limpar-tekton-reforco.sh`. O Nexus pode precisar de acesso externo para popular seu cache de plugins Maven na primeira execução. A execução inicial falha por falta da variável de ambiente exigida pelo build. Não há bloqueio de egress imposto ao cluster.
