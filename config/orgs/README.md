# Organization configuration

Each workspace selects its organization through `github_owner`. Optional
overrides can live in `config/orgs/<github_owner>/`; a missing org directory
means shared defaults apply. Repository metadata comes from the selected
organization's live GitHub data.

Shared policy values stay in `config/commit-message-pattern.txt` and
`config/rulesets-defaults.yml`.

Required workflow gates are enabled by `config/orgs/<github_owner>/required-workflows.yml`.

`ruleset-bypass.yml` can list ruleset names under `none` to omit organization administrators and universal Apps,
or under `admins` to keep only organization administrators from the shared list. Unlisted rulesets use the shared bypass actors.

Default-branch merge restrictions use `config/orgs/<github_owner>/merge-restriction.yml` with a `repos` list
(`~ALL` covers every repository of the owner).
The ruleset is created only when that list is non-empty. With `exempt_release_app: true` the release App is
not evaluated against this ruleset; every other ruleset still applies to it. `exempt_app_ids` lists further Apps
with the same exemption.

A `repos.yml` entry may set `codeql_languages` to pin the CodeQL default-setup languages on a public repository.

`code-scanning.yml` may list `retained_repositories` that stay in the organization CodeQL ruleset after leaving the live public-repository query.

A `repos` entry may set `actions_access_level` to manage the repository's GitHub Actions access level.

A `repos` entry may set `pages_build_type: workflow` to publish GitHub Pages from GitHub Actions.

A `repos` entry may set `is_template: true` to make a repository a GitHub
template. Set `template` to an object with `owner` and `repository` to create a
new repository from a template; its optional `include_all_branches` field
defaults to `false`. GitHub drops the template source after creation, so
Terraform ignores it for existing repositories.
