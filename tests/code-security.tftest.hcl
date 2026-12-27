mock_provider "github" {
  mock_resource "github_repository" {
    defaults = {
      repo_id = 1
    }
  }

  mock_data "github_repository" {
    defaults = {
      default_branch = "main"
      full_name      = "JacobPEvans/.github"
      repo_id        = 1
      topics         = []
      visibility     = "public"
    }
  }

  mock_data "github_repositories" {
    defaults = {
      names = ["ansible-media"]
    }
  }

  mock_data "github_actions_organization_variables" {
    defaults = {
      variables = []
    }
  }

  mock_data "github_repository_file" {
    defaults = {
      content = "[]"
    }
  }

  mock_data "github_repository_branches" {
    defaults = {
      branches = [{ name = "main", protected = false }]
    }
  }

  mock_data "github_branch" {
    defaults = {
      sha = "test-commit"
    }
  }

  mock_data "github_tree" {
    defaults = {
      entries = []
    }
  }

  mock_data "github_app" {
    defaults = {
      id = "1"
    }
  }
}

mock_provider "vault" {
  mock_data "vault_kv_secret_v2" {
    defaults = {
      data_json = <<-JSON
        {
          "private_repo_overrides": {
            "example-a": {
              "description": "",
              "topics": [],
              "visibility": "private",
              "main_from_renovate_preset": true,
              "actions_access_level": "organization",
              "merge_gate": { "gate": { "context": "gate / Merge Gate" } }
            },
            "example-b": {
              "description": "",
              "topics": [],
              "visibility": "private",
              "main_from_renovate_preset": true,
              "merge_gate": { "gate": { "context": "gate / Merge Gate" } }
            }
          }
        }
        JSON
    }
  }
}

mock_provider "restapi" {}

mock_provider "restapi" {
  alias = "no_body"
}

run "configuration_is_attached_to_every_repository_and_new_ones" {
  command = plan

  variables {
    github_owner              = "tofu-test-fixture"
    dryvist_org_extras        = false
    automation_bypass_app_ids = [1]
    codeql_import_enabled     = false
  }

  override_data {
    target = data.github_repositories.existing
    values = {
      names = []
    }
  }

  assert {
    condition = (
      restapi_object.code_security_attach[0].create_path == "/orgs/tofu-test-fixture/code-security/configurations/284714/attach" &&
      jsondecode(restapi_object.code_security_attach[0].data) == { scope = "all" }
    )
    error_message = "The configuration must be attached to every repository of the owner."
  }

  assert {
    condition = (
      restapi_object.code_security_default[0].create_path == "/orgs/tofu-test-fixture/code-security/configurations/284714/defaults" &&
      jsondecode(restapi_object.code_security_default[0].data) == { default_for_new_repos = "all" }
    )
    error_message = "The configuration must be the default for every new repository of the owner."
  }

  assert {
    condition = (
      restapi_object.code_security_attach[0].destroy_method == "GET" &&
      restapi_object.code_security_default[0].destroy_method == "GET"
    )
    error_message = "Removing the resources must never detach the configuration."
  }
}

run "zero_configuration_id_manages_nothing" {
  command = plan

  variables {
    github_owner                   = "tofu-test-fixture"
    dryvist_org_extras             = false
    automation_bypass_app_ids      = [1]
    codeql_import_enabled          = false
    code_security_configuration_id = 0
  }

  override_data {
    target = data.github_repositories.existing
    values = {
      names = []
    }
  }

  assert {
    condition     = length(restapi_object.code_security_attach) == 0 && length(restapi_object.code_security_default) == 0
    error_message = "A zero configuration id must leave code security configurations unmanaged."
  }
}

run "codeql_covers_a_public_repo_that_names_its_languages" {
  command = plan

  # The test framework cannot import, and other resources of a real owner do.
  plan_options {
    target = [restapi_object.codeql]
  }

  variables {
    github_owner              = "jpe-opentofu"
    automation_bypass_app_ids = [1]
    codeql_import_enabled     = false
  }

  # GitHub's search leaves this fork out, repos.yml names its languages.
  assert {
    condition     = toset(keys(restapi_object.codeql)) == toset(["ansible-media", "tofu-aws-static-website"]) && jsondecode(restapi_object.codeql["tofu-aws-static-website"].data).languages == ["actions", "go"]
    error_message = "Default setup must cover the searched repos plus every public repo that names its languages."
  }
}

run "ruleset_bypass_overrides_keep_shared_and_app_actors_separate" {
  command = plan

  plan_options {
    target = [
      github_organization_ruleset.code_scanning,
      github_organization_ruleset.ai_review,
      github_organization_ruleset.markdown_lint,
      github_organization_ruleset.conventions,
      github_organization_ruleset.org_gitflow_base,
      github_organization_ruleset.required_signatures,
      github_organization_ruleset.required_signatures_protected_branches,
      github_organization_ruleset.org_branch_write_restriction,
      restapi_object.org_upstream_fork_protection,
      restapi_object.org_review_gate,
    ]
  }

  variables {
    github_owner              = "tofu-test-fixture-bypass"
    dryvist_org_extras        = true
    automation_bypass_app_ids = [1]
    codeql_import_enabled     = false
  }

  override_data {
    target = data.github_repositories.existing
    values = {
      names = []
    }
  }

  override_data {
    target = data.github_actions_organization_variables.org
    values = {
      variables = [{
        name       = "GH_ACTION_RELEASE_PLEASE_APP_ID"
        value      = "2"
        visibility = "all"
        created_at = "2026-01-01T00:00:00Z"
        updated_at = "2026-01-01T00:00:00Z"
      }]
    }
  }

  assert {
    condition = (
      length(github_organization_ruleset.code_scanning[0].bypass_actors) == 0 &&
      length(github_organization_ruleset.org_gitflow_base.bypass_actors) == 0 &&
      length(github_organization_ruleset.required_signatures.bypass_actors) == 0 &&
      length(github_organization_ruleset.required_signatures_protected_branches.bypass_actors) == 0 &&
      length(github_organization_ruleset.ai_review[0].bypass_actors) == 1 &&
      github_organization_ruleset.ai_review[0].bypass_actors[0].actor_type == "OrganizationAdmin" &&
      github_organization_ruleset.ai_review[0].bypass_actors[0].actor_id == null &&
      github_organization_ruleset.ai_review[0].bypass_actors[0].bypass_mode == "pull_request" &&
      toset([for actor in github_organization_ruleset.conventions[0].bypass_actors : "${actor.actor_type}:${coalesce(actor.actor_id, 0)}:${actor.bypass_mode}"]) == toset([for actor in local.universal_bypass_actors : "${actor.actor_type}:${coalesce(actor.actor_id, 0)}:${actor.bypass_mode}"]) &&
      toset([for actor in github_organization_ruleset.markdown_lint[0].bypass_actors : "${actor.actor_type}:${coalesce(actor.actor_id, 0)}:${actor.bypass_mode}"]) == toset([for actor in local.universal_bypass_actors : "${actor.actor_type}:${coalesce(actor.actor_id, 0)}:${actor.bypass_mode}"])
    )
    error_message = "Per-ruleset overrides must support empty and administrators-only actors while unlisted rulesets keep shared bypass actors."
  }

  assert {
    condition = (
      length(github_organization_ruleset.org_branch_write_restriction.bypass_actors) == 1 &&
      github_organization_ruleset.org_branch_write_restriction.bypass_actors[0].actor_id == 1 &&
      github_organization_ruleset.org_branch_write_restriction.bypass_actors[0].actor_type == "Integration" &&
      github_organization_ruleset.org_branch_write_restriction.bypass_actors[0].bypass_mode == "always" &&
      can(tolist(jsondecode(restapi_object.org_upstream_fork_protection[0].data).bypass_actors)) &&
      try(length(tolist(jsondecode(restapi_object.org_upstream_fork_protection[0].data).bypass_actors)), -1) == 0 &&
      toset([for actor in local.app_bypass_actors.docs_publisher : "${actor.actor_type}:${coalesce(actor.actor_id, 0)}:${actor.bypass_mode}"]) == toset(["Integration:2:pull_request", "Integration:3:pull_request"]) &&
      toset([for actor in jsondecode(restapi_object.org_review_gate.data).bypass_actors : "${actor.actor_type}:${coalesce(actor.actor_id, 0)}:${actor.bypass_mode}"]) == toset(["OrganizationAdmin:0:pull_request", "Integration:2:pull_request"])
    )
    error_message = "Ruleset-specific bypasses must keep their own Apps, encode empty REST actors as a list, and omit universal Apps."
  }
}
