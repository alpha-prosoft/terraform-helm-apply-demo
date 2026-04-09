data "external" "helm_template" {
  program = ["${path.module}/helm_template.sh"]

  query = {
    chart     = var.chart
    version   = var.chart_version
    release   = var.release
    namespace = var.namespace
    values    = var.values_file
  }
}

resource "kubectl_manifest" "chart" {
  for_each = data.external.helm_template.result

  yaml_body         = each.value
  server_side_apply = true
  force_conflicts   = true
}
