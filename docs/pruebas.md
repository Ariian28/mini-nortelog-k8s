# Pruebas realizadas

Todas las pruebas se han hecho sobre el clúster `mini-nortelog` (k3d con 1 server y 2 agents, K3s `v1.35.5+k3s1`) en WSL2 con Ubuntu. Las salidas son las del terminal, resumidas cuando el listado era largo.

## 1. Autorreparación

Se borra un Pod de la web y se comprueba que el Deployment crea otro.

    kubectl -n mini-nortelog delete pod web-c475f7659-2g8lt
    kubectl -n mini-nortelog rollout status deployment/web

Resultado: el Deployment creó `web-c475f7659-ljk82` a los 2 segundos y el rollout terminó sin errores. Quedan 2 Pods `Running`.

## 2. Reparto de carga

Un Pod temporal hizo 9 peticiones al Service `envios` por su nombre:

    kubectl -n mini-nortelog run tester3 --image=curlimages/curl:8.11.1 --restart=Never -- sh -c 'for i in 1 2 3 4 5 6 7 8 9; do curl -s http://envios/ | grep Hostname; done'

| Pod que respondió | Peticiones |
|---|---|
| envios-57f6b9dc89-sgvpr (10.42.1.5) | 5 |
| envios-57f6b9dc89-nnjvj (10.42.0.6) | 2 |
| envios-57f6b9dc89-74sfh (10.42.2.6) | 1 |

Las 9 peticiones respondieron, y las atendieron los 3 Pods. El Service reparte cada conexión al azar entre sus endpoints, así que con pocas peticiones el reparto no es uniforme. Esta prueba se hizo antes de reconstruir el clúster en la prueba 6c, por eso los nombres de los Pods son distintos a los de las pruebas posteriores.

## 3. Escalado

    kubectl -n mini-nortelog scale deployment/envios --replicas=5
    kubectl -n mini-nortelog scale deployment/envios --replicas=2

Resultado: con 5 réplicas aparecieron 2 Pods nuevos en unos 10 segundos. Al bajar a 2, los Pods que se terminaban aparecieron unos segundos en estado `Error` antes de desaparecer. Después se restauró el estado de Git con `kubectl apply -k k8s/`, que deja 3 réplicas.

## 4. Actualización y vuelta atrás

    kubectl -n mini-nortelog set image deployment/envios whoami=traefik/whoami:v1.10.2
    kubectl -n mini-nortelog rollout status deployment/envios
    kubectl -n mini-nortelog rollout undo deployment/envios

Resultado: la imagen pasó a `traefik/whoami:v1.10.2` y el rollout terminó correctamente. Con `rollout undo` volvió a `traefik/whoami:v1.10.3`.

## 5. Caída de un nodo

Se para el agent con `k3d node stop k3d-mini-nortelog-agent-1` y se observa cada servicio cada 10 segundos.

| Hora | Evento |
|---|---|
| 13:32:54 | Parada del nodo `agent-1`. |
| 13:32:55 | Las tres URLs dejan de responder (`000`). El nodo sigue `Ready`. |
| 13:33:43 | El nodo pasa a `NotReady`, unos 50 segundos después. |
| 13:38:44 | Kubernetes expulsa el Pod de `envios` que estaba en `agent-1` y crea otro en `server-0`, que queda `Running` en unos 13 segundos. |
| 13:39:10 | Vuelven las tres URLs (`200`). |
| 13:44:14 | Arranque del nodo con `k3d node start`. |
| 13:44:25 | El nodo vuelve a `Ready`, unos 11 segundos después. El Pod expulsado desaparece. |

Qué ha pasado:
- **Qué sigue funcionando durante la caída:** los Pods de `web`, `envios`, `postgres` y `adminer` que estaban en nodos sanos siguen `Running`. Pero no se puede acceder a ellos por el Ingress.
- **Por qué fallan las URLs:** Traefik, que es el Ingress de K3s, corría como un único Pod (`traefik-9bcdbbd9-v258q`) en `agent-1`. Al caer el nodo no había otro Traefik, así que las tres URLs fallaron aunque sus aplicaciones estuvieran vivas.
- **Qué se recupera solo:** Kubernetes espera unos 5 minutos antes de expulsar los Pods de un nodo caído. Después recrea el Pod de `envios` en otro nodo y reprograma Traefik en `server-0`. Esto restaura el Ingress.
- **Tiempo sin servicio:** unos 6 minutos y 15 segundos, de 13:32:55 a 13:39:10.
- **Al volver el nodo:** Kubernetes no mueve los Pods de vuelta. El Pod expulsado ya no existe y las 3 réplicas de `envios` siguen en `agent-0` y `server-0`.

Limitación detectada: el punto de entrada es un único Pod de Traefik. En un clúster de producción tendría varias réplicas repartidas entre nodos.

## 6. Persistencia en tres niveles

Se crea la tabla `envios` con 3 filas:

    CREATE TABLE envios (id serial PRIMARY KEY, descripcion text);
    INSERT INTO envios (descripcion) VALUES ('Pedido 1'), ('Pedido 2'), ('Pedido 3');

**a) Borrar el Pod de PostgreSQL.** Se borra `postgres-8548658c76-gx6nx` y Kubernetes crea `postgres-8548658c76-65jpz`. Las 3 filas siguen ahí. Resultado: los datos sobreviven.

**b) `make stop` y `make start`.** `make stop` tardó 8,05 segundos y `make start` 43,16 segundos. Las 3 filas siguen ahí. Todos los Pods tienen un reinicio más, porque al parar los contenedores de los nodos, Kubernetes los reinició al volver. Resultado: los datos sobreviven.

**c) `make destroy` y `make cluster deploy`.** `make destroy` tardó 13,6 segundos y la reconstrucción 3 minutos y 59 segundos. La tabla ya no existe: `relation "envios" does not exist`. Resultado: los datos se pierden.

**Explicación.** El aprovisionador `local-path` de K3s guarda los datos de cada PVC dentro del sistema de ficheros del contenedor del nodo, no en una carpeta del equipo. Por eso sobreviven al borrado de un Pod y al `stop`/`start`, porque el contenedor del nodo y su volumen siguen existiendo. Pero `k3d cluster delete` elimina el clúster y sus volúmenes, como muestra la salida: `Deleting 1 attached volumes...`.

## 7. Reconstrucción total

Desde un clúster borrado con `make destroy`, se ejecutó:

    time (make cluster secret deploy test)

Resultado: las tres URLs responden `200` y el tiempo total es de **3 minutos y 41 segundos** (`real 3m40.806s`).
