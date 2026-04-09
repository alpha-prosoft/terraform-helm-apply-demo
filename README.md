# helm-to-terraform

Renders a Helm chart via `helm template` and applies each resulting Kubernetes
resource with Terraform, using the `alekc/kubectl` provider.

## How it works

1. `helm_template.sh` is called by Terraform's `external` data source at plan
   time. It runs `helm template` against the given OCI chart URL and returns
   the rendered manifests as a JSON map keyed by `Kind/name`.
2. `kubectl_manifest` iterates over that map with `for_each` and applies each
   document to the cluster using server-side apply.

## Layout

```
tf/
├── provider.tf       # alekc/kubectl + hashicorp/external providers
├── variables.tf      # chart, chart_version, release, namespace, values_file
├── main.tf           # external data source + kubectl_manifest for_each
└── helm_template.sh  # runs helm template, returns JSON map of YAML docs
```

## Usage

```bash
cd tf
terraform init
terraform plan \
  -var='chart=oci://devops-stable-charts-registry.artifactory.prod.lkw-walter.com/devops/demo-devops-cluster-bridge-chart' \
  -var='chart_version=1.61.0-main' \
  -var='release=cluster-bridge' \
  -var='namespace=devops'
```

With a values file:

```bash
terraform apply \
  -var='chart=oci://...' \
  -var='chart_version=1.2.3' \
  -var='release=my-release' \
  -var='namespace=my-namespace' \
  -var='values_file=values.yaml'
```

Override the `helm` binary (e.g. to force Helm 3):

```bash
HELM_BIN=/usr/local/bin/helm3 terraform plan ...
```

## Requirements

- `helm` on `PATH` (or set `HELM_BIN`)
- `python3` on `PATH`
- Terraform >= 1.0
- A reachable cluster and a valid `~/.kube/config`

## Example plan output

Running against `demo-devops-cluster-bridge-chart:1.61.0-main`:

```
data.external.helm_template: Reading...
data.external.helm_template: Read complete after 1s [id=-]

Terraform will perform the following actions:

  # kubectl_manifest.chart["Deployment/cluster-bridge"] will be created
  + resource "kubectl_manifest" "chart" {
      + api_version       = "apps/v1"
      + force_conflicts   = true
      + kind              = "Deployment"
      + name              = "cluster-bridge"
      + server_side_apply = true
      + yaml_body_parsed  = <<-EOT
            apiVersion: apps/v1
            kind: Deployment
            metadata:
              labels:
                app: cluster-bridge
              name: cluster-bridge
            spec:
              replicas: 1
              selector:
                matchLabels:
                  app: cluster-bridge
              template:
                metadata:
                  annotations:
                    chart-version: 1.61.0-main
                  labels:
                    app: cluster-bridge
                spec:
                  containers:
                  - env:
                    - name: CHART_VERSION
                      value: 1.61.0-main
                    - name: APP_VERSION
                      value: 1.0.0
                    - name: PORT
                      value: "8080"
                    image: registry.artifactory.prod.lkw-walter.com/demo-devops-cluster-bridge-app:1.61.0-main
                    livenessProbe:
                      httpGet:
                        path: /health
                        port: 8080
                      initialDelaySeconds: 10
                      periodSeconds: 30
                      timeoutSeconds: 3
                    name: app
                    ports:
                    - containerPort: 8080
                    readinessProbe:
                      httpGet:
                        path: /ready
                        port: 8080
                      initialDelaySeconds: 5
                      periodSeconds: 10
                      timeoutSeconds: 3
                    resources:
                      limits:
                        cpu: 100m
                        memory: 256Mi
                      requests:
                        cpu: 100m
                        memory: 256Mi
        EOT
    }

  # kubectl_manifest.chart["Service/cluster-bridge"] will be created
  + resource "kubectl_manifest" "chart" {
      + api_version       = "v1"
      + force_conflicts   = true
      + kind              = "Service"
      + name              = "cluster-bridge"
      + server_side_apply = true
      + yaml_body_parsed  = <<-EOT
            apiVersion: v1
            kind: Service
            metadata:
              labels:
                app: cluster-bridge
              name: cluster-bridge
            spec:
              ports:
              - port: 80
                targetPort: 8080
              selector:
                app: cluster-bridge
              type: ClusterIP
        EOT
    }

Plan: 2 to add, 0 to change, 0 to destroy.
```
