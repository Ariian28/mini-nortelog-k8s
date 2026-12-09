# mini-nortelog-k8s

[![CI](https://github.com/Ariian28/mini-nortelog-k8s/actions/workflows/ci.yml/badge.svg)](https://github.com/Ariian28/mini-nortelog-k8s/actions/workflows/ci.yml)

Versión reducida de los servicios de NorteLog, una empresa ficticia, desplegada en un clúster de Kubernetes local creado con k3d sobre WSL2. Proyecto formativo de 2º de ASIR.

**Resumen:** Un pequeño laboratorio de Kubernetes que ejecuta una versión reducida de los servicios de NorteLog: un sitio web con nginx, un rastreador de envíos basado en whoami, PostgreSQL con almacenamiento persistente, Adminer y un Ingress de Traefik. Se ejecuta localmente en k3d dentro de WSL2 y se inicia con pocos comandos. Una canalización de CI valida los manifiestos y los despliega en un clúster limpio con cada push.

## Arquitectura

Exterior (Windows, WSL y k3d):

```text
Windows (navegador)
   │  http://<servicio>.nortelog.localhost:8080
   ▼
WSL2 (Ubuntu)  ── puerto 8080
   │
   ▼
Contenedores de k3d
   ├─ k3d-mini-nortelog-serverlb   balanceador: 8080 → 80
   ├─ k3d-mini-nortelog-server-0   control plane de K3s
   ├─ k3d-mini-nortelog-agent-0    nodo de trabajo
   └─ k3d-mini-nortelog-agent-1    nodo de trabajo
```

Interior del clúster (namespace `mini-nortelog`):

```text
Ingress (Traefik): web.nortelog.localhost, envios.nortelog.localhost, adminer.nortelog.localhost
   ├─ Service web ──────────► Deployment web (2 réplicas, nginx)  ◄── ConfigMap web-html
   ├─ Service envios ───────► Deployment envios (3 réplicas, whoami)
   └─ Service adminer ──────► Deployment adminer (1 réplica)
                                  │
                                  ▼
                       Service postgres ──► Deployment postgres (1 réplica)
                                               ├─ Secret postgres-credentials
                                               └─ PVC postgres-data (1 GiB, local-path)
```

## Tecnologías

| Herramienta | Versión probada | Para qué se usa |
|---|---|---|
| Docker Desktop | 29.8.1 (cliente) / 29.1.3 (servidor) | Ejecuta los nodos de k3d como contenedores |
| k3d | 5.9.0 | Crea el clúster local a partir de `k3d/cluster.yaml` |
| K3s | v1.35.5+k3s1 (imagen `rancher/k3s`, fijada) | Distribución de Kubernetes de los nodos |
| kubectl | 1.34.1 | Aplica los manifiestos y consulta el clúster |
| Traefik | Incluido en K3s | Ingress: enruta cada host a su Service |
| nginx | 1.27.3-alpine | Sirve la web corporativa |
| traefik/whoami | v1.10.3 | Simula el seguimiento de envíos, respondiendo con el nombre del Pod |
| PostgreSQL | 17.2-alpine | Base de datos con datos persistentes |
| Adminer | 4.8.1 | Administración de la base de datos desde el navegador |
| local-path | Incluido en K3s | Aprovisiona el volumen persistente de PostgreSQL |
| GitHub Actions | `ubuntu-24.04` | Valida los manifiestos y prueba el despliegue en cada push |
| yamllint, kubeconform, gitleaks | 1.35.1, 0.6.7, action v2 | Validación de YAML, de manifiestos y búsqueda de secretos |

## Requisitos previos

- **Windows 10/11 con WSL2** y Ubuntu. Probado en Ubuntu 26.04 LTS sobre WSL2 (kernel 6.6.87.2).
- **Docker** con la integración de WSL activada. Probado con Docker Desktop 29.
- **k3d** 5.9.0 y **kubectl** 1.34.1, o versiones cercanas.
- **Memoria:** el proyecto se ha probado con WSL2 con 4,8 GiB de RAM visibles. Recomiendo asignar al menos 4 GB a WSL; es una estimación, no una medida precisa.
- **Puerto 8080 libre** en Windows y en WSL.

## Cómo levantarlo

```bash
git clone https://github.com/Ariian28/mini-nortelog-k8s.git
cd mini-nortelog-k8s
cp .env.example .env
make cluster secret deploy test
```

Después abre en el navegador:

- http://web.nortelog.localhost:8080
- http://envios.nortelog.localhost:8080
- http://adminer.nortelog.localhost:8080

En Adminer, el servidor es `postgres`, con el usuario y la contraseña de tu `.env`.

Otros objetivos del Makefile: `make images`, `make stop`, `make start` y `make destroy`. El procedimiento completo está en `runbooks/RB-01-despliegue-desde-cero.md`.

## Estructura del repositorio

```text
mini-nortelog-k8s/
├── README.md
├── LICENSE                  # MIT
├── .gitignore               # .env y kubeconfig
├── .env.example
├── .yamllint
├── Makefile
├── k3d/
│   └── cluster.yaml         # definición del clúster
├── k8s/
│   ├── kustomization.yaml
│   ├── namespace.yaml
│   ├── ingress.yaml
│   ├── web/                 # ConfigMap, Deployment, Service
│   ├── envios/              # Deployment, Service
│   ├── postgres/            # PVC, Deployment, Service (el Secret no va en Git)
│   └── adminer/             # Deployment, Service
├── docs/
│   ├── pruebas.md
│   └── adr/
│       └── 001-k3d.md
├── runbooks/
│   └── RB-01-despliegue-desde-cero.md
└── .github/workflows/
    └── ci.yml
```

## Pruebas realizadas

Se han hecho siete pruebas: autorreparación, reparto de carga, escalado, actualización con vuelta atrás, caída de un nodo, persistencia en tres niveles y reconstrucción total. Cada una tiene sus comandos y su salida en [docs/pruebas.md](docs/pruebas.md).

Resultados principales:
- Reconstrucción total desde un clúster borrado hasta las tres URLs: **3 minutos y 41 segundos**.
- Caída de un nodo: las URLs estuvieron sin responder **6 minutos y 15 segundos**, porque Traefik corría en el nodo caído.
- Persistencia: los datos sobreviven al borrado del Pod y a `make stop`/`make start`, pero se pierden con `make destroy`.

## Limitaciones

Este proyecto no es «de producción», por estas razones:

- **k3d:** los nodos son contenedores de un mismo equipo. Si el equipo se apaga, se apaga todo el clúster, y no hay alta disponibilidad.
- **local-path:** los datos viven en el contenedor del nodo. No hay replicación ni copias de seguridad, y `make destroy` borra la base de datos.
- **PostgreSQL:** una sola réplica y sin copias de seguridad automáticas.
- **Traefik:** un solo Pod, así que una caída de su nodo deja sin Ingress durante varios minutos.
- **Seguridad:** HTTP sin TLS, sin autenticación en Adminer más allá de la de PostgreSQL, y en CI se usa la contraseña de `.env.example`.

## Lo que he aprendido

- Los manifiestos describen el estado deseado y los controladores lo mantienen. La prueba de autorreparación lo demostró.
- Un Ingress con un solo Pod es un punto único de fallo, y lo sufrí en la prueba de caída de nodo.
- El almacenamiento depende de la StorageClass: con `local-path`, borrar el clúster borra también los datos.
- Fijar versiones de imágenes y de K3s evita cambios inesperados entre equipos.
- Validar antes de desplegar en CI permite detectar errores de sintaxis antes de tocar el clúster.

Mejoraría: varias réplicas de Traefik repartidas entre nodos, PostgreSQL con réplica y copias de seguridad, y gestionar los secretos con una herramienta específica en lugar de un `.env` local.

## Autor y licencia

Arian ([Ariian28](https://github.com/Ariian28)). Licencia MIT, ver [LICENSE](LICENSE).

Proyecto formativo con una empresa ficticia, NorteLog. No contiene datos ni servicios reales.
