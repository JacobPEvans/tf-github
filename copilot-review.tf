# Disabled: each Copilot review bills AI credits.
resource "github_organization_ruleset" "org_copilot_review" {
  for_each = var.dryvist_org_extras ? toset(["develop"]) : toset([])

  name        = "org-copilot-review-${each.key}"
  target      = "branch"
  enforcement = "disabled"

  conditions {
    ref_name {
      include = ["refs/heads/${each.key}"]
      exclude = []
    }
    repository_name {
      include = ["ansible-proxmox-apps"]
      exclude = []
    }
  }

  rules {
    copilot_code_review {
      review_on_push             = false
      review_draft_pull_requests = false
    }
  }
}
