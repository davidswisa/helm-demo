CHART     ?= ./hello-nginx
RELEASE   ?= demo
NAMESPACE ?= test-helm
ENV       ?=
PORT      ?= 8080
REVISION  ?= 1
TITLE     ?= Updated v2 from Makefile!
DIST_DIR  ?= ./bin

VALUES_FLAG := $(if $(ENV),-f ./envs/values-$(ENV).yaml,)

.PHONY: help show-chart show-values lint validate-openapi template template-ingress \
        install upgrade status list history rollback test-page \
        port-forward package uninstall clean-ns

help: ## Show all available Make targets
	@awk 'BEGIN {FS = ":.*##"; printf "\nUsage:\n  make \033[36m<target>\033[0m [VAR=value]\n\nTargets:\n"} /^[a-zA-Z_-]+:.*?##/ { printf "  \033[36m%-18s\033[0m %s\n", $$1, $$2 }' $(MAKEFILE_LIST)

## --- Inspection & Validation (Local / No Cluster Needed) ---

show-chart: ## Inspect Chart.yaml metadata
	helm show chart $(CHART)

show-values: ## Inspect default values.yaml
	helm show values $(CHART)

lint: ## Lint chart & validate values (optional: ENV=dev|prod)
	helm lint $(CHART) $(VALUES_FLAG)

validate-openapi: ## Validate rendered manifests against K8s cluster OpenAPI v3 schema
	helm template $(RELEASE) $(CHART) $(VALUES_FLAG) --set ingress.enabled=true | kubectl apply --dry-run=server -f -

template: ## Render Kubernetes manifests locally (optional: ENV=dev|prod)
	helm template $(RELEASE) $(CHART) --namespace $(NAMESPACE) $(VALUES_FLAG)

template-ingress: ## Render manifests locally with Ingress enabled
	helm template $(RELEASE) $(CHART) --namespace $(NAMESPACE) --set ingress.enabled=true

package: ## Package the chart into a versioned .tgz archive inside bin/
	mkdir -p $(DIST_DIR)
	helm package $(CHART) --destination $(DIST_DIR)

## --- Cluster Lifecycle Commands ---

install: ## Install (or upgrade) the release (optional: ENV=dev|prod)
	helm upgrade --install $(RELEASE) $(CHART) \
		--namespace $(NAMESPACE) \
		--create-namespace \
		$(VALUES_FLAG) \
		--wait

upgrade: ## Upgrade the release with custom title or ENV=dev|prod
	helm upgrade $(RELEASE) $(CHART) \
		--namespace $(NAMESPACE) \
		$(VALUES_FLAG) \
		--set page.title="$(TITLE)" \
		--wait

list: ## List Helm releases in the namespace
	helm list --namespace $(NAMESPACE)

status: ## Show release status and Kubernetes resources
	helm status $(RELEASE) --namespace $(NAMESPACE)
	kubectl get all,cm,ingress --namespace $(NAMESPACE)

history: ## Show revision history of the release
	helm history $(RELEASE) --namespace $(NAMESPACE)

rollback: ## Roll back to a previous revision (override REVISION=1)
	helm rollback $(RELEASE) $(REVISION) --namespace $(NAMESPACE) --wait

test-page: ## Fetch live HTML directly from the running Nginx pod
	kubectl exec --namespace $(NAMESPACE) deploy/$(RELEASE)-hello-nginx -- wget -qO- http://localhost:80

port-forward: ## Forward local PORT (default 8080) to the cluster Service
	kubectl port-forward --namespace $(NAMESPACE) svc/$(RELEASE)-hello-nginx $(PORT):80

uninstall: ## Uninstall the Helm release
	helm uninstall $(RELEASE) --namespace $(NAMESPACE)

clean-ns: ## Delete the target namespace completely
	kubectl delete namespace $(NAMESPACE) --ignore-not-found
