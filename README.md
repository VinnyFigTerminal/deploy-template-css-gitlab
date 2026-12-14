# Deploy de template CSS com GitLab CI/CD

Projeto prático que empacota uma adaptação responsiva do [template Startup do W3.CSS](https://www.w3schools.com/w3css/tryw3css_templates_startup.htm) em uma imagem Docker com Nginx. O HTML e o CSS são servidos pelo próprio contêiner.

## Executar localmente

Com Docker Engine ou Docker Desktop em modo Linux:

```bash
docker build -t deploy-template-css:local .
docker run --rm -d --name deploy-template-css -p 127.0.0.1:8080:80 deploy-template-css:local
```

Abra [http://localhost:8080](http://localhost:8080). Para encerrar:

```bash
docker stop deploy-template-css
```

## Configurar o GitLab e a VM

1. Importe o repositório do GitHub no GitLab em **New project → Import project → Repository by URL**. Depois da importação, envie as atualizações futuras ao projeto GitLab para que ele dispare o pipeline.
2. No GitLab, confirme que a branch padrão está protegida e que o **Container Registry** está habilitado. Em **Settings → CI/CD**, habilite a proteção contra implantações desatualizadas. Opcionalmente, defina a variável de projeto `SITE_PORT` para trocar a porta padrão `8080`.
3. Em uma VM Linux na nuvem, instale Docker Engine, o plugin Docker Compose v2 com suporte a `up --wait` e GitLab Runner. Use uma VM dedicada a este projeto e restrinja a edição da branch protegida a pessoas autorizadas, pois o executor Shell e o grupo `docker` dão aos jobs acesso privilegiado à VM.
4. Crie um runner de projeto em **Settings → CI/CD → Runners**. Use a tag `cloud-docker`, marque-o como **Protected** e mantenha desativada a opção de executar jobs sem tag. Na VM, execute o registro com o token de autenticação que o GitLab mostrar. Ajuste a URL para a sua instância, se necessário.

   ```bash
   sudo gitlab-runner register --url https://gitlab.com --executor shell
   sudo usermod -aG docker gitlab-runner
   sudo systemctl restart gitlab-runner
   sudo -u gitlab-runner docker info
   sudo -u gitlab-runner docker compose version
   ```

5. Permita a porta TCP `8080` (ou a porta escolhida em `SITE_PORT`) no firewall da VM e no grupo de segurança da nuvem para os IPs que precisam abrir a página.
6. Em **Build → Pipelines**, inicie uma execução para a branch padrão. Novos pushes nessa branch também disparam o pipeline. Quando o job `deploy_site` concluir, abra `http://IP-DA-VM:8080`.

O próprio GitLab fornece `CI_REGISTRY`, `CI_REGISTRY_IMAGE`, `CI_REGISTRY_USER` e `CI_REGISTRY_PASSWORD` durante os jobs. Consulte a documentação do [executor Shell](https://docs.gitlab.com/runner/executors/shell/), do [registro de runners](https://docs.gitlab.com/runner/register/) e da [autenticação no Container Registry](https://docs.gitlab.com/user/packages/container_registry/authenticate_with_container_registry/).

## Etapas do pipeline

| Job | O que faz |
| --- | --- |
| `build_image` | Constrói a imagem na VM e envia ao Container Registry com uma tag que inclui o SHA do commit e o ID do pipeline. |
| `deploy_site` | Baixa essa imagem, atualiza o contêiner na VM e aguarda a verificação HTTP. Se a atualização falhar, tenta reativar a imagem anterior e marca a execução como falha. |
