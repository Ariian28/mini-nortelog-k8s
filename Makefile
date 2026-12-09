NS := mini-nortelog
CLUSTER := mini-nortelog
IMAGES := nginx:1.27.3-alpine traefik/whoami:v1.10.3 postgres:17.2-alpine adminer:4.8.1
NODES := server-0 agent-0 agent-1

.PHONY: cluster secret deploy test images stop start destroy

cluster:
	k3d cluster create --config k3d/cluster.yaml

secret:
	@test -f .env || (echo "Falta .env: copia .env.example a .env y cambia la contraseña" && exit 1)
	kubectl create namespace $(NS) --dry-run=client -o yaml | kubectl apply -f -
	kubectl -n $(NS) create secret generic postgres-credentials --from-env-file=.env --dry-run=client -o yaml | kubectl apply -f -

deploy: secret
	kubectl apply -k k8s/
	for d in web envios postgres adminer; do kubectl -n $(NS) rollout status deployment/$$d --timeout=300s; done

test:
	@for h in web envios adminer; do \
		curl -fsS -o /dev/null -w "$$h: %{http_code}\n" -H "Host: $$h.nortelog.localhost" http://localhost:8080/ ; \
	done

images:
	@for img in $(IMAGES); do \
		docker pull $$img || exit 1; \
		for n in $(NODES); do \
			docker save $$img | docker exec -i k3d-$(CLUSTER)-$$n ctr -n k8s.io images import - >/dev/null || exit 1; \
		done; \
	done

stop:
	k3d cluster stop $(CLUSTER)

start:
	k3d cluster start $(CLUSTER)

destroy:
	k3d cluster delete $(CLUSTER)
