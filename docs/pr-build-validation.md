# PR Build Validation

`pr-build-validation.yml` simulates the build and shipping path that Konflux
and the Batch Gateway operator use.

## What it validates

| Check | Evidence |
| --- | --- |
| Konflux image build | Builds `Dockerfile.konflux` for `linux/amd64`, the platform resolved from the PR PipelineRun. |
| Image runtime contract | Runs the image entrypoint with `--help`, asserts exit status 0 and non-empty output, and checks the image user is `1001:1001`. |
| Chart flag contract | Renders `charts/llm-d-async` with PR-test values and compares every rendered flag against the image's `--help` output. |
| External operator integration | Clones `llm-d-batch-gateway-operator` at a pinned commit, runs its Kind dev deployment, and asserts the rendered and running Async image equals the PR image. |
| Summary gate | Requires the relevance gate and all validation jobs to succeed. |

## Local validation

Install Docker, Helm, Python 3, and PyYAML, then run:

```bash
IMAGE_TAG=llm-d-async:local scripts/validate-build.sh
```

The script builds the image, runs `--help`, and validates the chart flag
contract. It does not create a cluster.

## Fault-injection proof

The chart flag-contract check was tested against a scratch copy of the rendered
chart:

- Positive control: the current render passed with 18 flags.
- Injected fault: adding `--definitely-not-a-real-flag` produced:

```text
FAIL: chart passes undefined flag(s): --definitely-not-a-real-flag
```

The fault was reverted and did not enter the repository.

## Build inputs

- Konflux PipelineRun: `.tekton/odh-llm-d-async-pull-request.yaml`
- Dockerfile: `Dockerfile.konflux`
- Path context: `./`
- Platform: `linux/x86_64`
- Hermetic: `false`
- Prefetch input: empty
- External operator: `opendatahub-io/llm-d-batch-gateway-operator`
- Operator pin: `58610031dedc6013eec1947438af8d4fdd3156cf`

## What this does not validate

- Platform-operator reconciliation through `DataScienceCluster`.
- The AI Gateway operator's rendering of the Batch Gateway operator.
- Cluster RBAC, SCC, networking, storage, and upgrade paths.
- The operator's pinned Async chart; the operator test deliberately uses the operator's pinned chart and overrides only `LLM_D_ASYNC_IMAGE` with the PR image.

## Jira evidence

The `llm-d` Jira component was searched for `build`, `konflux`, `hermetic`,
`prefetch`, `go.sum`, `Dockerfile`, `odh-llm-d-async`, `async image`, and
`batch gateway`. No direct `odh-llm-d-async` build-failure ticket was found.
The generated checks therefore target the resolved Konflux inputs and the
external operator contract rather than a specific historical break.
