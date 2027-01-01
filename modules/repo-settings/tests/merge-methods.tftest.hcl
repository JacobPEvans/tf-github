mock_provider "github" {
  mock_resource "github_repository" {
    defaults = {
      repo_id = 1
    }
  }
}

run "rebase_merge_off_by_default" {
  command = plan

  variables {
    name        = "ordinary-repo"
    description = "Ordinary repository"
    visibility  = "public"
  }

  assert {
    condition = (
      !github_repository.this.allow_rebase_merge &&
      github_repository.this.allow_squash_merge &&
      github_repository.this.allow_merge_commit
    )
    error_message = "Without allow_rebase_merge, rebase merging must be off while squash and merge commits stay on."
  }
}

run "rebase_merge_on_when_the_org_turns_it_on" {
  command = plan

  variables {
    name               = "ordinary-repo"
    description        = "Ordinary repository"
    visibility         = "public"
    allow_rebase_merge = true
  }

  assert {
    condition     = github_repository.this.allow_rebase_merge
    error_message = "allow_rebase_merge = true must turn rebase merging on."
  }
}

run "github_defaults_keeps_titles_wiki_and_security_updates" {
  command = plan

  variables {
    name            = "repo-without-renovate"
    description     = "Repository that Renovate does not cover"
    visibility      = "private"
    github_defaults = true
  }

  assert {
    condition = (
      github_repository.this.has_wiki &&
      github_repository.this.squash_merge_commit_title == "COMMIT_OR_PR_TITLE" &&
      github_repository.this.merge_commit_title == "MERGE_MESSAGE" &&
      github_repository.this.merge_commit_message == "PR_TITLE" &&
      github_repository_dependabot_security_updates.this[0].enabled
    )
    error_message = "github_defaults must keep GitHub's own wiki, merge titles and Dependabot security updates."
  }
}

run "an_archived_repository_keeps_its_live_topics" {
  command = apply

  variables {
    name        = "archived-repo"
    description = "Archived repository"
    visibility  = "private"
    topics      = ["group-cicd"]
    archived    = true
  }

  override_resource {
    target = github_repository.this
    values = { topics = ["live"] }
  }

  assert {
    condition     = github_repository.this.topics == toset(["live"])
    error_message = "An archived repository must not get topics from the configuration."
  }
}
