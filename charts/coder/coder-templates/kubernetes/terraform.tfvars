# Resolved variable values for the kubernetes workspace template.
#
# Coder persists template-variable values server-side after the first push and
# re-uses them on every later version (resolved values always override the
# `default` in main.tf — see coder.com/docs/admin/templates/extending-templates/variables,
# "Resolved values vs. default values"). The coder CLI auto-loads
# terraform.tfvars on `coder templates push`, so this file is the GitOps single
# source of truth for those values.
#
# To bump opencode/openchamber/kilo: merge the Renovate PR for that package —
# the pins below and the main.tf defaults are Renovate-managed pairs
# (renovate.json coder-templates manager). Hand-setting a value anywhere (this
# file, main.tf, or the Coder side) reverts on the next template push.
#
# namespace is required in main.tf with no default, so it is supplied here.
# "default" is valid on both instances: the coderd release sits in `default`
# on both (services/dev/prod/values.yaml, services/gpu/prod/values.yaml),
# the `dev-shared` SeaweedFS PVC this template mounts is unnamespaced
# (services/gpu/prod/templates/pvc-dev-seaweedfs.yaml) -> `default`, and
# the dev git-auth secrets (github-pat, forgejo-token) the
# kubernetes-hardened sibling requires are `default`
# (services/dev/prod/templates/secret-github.yaml,
# secret-forgejo-token.yaml).

# renovate: datasource=npm depName=@opencode/cli
opencode_version = "2.5.1"
# renovate: datasource=npm depName=@openchamber/web
openchamber_version = "2.10.0"
# renovate: datasource=npm depName=@kilocode/cli
kilo_cli_version = "7.8.40"
namespace        = "default"
