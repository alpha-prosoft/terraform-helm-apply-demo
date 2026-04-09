variable "chart" {
  description = "OCI chart URL, e.g. oci://ghcr.io/my-org/charts/my-chart"
  type        = string
}

variable "chart_version" {
  description = "Chart version to deploy"
  type        = string
}

variable "release" {
  description = "Helm release name"
  type        = string
}

variable "namespace" {
  description = "Kubernetes namespace to deploy into"
  type        = string
}

variable "values_file" {
  description = "Path to a values YAML file (optional)"
  type        = string
  default     = ""
}
