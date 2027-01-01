# The lock file hold.
#
# Every gate repository gets a "lock-settle" deployment environment. The shared
# CI Gate's job for lock file updates targets it, so an update with new inputs
# waits three days before its gate can pass. The wait holds no runner.
resource "github_repository_environment" "lock_settle" {
  for_each = toset([
    for name in local.ci_gate_repos : name if !try(local.managed_repos[name].archived, false)
  ])

  repository  = each.value
  environment = "lock-settle"
  wait_timer  = var.lock_settle_wait_minutes

  # A repo that leaves the set keeps its environment.
  lifecycle {
    destroy = false
  }
}
