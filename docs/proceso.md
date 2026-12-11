# Proceso de construcción

Este documento recoge cómo se construyó el proyecto, fase a fase, con sus ramas, Pull Requests e incidencias. El resultado técnico está en el [README](../README.md) y las pruebas en [docs/pruebas.md](pruebas.md).

## Organización

- Una issue por fase en GitHub, en el tablero `mini-nortelog-k8s` (issues #1 a #7).
- Una rama y una Pull Request por fase, con `Closes #N` en la descripción.
- Commits con Conventional Commits.
- Releases: `v0.1.0` (clúster y web) y `v1.0.0` (proyecto completo).

## Cronología

| Fase | Rama | Pull Request | Issue | Contenido |
|---|---|---|---|---|
| Inicio | `main` | — | — | Repositorio público, `.gitignore` y README provisional |
| 1. Clúster | `feat/cluster` | #8 | #1 | `k3d/cluster.yaml` (1 server, 2 agents, K3s fijado) y ADR 001 |
| 2. Web | `feat/web` | #9 | #2 | ConfigMap con el `index.html`, Deployment de 2 réplicas, Service |
| 3. Envíos | `feat/envios` | #10 | #3 | whoami con 3 réplicas, Service y sondas de salud |
| 4. PostgreSQL | `feat/postgres` | #11 | #4 | PVC de 1 GiB con `local-path`, Deployment, Service y `.env.example` |
| 5. Adminer e Ingress | `feat/ingress` | #12 | #5 | Adminer y el Ingress de Traefik con tres hosts |
| 6. Pipeline | `feat/ci` | #13 | #6 | `ci.yml` con `validar` y `desplegar`, `.yamllint` e insignia |
| Makefile | `feat/makefile` | #14 | #7 | Makefile con todos los objetivos |
| Pruebas | `docs/pruebas` | #15 | #7 | `docs/pruebas.md` con las siete pruebas |
| README | `docs/readme` | #16 | #7 | README, licencia MIT y runbook RB-01 |
| Corrección de README | `docs/readme-fix` | #17 | #7 | Bloques de código cerrados para los diagramas |
| Resumen en inglés | `docs/resumen-ingles` | #18 | #7 | Resumen de 3 líneas en inglés |
| Importación de imágenes | `fix/make-images` | #19 | #7 | `make images` importa en cada nodo con `ctr` |

Las ramas de las fases 1 a 5 se encadenaron: cada una partía de la anterior, así que sus PR se fusionaron en orden, cambiando la base a `main` antes de cada fusión.

## Incidencias y soluciones

**1. `yamllint` rechazó una línea de 177 caracteres** en `k8s/web/configmap.yaml`, dentro del CSS de la página. Se partió la regla en varias líneas. Commit `fix(lint): parte la línea larga del CSS en el ConfigMap`, en la rama de la fase 6.

![Ejecución de CI con el fallo de validar](capturas/proceso/c-08-ci-fallo.png)

**2. Las recetas del Makefile se pegaron con espacios en lugar de tabulaciones.** `make` no las acepta. Se comprobó con `make -n cluster` y se corrigió la sangría.

**3. `kubectl run -i` perdía la salida del Pod.** Al adjuntarse, el terminal no mostraba las peticiones. Se cambió a `kubectl run` sin `-i`, con `kubectl wait` y `kubectl logs`.

**4. `kubectl` apuntaba a otro clúster.** Tras encender el equipo, el contexto activo era `k3d-mi-cluster`, no `k3d-mini-nortelog`. Se corrigió con `kubectl config use-context`.

**5. Las URLs dejaron de responder durante la caída de un nodo.** Traefik corría como un único Pod en el nodo parado, así que el Ingress no respondió durante 6 minutos y 15 segundos, aunque las aplicaciones estaban vivas en otros nodos. Está documentado en `docs/pruebas.md`, prueba 5.

[CAPTURA: monitorización de la caída del nodo, o la web sin responder en el navegador]

**6. `make images` no importaba todas las imágenes.** `k3d image import` reportaba `content digest not found` y solo dejaba las imágenes en algunos nodos. Se verificó con `ctr -n k8s.io images ls`. La solución fue guardar cada imagen con `docker save` e importarla en cada nodo con `ctr`. Está en la PR #19 y el objetivo ya funciona: cada nodo tiene las cuatro imágenes.

![Error de make images por DNS](capturas/proceso/b-05-make-images-error.png)

![Verificación de las cuatro imágenes en los tres nodos](capturas/proceso/b-05-verificacion-nodos.png)

**7. Pods en `Unknown` y reinicios tras apagar y encender el equipo.** El clúster no se paró antes de apagar. Al encenderlo de nuevo, los pods se reiniciaron con los contenedores de k3d: `web` con 1 reinicio por réplica, `envios` con 1 en cada réplica, y `adminer` y `postgres` con 2 cada uno. Tras el arranque volvieron a `Running` sin intervención manual, según `kubectl get all -n mini-nortelog` (`docs/capturas/evidencias/kubectl-get-all.log`).

**8. La tabla de la prueba 6 se perdió en la prueba 6c.** Es el resultado esperado: `make destroy` borra el volumen de `local-path`.

## Observaciones sobre el proceso

- Las PR #8 a #12 se fusionaron sin ejecutar su propia pipeline, porque el `ci.yml` llegó en la #13. La cadena completa sí se validó en la #13, y después se ejecutó en cada PR posterior.
- La PR #14 y las siguientes tienen su propia pipeline en verde antes de fusionarse.

## Capturas pendientes

- Pestaña Pull requests con todas las PR fusionadas.
- Grafo de ramas: `git log --graph --oneline --all --decorate`.
- Tablero de GitHub Projects con las issues.
- Página de las releases `v0.1.0` y `v1.0.0`.
- Ejecución de Actions en verde.
- Adminer conectado a PostgreSQL.
- Web, envíos y Adminer en el navegador de Windows.
