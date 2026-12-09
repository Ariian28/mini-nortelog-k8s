# Capturas y evidencias del proceso

Este directorio recoge la demostración de cada paso del proyecto: scripts de creación, ejecuciones y trazabilidad en GitHub.

- `proceso/`: capturas de imagen (PNG) de archivos, terminal y GitHub.
- `evidencias/`: logs de texto de los comandos, generados con `2>&1 | tee`.

No se publica ningún `.env` real. Las capturas se toman con `.env.example`.

## A. Scripts y archivos de creación

- [ ] `a-01-k3d-cluster.png`: `k3d/cluster.yaml`
- [ ] `a-02-makefile-cluster.png`: `Makefile`, objetivo `cluster`
- [ ] `a-03-makefile-images.png`: `Makefile`, objetivo `images`
- [ ] `a-04-ci-yml.png`: `.github/workflows/ci.yml`
- [ ] `a-05-kustomization.png`: `k8s/kustomization.yaml`
- [ ] `a-06-postgres-deployment.png`: `k8s/postgres/deployment.yaml`
- [ ] `a-07-yamllint.png`: `.yamllint`

## B. Ejecuciones demostradas

Cada comando se ejecuta con `2>&1 | tee` y deja su log en `evidencias/`.

- [ ] `make cluster` → `evidencias/make-cluster.log` y `b-01-make-cluster.png`
- [ ] `make secret` → `evidencias/make-secret.log` y `b-02-make-secret.png`
- [ ] `make deploy` → `evidencias/make-deploy.log` y `b-03-make-deploy.png`
- [ ] `make test` → `evidencias/make-test.log` y `b-04-make-test.png`
- [ ] `make images` → `evidencias/make-images.log` y `b-05-make-images.png`
- [ ] `make stop` y `make start` → `evidencias/make-stop-start.log` y `b-06-stop-start.png`

## C. Trazabilidad en GitHub

- [ ] `c-01-issues.png`: issues de la fase
- [ ] `c-02-rama-pr.png`: rama y PR abierta por fase
- [ ] `c-03-checks-verde.png`: checks en verde antes de fusionar
- [ ] `c-04-merge.png`: PR fusionada
- [ ] `c-05-projects.png`: tablero de GitHub Projects
- [ ] `c-06-releases.png`: `v0.1.0` y `v1.0.0`
- [ ] `c-07-actions.png`: ejecución de Actions en verde
- [ ] `c-08-ci-fallo.png`: ejecución fallida de CI (run 48128356166)
