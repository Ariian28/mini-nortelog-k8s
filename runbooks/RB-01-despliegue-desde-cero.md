# RB-01: despliegue desde cero

**Objetivo:** levantar todo el proyecto en un equipo limpio, desde el clonado hasta las tres URLs funcionando.

**Tiempo esperado:** unos 4 minutos. En la medición del proyecto, `make cluster secret deploy test` tardó 3 min 41 s.

## Requisitos

- Docker con la integración de WSL activada, en ejecución.
- k3d 5.9.0 y kubectl 1.34.1.
- Puerto 8080 libre.

## Pasos

1. Clonar el repositorio y entrar en la carpeta:

   ```bash
   git clone https://github.com/Ariian28/mini-nortelog-k8s.git
   cd mini-nortelog-k8s
   ```

2. Crear el fichero de credenciales a partir de la plantilla. Cambia la contraseña de `.env` por una propia:

   ```bash
   cp .env.example .env
   ```

3. Crear el clúster, el Secret, desplegar y comprobar:

   ```bash
   make cluster secret deploy test
   ```

   Si el clúster ya existe, `make cluster` falla. Usa `make start` en su lugar.

4. Comprobar las URLs. Deben responder `200`:

   - http://web.nortelog.localhost:8080
   - http://envios.nortelog.localhost:8080
   - http://adminer.nortelog.localhost:8080

## Resolución de problemas

| Síntoma | Causa probable | Solución |
|---|---|---|
| `Falta .env` | No se ha hecho el paso 2 | `cp .env.example .env` |
| `port is already allocated` al crear el clúster | Otro proceso usa el 8080 | Libera el puerto o cambia el mapeo en `k3d/cluster.yaml` |
| Pods de PostgreSQL en `CreateContainerConfigError` | El Secret no existe | `make secret` y después `make deploy` |
| `make start` dice que el clúster no existe | El clúster se borró con `make destroy` | `make cluster secret deploy test` (los datos se pierden) |
| Las URLs no responden tras reiniciar el equipo | El clúster está parado | `make start` y esperar un minuto |
| `kubectl` apunta a otro clúster | El contexto activo no es el de este proyecto | `kubectl config use-context k3d-mini-nortelog` |

## Verificación

```bash
kubectl -n mini-nortelog get pods
```

Deben aparecer 2 Pods de `web`, 3 de `envios`, 1 de `postgres` y 1 de `adminer`, todos en `Running`.
